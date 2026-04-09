//
//  PatientCompanionView.swift
//  ALMA
//
//  Modo Paciente. Carrusel inmersivo.
//  FIX DEFINITIVO: La card mide el espacio disponible y se ajusta.
//  Las fotos SIEMPRE llenan la card sin desbordarla.
//  NUEVO: Integración con ALMAAudioSentinel para biometría ambiental sin conflictos de audio.
//

import SwiftUI
import AVKit
import AVFoundation

// MARK: - Tipo de contenido

enum CompanionCard: Identifiable, Equatable {
    case greeting
    case familyMember(FamilyMember)
    case memory(Memory)
    case routine(Routine)
    case closing

    var id: String {
        switch self {
        case .greeting: return "greeting"
        case .familyMember(let m): return "family-\(m.id)"
        case .memory(let m): return "memory-\(m.id)"
        case .routine(let r): return "routine-\(r.id)"
        case .closing: return "closing"
        }
    }

    static func == (lhs: CompanionCard, rhs: CompanionCard) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Vista principal

struct PatientCompanionView: View {
    let store: CaregiverStore
    let welcomeMessage: String
    var onCaregiverExit: (() -> Void)? = nil

    @State private var history: [CompanionCard] = []
    @State private var currentIndex: Int = 0
    @State private var cardVisible = false
    @State private var showExitAlert = false
    @State private var isTransitioning = false
    @State private var tapPulse = false

    @State private var audioPlayer: AVAudioPlayer?
    @State private var isPlayingAudio = false
    @State private var contentPool: [CompanionCard] = []

    // ⏰ Sistema de alarmas de rutinas
    @State private var activeRoutineAlarm: Routine? = nil
    @State private var alarmProgress: CGFloat = 0          // 0 → 1 (tiempo consumido)
    @State private var alarmCheckTimer: Timer? = nil
    @State private var alarmProgressTimer: Timer? = nil
    @State private var firedRoutineIDs: Set<UUID> = []
    @State private var firedDate: String = ""

    // 👂 Instanciamos los "Oídos" de ALMA
    @StateObject private var audioSentinel = ALMAAudioSentinel()

    private var currentCard: CompanionCard {
        guard history.indices.contains(currentIndex) else { return .greeting }
        return history[currentIndex]
    }

    private var draft: CaregiverDraft { store.draft }
    private var patientName: String {
        draft.preferredName.trimmed.isEmpty ? "" : draft.preferredName.trimmed
    }

    // iPad vs iPhone
    private var isIPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    var body: some View {
        ZStack {
            // Fondo ambiental
            ambientBackground.ignoresSafeArea()

            VStack(spacing: 0) {
                // Espacio reservado para el header (fuera del VStack para que siempre quede encima)
                Color.clear.frame(height: 58)

                // Card que llena el espacio restante
                GeometryReader { geo in
                    let cardWidth  = min(geo.size.width - 32, isIPad ? 640 : 500)
                    let cardHeight = isIPad ? cardWidth * 1.35 : geo.size.height - 16

                    ZStack(alignment: .bottom) {
                        Color.black

                        cardMedia
                            .frame(width: cardWidth, height: cardHeight)

                        // ── Gradiente + texto ─────────────────────────
                        VStack(alignment: .leading, spacing: isIPad ? 14 : 10) {
                            Text(cardEyebrow.uppercased())
                                .font(.system(size: isIPad ? 16 : 13, weight: .bold))
                                .foregroundStyle(.white.opacity(0.7))
                                .tracking(1.4)

                            Text(cardTitle)
                                .font(.system(size: isIPad ? 42 : 32, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .lineLimit(3)
                                .minimumScaleFactor(0.7)

                            if !cardSubtitle.isEmpty {
                                Text(cardSubtitle)
                                    .font(.system(size: isIPad ? 22 : 18, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.85))
                                    .lineLimit(4)
                                    .lineSpacing(4)
                            }

                            if cardHasAudio {
                                HStack(spacing: 6) {
                                    Image(systemName: "waveform")
                                        .font(.system(size: isIPad ? 13 : 11, weight: .bold))
                                    Text("Audio reproduciéndose")
                                        .font(.system(size: isIPad ? 14 : 12, weight: .bold))
                                }
                                .foregroundStyle(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(.white.opacity(0.2)))
                                .padding(.top, 4)
                            }
                        }
                        .padding(isIPad ? 32 : 24)
                        .padding(.bottom, 8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            LinearGradient(
                                stops: [
                                    .init(color: .clear, location: 0),
                                    .init(color: .black.opacity(0.3), location: 0.3),
                                    .init(color: .black.opacity(0.7), location: 0.6),
                                    .init(color: .black.opacity(0.9), location: 1.0)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                            .frame(height: isIPad ? 360 : 280)
                            .frame(maxHeight: .infinity, alignment: .bottom)
                        )
                    }
                    .frame(width: cardWidth, height: cardHeight)
                    .clipShape(RoundedRectangle(cornerRadius: isIPad ? 36 : 28, style: .continuous))
                    .shadow(color: .black.opacity(0.4), radius: 16, x: 0, y: 8)
                    .frame(maxWidth: .infinity)
                    .offset(y: isIPad ? (geo.size.height - cardHeight) / 2 : 0)
                    .opacity(cardVisible ? 1 : 0)
                    .scaleEffect(cardVisible ? 1 : 0.96)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 4)

                // Hint (altura fija)
                Text("Toca para continuar")
                    .font(.system(size: isIPad ? 19 : 15, weight: .medium))
                    .foregroundStyle(.white.opacity(tapPulse ? 0.6 : 0.25))
                    .padding(.bottom, 16)
                    .frame(height: 40)
                    .animation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true), value: tapPulse)
            }
        }
        // Header siempre encima de cualquier card (evita z-order issues en iPad)
        .overlay(alignment: .top) {
            headerBar
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 8)
                .frame(height: 40)
        }
        // ⏰ Overlay de rutina (se superpone sobre cualquier tarjeta)
        .overlay {
            if let alarm = activeRoutineAlarm {
                routineAlarmOverlay(alarm)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    .zIndex(10)
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: activeRoutineAlarm?.id)
        .preferredColorScheme(.dark)
        .onTapGesture { guard !isTransitioning, activeRoutineAlarm == nil else { return }; advanceCard() }
        .gesture(
            DragGesture(minimumDistance: 50)
                .onEnded { v in
                    guard !isTransitioning else { return }
                    if v.translation.width < -50 { advanceCard() }
                    else if v.translation.width > 50 { goBack() }
                }
        )
        .onAppear {
            tapPulse = true
            audioSentinel.startListening()
            startAlarmChecking()
            // Delay mínimo para que el GeometryReader tenga dimensiones estables
            // antes de que setupContent() cambie el estado y provoque re-render.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                setupContent()
            }
        }
        .onDisappear {
            audioSentinel.stopListening()
            stopAlarmChecking()
        }
        .onChange(of: currentIndex) { _, _ in playAudioForCurrentCard() }
        .alert("Salir del acompañamiento", isPresented: $showExitAlert) {
            Button("Cancelar", role: .cancel) { }
            Button("Salir", role: .destructive) {
                stopAudio()
                audioSentinel.stopListening() // 🛑 Apagamos el micrófono al salir
                onCaregiverExit?()
            }
        } message: {
            Text("Solo el cuidador debería realizar esta acción.")
        }
        // 👁️ El Gatillo. Se abre la cámara cuando escucha una voz.
        .fullScreenCover(isPresented: $audioSentinel.someoneIsSpeaking) {
            ALMASentinelView(store: store)
                .onAppear {
                    // AUTO-SUEÑO: Le damos a FaceNet 5 segundos para reconocer el rostro.
                    // Pasados los 5 segundos, cerramos la cámara y ALMA vuelve a dormir.
                    DispatchQueue.main.asyncAfter(deadline: .now() + 5.0) {
                        audioSentinel.someoneIsSpeaking = false
                    }
                }
                .onDisappear {
                    // Reiniciamos el gatillo para que pueda volver a activarse más tarde
                    audioSentinel.someoneIsSpeaking = false
                }
        }
    }

    // MARK: - Media

    @ViewBuilder
    private var cardMedia: some View {
        let videoURL: URL? = {
            switch currentCard {
            case .memory(let m): return m.videoURL
            case .routine(let r): return r.videoURL
            default: return nil
            }
        }()

        let image: UIImage? = {
            switch currentCard {
            case .greeting, .closing: return draft.profileOriginalImage ?? draft.profileImage
            case .familyMember(let m): return m.originalPhoto ?? m.photo
            case .memory(let m): return m.photo
            case .routine(let r): return r.photo ?? draft.profileOriginalImage ?? draft.profileImage
            }
        }()

        if let videoURL {
            AutoPlayingVideoView(url: videoURL).id(videoURL)
        } else if let image {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .contentShape(Rectangle())
        } else {
            LinearGradient(
                colors: cardFallbackColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    // MARK: - Header

    private var headerBar: some View {
        HStack {
            HStack(spacing: 5) {
                Circle().fill(.white.opacity(0.5)).frame(width: 6, height: 6)
                Text("ALMA")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.5))
                    .tracking(1.0)
            }
            .contentShape(Rectangle())
            .onTapGesture(count: 3) { showExitAlert = true }

            Spacer()

            if isPlayingAudio {
                HStack(spacing: 4) {
                    Image(systemName: "waveform").font(.system(size: 10, weight: .bold))
                    Text("Reproduciendo").font(.system(size: 10, weight: .semibold))
                }
                .foregroundStyle(.white.opacity(0.5))
            }

            Spacer()

            HStack(spacing: 4) {
                ForEach(0..<min(history.count, 8), id: \.self) { i in
                    Circle()
                        .fill(i == currentIndex ? Color.white : Color.white.opacity(0.25))
                        .frame(width: i == currentIndex ? 7 : 5, height: i == currentIndex ? 7 : 5)
                }
                if history.count > 8 {
                    Text("…").font(.system(size: 10)).foregroundStyle(.white.opacity(0.3))
                }
            }
        }
    }

    // MARK: - Fondo ambiental

    private var ambientBackground: some View {
        ZStack {
            Color(red: 0.04, green: 0.04, blue: 0.08)
            if let img = currentBackgroundImage {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .blur(radius: 60)
                    .opacity(0.25)
                    .scaleEffect(1.3)
            }
        }
        .animation(.easeInOut(duration: 0.5), value: currentIndex)
    }

    private var currentBackgroundImage: UIImage? {
        switch currentCard {
        case .greeting, .closing: return draft.profileOriginalImage ?? draft.profileImage
        case .familyMember(let m): return m.originalPhoto ?? m.photo
        case .memory(let m): return m.photo
        case .routine(let r): return r.photo ?? draft.profileOriginalImage ?? draft.profileImage
        }
    }

    // MARK: - Texto

    private var cardEyebrow: String {
        switch currentCard {
        case .greeting: return "Bienvenida"
        case .familyMember(let m): return m.relationship
        case .memory: return "Recuerdo"
        case .routine: return "Rutina"
        case .closing: return "Descanso"
        }
    }

    private var cardTitle: String {
        switch currentCard {
        case .greeting: return "Hola\(patientName.isEmpty ? "" : ", \(patientName)")"
        case .familyMember(let m): return m.name
        case .memory(let m): return m.title
        case .routine(let r): return r.title
        case .closing: return "Todo está bien"
        }
    }

    private var cardSubtitle: String {
        switch currentCard {
        case .greeting: return welcomeMessage
        case .familyMember(let m): return "Es tu \(m.relationship.lowercased()) y te quiere mucho."
        case .memory(let m): return m.note.isEmpty ? "Un momento especial." : m.note
        case .routine(let r): return "\(r.formattedTime) · \(r.message)"
        case .closing: return "Estoy aquí contigo\(patientName.isEmpty ? "" : ", \(patientName)"). Descansa."
        }
    }

    private var cardHasAudio: Bool {
        switch currentCard {
        case .familyMember(let m): return m.voiceNoteURL != nil
        case .memory(let m): return m.voiceNoteURL != nil
        case .greeting, .closing: return draft.anchorAudioURL != nil
        default: return false
        }
    }

    private var cardFallbackColors: [Color] {
        switch currentCard {
        case .greeting: return [Color(red: 0.12, green: 0.38, blue: 0.72), Color(red: 0.06, green: 0.20, blue: 0.50)]
        case .familyMember: return [Color(red: 0.28, green: 0.22, blue: 0.58), Color(red: 0.14, green: 0.10, blue: 0.36)]
        case .memory: return [Color(red: 0.14, green: 0.42, blue: 0.52), Color(red: 0.06, green: 0.22, blue: 0.32)]
        case .routine: return [Color(red: 0.38, green: 0.28, blue: 0.14), Color(red: 0.20, green: 0.14, blue: 0.08)]
        case .closing: return [Color(red: 0.14, green: 0.16, blue: 0.34), Color(red: 0.06, green: 0.08, blue: 0.18)]
        }
    }

    // MARK: - Navegación

    private func setupContent() {
        var pool: [CompanionCard] = []
        for m in store.familyMembers { pool.append(.familyMember(m)) }
        for m in store.memories { pool.append(.memory(m)) }
        // Las rutinas NO van al carrusel; se muestran como overlay a su hora exacta
        contentPool = pool.shuffled()
        history = [.greeting]
        currentIndex = 0
        animateIn()
    }

    private func advanceCard() {
        isTransitioning = true
        withAnimation(.easeOut(duration: 0.12)) { cardVisible = false }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            if currentIndex >= history.count - 1 {
                let pos = history.count - 1
                let cycle = max(contentPool.count, 3)
                if pos > 0 && pos % cycle == 0 { history.append(.closing) }
                else if contentPool.isEmpty { history.append(.closing) }
                else { history.append(contentPool[pos % contentPool.count]) }
            }
            currentIndex += 1
            animateIn()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { isTransitioning = false }
        }
    }

    private func goBack() {
        guard currentIndex > 0 else { return }
        isTransitioning = true
        withAnimation(.easeOut(duration: 0.12)) { cardVisible = false }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            currentIndex -= 1
            animateIn()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { isTransitioning = false }
        }
    }

    private func animateIn() {
        cardVisible = false
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85).delay(0.05)) { cardVisible = true }
    }

    // MARK: - Routine Alarms

    private func startAlarmChecking() {
        let today = String(ISO8601DateFormatter().string(from: .now).prefix(10))
        firedDate = today
        checkRoutineAlarms()
        // Revisamos cada segundo para disparar a la hora exacta con < 1 s de error
        alarmCheckTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            checkRoutineAlarms()
        }
    }

    private func stopAlarmChecking() {
        alarmCheckTimer?.invalidate(); alarmCheckTimer = nil
        alarmProgressTimer?.invalidate(); alarmProgressTimer = nil
    }

    private func checkRoutineAlarms() {
        guard activeRoutineAlarm == nil else { return }

        // Resetear IDs si cambió el día
        let today = String(ISO8601DateFormatter().string(from: .now).prefix(10))
        if today != firedDate { firedDate = today; firedRoutineIDs = [] }

        let cal = Calendar.current
        let now = Date.now
        let currentHour   = cal.component(.hour,    from: now)
        let currentMinute = cal.component(.minute,  from: now)
        let currentWeekday = cal.component(.weekday, from: now)

        for routine in store.routines where routine.isActive {
            guard !firedRoutineIDs.contains(routine.id) else { continue }
            guard routine.weekdays.contains(currentWeekday) else { continue }
            guard cal.component(.hour,   from: routine.time) == currentHour,
                  cal.component(.minute, from: routine.time) == currentMinute else { continue }
            triggerAlarm(routine)
            return
        }
    }

    private func triggerAlarm(_ routine: Routine) {
        firedRoutineIDs.insert(routine.id)
        alarmProgress = 0
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
            activeRoutineAlarm = routine
        }

        // Iniciar cuenta regresiva de 10 segundos
        let duration: Double = 10
        let step: Double = 0.05
        var elapsed: Double = 0
        alarmProgressTimer?.invalidate()
        alarmProgressTimer = Timer.scheduledTimer(withTimeInterval: step, repeats: true) { t in
            elapsed += step
            alarmProgress = CGFloat(min(elapsed / duration, 1))
            if elapsed >= duration { t.invalidate(); dismissAlarm() }
        }
    }

    private func dismissAlarm() {
        alarmProgressTimer?.invalidate(); alarmProgressTimer = nil
        withAnimation(.easeOut(duration: 0.25)) { activeRoutineAlarm = nil }
    }

    // MARK: - Routine Alarm Overlay
    // Misma estructura visual que las tarjetas del carrusel

    @ViewBuilder
    private func routineAlarmOverlay(_ routine: Routine) -> some View {
        // Fondo oscuro — bloquea toques al carrusel
        Color.black.opacity(0.55)
            .ignoresSafeArea()
            .onTapGesture { }

        // Replica exacta del layout del carrusel (header + card + hint)
        VStack(spacing: 0) {
            // Espacio del header
            Color.clear
                .frame(height: 58)

            // Card — mismas dimensiones que la del carrusel
            GeometryReader { geo in
                let cardWidth  = min(geo.size.width - 32, isIPad ? 640 : 500)
                let cardHeight = isIPad ? cardWidth * 1.35 : geo.size.height

                ZStack(alignment: .bottom) {
                    // ── 1. Fondo negro base ──
                    Color.black
                        .frame(width: cardWidth, height: cardHeight)

                    // ── 2+3. Media ──
                    Group {
                        if let videoURL = routine.videoURL {
                            AutoPlayingVideoView(url: videoURL)
                        } else if let photo = routine.photo {
                            Image(uiImage: photo)
                                .resizable()
                                .scaledToFill()
                                .contentShape(Rectangle())
                        } else {
                            LinearGradient(
                                colors: [Color(red: 0.38, green: 0.28, blue: 0.14),
                                         Color(red: 0.20, green: 0.14, blue: 0.08)],
                                startPoint: .topLeading, endPoint: .bottomTrailing
                            )
                            .overlay(
                                Image(systemName: "clock.fill")
                                    .font(.system(size: isIPad ? 88 : 64, weight: .ultraLight))
                                    .foregroundStyle(.white.opacity(0.2))
                            )
                        }
                    }
                    .frame(width: cardWidth, height: cardHeight)
                    .clipped()

                    // ── Gradiente + texto (igual que cardMedia overlay) ──
                    VStack(alignment: .leading, spacing: isIPad ? 14 : 10) {
                        Text("rutina · \(routine.formattedTime)".uppercased())
                            .font(.system(size: isIPad ? 16 : 13, weight: .bold))
                            .foregroundStyle(.white.opacity(0.7))
                            .tracking(1.4)

                        Text(routine.title)
                            .font(.system(size: isIPad ? 42 : 32, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .lineLimit(3)
                            .minimumScaleFactor(0.7)

                        if !routine.message.isEmpty {
                            Text(routine.message)
                                .font(.system(size: isIPad ? 22 : 18, weight: .medium))
                                .foregroundStyle(.white.opacity(0.85))
                                .lineLimit(4)
                                .lineSpacing(4)
                        }

                        // Barra de tiempo restante + botón Entendido
                        HStack(alignment: .center, spacing: 14) {
                            GeometryReader { barGeo in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(.white.opacity(0.25))
                                        .frame(height: 4)
                                    Capsule()
                                        .fill(.white)
                                        .frame(width: barGeo.size.width * (1 - alarmProgress), height: 4)
                                        .animation(.linear(duration: 0.05), value: alarmProgress)
                                }
                            }
                            .frame(height: 4)

                            Button { dismissAlarm() } label: {
                                Text("Entendido")
                                    .font(.system(size: isIPad ? 17 : 14, weight: .bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, isIPad ? 24 : 18)
                                    .padding(.vertical, isIPad ? 12 : 9)
                                    .background(Capsule().fill(.white.opacity(0.22)))
                                    .overlay(Capsule().stroke(.white.opacity(0.35), lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.top, 6)
                    }
                    .padding(isIPad ? 32 : 24)
                    .padding(.bottom, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        LinearGradient(
                            stops: [
                                .init(color: .clear, location: 0),
                                .init(color: .black.opacity(0.3), location: 0.3),
                                .init(color: .black.opacity(0.7), location: 0.6),
                                .init(color: .black.opacity(0.9), location: 1.0)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .frame(height: isIPad ? 380 : 300)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                    )
                }
                .frame(width: cardWidth, height: cardHeight)
                .clipShape(RoundedRectangle(cornerRadius: isIPad ? 36 : 28, style: .continuous))
                .shadow(color: .black.opacity(0.5), radius: 20, x: 0, y: 10)
                .frame(maxWidth: .infinity)
                .offset(y: isIPad ? (geo.size.height - cardHeight) / 2 : 0)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 4)

            // Espacio del hint
            Color.clear.frame(height: 56)
        }
    }

    // MARK: - Audio

    private func playAudioForCurrentCard() {
        stopAudio()
        let url: URL? = {
            switch currentCard {
            case .familyMember(let m): return m.voiceNoteURL
            case .memory(let m): return m.voiceNoteURL
            case .greeting, .closing: return draft.anchorAudioURL
            case .routine: return nil
            }
        }()
        guard let url else { return }
        do {
            // FIX: Le decimos al centinela que se tape los oídos mientras reproducimos
            audioSentinel.isMuted = true
            
            audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer?.play()
            isPlayingAudio = true
        } catch { }
    }

    private func stopAudio() {
        audioPlayer?.stop(); audioPlayer = nil; isPlayingAudio = false
        // FIX: Volvemos a destapar los oídos
        audioSentinel.isMuted = false
    }
}

// MARK: - Auto-Playing Video

struct AutoPlayingVideoView: View {
    let url: URL
    @State private var player: AVPlayer?

    var body: some View {
        VideoPlayer(player: player)
            .allowsHitTesting(false)
            .onAppear {
                let p = AVPlayer(url: url)
                player = p
                NotificationCenter.default.addObserver(
                    forName: .AVPlayerItemDidPlayToEndTime,
                    object: p.currentItem, queue: .main
                ) { _ in p.seek(to: .zero); p.play() }
                p.play()
            }
            .onDisappear { player?.pause() }
    }
}
