import Foundation
import AVFoundation
import SoundAnalysis
import Combine

class ALMAAudioSentinel: NSObject, ObservableObject, SNResultsObserving {
    @Published var someoneIsSpeaking = false

    // Silencia el micrófono mientras se reproduce audio (para no escucharnos a nosotros mismos)
    @Published var isMuted = false

    private var audioEngine = AVAudioEngine()
    private var analyzer: SNAudioStreamAnalyzer?
    private var isListening = false

    // Debounce: requiere N detecciones seguidas antes de disparar el sentinel
    private var consecutiveDetections = 0
    private let requiredDetections = 2

    // Cooldown: bloquea re-disparos por 40 segundos tras cada activación
    private var cooldownUntil: Date = .distantPast
    private let cooldownDuration: TimeInterval = 40

    // MARK: - Ciclo de vida

    func startListening() {
        guard !isListening else { return }

        let audioSession = AVAudioSession.sharedInstance()
        do {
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
        consecutiveDetections = 0
    }

    /// Cierra la pantalla de reconocimiento e inicia el periodo de enfriamiento (40 s).
    /// Llamar siempre que el sentinel se descarte, ya sea automáticamente o por el cuidador.
    func startCooldown() {
        cooldownUntil = Date.now.addingTimeInterval(cooldownDuration)
        consecutiveDetections = 0
        someoneIsSpeaking = false
    }

    // MARK: - Detección de sonido

    func request(_ request: SNRequest, didProduce result: SNResult) {
        guard !isMuted,
              let classificationResult = result as? SNClassificationResult else {
            consecutiveDetections = 0
            return
        }

        // No disparar durante el periodo de enfriamiento
        guard Date.now >= cooldownUntil else {
            consecutiveDetections = 0
            return
        }

        // Umbrales más altos para reducir falsos positivos
        var strongDetection = false
        for c in classificationResult.classifications {
            if c.identifier == "speech" && c.confidence > 0.85 { strongDetection = true }
            if c.identifier == "shout"  && c.confidence > 0.82 { strongDetection = true }
        }

        if strongDetection {
            consecutiveDetections += 1
            // Solo disparar tras N detecciones consecutivas (≈ 200–300 ms de voz sostenida)
            if consecutiveDetections >= requiredDetections {
                DispatchQueue.main.async {
                    if !self.someoneIsSpeaking {
                        print("🗣️ ALMA detectó voz sostenida — activando sentinel")
                        self.someoneIsSpeaking = true
                        self.consecutiveDetections = 0
                    }
                }
            }
        } else {
            // Cualquier frame sin voz reinicia el contador (ruido esporádico no cuenta)
            consecutiveDetections = 0
        }
    }
}
