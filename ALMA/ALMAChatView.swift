//
//  ALMAChatView.swift
//  ALMA
//
//  Asistente inteligente para el cuidador.
//  Conectado a Foundation Models, con UX premium,
//  manejo de teclado perfecto y AppIcon como avatar.
//

import SwiftUI

// MARK: - Modelo
struct ChatMessage: Identifiable {
    let id = UUID()
    let text: String
    let isUser: Bool
    let isEmergency: Bool
    let timestamp: Date = .now
}

// MARK: - Vista Principal
struct ALMAChatView: View {
    @Bindable var store: CaregiverStore
    
    // El cerebro de IA
    @State private var intelligence = ALMAIntelligence()
    
    @State private var messages: [ChatMessage] = []
    @State private var inputText = ""
    @State private var isThinking = false
    
    // Control de Teclado
    @FocusState private var isInputFocused: Bool

    private var patientName: String {
        store.draft.preferredName.trimmed.isEmpty ? "el paciente" : store.draft.preferredName
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Mensajes (ocupa todo el espacio y empuja al teclado)
                messagesArea

                // Atajos + Input (Siempre abajo)
                bottomBar
            }
            .background(ALMAColor.bg.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 10) {
                        // Logo en la barra superior
                        Image("AppIcon")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 32, height: 32)
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.1), radius: 2, y: 1)
                            
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Asistente ALMA")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(ALMAColor.text)
                            Text("Cuidando a \(patientName)")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(ALMAColor.textTer)
                        }
                    }
                }
            }
            .toolbarBackground(ALMAColor.surface, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .onAppear {
                if messages.isEmpty {
                    messages.append(ChatMessage(
                        text: "Hola. Soy ALMA, tu asistente de cuidado. Estoy aquí para escucharte, darte recomendaciones médicas oficiales y ayudarte en momentos difíciles. ¿Qué necesitas hoy?",
                        isUser: false,
                        isEmergency: false
                    ))
                }
            }
        }
    }

    // MARK: - Mensajes

    private var messagesArea: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 4) {
                    ForEach(messages) { message in
                        ChatBubbleView(message: message)
                            .id(message.id)
                    }

                    if isThinking {
                        typingIndicator
                    }

                    Color.clear.frame(height: 1).id("bottom")
                }
                .padding(.top, 16)
                .padding(.bottom, 8)
            }
            // FIX UX: Baja el teclado al arrastrar y auto-scroll
            .scrollDismissesKeyboard(.interactively)
            .onTapGesture { isInputFocused = false }
            .onChange(of: messages.count) { _, _ in
                withAnimation(.easeOut(duration: 0.3)) {
                    proxy.scrollTo("bottom", anchor: .bottom)
                }
            }
            .onChange(of: isInputFocused) { _, focused in
                if focused {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        withAnimation { proxy.scrollTo("bottom", anchor: .bottom) }
                    }
                }
            }
        }
    }

    // MARK: - Indicador de escritura

    private var typingIndicator: some View {
        HStack(alignment: .bottom, spacing: 8) {
            // Avatar ALMA pensando
            almaAvatar

            HStack(spacing: 5) {
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .fill(ALMAColor.accent.opacity(0.5))
                        .frame(width: 7, height: 7)
                        .offset(y: typingDotOffset(i))
                        .animation(
                            .easeInOut(duration: 0.5)
                            .repeatForever(autoreverses: true)
                            .delay(Double(i) * 0.15),
                            value: isThinking
                        )
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(ALMAColor.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(ALMAColor.border, lineWidth: 0.5)
            )

            Spacer(minLength: 60)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
    }

    private func typingDotOffset(_ index: Int) -> CGFloat {
        isThinking ? -4 : 0
    }

    // MARK: - Avatar de Chat

    private var almaAvatar: some View {
        Image("AppIcon")
            .resizable()
            .scaledToFit()
            .frame(width: 30, height: 30)
            .clipShape(Circle())
            .shadow(color: .black.opacity(0.1), radius: 2, y: 1)
            .padding(.top, 2)
    }

    // MARK: - Barra inferior

    private var bottomBar: some View {
        VStack(spacing: 0) {
            // Separador sutil
            Rectangle()
                .fill(ALMAColor.border)
                .frame(height: 0.5)

            VStack(spacing: 10) {
                // Atajos
                shortcutsRow

                // Input
                inputRow
            }
            .padding(.top, 10)
            .padding(.bottom, 12)
            .padding(.horizontal, 16)
            .background(ALMAColor.surface)
        }
    }

    private var shortcutsRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                shortcutPill(emoji: "🆘", text: "Crisis ahora", isEmergency: true) {
                    handleShortcut("🆘 Tiene una crisis ahora")
                }
                shortcutPill(emoji: "🍽️", text: "No quiere comer", isEmergency: false) {
                    handleShortcut("🍽️ Se niega a comer")
                }
                shortcutPill(emoji: "🔄", text: "Repite mucho", isEmergency: false) {
                    handleShortcut("🔄 Repite lo mismo mucho")
                }
                shortcutPill(emoji: "😰", text: "Está agitado", isEmergency: false) {
                    handleShortcut("😰 Está muy agitado")
                }
            }
        }
    }

    private func shortcutPill(emoji: String, text: String, isEmergency: Bool, action: @escaping () -> Void) -> some View {
        Button {
            isInputFocused = false
            action()
        } label: {
            HStack(spacing: 5) {
                Text(emoji).font(.system(size: 13))
                Text(text)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(isEmergency ? .red : ALMAColor.text)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(
                Capsule().fill(isEmergency ? Color.red.opacity(0.08) : ALMAColor.surfaceDim)
            )
            .overlay(
                Capsule().stroke(isEmergency ? Color.red.opacity(0.2) : ALMAColor.border, lineWidth: 0.5)
            )
        }
        .buttonStyle(.plain)
    }

    private var inputRow: some View {
        HStack(alignment: .bottom, spacing: 10) {
            // Campo de texto
            TextField("Pregúntale a ALMA...", text: $inputText, axis: .vertical)
                .font(.system(size: 16, weight: .regular))
                .foregroundStyle(ALMAColor.text)
                .lineLimit(1...5)
                .focused($isInputFocused)
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .background(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(ALMAColor.bg)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(isInputFocused ? ALMAColor.accent.opacity(0.4) : ALMAColor.border, lineWidth: isInputFocused ? 1.5 : 1)
                )
                .animation(.easeOut(duration: 0.2), value: isInputFocused)

            // Botón enviar
            Button { sendMessage() } label: {
                ZStack {
                    Circle()
                        .fill(canSend ? ALMAColor.accent : ALMAColor.surfaceDim)
                        .frame(width: 42, height: 42)
                    Image(systemName: "arrow.up")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(canSend ? .white : ALMAColor.textTer)
                }
            }
            .disabled(!canSend)
            .scaleEffect(canSend ? 1.0 : 0.92)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: canSend)
        }
    }

    private var canSend: Bool {
        !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isThinking
    }

    // MARK: - Lógica (Conectada a Foundation Models)

    private func sendMessage() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        messages.append(ChatMessage(text: text, isUser: true, isEmergency: false))
        inputText = ""
        isInputFocused = false
        isThinking = true

        // Llamamos al modelo On-Device
        Task {
            let response = await intelligence.generateChatResponse(message: text, draft: store.draft)
            await MainActor.run {
                isThinking = false
                messages.append(ChatMessage(text: response, isUser: false, isEmergency: false))
            }
        }
    }

    private func handleShortcut(_ shortcut: String) {
        isInputFocused = false
        let isEmergency = shortcut.contains("🆘")
        messages.append(ChatMessage(text: shortcut, isUser: true, isEmergency: isEmergency))
        isThinking = true

        // Respuestas predefinidas rápidas para emergencias sin esperar a la IA
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            isThinking = false
            let response: String

            if shortcut.contains("🆘") {
                response = """
                **Respira profundo. Estás haciendo un gran trabajo.**

                Lo más importante es proteger la seguridad de ambos. **NO administres ningún calmante o medicamento** que no haya sido indicado por su médico.

                **Aplica estas 5 reglas de desescalada:**

                **1. Valida, nunca discutas:** Dile con voz suave: *"Veo que estás asustado/a, pero estás a salvo y yo estoy aquí."*
                **2. Apaga el ambiente:** Apaga la TV y pide a otras personas que salgan.
                **3. Distrae y redirige:** Ofrécele algo de comer o ponle una canción relajante.
                **4. Busca la causa física:** Revisa si tiene frío, calor, o necesita ir al baño.
                **5. Cero contacto forzado:** No intentes sujetarle. Mantén distancia y movimientos lentos.

                ¿Qué está diciendo o haciendo en este instante?
                """
            } else if shortcut.contains("🍽️") {
                response = "Si se niega a comer, no le fuerces. A veces la textura o los cubiertos metálicos generan confusión. Prueba ofrecerle comida que pueda tomar con las manos, o platos con colores que contrasten mucho con la mesa. ¿Lleva mucho tiempo sin probar bocado?"
            } else if shortcut.contains("🔄") {
                response = "La repetición constante suele ser un síntoma de ansiedad. En lugar de decirle \"ya te lo dije\", responde a la emoción oculta. Tómale la mano y acompáñale a otra habitación para \"resetear\" su atención visual."
            } else {
                response = "La agitación puede tener muchas causas: dolor físico, confusión, o sobreestimulación. Primero, revisa si algo le molesta físicamente. Luego, baja las luces y pon música suave. Habla lento y con frases cortas. ¿Cuánto tiempo lleva así?"
            }

            messages.append(ChatMessage(text: response, isUser: false, isEmergency: isEmergency))
        }
    }
}

// MARK: - Burbuja de Chat

struct ChatBubbleView: View {
    let message: ChatMessage

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            if !message.isUser {
                // Avatar ALMA con AppIcon
                Image("AppIcon")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 30, height: 30)
                    .clipShape(Circle())
                    .shadow(color: .black.opacity(0.1), radius: 2, y: 1)
                    .padding(.top, 2)
            } else {
                Spacer(minLength: 50)
            }

            VStack(alignment: message.isUser ? .trailing : .leading, spacing: 4) {
                // Burbuja
                Text(.init(message.text))
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(bubbleTextColor)
                    .lineSpacing(5)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(bubbleBackground)
                    .clipShape(
                        UnevenRoundedRectangle(
                            topLeadingRadius: message.isUser ? 20 : 6,
                            bottomLeadingRadius: 20,
                            bottomTrailingRadius: message.isUser ? 6 : 20,
                            topTrailingRadius: 20,
                            style: .continuous
                        )
                    )
                    .shadow(color: .black.opacity(0.03), radius: 3, y: 2)

                // Hora
                Text(timeString)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(ALMAColor.textTer)
                    .padding(.horizontal, 4)
            }

            if !message.isUser {
                Spacer(minLength: 50)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 3)
    }

    private var bubbleTextColor: Color {
        if message.isUser {
            return .white
        }
        return ALMAColor.text
    }

    @ViewBuilder
    private var bubbleBackground: some View {
        if message.isEmergency && !message.isUser {
            Color.red.opacity(0.08)
        } else if message.isEmergency && message.isUser {
            Color.red.opacity(0.75)
        } else if message.isUser {
            LinearGradient(
                colors: [ALMAColor.accent, ALMAColor.accentLight],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else {
            Color(ALMAColor.surface)
        }
    }

    private var timeString: String {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        f.locale = Locale(identifier: "es_MX")
        return f.string(from: message.timestamp)
    }
}
