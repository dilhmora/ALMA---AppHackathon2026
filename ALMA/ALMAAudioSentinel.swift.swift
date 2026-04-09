import Foundation
import AVFoundation
import SoundAnalysis
import Combine

class ALMAAudioSentinel: NSObject, ObservableObject, SNResultsObserving {
    @Published var someoneIsSpeaking = false
    
    // Agregamos un switch para decirle a ALMA que se tape los oídos si un recuerdo está sonando
    @Published var isMuted = false
    
    private var audioEngine = AVAudioEngine()
    private var analyzer: SNAudioStreamAnalyzer?
    private var isListening = false
    
    func startListening() {
        guard !isListening else { return }
        
        let audioSession = AVAudioSession.sharedInstance()
        do {
            // FIX DE AUDIO: Doble carril. Permite escuchar y reproducir al mismo tiempo por la bocina principal
            try audioSession.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .mixWithOthers])
            try audioSession.setActive(true)
        } catch {
            print("🚨 Error activando el micrófono: \(error)")
            return
        }
        
        let inputNode = audioEngine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        
        analyzer = SNAudioStreamAnalyzer(format: format)
        
        do {
            let request = try SNClassifySoundRequest(classifierIdentifier: .version1)
            try analyzer?.add(request, withObserver: self)
        } catch { return }
        
        // FIX DE LATENCIA: Bajamos el buffer a 4096 para que reaccione más rápido
        inputNode.installTap(onBus: 0, bufferSize: 4096, format: format) { buffer, time in
            self.analyzer?.analyze(buffer, atAudioFramePosition: time.sampleTime)
        }
        
        do {
            try audioEngine.start()
            isListening = true
            print("👂 ALMA Sentinel: Escuchando el ambiente...")
        } catch { }
    }
    
    func stopListening() {
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        isListening = false
    }
    
    func request(_ request: SNRequest, didProduce result: SNResult) {
        // Si ALMA está reproduciendo un recuerdo, ignoramos el audio para no escucharnos a nosotros mismos
        guard !isMuted, let classificationResult = result as? SNClassificationResult else { return }
        
        for classification in classificationResult.classifications {
            if classification.identifier == "speech" || classification.identifier == "shout" {
                // FIX DE LATENCIA: Bajamos la exigencia al 70% para que reaccione al primer instante
                if classification.confidence > 0.70 {
                    DispatchQueue.main.async {
                        if !self.someoneIsSpeaking {
                            print("🗣️ ALMA detectó voz humana: \(classification.confidence)")
                            self.someoneIsSpeaking = true
                        }
                    }
                }
            }
        }
    }
}
