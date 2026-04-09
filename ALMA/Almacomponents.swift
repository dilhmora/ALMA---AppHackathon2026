//
//  ALMAComponents.swift
//  ALMA
//
//  Componentes compartidos entre todas las vistas del cuidador.
//  Un solo archivo evita símbolos duplicados.
//

import SwiftUI
import UIKit

// MARK: - Keyboard

func dismissKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
}

// MARK: - Section Container

struct SectionContainer<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(ALMAColor.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(ALMAColor.border, lineWidth: 1)
            )
    }
}

// MARK: - Media Button

struct MediaButton: View {
    let icon: String
    let label: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .bold))
            Text(label)
                .font(.system(size: 14, weight: .semibold))
        }
        .foregroundStyle(ALMAColor.accent)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 13)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(ALMAColor.accentSoft)
        )
    }
}

// MARK: - Member Badge

struct MemberBadge: View {
    let icon: String
    let label: String
    let color: Color

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .bold))
            Text(label)
                .font(.system(size: 10, weight: .bold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Capsule().fill(color.opacity(0.1)))
    }
}

// MARK: - Empathy Text Field (Campo con varita mágica ✨)

/// Campo de texto con botón de reescritura empática usando Foundation Models.
/// El cuidador escribe algo directo y la IA lo transforma en algo cálido.
struct EmpathyTextEditor: View {
    let title: String
    @Binding var text: String
    let placeholder: String
    let context: EmpathyContext
    var height: CGFloat = 110

    @State private var isRewriting = false
    @State private var showOriginal = false
    @State private var originalText = ""

    private let intelligence = ALMAIntelligence()

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Header con título y botón de varita
            HStack(alignment: .center) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(ALMAColor.textSec)

                Spacer()

                if !text.trimmed.isEmpty {
                    Button {
                        rewriteText()
                    } label: {
                        HStack(spacing: 5) {
                            if isRewriting {
                                ProgressView()
                                    .controlSize(.mini)
                                    .tint(ALMAColor.accent)
                            } else {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 12, weight: .bold))
                            }
                            Text(isRewriting ? "Reescribiendo" : "Mejorar con IA")
                                .font(.system(size: 12, weight: .bold))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [ALMAColor.accent, ALMAColor.accentLight],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                        )
                    }
                    .disabled(isRewriting)
                }
            }

            // Text editor
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(ALMAColor.surfaceDim)

                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(ALMAColor.border, lineWidth: 1)

                if text.isEmpty {
                    Text(placeholder)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(ALMAColor.textTer)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                }

                TextEditor(text: $text)
                    .textInputAutocapitalization(.sentences)
                    .scrollContentBackground(.hidden)
                    .foregroundStyle(ALMAColor.text)
                    .font(.system(size: 15, weight: .medium))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(.clear)
            }
            .frame(height: height)

            // Botón para restaurar original (si se reescribió)
            if showOriginal && !originalText.isEmpty {
                Button {
                    text = originalText
                    showOriginal = false
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.system(size: 11, weight: .bold))
                        Text("Restaurar texto original")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(ALMAColor.textSec)
                }
                .padding(.top, 2)
            }
        }
    }

    private func rewriteText() {
        guard !text.trimmed.isEmpty else { return }
        isRewriting = true
        originalText = text

        Task {
            let result = await intelligence.rewriteWithEmpathy(text, context: context)
            await MainActor.run {
                text = result
                isRewriting = false
                showOriginal = true
            }
        }
    }
}

// MARK: - Camera Wrapper

struct CameraView: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let p = UIImagePickerController()
        p.sourceType = .camera
        p.delegate = context.coordinator
        return p
    }

    func updateUIViewController(_ vc: UIImagePickerController, context: Context) { }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraView
        init(_ p: CameraView) { parent = p }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let img = info[.originalImage] as? UIImage {
                // Recortar siempre a 9:16 para que encaje perfectamente en el carrusel
                parent.image = img.croppedTo916()
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

// MARK: - UIImage 9:16

extension UIImage {
    /// Recorta la imagen al formato 9:16 centrado, normalizando la orientación.
    func croppedTo916() -> UIImage {
        // 1. Normalizar orientación
        let normalized: UIImage
        if imageOrientation == .up {
            normalized = self
        } else {
            UIGraphicsBeginImageContextWithOptions(size, false, scale)
            draw(in: CGRect(origin: .zero, size: size))
            normalized = UIGraphicsGetImageFromCurrentImageContext() ?? self
            UIGraphicsEndImageContext()
        }

        guard let cg = normalized.cgImage else { return self }
        let w = CGFloat(cg.width)
        let h = CGFloat(cg.height)

        // 2. Calcular rect de recorte centrado en 9:16
        let targetRatio: CGFloat = 9.0 / 16.0
        let imageRatio = w / h

        let cropRect: CGRect
        if imageRatio > targetRatio {
            // Imagen más ancha que 9:16 → recortar lados
            let newW = h * targetRatio
            cropRect = CGRect(x: (w - newW) / 2, y: 0, width: newW, height: h)
        } else {
            // Imagen más alta que 9:16 (o igual) → recortar arriba/abajo
            let newH = w / targetRatio
            cropRect = CGRect(x: 0, y: (h - newH) / 2, width: w, height: newH)
        }

        guard let cropped = cg.cropping(to: cropRect) else { return self }
        return UIImage(cgImage: cropped, scale: scale, orientation: .up)
    }
}
