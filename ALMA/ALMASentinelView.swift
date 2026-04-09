//
//  ALMASentinelView.swift
//  ALMA
//
//  Escáner biométrico en tiempo real usando AVFoundation y FaceNet.
//

import SwiftUI
import AVFoundation
import Combine

// MARK: - Vista Principal del Sentinel

struct ALMASentinelView: View {
    @Bindable var store: CaregiverStore
    @StateObject private var cameraManager = SentinelCameraManager()
    @Environment(\.dismiss) private var dismiss

    @State private var pulseScale: CGFloat = 1.0
    @State private var pulseOpacity: Double = 0.20
    @State private var dotOpacity: Double = 0.35

    private var patientName: String {
        store.draft.preferredName.trimmingCharacters(in: .whitespaces)
    }

    var body: some View {
        ZStack {
            // Capa 1: Feed de la cámara frontal
            SentinelPreviewView(session: cameraManager.session)
                .ignoresSafeArea()

            // Capa 2: Viñeta oscura para enfocar el centro
            RadialGradient(
                colors: [.clear, .black.opacity(0.62)],
                center: .center,
                startRadius: 90,
                endRadius: 370
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)

            // Capa 3: Botón de cierre (esquina superior derecha)
            VStack {
                HStack {
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 30))
                            .foregroundStyle(.white, .black.opacity(0.45))
                    }
                    .padding(.top, 16)
                    .padding(.trailing, 20)
                }
                Spacer()
            }

            // Capa 4: Estado activo
            if cameraManager.detectedNames.isEmpty {
                scanningOverlay
                    .transition(.opacity)
            } else {
                detectionCard
                    .transition(.asymmetric(
                        insertion: .move(edge: .bottom).combined(with: .opacity),
                        removal: .opacity
                    ))
            }
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.82), value: cameraManager.detectedNames.isEmpty)
        .preferredColorScheme(.dark)
        .onAppear {
            cameraManager.start(familyMembers: store.familyMembers)
            startAnimations()
        }
        .onDisappear { cameraManager.stop() }
    }

    // MARK: - Estado: Escaneando

    private var scanningOverlay: some View {
        VStack(spacing: 0) {
            Spacer()

            ZStack {
                // Anillo exterior pulsante
                Circle()
                    .stroke(.white.opacity(pulseOpacity * 0.45), lineWidth: 1)
                    .frame(width: 330, height: 330)
                    .scaleEffect(pulseScale * 1.04)

                // Anillo interior pulsante
                Circle()
                    .stroke(.white.opacity(pulseOpacity), lineWidth: 1)
                    .frame(width: 268, height: 268)
                    .scaleEffect(pulseScale)

                // Marco biométrico con esquinas
                ScannerFrameView(width: 196, height: 248)
            }

            Spacer()

            // Indicador inferior
            HStack(spacing: 9) {
                Circle()
                    .fill(.white.opacity(dotOpacity))
                    .frame(width: 6, height: 6)
                Text("Identificando...")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white.opacity(0.50))
                    .tracking(2.5)
            }
            .padding(.bottom, 58)
        }
    }

    // MARK: - Estado: Persona detectada

    private var detectionCard: some View {
        VStack(spacing: 0) {
            Spacer()

            // Gradiente de entrada sobre la card
            LinearGradient(
                colors: [.clear, ALMAColor.heroStart],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 110)
            .allowsHitTesting(false)

            // Contenido de la card
            VStack(spacing: 28) {
                // Ícono de confirmación
                ZStack {
                    Circle()
                        .fill(.white.opacity(0.15))
                        .frame(width: 78, height: 78)
                    Circle()
                        .stroke(.white.opacity(0.25), lineWidth: 1)
                        .frame(width: 78, height: 78)
                    Image(systemName: "person.fill.checkmark")
                        .font(.system(size: 30, weight: .medium))
                        .foregroundStyle(.white)
                }

                // Texto principal
                VStack(spacing: 12) {
                    // "Tranquilo, [paciente]"
                    Text(patientName.isEmpty ? "Tranquilo" : "Tranquilo, \(patientName)")
                        .font(.system(size: 22, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.75))

                    // "es [detectado]"
                    if let detected = cameraManager.detectedNames.first {
                        VStack(spacing: 4) {
                            Text("es")
                                .font(.system(size: 18, weight: .light, design: .rounded))
                                .foregroundStyle(.white.opacity(0.60))
                            Text(detected)
                                .font(.system(size: 54, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .minimumScaleFactor(0.5)
                                .lineLimit(1)
                        }
                    }
                }
                .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 40)
            .padding(.top, 40)
            .padding(.bottom, 44)
            .frame(maxWidth: .infinity)
            .background(
                LinearGradient(
                    colors: [ALMAColor.heroStart, ALMAColor.heroEnd],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        }
        .ignoresSafeArea(edges: .bottom)
    }

    // MARK: - Animaciones

    private func startAnimations() {
        withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) {
            pulseScale   = 1.07
            pulseOpacity = 0.55
        }
        withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
            dotOpacity = 0.90
        }
    }
}

// MARK: - Marco biométrico con esquinas redondeadas

struct ScannerFrameView: View {
    let width: CGFloat
    let height: CGFloat
    var cornerLength: CGFloat = 26
    var lineWidth: CGFloat   = 2.5

    var body: some View {
        Canvas { context, size in
            let w = size.width, h = size.height, cl = cornerLength
            var path = Path()
            // Superior izquierda
            path.move(to: CGPoint(x: 0, y: cl))
            path.addLine(to: CGPoint(x: 0, y: 0))
            path.addLine(to: CGPoint(x: cl, y: 0))
            // Superior derecha
            path.move(to: CGPoint(x: w - cl, y: 0))
            path.addLine(to: CGPoint(x: w, y: 0))
            path.addLine(to: CGPoint(x: w, y: cl))
            // Inferior izquierda
            path.move(to: CGPoint(x: 0, y: h - cl))
            path.addLine(to: CGPoint(x: 0, y: h))
            path.addLine(to: CGPoint(x: cl, y: h))
            // Inferior derecha
            path.move(to: CGPoint(x: w - cl, y: h))
            path.addLine(to: CGPoint(x: w, y: h))
            path.addLine(to: CGPoint(x: w, y: h - cl))

            context.stroke(
                path,
                with: .color(.white.opacity(0.86)),
                style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
            )
        }
        .frame(width: width, height: height)
    }
}

// MARK: - Lógica de la cámara y procesamiento de frames

class SentinelCameraManager: NSObject, ObservableObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    @Published var detectedNames: [String] = []
    let session = AVCaptureSession()

    private let output    = AVCaptureVideoDataOutput()
    private let videoQueue = DispatchQueue(label: "videoQueue")
    private var isProcessing = false
    private var familyMembers: [FamilyMember] = []

    func start(familyMembers: [FamilyMember]) {
        self.familyMembers = familyMembers

        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
              let input  = try? AVCaptureDeviceInput(device: device) else { return }

        if session.canAddInput(input) { session.addInput(input) }

        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA)]
        output.setSampleBufferDelegate(self, queue: videoQueue)
        output.alwaysDiscardsLateVideoFrames = true
        if session.canAddOutput(output) { session.addOutput(output) }

        if let connection = output.connection(with: .video) {
            if connection.isVideoOrientationSupported  { connection.videoOrientation  = .portrait }
            if connection.isVideoMirroringSupported    { connection.isVideoMirrored   = true }
        }

        DispatchQueue.global(qos: .userInitiated).async { self.session.startRunning() }
    }

    func stop() { session.stopRunning() }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard !isProcessing else { return }
        isProcessing = true

        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { isProcessing = false; return }
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        let context = CIContext()
        guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else { isProcessing = false; return }

        let uiImage = UIImage(cgImage: cgImage)

        Task {
            let matchedIDs = await ALMAFaceRecognizer.shared.findMatchingFamilyMembers(in: uiImage, familyMembers: self.familyMembers)
            let names = matchedIDs.compactMap { id in self.familyMembers.first(where: { $0.id == id })?.name }

            await MainActor.run { self.detectedNames = names }

            // Estrangulador: 1 s entre análisis para no fundir el procesador
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            self.isProcessing = false
        }
    }
}

// MARK: - Capa de renderizado de cámara

struct SentinelPreviewView: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: UIScreen.main.bounds)
        let previewLayer = AVCaptureVideoPreviewLayer(session: session)
        previewLayer.frame = view.bounds
        previewLayer.videoGravity = .resizeAspectFill
        view.layer.addSublayer(previewLayer)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {}
}
