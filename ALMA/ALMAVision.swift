//
//  ALMAVision.swift
//  ALMA
//
//  Motor de Inteligencia Visual On-Device usando Vision Framework.
//  Detecta rostros y compara similitudes vectoriales.
//

import Vision
import UIKit

actor ALMAVision {
    static let shared = ALMAVision()
    
    // UMBRAL ESTRICTO:
    // Para la IA, cualquier cara humana se parece a otra (distancia de 10 a 15).
    // Para asegurar que sea la MISMA PERSONA, la distancia debe ser muy pequeña.
    private let strictThreshold: Float = 2.5
    
    /// Compara los rostros de una foto nueva con los familiares registrados
    /// y devuelve los IDs de los familiares que aparecen en la foto.
    func findMatchingFamilyMembers(in photo: UIImage, familyMembers: [FamilyMember]) async -> [UUID] {
        // 1. Encontrar todos los rostros en la foto nueva
        guard let facesInPhoto = await extractFaceImages(from: photo), !facesInPhoto.isEmpty else {
            return []
        }
        
        var matchedIDs: [UUID] = []
        
        // 2. Comparar contra cada familiar registrado
        for member in familyMembers {
            // Usamos la foto del familiar
            guard let memberPhoto = member.originalPhoto ?? member.photo,
                  let memberFace = await extractFaceImages(from: memberPhoto)?.first,
                  let memberPrint = await getFeaturePrint(from: memberFace) else {
                continue
            }
            
            var bestDistance: Float = .infinity
            
            // 3. Comparamos la cara del familiar contra TODAS las caras detectadas en el recuerdo
            for faceInPhoto in facesInPhoto {
                if let photoPrint = await getFeaturePrint(from: faceInPhoto) {
                    var distance: Float = .infinity
                    do {
                        try memberPrint.computeDistance(&distance, to: photoPrint)
                        // Guardamos la coincidencia más cercana
                        bestDistance = min(bestDistance, distance)
                    } catch {
                        print("Error calculando distancia visual: \(error)")
                    }
                }
            }
            
            // 4. Si la mejor coincidencia supera nuestra prueba estricta, lo etiquetamos
            if bestDistance < strictThreshold {
                matchedIDs.append(member.id)
            }
        }
        
        return matchedIDs
    }
    
    // MARK: - Core Vision Methods
    
    /// Detecta y recorta los rostros de una imagen (con un poco de margen para captar el cabello/mandíbula)
    private func extractFaceImages(from image: UIImage) async -> [UIImage]? {
        guard let cgImage = image.cgImage else { return nil }
        
        let request = VNDetectFaceRectanglesRequest()
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        
        do {
            try handler.perform([request])
            guard let results = request.results else { return nil }
            
            var faces: [UIImage] = []
            
            for observation in results {
                let boundingBox = observation.boundingBox
                
                // Agregamos un 15% de margen al recorte para captar más detalles únicos de la persona (pelo, forma de cara)
                let margin: CGFloat = 0.15
                let expandedBox = CGRect(
                    x: max(0, boundingBox.minX - (boundingBox.width * margin / 2)),
                    y: max(0, boundingBox.minY - (boundingBox.height * margin / 2)),
                    width: min(1, boundingBox.width * (1 + margin)),
                    height: min(1, boundingBox.height * (1 + margin))
                )
                
                // Vision usa coordenadas invertidas. Lo pasamos a CoreGraphics.
                let size = CGSize(width: expandedBox.width * CGFloat(cgImage.width),
                                  height: expandedBox.height * CGFloat(cgImage.height))
                let origin = CGPoint(x: expandedBox.minX * CGFloat(cgImage.width),
                                     y: (1 - expandedBox.minY - expandedBox.height) * CGFloat(cgImage.height))
                
                let rect = CGRect(origin: origin, size: size)
                
                if let croppedCG = cgImage.cropping(to: rect) {
                    faces.append(UIImage(cgImage: croppedCG))
                }
            }
            
            return faces
        } catch {
            return nil
        }
    }
    
    /// Convierte una imagen en un Vector Matemático (Feature Print)
    private func getFeaturePrint(from image: UIImage) async -> VNFeaturePrintObservation? {
        guard let cgImage = image.cgImage else { return nil }
        
        let request = VNGenerateImageFeaturePrintRequest()
        request.imageCropAndScaleOption = .scaleFill
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        
        do {
            try handler.perform([request])
            return request.results?.first as? VNFeaturePrintObservation
        } catch {
            return nil
        }
    }
}
