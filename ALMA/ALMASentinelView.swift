//
//  ALMASentinelView.swift
//  ALMA
//
//  Escáner biométrico en tiempo real usando AVFoundation y FaceNet.
//

import SwiftUI
import AVFoundation
import Combine

// MARK: - Vista Principal de Pruebas
struct ALMASentinelView: View {
    @Bindable var store: CaregiverStore
    @StateObject private var cameraManager = SentinelCameraManager()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            // Capa 1: Lo que ve la cámara
            SentinelPreviewView(session: cameraManager.session)
                .ignoresSafeArea()
            
            // Capa 2: UI de Escaneo
            VStack {
                HStack {
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 30))
                            .foregroundStyle(.white, .black.opacity(0.5))
                    }
                    .padding()
                }
                
                Spacer()
                
                // Mostrar a quién reconoce la IA
                VStack(spacing: 10) {
                    Text("👁️ ALMA Sentinel Activo")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(Color.blue.opacity(0.8)))
                    
                    if cameraManager.detectedNames.isEmpty {
                        Text("Buscando rostros...")
                            .font(.title2.bold())
                            .foregroundStyle(.white)
                            .padding()
                            .background(RoundedRectangle(cornerRadius: 12).fill(.black.opacity(0.6)))
                    } else {
                        ForEach(cameraManager.detectedNames, id: \.self) { name in
                            Text("¡Hola, \(name)!")
                                .font(.largeTitle.bold())
                                .foregroundStyle(.green)
                                .padding()
                                .background(RoundedRectangle(cornerRadius: 12).fill(.black.opacity(0.8)))
                        }
                    }
                }
                .padding(.bottom, 40)
            }
        }
        .onAppear {
            cameraManager.start(familyMembers: store.familyMembers)
        }
        .onDisappear {
            cameraManager.stop()
        }
    }
}

// MARK: - Lógica de la Cámara y Procesamiento de Frames
class SentinelCameraManager: NSObject, ObservableObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    @Published var detectedNames: [String] = []
    let session = AVCaptureSession()
    
    private let output = AVCaptureVideoDataOutput()
    private let videoQueue = DispatchQueue(label: "videoQueue")
    
    // Candado para no saturar el procesador
    private var isProcessing = false
    private var familyMembers: [FamilyMember] = []

    func start(familyMembers: [FamilyMember]) {
        self.familyMembers = familyMembers
        
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
              let input = try? AVCaptureDeviceInput(device: device) else { return }
        
        if session.canAddInput(input) { session.addInput(input) }
        
        // OPTIMIZACIÓN: Formato de color nativo de CoreML para mayor velocidad
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA)]
        output.setSampleBufferDelegate(self, queue: videoQueue)
        output.alwaysDiscardsLateVideoFrames = true
        if session.canAddOutput(output) { session.addOutput(output) }
        
        // 🚨 FIX MAESTRO: Corregir la orientación de la cámara
        // Esto asegura que la IA reciba la cara derecha y no de lado
        if let connection = output.connection(with: .video) {
            if connection.isVideoOrientationSupported {
                connection.videoOrientation = .portrait
            }
            // Hacemos efecto espejo porque es la cámara frontal
            if connection.isVideoMirroringSupported {
                connection.isVideoMirrored = true
            }
        }
        
        DispatchQueue.global(qos: .userInitiated).async {
            self.session.startRunning()
        }
    }
    
    func stop() {
        session.stopRunning()
    }
    
    // Aquí llega cada fotograma de la cámara
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        
        guard !isProcessing else { return }
        isProcessing = true
        
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else {
            isProcessing = false
            return
        }
        
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        let context = CIContext()
        guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else {
            isProcessing = false
            return
        }
        
        // Como ya corregimos la conexión arriba, la imagen ya viene derecha
        let uiImage = UIImage(cgImage: cgImage)
        
        Task {
            // El modelo de IA hace la comparación en milisegundos
            let matchedIDs = await ALMAFaceRecognizer.shared.findMatchingFamilyMembers(in: uiImage, familyMembers: self.familyMembers)
            
            let names = matchedIDs.compactMap { id in
                self.familyMembers.first(where: { $0.id == id })?.name
            }
            
            await MainActor.run {
                // Actualiza la pantalla
                self.detectedNames = names
            }
            
            // Estrangulador: Esperamos 1 segundo antes de procesar la siguiente foto para no fundir el procesador
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            self.isProcessing = false
        }
    }
}

// MARK: - Capa de Renderizado de Cámara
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
