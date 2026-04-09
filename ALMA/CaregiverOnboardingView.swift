//
//  CaregiverOnboardingView.swift
//  ALMA
//
//  Rediseño: Fondo claro, acentos azul ALMA, jerarquía visual clara,
//  hero card con parallax, transiciones fluidas y Soporte Multimedia.
//  Arquitectura optimizada para evitar tiempos altos de compilación.
//  FIX: Teclado y Scroll perfectos.
//

import SwiftUI
import PhotosUI
import UIKit
import AVKit

// MARK: - Enfoque del Teclado
enum FormField: Hashable {
    case preferredName
    case importantName
    case relationship
    case voiceScript
    case anchorTitle
    case anchorNote
    case routineTitle
    case routineMessage
}

// MARK: - Paleta ALMA (Light Theme)
private enum ALMAPalette {
    static let bg          = Color(red: 0.97, green: 0.97, blue: 0.98)
    static let surface     = Color.white
    static let surfaceDim  = Color(red: 0.94, green: 0.95, blue: 0.96)
    
    static let accent      = Color(red: 0.18, green: 0.52, blue: 0.88)
    static let accentLight = Color(red: 0.22, green: 0.58, blue: 0.94)
    static let accentSoft  = Color(red: 0.90, green: 0.94, blue: 1.0)
    
    static let text        = Color(red: 0.10, green: 0.12, blue: 0.18)
    static let textSec     = Color(red: 0.38, green: 0.42, blue: 0.50)
    static let textTer     = Color(red: 0.58, green: 0.62, blue: 0.68)
    
    static let border      = Color(red: 0.88, green: 0.90, blue: 0.92)
    static let divider     = Color(red: 0.92, green: 0.93, blue: 0.94)
    
    static let heroGradientStart = Color(red: 0.14, green: 0.44, blue: 0.82)
    static let heroGradientEnd   = Color(red: 0.24, green: 0.62, blue: 0.96)
    
    static let success     = Color(red: 0.22, green: 0.72, blue: 0.52)
}

// MARK: - Vista Principal
struct CaregiverOnboardingView: View {
    /// Callback cuando el onboarding termina. Pasa el draft y la bienvenida generada.
    var onComplete: ((CaregiverDraft, String) -> Void)? = nil
    
    @State private var currentStep: OnboardingStep = .welcome
    @State private var draft = CaregiverDraft()
    
    // Estados Foto Principal
    @State private var profilePhotoItem: PhotosPickerItem?
    @State private var showProfileCamera = false
    @State private var showProfileCropper = false
    @State private var isProcessingProfilePhoto = false

    // Estados Persona Importante
    @State private var importantPersonPhotoItem: PhotosPickerItem?
    @State private var showImportantPersonCamera = false
    @State private var showImportantPersonCropper = false
    @State private var isProcessingImportantPersonPhoto = false
    
    // Estados Ancla
    @State private var anchorPhotoItem: PhotosPickerItem?
    @State private var showAnchorCamera = false
    @State private var showAnchorVideoCamera = false
    
    // Estados Rutina
    @State private var routinePhotoItem: PhotosPickerItem?
    @State private var showRoutineCamera = false
    @State private var showRoutineVideoCamera = false
    
    // Estados IA y UI
    @State private var generatedWelcome = ""
    @State private var isGeneratingWelcome = false
    @FocusState private var focusedField: FormField?
    @State private var heroOffset: CGFloat = 0
    @State private var stepAppeared = false
    
    // Grabadores
    @State private var personVoiceRecorder = AudioRecorderManager()
    @State private var anchorAudioRecorder = AudioRecorderManager()
    
    private let intelligence = ALMAIntelligence()
    private var steps: [OnboardingStep] { OnboardingStep.allCases }
    
    var body: some View {
        ZStack {
            ALMAPalette.bg.ignoresSafeArea()
                .onTapGesture { dismissKeyboard() }
            
            // Extraído para no saturar el ZStack
            mainLayout
            
            // Feedback Visual
            if isProcessingImportantPersonPhoto {
                LoadingPhotoOverlay()
            }
        }
        .ignoresSafeArea(.keyboard)
        .preferredColorScheme(.light)
        .onChange(of: currentStep) { _, _ in
            stepAppeared = false
            withAnimation(.easeOut(duration: 0.45).delay(0.05)) {
                stepAppeared = true
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button {
                    dismissKeyboard()
                } label: {
                    Text("Listo")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(ALMAPalette.accent)
                }
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5).delay(0.1)) {
                stepAppeared = true
            }
        }
        // Disparadores Foto Principal (con recorte)
        .onChange(of: profilePhotoItem) { _, newValue in
            Task { await loadProfileImage(from: newValue) }
        }
        .onChange(of: draft.profileOriginalImage) { _, newVal in
            if newVal != nil && !isProcessingProfilePhoto {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { showProfileCropper = true }
            }
        }
        .imageCropper(isPresented: $showProfileCropper, image: draft.profileOriginalImage, aspectRatio: 16/10) { cropped in
            draft.profileImage = cropped
        }
        .fullScreenCover(isPresented: $showProfileCamera) {
            CameraView(image: Binding(
                get: { draft.profileOriginalImage },
                set: { draft.profileOriginalImage = $0 }
            )).ignoresSafeArea()
        }
        // Disparadores Persona Importante
        .onChange(of: importantPersonPhotoItem) { _, newValue in
            Task { await loadImportantPersonImage(from: newValue) }
        }
        .fullScreenCover(isPresented: $showImportantPersonCamera) {
            CameraView(image: Binding(
                get: { draft.importantPersonOriginalImage },
                set: { draft.importantPersonOriginalImage = $0 }
            )).ignoresSafeArea()
        }
        .onChange(of: draft.importantPersonOriginalImage) { _, newVal in
            if newVal != nil && !isProcessingImportantPersonPhoto {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { showImportantPersonCropper = true }
            }
        }
        .imageCropper(isPresented: $showImportantPersonCropper, image: draft.importantPersonOriginalImage, aspectRatio: 16/10) { cropped in
            draft.importantPersonImage = cropped
        }
        // Disparadores Rutina Multimedia
        .onChange(of: routinePhotoItem) { _, newValue in
            Task { await loadRoutineMedia(from: newValue) }
        }
        .fullScreenCover(isPresented: $showRoutineCamera) {
            CameraView(image: Binding(
                get: { draft.routineImage },
                set: { draft.routineImage = $0 }
            )).ignoresSafeArea()
        }
        .fullScreenCover(isPresented: $showRoutineVideoCamera) {
            VideoRecordingView(videoURL: Binding(
                get: { draft.routineVideoURL },
                set: { draft.routineVideoURL = $0 }
            )).ignoresSafeArea()
        }
        .onChange(of: draft.routineImage) { _, newVal in
            if newVal != nil { draft.routineVideoURL = nil }
        }
        .onChange(of: draft.routineVideoURL) { _, newVal in
            if newVal != nil { draft.routineImage = nil }
        }
        // Ancla Multimedia
        .onChange(of: anchorPhotoItem) { _, newValue in
            Task { await loadAnchorMedia(from: newValue) }
        }
        .fullScreenCover(isPresented: $showAnchorCamera) {
            CameraView(image: Binding(
                get: { draft.anchorImage },
                set: { draft.anchorImage = $0 }
            )).ignoresSafeArea()
        }
        .fullScreenCover(isPresented: $showAnchorVideoCamera) {
            VideoRecordingView(videoURL: Binding(
                get: { draft.anchorVideoURL },
                set: { draft.anchorVideoURL = $0 }
            )).ignoresSafeArea()
        }
        .onChange(of: draft.anchorImage) { _, newVal in
            if newVal != nil { draft.anchorVideoURL = nil }
        }
        .onChange(of: draft.anchorVideoURL) { _, newVal in
            if newVal != nil { draft.anchorImage = nil }
        }
    }
    
    // MARK: - Layout Principal
    
    private var mainLayout: some View {
        VStack(spacing: 0) {
            headerBar
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 8)
                .onTapGesture { dismissKeyboard() }

            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        heroCard
                            .padding(.horizontal, 20)
                        
                        formContent
                            .padding(.horizontal, 20)
                            // Ancla invisible para que el scroll suba automáticamente
                            Color.clear.frame(height: 10).id("formBottom")
                    }
                    .padding(.top, 8)
                    .padding(.bottom, 24)
                    .background(
                        GeometryReader { geo in
                            Color.clear
                                .preference(
                                    key: ScrollOffsetKey.self,
                                    value: geo.frame(in: .named("scroll")).minY
                                )
                        }
                    )
                }
                .coordinateSpace(name: "scroll")
                .onPreferenceChange(ScrollOffsetKey.self) { value in
                    heroOffset = value
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: focusedField) { _, newField in
                    // Si el usuario toca un campo de texto, scrolleamos hacia abajo para que no quede tapado
                    if newField != nil {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                            withAnimation { proxy.scrollTo("formBottom", anchor: .bottom) }
                        }
                    }
                }
            }
            
            // Los botones ahora viven en el VStack principal, no como safeAreaInset.
            // Si el teclado sube, los botones se ocultarán debajo de él de forma nativa.
            if focusedField == nil {
                navigationFooter
            }
        }
        .animation(.easeOut(duration: 0.2), value: focusedField)
    }
    
    // MARK: - Header Bar
    
    private var headerBar: some View {
        VStack(spacing: 14) {
            HStack(alignment: .center) {
                // Badge ALMA
                HStack(spacing: 6) {
                    Circle()
                        .fill(ALMAPalette.accent)
                        .frame(width: 8, height: 8)
                    
                    Text("ALMA")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(ALMAPalette.accent)
                        .tracking(1.2)
                }
                
                Spacer()
                
                // Contador de pasos
                Text("\(stepIndex + 1) de \(steps.count)")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(ALMAPalette.textSec)
            }
            
            // Barra de progreso
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(ALMAPalette.divider)
                    
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [ALMAPalette.accent, ALMAPalette.accentLight],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(0, proxy.size.width * progress))
                        .animation(.spring(response: 0.5, dampingFraction: 0.82), value: progress)
                }
            }
            .frame(height: 5)
            .clipShape(Capsule())
        }
    }
    
    // MARK: - Hero Card (con parallax)
    
    private var heroCard: some View {
        let parallax = min(max(heroOffset * 0.15, -20), 20)
        
        return VStack(alignment: .leading, spacing: 14) {
            // Eyebrow
            Text(currentStep.eyebrow.uppercased())
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.white.opacity(0.78))
                .tracking(1.6)
            
            // Título
            Text(currentStep.heroTitle)
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
            
            // Subtítulo
            Text(currentStep.heroSubtitle)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(.white.opacity(0.82))
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(2)
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack {
                LinearGradient(
                    colors: [ALMAPalette.heroGradientStart, ALMAPalette.heroGradientEnd],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                
                // Decoración orgánica con parallax
                Circle()
                    .fill(.white.opacity(0.08))
                    .frame(width: 180, height: 180)
                    .blur(radius: 40)
                    .offset(x: 80 + parallax, y: -40 - parallax * 0.5)
                
                Circle()
                    .fill(.white.opacity(0.06))
                    .frame(width: 120, height: 120)
                    .blur(radius: 30)
                    .offset(x: -60 - parallax * 0.8, y: 50 + parallax * 0.3)
                
                // Semillas decorativas
                HeroSeedDecoration()
                    .offset(x: 100 + parallax * 0.6, y: -30 - parallax * 0.4)
                    .opacity(0.5)
            }
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        )
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: ALMAPalette.accent.opacity(0.18), radius: 20, x: 0, y: 10)
        .shadow(color: ALMAPalette.accent.opacity(0.08), radius: 4, x: 0, y: 2)
        .opacity(stepAppeared ? 1 : 0)
        .offset(y: stepAppeared ? 0 : 16)
    }
    
    // MARK: - Contenido del formulario
    
    @ViewBuilder
    private var formContent: some View {
        Group {
            switch currentStep {
            case .welcome:
                welcomeContent
            case .person:
                personContent
            case .importantPerson:
                importantPersonContent
            case .anchor:
                anchorContent
            case .routine:
                routineContent
            case .review:
                reviewContent
            }
        }
        .opacity(stepAppeared ? 1 : 0)
        .offset(y: stepAppeared ? 0 : 24)
    }
    
    // MARK: - Welcome
    
    private var welcomeContent: some View {
        VStack(spacing: 16) {
            SectionCard(title: "Qué vas a configurar") {
                VStack(spacing: 0) {
                    SetupRow(icon: "person.crop.circle.fill", title: "Nombre preferido", subtitle: "Cómo le gusta que le digan", color: ALMAPalette.accent)
                    Divider().padding(.leading, 52)
                    SetupRow(icon: "photo.fill", title: "Foto principal", subtitle: "Una imagen significativa", color: .orange)
                    Divider().padding(.leading, 52)
                    SetupRow(icon: "person.2.fill", title: "Persona importante", subtitle: "Una referencia emocional", color: .purple)
                    Divider().padding(.leading, 52)
                    SetupRow(icon: "music.note", title: "Ancla de calma", subtitle: "Lo que le da paz", color: .teal)
                }
            }
            
            ContextNote(
                text: "No empieza como expediente médico. Empieza como un acto de confianza entre el cuidador, la persona acompañada y ALMA."
            )
        }
    }
    
    // MARK: - Person
    
    private var personContent: some View {
        VStack(spacing: 16) {
            SectionCard(title: "¿Cómo le gusta que le digan?") {
                VStack(spacing: 18) {
                    ALMAField(
                        title: "Nombre preferido",
                        placeholder: "Ej. Don Pepe",
                        text: $draft.preferredName,
                        capitalization: .words
                    )
                    .focused($focusedField, equals: .preferredName)
                    
                    // Foto principal con recorte
                    VStack(spacing: 10) {
                        if let photo = draft.profileImage {
                            ZStack(alignment: .bottomTrailing) {
                                Image(uiImage: photo)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 200)
                                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                                    .clipped()
                                Button {
                                    if draft.profileOriginalImage != nil { showProfileCropper = true }
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: "crop")
                                        Text("Ajustar")
                                    }
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 10).padding(.vertical, 6)
                                    .background(Capsule().fill(.black.opacity(0.5)))
                                }
                                .padding(12)
                            }
                        } else {
                            ALMAPhotoInput(
                                title: "Foto principal",
                                subtitle: "Elige una imagen familiar o significativa",
                                image: nil,
                                accentColor: ALMAPalette.accent
                            )
                        }

                        HStack(spacing: 10) {
                            PhotosPicker(selection: $profilePhotoItem, matching: .images) {
                                MediaButton(icon: "photo.on.rectangle", label: "Galería")
                            }
                            .buttonStyle(.plain)
                            Button { showProfileCamera = true } label: {
                                MediaButton(icon: "camera.fill", label: "Cámara")
                            }
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: 10) {
                        Text("¿Qué suele darle más calma?")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(ALMAPalette.textSec)
                        
                        ALMAChipSelector(
                            items: ComfortOption.allCases.map(\.rawValue),
                            selectedItem: draft.comfortOption.rawValue
                        ) { selected in
                            focusedField = nil
                            if let option = ComfortOption(rawValue: selected) {
                                draft.comfortOption = option
                            }
                        }
                    }
                }
            }
            
            ContextNote(
                text: "El nombre preferido se usa en saludos y recordatorios. La foto apoya la orientación visual. La preferencia de calma define cómo responde ALMA ante confusión."
            )
        }
    }
    
    // MARK: - Important Person
    
    private var importantPersonContent: some View {
        VStack(spacing: 16) {
            SectionCard(title: "Enséñale a ALMA quién acompaña") {
                VStack(spacing: 18) {
                    ALMAField(
                        title: "Nombre",
                        placeholder: "Ej. Ana",
                        text: $draft.importantPersonName,
                        capitalization: .words
                    )
                    .focused($focusedField, equals: .importantName)
                    
                    ALMAField(
                        title: "Relación",
                        placeholder: "Ej. Hija",
                        text: $draft.importantPersonRelationship,
                        capitalization: .words
                    )
                    .focused($focusedField, equals: .relationship)
                    
                    // Input de foto rediseñado para usar ImageCropper
                    VStack(spacing: 10) {
                        if let photo = draft.importantPersonImage {
                            ZStack(alignment: .bottomTrailing) {
                                Image(uiImage: photo)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(maxWidth: .infinity)
                                    .frame(maxHeight: 280)
                                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                                Button {
                                    if draft.importantPersonOriginalImage != nil { showImportantPersonCropper = true }
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: "crop")
                                        Text("Ajustar")
                                    }
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 10).padding(.vertical, 6)
                                    .background(Capsule().fill(.black.opacity(0.5)))
                                }
                                .padding(12)
                            }
                        }
                        
                        HStack(spacing: 10) {
                            PhotosPicker(selection: $importantPersonPhotoItem, matching: .images) {
                                MediaButton(icon: "photo.on.rectangle", label: "Galería")
                            }
                            Button { showImportantPersonCamera = true } label: {
                                MediaButton(icon: "camera.fill", label: "Cámara")
                            }
                        }
                    }
                    
                    // Nota de voz del familiar
                    VoiceRecorderView(
                        recorder: personVoiceRecorder,
                        label: "Nota de voz del familiar",
                        hint: "Graba un saludo con la voz real de esta persona. ALMA lo reproducirá al mostrarla al paciente."
                    )
                }
            }
            
            ContextNote(
                text: "ALMA podrá presentar a esta persona con calidez. La foto apoya la orientación visual y la nota de voz hace que el paciente escuche una voz familiar."
            )
        }
    }
    
    // MARK: - Anchor
    
    private var anchorContent: some View {
        VStack(spacing: 16) {
            SectionCard(title: "¿Qué le ayuda a sentirse en calma?") {
                VStack(spacing: 18) {
                    ALMAChipSelector(
                        items: AnchorType.allCases.map(\.rawValue),
                        selectedItem: draft.anchorType.rawValue
                    ) { selected in
                        focusedField = nil
                        if let type = AnchorType(rawValue: selected) {
                            draft.anchorType = type
                            if type != .photo {
                                draft.anchorImage = nil
                                draft.anchorVideoURL = nil
                                anchorPhotoItem = nil
                            }
                        }
                    }
                    
                    if draft.anchorType == .photo {
                        VStack(alignment: .leading, spacing: 14) {
                            // Visualizador Dinámico (Video o Foto)
                            if let videoURL = draft.anchorVideoURL {
                                VideoPlayer(player: AVPlayer(url: videoURL))
                                    .frame(height: 200)
                                    .frame(maxWidth: .infinity)
                                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            } else if let photo = draft.anchorImage {
                                Image(uiImage: photo)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(maxWidth: .infinity)
                                    .frame(maxHeight: 200)
                                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            }
                            
                            HStack(spacing: 10) {
                                Button { showAnchorCamera = true } label: {
                                    MediaButton(icon: "camera.fill", label: "Foto")
                                }
                                Button { showAnchorVideoCamera = true } label: {
                                    MediaButton(icon: "video.fill", label: "Video")
                                }
                            }
                            PhotosPicker(selection: $anchorPhotoItem, matching: .any(of: [.images, .videos])) {
                                MediaButton(icon: "photo.on.rectangle", label: "Galería completa")
                            }
                        }
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                    
                    ALMAField(
                        title: draft.anchorType == .song ? "Título de la canción" : "Nombre breve",
                        placeholder: anchorPlaceholder,
                        text: $draft.anchorTitle
                    )
                    .focused($focusedField, equals: .anchorTitle)
                    
                    // Audio: grabar o importar (para canción o frase)
                    if draft.anchorType == .song || draft.anchorType == .phrase {
                        VoiceRecorderView(
                            recorder: anchorAudioRecorder,
                            label: draft.anchorType == .song ? "Audio de la canción" : "Audio de la frase",
                            hint: draft.anchorType == .song
                                ? "Graba la canción cantándola tú, o importa un archivo de audio. ALMA la reproducirá para calmar al paciente."
                                : "Graba la frase con tu voz para que ALMA la reproduzca cuando el paciente necesite calma."
                        )
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                    
                    EmpathyTextEditor(
                        title: "Por qué es importante",
                        text: $draft.anchorNote,
                        placeholder: "Ej. Esta canción siempre lo relaja.",
                        context: .anchor,
                        height: 110
                    )
                }
            }
            
            ContextNote(
                text: "Cuando ALMA necesite orientar o bajar tensión, esta será la primera respuesta emocional disponible."
            )
        }
    }
    
    // MARK: - Routine
    
    private var routineContent: some View {
        VStack(spacing: 16) {
            SectionCard(title: "¿Quieres agregar una rutina?") {
                VStack(spacing: 18) {
                    Toggle(isOn: $draft.wantsRoutine.animation(.easeInOut(duration: 0.3))) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Agregar una rutina ahora")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(ALMAPalette.text)
                            
                            Text("Por ejemplo, una medicina o actividad simple")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(ALMAPalette.textTer)
                        }
                    }
                    .toggleStyle(SwitchToggleStyle(tint: ALMAPalette.accent))
                    
                    if draft.wantsRoutine {
                        VStack(spacing: 16) {
                            ALMAField(
                                title: "Nombre de la rutina",
                                placeholder: "Ej. Medicina de la tarde",
                                text: $draft.routineTitle
                            )
                            .focused($focusedField, equals: .routineTitle)
                            
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Hora")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(ALMAPalette.textSec)
                                
                                DatePicker(
                                    "",
                                    selection: $draft.routineTime,
                                    displayedComponents: .hourAndMinute
                                )
                                .labelsHidden()
                                .datePickerStyle(.compact)
                                .tint(ALMAPalette.accent)
                            }
                            
                            ALMAField(
                                title: "Mensaje suave",
                                placeholder: "Ej. Es momento de tu medicina con un vaso de agua.",
                                text: $draft.routineMessage
                            )
                            .focused($focusedField, equals: .routineMessage)
                            
                            // Soporte visual para Rutina (Foto / Video)
                            VStack(alignment: .leading, spacing: 14) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Instrucción visual")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundStyle(ALMAPalette.text)
                                    Text("Opcional: Foto o video mostrando la instrucción.")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(ALMAPalette.textTer)
                                }
                                
                                if let videoURL = draft.routineVideoURL {
                                    VideoPlayer(player: AVPlayer(url: videoURL))
                                        .frame(height: 200)
                                        .frame(maxWidth: .infinity)
                                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                } else if let photo = draft.routineImage {
                                    Image(uiImage: photo)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(maxWidth: .infinity)
                                        .frame(maxHeight: 200)
                                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                }
                                
                                HStack(spacing: 10) {
                                    Button { showRoutineCamera = true } label: {
                                        MediaButton(icon: "camera.fill", label: "Foto")
                                    }
                                    Button { showRoutineVideoCamera = true } label: {
                                        MediaButton(icon: "video.fill", label: "Video")
                                    }
                                }
                                PhotosPicker(selection: $routinePhotoItem, matching: .any(of: [.images, .videos])) {
                                    MediaButton(icon: "photo.on.rectangle", label: "Galería completa")
                                }
                            }
                            .padding(.top, 8)
                        }
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
            }
            
            ContextNote(
                text: "Esta rutina crea un primer recordatorio calmado y claro. No calcula dosis ni sustituye indicaciones médicas. Solo acompaña."
            )
        }
    }
    
    // MARK: - Review
    
    private var reviewContent: some View {
        VStack(spacing: 16) {
            SectionCard(title: "Resumen") {
                VStack(spacing: 0) {
                    ReviewRow(label: "Nombre preferido", value: draft.preferredName, icon: "person.fill")
                    Divider().padding(.leading, 44)
                    ReviewRow(label: "Persona importante", value: importantPersonSummary, icon: "person.2.fill")
                    Divider().padding(.leading, 44)
                    ReviewRow(label: "Ancla principal", value: draft.anchorTitle, icon: "music.note")
                    Divider().padding(.leading, 44)
                    ReviewRow(label: "Rutina", value: draft.wantsRoutine ? draft.routineTitle : "No por ahora", icon: "clock.fill")
                }
            }
            
            // Bienvenida generada
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Bienvenida sugerida")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(ALMAPalette.text)
                        
                        Text("Generada con IA on-device")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(ALMAPalette.textTer)
                    }
                    
                    Spacer()
                    
                    Button {
                        generateWelcome()
                    } label: {
                        HStack(spacing: 6) {
                            if isGeneratingWelcome {
                                ProgressView()
                                    .controlSize(.small)
                                    .tint(.white)
                            } else {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 13, weight: .bold))
                            }
                            
                            Text(isGeneratingWelcome ? "Generando" : "Generar")
                                .font(.system(size: 14, weight: .bold))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [ALMAPalette.accent, ALMAPalette.accentLight],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                        )
                    }
                    .disabled(isGeneratingWelcome)
                }
                
                // Resultado
                Text(generatedWelcome.isEmpty ? "Toca \"Generar\" para crear una bienvenida cálida." : generatedWelcome)
                    .font(.system(size: 17, weight: .medium, design: .rounded))
                    .foregroundStyle(generatedWelcome.isEmpty ? ALMAPalette.textTer : ALMAPalette.text)
                    .fixedSize(horizontal: false, vertical: true)
                    .lineSpacing(3)
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(generatedWelcome.isEmpty ? ALMAPalette.surfaceDim : ALMAPalette.accentSoft)
                    )
                
                Text("Aquí se conecta Foundation Models para generar mensajes cálidos usando el contexto del onboarding.")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(ALMAPalette.textTer)
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(ALMAPalette.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(ALMAPalette.border, lineWidth: 1)
            )
        }
        .onAppear {
            if generatedWelcome.isEmpty {
                generateWelcome()
            }
        }
    }
    
    // MARK: - Navigation Footer
    
    private var navigationFooter: some View {
        VStack(spacing: 0) {
            Divider()
            
            HStack(spacing: 12) {
                // Botón atrás
                Button {
                    focusedField = nil
                    goBack()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 14, weight: .bold))
                        Text("Atrás")
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(currentStep == .welcome ? ALMAPalette.textTer : ALMAPalette.textSec)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(ALMAPalette.surfaceDim)
                    )
                }
                .disabled(currentStep == .welcome)
                
                // Botón continuar
                Button {
                    focusedField = nil
                    goNext()
                } label: {
                    HStack(spacing: 6) {
                        Text(currentStep == .review ? "Terminar" : "Continuar")
                        Image(systemName: currentStep == .review ? "checkmark" : "arrow.right")
                            .font(.system(size: 14, weight: .bold))
                    }
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(
                                canContinue
                                ? LinearGradient(colors: [ALMAPalette.accent, ALMAPalette.accentLight], startPoint: .leading, endPoint: .trailing)
                                : LinearGradient(colors: [ALMAPalette.textTer.opacity(0.5), ALMAPalette.textTer.opacity(0.5)], startPoint: .leading, endPoint: .trailing)
                            )
                    )
                }
                .disabled(!canContinue)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 16)
            .background(
                ALMAPalette.bg
                    .shadow(color: .black.opacity(0.06), radius: 8, x: 0, y: -4)
            )
        }
    }
    
    // MARK: - State + Logic
    
    private var stepIndex: Int {
        steps.firstIndex(of: currentStep) ?? 0
    }
    
    private var progress: CGFloat {
        CGFloat(stepIndex + 1) / CGFloat(steps.count)
    }
    
    private var canContinue: Bool {
        switch currentStep {
        case .welcome:
            return true
        case .person:
            return !draft.preferredName.trimmed.isEmpty && draft.profileImage != nil
        case .importantPerson:
            return !draft.importantPersonName.trimmed.isEmpty &&
            !draft.importantPersonRelationship.trimmed.isEmpty &&
            draft.importantPersonImage != nil
        case .anchor:
            if draft.anchorType == .photo {
                return !draft.anchorTitle.trimmed.isEmpty && (draft.anchorImage != nil || draft.anchorVideoURL != nil)
            }
            return !draft.anchorTitle.trimmed.isEmpty
        case .routine:
            if !draft.wantsRoutine { return true }
            return !draft.routineTitle.trimmed.isEmpty && !draft.routineMessage.trimmed.isEmpty
        case .review:
            return true
        }
    }
    
    private var importantPersonSummary: String {
        let name = draft.importantPersonName.trimmed
        let relation = draft.importantPersonRelationship.trimmed
        if name.isEmpty || relation.isEmpty { return "—" }
        return "\(name) · \(relation)"
    }
    
    private var anchorPlaceholder: String {
        switch draft.anchorType {
        case .song:   return "Ej. Sabor a Mí"
        case .phrase: return "Ej. Estoy contigo"
        case .photo:  return "Ej. Paisaje o Video familiar"
        }
    }
    
    private func goBack() {
        guard let currentIndex = steps.firstIndex(of: currentStep), currentIndex > 0 else { return }
        withAnimation(.spring(response: 0.45, dampingFraction: 0.86)) {
            currentStep = steps[currentIndex - 1]
        }
    }
    
    private func goNext() {
        guard canContinue else { return }
        guard let currentIndex = steps.firstIndex(of: currentStep) else { return }
        
        if currentIndex < steps.count - 1 {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.86)) {
                currentStep = steps[currentIndex + 1]
            }
        } else {
            // Guardar URLs de audio en el draft
            draft.importantPersonAudioURL = personVoiceRecorder.recordingURL
            draft.anchorAudioURL = anchorAudioRecorder.recordingURL
            
            // Onboarding terminado → pasar al modo cuidador
            onComplete?(draft, generatedWelcome)
        }
    }
    
    private func generateWelcome() {
        isGeneratingWelcome = true
        
        Task {
            let message = await intelligence.generateWelcome(from: draft)
            await MainActor.run {
                generatedWelcome = message
                isGeneratingWelcome = false
            }
        }
    }
    
    // MARK: - Photo Loading
    
    private func loadProfileImage(from item: PhotosPickerItem?) async {
        guard let item else { return }
        await MainActor.run { isProcessingProfilePhoto = true }
        if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
            await MainActor.run {
                draft.profileOriginalImage = image.croppedTo916()
                isProcessingProfilePhoto = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { showProfileCropper = true }
            }
        } else {
            await MainActor.run { isProcessingProfilePhoto = false }
        }
    }

    private func loadImportantPersonImage(from item: PhotosPickerItem?) async {
        guard let item else { return }
        await MainActor.run { isProcessingImportantPersonPhoto = true }
        if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
            await MainActor.run {
                draft.importantPersonOriginalImage = image.croppedTo916()
                isProcessingImportantPersonPhoto = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { showImportantPersonCropper = true }
            }
        } else {
            await MainActor.run { isProcessingImportantPersonPhoto = false }
        }
    }

    private func loadAnchorMedia(from item: PhotosPickerItem?) async {
        guard let item else { return }
        if let movie = try? await item.loadTransferable(type: MovieFile.self) {
            await MainActor.run { draft.anchorVideoURL = movie.url; draft.anchorImage = nil }
            return
        }
        if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
            await MainActor.run { draft.anchorImage = image; draft.anchorVideoURL = nil }
        }
    }

    private func loadRoutineMedia(from item: PhotosPickerItem?) async {
        guard let item else { return }
        if let movie = try? await item.loadTransferable(type: MovieFile.self) {
            await MainActor.run { draft.routineVideoURL = movie.url; draft.routineImage = nil }
            return
        }
        if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
            await MainActor.run { draft.routineImage = image; draft.routineVideoURL = nil }
        }
    }
}

// MARK: - Componentes Adicionales

struct LoadingPhotoOverlay: View {
    var body: some View {
        ZStack {
            Color.black.opacity(0.3).ignoresSafeArea()
            VStack(spacing: 16) {
                ProgressView().tint(.white).scaleEffect(1.2)
                Text("Preparando foto...")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
            }
            .padding(24)
            .background(RoundedRectangle(cornerRadius: 16).fill(Color.black.opacity(0.8)))
        }
    }
}

// MARK: - Scroll Offset
private struct ScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

// MARK: - Models

enum OnboardingStep: CaseIterable {
    case welcome, person, importantPerson, anchor, routine, review
    
    var eyebrow: String {
        switch self {
        case .welcome:         return "Primer contacto"
        case .person:          return "Paso 1"
        case .importantPerson: return "Paso 2"
        case .anchor:          return "Paso 3"
        case .routine:         return "Paso 4 · Opcional"
        case .review:          return "Paso final"
        }
    }
    
    var heroTitle: String {
        switch self {
        case .welcome:         return "Vamos a enseñarle a ALMA lo esencial"
        case .person:          return "La persona acompañada"
        case .importantPerson: return "Una persona importante"
        case .anchor:          return "Un ancla de calma"
        case .routine:         return "Una rutina inicial"
        case .review:          return "ALMA ya puede empezar"
        }
    }
    
    var heroSubtitle: String {
        switch self {
        case .welcome:         return "Solo pediremos lo necesario para acompañar con voz, recuerdos y calma."
        case .person:          return "Esto permite a ALMA saludar con cercanía y orientar desde el primer día."
        case .importantPerson: return "Con una sola persona basta para empezar. Después podrás agregar más."
        case .anchor:          return "Empieza con una sola cosa que le dé paz: una canción, una frase o una foto o video."
        case .routine:         return "Puedes agregar una ahora o dejarla para después."
        case .review:          return "Revisamos lo esencial y generamos una primera bienvenida cálida."
        }
    }
}

enum ComfortOption: String, CaseIterable {
    case music = "Música"
    case voice = "Voz familiar"
    case photos = "Fotos"
    case phrase = "Frase"
    case silence = "Silencio"
}

enum AnchorType: String, CaseIterable {
    case song = "Canción"
    case phrase = "Frase"
    case photo = "Foto o Video"
}

struct CaregiverDraft {
    var preferredName: String = ""
    var profileImage: UIImage?
    var profileOriginalImage: UIImage?   // Original sin recortar, para re-encuadrar
    var comfortOption: ComfortOption = .music
    
    var importantPersonName: String = ""
    var importantPersonRelationship: String = ""
    var importantPersonImage: UIImage?
    var importantPersonOriginalImage: UIImage? // <-- Para guardar la foto completa
    var importantPersonVoiceScript: String = ""
    var importantPersonAudioURL: URL?     // Nota de voz grabada
    
    var anchorType: AnchorType = .song
    var anchorTitle: String = ""
    var anchorNote: String = ""
    var anchorImage: UIImage?
    var anchorVideoURL: URL?              // Video del ancla
    var anchorAudioURL: URL?              // Audio del ancla (canción grabada/importada)
    
    var wantsRoutine: Bool = false
    var routineTitle: String = ""
    var routineTime: Date = Calendar.current.date(bySettingHour: 16, minute: 0, second: 0, of: .now) ?? .now
    var routineMessage: String = ""
    var routineImage: UIImage?            // Foto de la rutina
    var routineVideoURL: URL?             // Video de la rutina
}

// MARK: - Componentes Reutilizables

// Section Card - Fondo blanco con borde sutil
struct SectionCard<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(title)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(ALMAPalette.text)
            
            content
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(ALMAPalette.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(ALMAPalette.border, lineWidth: 1)
        )
    }
}

// Setup row para el welcome
struct SetupRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(color.opacity(0.12))
                    .frame(width: 38, height: 38)
                
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(color)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(ALMAPalette.text)
                
                Text(subtitle)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(ALMAPalette.textTer)
            }
            
            Spacer()
        }
        .padding(.vertical, 10)
    }
}

// Context note
struct ContextNote: View {
    let text: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "lightbulb.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.orange)
                .padding(.top, 1)
            
            Text(text)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(ALMAPalette.textSec)
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(2)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.orange.opacity(0.06))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.orange.opacity(0.12), lineWidth: 1)
        )
    }
}

// Text Field
struct ALMAField: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    var capitalization: TextInputAutocapitalization = .sentences
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(ALMAPalette.textSec)
            
            TextField("", text: $text, prompt: Text(placeholder).foregroundStyle(ALMAPalette.textTer))
                .textInputAutocapitalization(capitalization)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(ALMAPalette.text)
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(ALMAPalette.surfaceDim)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(ALMAPalette.border, lineWidth: 1)
                )
        }
    }
}

// Text Area
struct ALMATextArea: View {
    let title: String
    @Binding var text: String
    let placeholder: String
    var capitalization: TextInputAutocapitalization = .sentences
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(ALMAPalette.textSec)
            
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(ALMAPalette.surfaceDim)
                
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(ALMAPalette.border, lineWidth: 1)
                
                if text.isEmpty {
                    Text(placeholder)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(ALMAPalette.textTer)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                }
                
                TextEditor(text: $text)
                    .textInputAutocapitalization(capitalization)
                    .scrollContentBackground(.hidden)
                    .foregroundStyle(ALMAPalette.text)
                    .font(.system(size: 15, weight: .medium))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(.clear)
            }
        }
    }
}

// Photo input
struct ALMAPhotoInput: View {
    let title: String
    let subtitle: String
    let image: UIImage?
    let accentColor: Color
    
    var body: some View {
        HStack(spacing: 14) {
            Group {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(accentColor.opacity(0.08))
                        
                        Image(systemName: "photo.badge.plus.fill")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(accentColor.opacity(0.6))
                    }
                }
            }
            .frame(width: 68, height: 68)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(accentColor.opacity(0.2), lineWidth: 1)
            )
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(ALMAPalette.text)
                
                Text(subtitle)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(ALMAPalette.textTer)
                
                Text(image == nil ? "Seleccionar" : "Cambiar")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(accentColor)
                    .padding(.top, 2)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(ALMAPalette.textTer)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(ALMAPalette.surfaceDim)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(ALMAPalette.border, lineWidth: 1)
        )
    }
}

// Chip Selector
struct ALMAChipSelector: View {
    let items: [String]
    let selectedItem: String
    let onSelect: (String) -> Void
    
    private let columns = [GridItem(.adaptive(minimum: 100), spacing: 8)]
    
    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 8) {
            ForEach(items, id: \.self) { item in
                Button {
                    onSelect(item)
                } label: {
                    Text(item)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(selectedItem == item ? .white : ALMAPalette.text)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .padding(.horizontal, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(
                                    selectedItem == item
                                    ? ALMAPalette.accent
                                    : ALMAPalette.surfaceDim
                                )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(
                                    selectedItem == item
                                    ? Color.clear
                                    : ALMAPalette.border,
                                    lineWidth: 1
                                )
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// Review Row
struct ReviewRow: View {
    let label: String
    let value: String
    let icon: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(ALMAPalette.accent)
                .frame(width: 32)
            
            Text(label)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(ALMAPalette.textSec)
            
            Spacer()
            
            Text(value.trimmed.isEmpty ? "—" : value)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(ALMAPalette.text)
                .multilineTextAlignment(.trailing)
                .lineLimit(2)
        }
        .padding(.vertical, 10)
    }
}

// Hero Seed Decoration (versión ligera para el hero)
struct HeroSeedDecoration: View {
    var body: some View {
        ZStack {
            ForEach(0..<5, id: \.self) { i in
                Circle()
                    .fill(.white.opacity(0.5))
                    .frame(width: 3, height: 3)
                    .offset(
                        x: CGFloat(i) * 14 - 10,
                        y: CGFloat(i) * -12 + 6
                    )
                
                Capsule()
                    .fill(.white.opacity(0.2))
                    .frame(width: 14, height: 1)
                    .offset(
                        x: CGFloat(i) * 14 - 3,
                        y: CGFloat(i) * -12 + 3
                    )
                    .rotationEffect(.degrees(-35))
            }
        }
    }
}

// MARK: - Helpers

extension String {
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

#Preview {
    CaregiverOnboardingView()
}
