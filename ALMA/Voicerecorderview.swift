//
//  VoiceRecorderView.swift
//  ALMA
//
//  Grabador de notas de voz reutilizable.
//  Grabar, reproducir, borrar + importar desde archivos.
//

import SwiftUI
import AVFoundation
import UniformTypeIdentifiers

// MARK: - Audio Manager

@Observable
final class AudioRecorderManager: NSObject, AVAudioRecorderDelegate, AVAudioPlayerDelegate {

    var isRecording = false
    var isPlaying = false
    var recordingURL: URL?
    var duration: TimeInterval = 0
    var currentPlaybackTime: TimeInterval = 0

    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private var timer: Timer?

    var hasRecording: Bool { recordingURL != nil }

    var formattedDuration: String { formatTime(duration) }
    var formattedPlayback: String { formatTime(currentPlaybackTime) }

    var playbackProgress: Double {
        guard duration > 0 else { return 0 }
        return currentPlaybackTime / duration
    }

    private func formatTime(_ t: TimeInterval) -> String {
        let m = Int(t) / 60
        let s = Int(t) % 60
        return String(format: "%d:%02d", m, s)
    }

    func startRecording() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try session.setActive(true)
        } catch { return }

        let name = "alma_\(UUID().uuidString).m4a"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        do {
            recorder = try AVAudioRecorder(url: url, settings: settings)
            recorder?.delegate = self
            recorder?.record()
            isRecording = true
            recordingURL = url
            duration = 0
            timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
                self?.duration = self?.recorder?.currentTime ?? 0
            }
        } catch { }
    }

    func stopRecording() {
        recorder?.stop()
        timer?.invalidate()
        timer = nil
        isRecording = false
        if let r = recorder { duration = r.currentTime }
    }

    func play() {
        guard let url = recordingURL else { return }
        do {
            player = try AVAudioPlayer(contentsOf: url)
            player?.delegate = self
            player?.play()
            isPlaying = true
            timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
                self?.currentPlaybackTime = self?.player?.currentTime ?? 0
            }
        } catch { }
    }

    func stopPlaying() {
        player?.stop()
        timer?.invalidate()
        timer = nil
        isPlaying = false
        currentPlaybackTime = 0
    }

    func deleteRecording() {
        stopPlaying()
        if let url = recordingURL { try? FileManager.default.removeItem(at: url) }
        recordingURL = nil
        duration = 0
    }

    func loadFromURL(_ url: URL) {
        // Copiar a temp para tener ownership
        let dest = FileManager.default.temporaryDirectory
            .appendingPathComponent("alma_import_\(UUID().uuidString).m4a")
        do {
            if url.startAccessingSecurityScopedResource() {
                defer { url.stopAccessingSecurityScopedResource() }
                try FileManager.default.copyItem(at: url, to: dest)
            }
            recordingURL = dest
            let p = try AVAudioPlayer(contentsOf: dest)
            duration = p.duration
        } catch { }
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        isPlaying = false
        timer?.invalidate()
        currentPlaybackTime = 0
    }
}

// MARK: - Vista

struct VoiceRecorderView: View {
    @Bindable var recorder: AudioRecorderManager
    let label: String
    let hint: String

    @State private var showFilePicker = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(label)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(ALMAColor.textSec)

            if recorder.isRecording {
                recordingView
            } else if recorder.hasRecording {
                playbackView
            } else {
                emptyView
            }

            Text(hint)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(ALMAColor.textTer)
                .fixedSize(horizontal: false, vertical: true)
        }
        .fileImporter(
            isPresented: $showFilePicker,
            allowedContentTypes: [.audio],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let url = urls.first {
                recorder.loadFromURL(url)
            }
        }
    }

    // MARK: Empty

    private var emptyView: some View {
        VStack(spacing: 10) {
            // Botón de grabar
            Button { recorder.startRecording() } label: {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color.red.opacity(0.1))
                            .frame(width: 44, height: 44)
                        Circle()
                            .fill(Color.red)
                            .frame(width: 16, height: 16)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Grabar nota de voz")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(ALMAColor.text)
                        Text("Toca para empezar")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(ALMAColor.textTer)
                    }

                    Spacer()

                    Image(systemName: "mic.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.red.opacity(0.5))
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(ALMAColor.surfaceDim)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(ALMAColor.border, lineWidth: 1)
                )
            }
            .buttonStyle(.plain)

            // Botón importar
            Button { showFilePicker = true } label: {
                HStack(spacing: 8) {
                    Image(systemName: "doc.badge.plus")
                        .font(.system(size: 13, weight: .bold))
                    Text("Importar audio desde archivos")
                        .font(.system(size: 13, weight: .semibold))
                }
                .foregroundStyle(ALMAColor.accent)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(ALMAColor.accentSoft)
                )
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: Recording

    private var recordingView: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.red.opacity(0.12))
                    .frame(width: 48, height: 48)
                    .scaleEffect(recorder.isRecording ? 1.15 : 1.0)
                    .animation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true), value: recorder.isRecording)

                Circle()
                    .fill(Color.red)
                    .frame(width: 16, height: 16)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Grabando...")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.red)
                Text(recorder.formattedDuration)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundStyle(ALMAColor.text)
                    .monospacedDigit()
            }

            Spacer()

            Button { recorder.stopRecording() } label: {
                ZStack {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 48, height: 48)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(.white)
                        .frame(width: 18, height: 18)
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.red.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.red.opacity(0.15), lineWidth: 1)
        )
    }

    // MARK: Playback

    private var playbackView: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                // Play / Stop
                Button {
                    recorder.isPlaying ? recorder.stopPlaying() : recorder.play()
                } label: {
                    ZStack {
                        Circle()
                            .fill(ALMAColor.accent.opacity(0.1))
                            .frame(width: 48, height: 48)
                        Image(systemName: recorder.isPlaying ? "stop.fill" : "play.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(ALMAColor.accent)
                    }
                }

                // Barra de progreso + tiempo
                VStack(alignment: .leading, spacing: 6) {
                    // Progress bar
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(ALMAColor.accent.opacity(0.12))
                            Capsule()
                                .fill(ALMAColor.accent)
                                .frame(width: max(0, geo.size.width * recorder.playbackProgress))
                                .animation(.linear(duration: 0.1), value: recorder.playbackProgress)
                        }
                    }
                    .frame(height: 4)
                    .clipShape(Capsule())

                    HStack {
                        Text(recorder.isPlaying ? recorder.formattedPlayback : "Nota grabada")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(ALMAColor.textSec)

                        Spacer()

                        Text(recorder.formattedDuration)
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(ALMAColor.textTer)
                            .monospacedDigit()
                    }
                }

                // Re-grabar
                Button { recorder.deleteRecording() } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(ALMAColor.textTer)
                        .padding(10)
                        .background(Circle().fill(ALMAColor.surfaceDim))
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(ALMAColor.accent.opacity(0.04))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(ALMAColor.accent.opacity(0.12), lineWidth: 1)
            )
        }
    }
}
