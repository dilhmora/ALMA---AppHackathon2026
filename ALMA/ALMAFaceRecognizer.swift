//
//  ALMAFaceRecognizer.swift
//  ALMA
//
//  Motor de Biometría Facial On-Device usando CoreML (FaceNet) y Vision.
//

@preconcurrency import Vision
@preconcurrency import CoreML
import UIKit

actor ALMAFaceRecognizer {
    static let shared = ALMAFaceRecognizer()
    
    // Guardamos el modelo en caché
    private var cachedVisionModel: VNCoreMLModel?
    
    // 1. SOLUCIÓN A LOS ERRORES DE LA CAPTURA:
    // Inicializamos el modelo de forma segura en el MainActor para que Swift no marque alertas amarillas ni rojas.
    private func getModel() async -> VNCoreMLModel? {
        if let m = cachedVisionModel { return m }
        
        let m = await MainActor.run { () -> VNCoreMLModel? in
            do {
                let config = MLModelConfiguration()
                let modelo = try ReconocedorFamiliar(configuration: config)
                return try VNCoreMLModel(for: modelo.model)
            } catch {
                print("🚨 Error cargando modelo de Vision: \(error)")
                return nil
            }
        }
        self.cachedVisionModel = m
        return m
    }
    
    private let similarityThreshold: Double = 0.70
    
    func findMatchingFamilyMembers(in photo: UIImage, familyMembers: [FamilyMember]) async -> [UUID] {
        guard await getModel() != nil else { return [] }
        
        // 1. Extraemos los vectores de TODAS las caras que haya en la foto del recuerdo
        let allFacesInPhoto = await getFaceEmbeddings(from: photo, isProfilePhoto: false)
        guard !allFacesInPhoto.isEmpty else { return [] }
        
        print("📸 ALMA Sentinel: Se detectaron \(allFacesInPhoto.count) rostros en la foto.")
        
        var matchedIDs = Set<UUID>()
        
        // 2. Pre-calculamos los vectores de los Familiares Registrados (Para no hacerlo una y otra vez)
        var familyDict: [UUID: [Double]] = [:]
        for member in familyMembers {
            guard let memberPhoto = member.originalPhoto ?? member.photo else { continue }
            
            // Le pasamos "isProfilePhoto: true" por si la foto ya está muy recortada
            let memberEmbeddings = await getFaceEmbeddings(from: memberPhoto, isProfilePhoto: true)
            if let firstEmb = memberEmbeddings.first {
                familyDict[member.id] = firstEmb
            } else {
                print("⚠️ Aviso: No se pudo extraer la biometría base de \(member.name).")
            }
        }
        
        // 3. SOLUCIÓN A LA DETECCIÓN MÚLTIPLE:
        // Comparamos CADA cara de la foto contra TODOS los familiares para encontrar a quién le pertenece.
        for (faceIndex, faceEmbedding) in allFacesInPhoto.enumerated() {
            var bestMatch: UUID? = nil
            var highestSimilarity = similarityThreshold
            
            for (memberID, memberEmbedding) in familyDict {
                let similarity = calcularSimilitud(vectorA: memberEmbedding, vectorB: faceEmbedding)
                let memberName = familyMembers.first(where: { $0.id == memberID })?.name ?? "Desconocido"
                
                print("🔍 Rostro \(faceIndex + 1) vs \(memberName): \(similarity)")
                
                if similarity > highestSimilarity {
                    highestSimilarity = similarity
                    bestMatch = memberID
                }
            }
            
            // Si encontró un ganador para esta cara, lo guardamos
            if let match = bestMatch {
                matchedIDs.insert(match)
                let memberName = familyMembers.first(where: { $0.id == match })?.name ?? ""
                print("✅ Rostro \(faceIndex + 1) asignado a: \(memberName)")
            }
        }
        
        return Array(matchedIDs)
    }
    
    private func getFaceEmbeddings(from image: UIImage, isProfilePhoto: Bool) async -> [[Double]] {
        guard let cgImage = image.cgImage else { return [] }
        
        let request = VNDetectFaceRectanglesRequest()
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        
        do {
            try handler.perform([request])
            let results = request.results ?? []
            
            // TRUCO SALVA-VIDAS: Si es la foto de perfil del familiar y Vision no detecta un rostro
            // (porque la foto es pura cara y no hay fondo), asumimos que TODA la foto es el rostro.
            if results.isEmpty && isProfilePhoto {
                if let embedding = await getSingleEmbedding(from: image) {
                    return [embedding]
                }
                return []
            }
            
            var embeddings: [[Double]] = []
            
            for observation in results {
                let boundingBox = observation.boundingBox
                let size = CGSize(width: boundingBox.width * CGFloat(cgImage.width), height: boundingBox.height * CGFloat(cgImage.height))
                let origin = CGPoint(x: boundingBox.minX * CGFloat(cgImage.width), y: (1 - boundingBox.minY - boundingBox.height) * CGFloat(cgImage.height))
                let rect = CGRect(origin: origin, size: size)
                
                if let croppedCG = cgImage.cropping(to: rect) {
                    if let embedding = await getSingleEmbedding(from: UIImage(cgImage: croppedCG)) {
                        embeddings.append(embedding)
                    }
                }
            }
            return embeddings
        } catch {
            return []
        }
    }
    
    private func getSingleEmbedding(from image: UIImage) async -> [Double]? {
        guard let visionModel = await getModel() else { return nil }
        
        return await withCheckedContinuation { continuation in
            DispatchQueue.main.async {
                // FaceNet necesita 160x160 exactos
                let renderer = UIGraphicsImageRenderer(size: CGSize(width: 160, height: 160))
                let resized = renderer.image { _ in image.draw(in: CGRect(x: 0, y: 0, width: 160, height: 160)) }
                
                guard let cgImage = resized.cgImage else {
                    continuation.resume(returning: nil)
                    return
                }
                
                let request = VNCoreMLRequest(model: visionModel) { request, _ in
                    if let results = request.results as? [VNCoreMLFeatureValueObservation],
                       let multiArray = results.first?.featureValue.multiArrayValue {
                        var vector = [Double](repeating: 0.0, count: multiArray.count)
                        for i in 0..<multiArray.count { vector[i] = multiArray[i].doubleValue }
                        continuation.resume(returning: vector)
                    } else {
                        continuation.resume(returning: nil)
                    }
                }
                
                request.imageCropAndScaleOption = .centerCrop
                try? VNImageRequestHandler(cgImage: cgImage, options: [:]).perform([request])
            }
        }
    }
    
    private func calcularSimilitud(vectorA: [Double], vectorB: [Double]) -> Double {
        let productoPunto = zip(vectorA, vectorB).map(*).reduce(0, +)
        let magnitudA = sqrt(vectorA.map { $0 * $0 }.reduce(0, +))
        let magnitudB = sqrt(vectorB.map { $0 * $0 }.reduce(0, +))
        return (magnitudA == 0 || magnitudB == 0) ? 0.0 : productoPunto / (magnitudA * magnitudB)
    }
}
