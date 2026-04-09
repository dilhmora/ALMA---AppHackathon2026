//
//  ImageCropperView.swift
//  ALMA
//
//  Editor de encuadre de imagen.
//  Lógica matemáticamente precisa para iPhone y iPad (Horizontal/Vertical).
//

import SwiftUI

struct ImageCropperView: View {
    let image: UIImage
    let aspectRatio: CGFloat  // ej. 16/10, 1, 4/3
    let onCrop: (UIImage) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero

    // GUARDAMOS EL TAMAÑO REAL DEL MARCO SEGÚN EL DISPOSITIVO Y ROTACIÓN
    @State private var cropSize: CGSize = .zero

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()

                VStack(spacing: 0) {
                    Spacer()

                    // Área de crop (Dinámica y Matemática)
                    GeometryReader { geo in
                        // Calculamos el espacio disponible
                        let padding: CGFloat = 40
                        let availableWidth = geo.size.width - padding
                        let availableHeight = geo.size.height - padding - 80 // Respetar botones

                        // Determinamos las proporciones para que siempre quepa en pantalla
                        let proposedHeight = availableWidth / aspectRatio
                        
                        // CORRECCIÓN: Usamos ternarios para evitar errores de ViewBuilder
                        let finalWidth: CGFloat = proposedHeight <= availableHeight ? availableWidth : availableHeight * aspectRatio
                        let finalHeight: CGFloat = proposedHeight <= availableHeight ? proposedHeight : availableHeight

                        ZStack {
                            // Imagen con gestos
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                                .scaleEffect(scale)
                                .offset(offset)
                                .frame(width: finalWidth, height: finalHeight)
                                .clipped()
                                .gesture(dragGesture)
                                .gesture(magnificationGesture)

                            // Marco visual
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(.white.opacity(0.6), lineWidth: 2)
                                .frame(width: finalWidth, height: finalHeight)
                                .allowsHitTesting(false)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .onAppear {
                            // Registramos la medida final
                            cropSize = CGSize(width: finalWidth, height: finalHeight)
                        }
                        .onChange(of: geo.size) { _, _ in
                            // Actualizamos si se rota el iPad
                            cropSize = CGSize(width: finalWidth, height: finalHeight)
                        }
                    }

                    Spacer()

                    // Instrucción
                    Text("Arrastra y pellizca para ajustar")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white.opacity(0.6))
                        .padding(.bottom, 16)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                        .foregroundStyle(.white)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        cropAndSave()
                    } label: {
                        Text("Listo")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(Color(red: 0.18, green: 0.52, blue: 0.88))) // Accent Color
                    }
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
        }
    }

    // MARK: - Gestos

    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                offset = CGSize(
                    width: lastOffset.width + value.translation.width,
                    height: lastOffset.height + value.translation.height
                )
            }
            .onEnded { _ in
                lastOffset = offset
            }
    }

    private var magnificationGesture: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                let newScale = lastScale * value.magnification
                scale = min(max(newScale, 1.0), 5.0)
            }
            .onEnded { _ in
                lastScale = scale
                // No dejar que sea menor a 1 (tamaño original)
                if scale < 1.0 {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        scale = 1.0
                        lastScale = 1.0
                    }
                }
            }
    }

    // MARK: - Crop Matemático Exacto

    private func cropAndSave() {
        guard cropSize != .zero else { return }
        
        let screenScale = UIScreen.main.scale
        let cropWidth = cropSize.width
        let cropHeight = cropSize.height

        let renderer = UIGraphicsImageRenderer(
            size: CGSize(width: cropWidth * screenScale, height: cropHeight * screenScale)
        )

        let cropped = renderer.image { ctx in
            let context = ctx.cgContext

            // Escalar al tamaño del render para no perder calidad Retina
            context.scaleBy(x: screenScale, y: screenScale)

            let imgSize = image.size
            let imgAspect = imgSize.width / imgSize.height
            let cropAspect = cropWidth / cropHeight
            
            let drawWidth: CGFloat
            let drawHeight: CGFloat

            if imgAspect > cropAspect {
                drawHeight = cropHeight * scale
                drawWidth = drawHeight * imgAspect
            } else {
                drawWidth = cropWidth * scale
                drawHeight = drawWidth / imgAspect
            }

            let drawX = (cropWidth - drawWidth) / 2 + offset.width
            let drawY = (cropHeight - drawHeight) / 2 + offset.height

            // Dibujar la imagen exactamente donde el usuario la acomodó
            image.draw(in: CGRect(x: drawX, y: drawY, width: drawWidth, height: drawHeight))
        }

        onCrop(cropped)
        dismiss()
    }
}

// MARK: - Modifier para usar fácilmente
extension View {
    func imageCropper(
        isPresented: Binding<Bool>,
        image: UIImage?,
        aspectRatio: CGFloat = 16/10,
        onCrop: @escaping (UIImage) -> Void
    ) -> some View {
        self.fullScreenCover(isPresented: isPresented) {
            if let image {
                ImageCropperView(image: image, aspectRatio: aspectRatio, onCrop: onCrop)
            }
        }
    }
}
