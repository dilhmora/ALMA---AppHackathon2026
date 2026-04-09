//
//  MemoriesView.swift
//  ALMA
//
//  Soporte dinámico para Fotos, Videos y Audio.
//  Incluye Modo Edición completo, Auto-Detección Facial Biométrica y botón para Sentinel.
//

import SwiftUI
import PhotosUI
import AVKit

struct MemoriesView: View {
    @Bindable var store: CaregiverStore
    @State private var showAddSheet = false
    @State private var showSentinel = false
    @State private var selectedMemory: Memory?
    private let columns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

    var body: some View {
        NavigationStack {
            ZStack {
                ALMAColor.bg.ignoresSafeArea()
                if store.memories.isEmpty { emptyState } else { memoriesContent }
            }
            .navigationTitle("Recuerdos")
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(ALMAColor.bg, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    HStack(spacing: 12) {
                        Button { showSentinel = true } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "eye.fill")
                                    .font(.system(size: 12, weight: .bold))
                                Text("Sentinel")
                                    .font(.system(size: 13, weight: .bold))
                            }
                            .foregroundStyle(ALMAColor.accent)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(ALMAColor.accentSoft))
                            .overlay(Capsule().stroke(ALMAColor.accent.opacity(0.25), lineWidth: 1))
                        }
                        Button { showAddSheet = true } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(9)
                                .background(Circle().fill(
                                    LinearGradient(colors: [ALMAColor.heroStart, ALMAColor.heroEnd],
                                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                                ))
                        }
                    }
                }
            }
            .sheet(isPresented: $showAddSheet) { AddMemorySheet(store: store) }
            .sheet(item: $selectedMemory) { mem in MemoryDetailView(memory: mem, store: store) }
            .fullScreenCover(isPresented: $showSentinel) { ALMASentinelView(store: store) }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 0) {
            Spacer()
            ZStack {
                Circle()
                    .fill(ALMAColor.accent.opacity(0.07))
                    .frame(width: 140, height: 140)
                Circle()
                    .fill(ALMAColor.accent.opacity(0.04))
                    .frame(width: 100, height: 100)
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.system(size: 42, weight: .medium))
                    .foregroundStyle(ALMAColor.accent.opacity(0.45))
            }
            .padding(.bottom, 28)

            VStack(spacing: 10) {
                Text("Sin recuerdos aún")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(ALMAColor.text)
                Text("Agrega fotos, videos o notas de voz\nde momentos especiales. ALMA los\nnarra al paciente con calidez.")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(ALMAColor.textSec)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
            }
            .padding(.bottom, 32)

            Button { showAddSheet = true } label: {
                HStack(spacing: 8) {
                    Image(systemName: "photo.badge.plus")
                        .font(.system(size: 15, weight: .bold))
                    Text("Agregar recuerdo")
                        .font(.system(size: 16, weight: .bold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 32)
                .padding(.vertical, 15)
                .background(
                    Capsule().fill(
                        LinearGradient(colors: [ALMAColor.heroStart, ALMAColor.heroEnd],
                                       startPoint: .leading, endPoint: .trailing)
                    )
                )
                .shadow(color: ALMAColor.accent.opacity(0.28), radius: 12, y: 6)
            }
            Spacer()
        }
        .padding(.horizontal, 32)
    }

    // MARK: - Memories Content

    private var memoriesContent: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 24) {
                memoriesBanner

                VStack(spacing: 14) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("RECUERDOS GUARDADOS")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(ALMAColor.textTer)
                            .tracking(0.8)
                        Spacer()
                        Text("\(store.memories.count) \(store.memories.count == 1 ? "recuerdo" : "recuerdos")")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(ALMAColor.accent.opacity(0.7))
                    }

                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(store.memories) { memory in
                            Button { selectedMemory = memory } label: {
                                MemoryCardView(memory: memory)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                addMemoryCTA
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 40)
        }
    }

    // MARK: - Memories Banner

    private var memoriesBanner: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(.white.opacity(0.2))
                    .frame(width: 50, height: 50)
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.95))
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("Recuerdos del paciente")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("Estos momentos aparecen en el modo acompañamiento. ALMA los narra con calidez.")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.82))
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(20)
        .background(
            ZStack {
                LinearGradient(
                    colors: [ALMAColor.heroStart, ALMAColor.heroEnd],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                Circle()
                    .fill(.white.opacity(0.05))
                    .frame(width: 160, height: 160)
                    .blur(radius: 30)
                    .offset(x: 80, y: -40)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: ALMAColor.heroStart.opacity(0.20), radius: 14, y: 6)
    }

    // MARK: - Add CTA

    private var addMemoryCTA: some View {
        Button { showAddSheet = true } label: {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(ALMAColor.accent.opacity(0.10))
                        .frame(width: 48, height: 48)
                    Image(systemName: "photo.badge.plus")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(ALMAColor.accent)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text("Agregar recuerdo")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(ALMAColor.accent)
                    Text("Foto, video o nota de voz")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(ALMAColor.textTer)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(ALMAColor.accent.opacity(0.4))
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(ALMAColor.accentSoft.opacity(0.5))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(ALMAColor.accent.opacity(0.15), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Memory Card
struct MemoryCardView: View {
    let memory: Memory

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topTrailing) {
                if memory.videoURL != nil {
                    ZStack {
                        Rectangle().fill(ALMAColor.surfaceDim).frame(height: 150)
                        Image(systemName: "play.rectangle.fill")
                            .font(.system(size: 40))
                            .foregroundStyle(ALMAColor.accent.opacity(0.6))
                    }
                    .frame(maxWidth: .infinity).clipped()
                }
                else if let photo = memory.photo {
                    Image(uiImage: photo).resizable().scaledToFill()
                        .frame(maxWidth: .infinity).frame(height: 150).clipped()
                }
                else {
                    Rectangle().fill(ALMAColor.accentSoft).frame(height: 150)
                        .overlay(Image(systemName: memory.hasVoiceNote ? "music.note" : "quote.bubble.fill")
                            .font(.system(size: 40)).foregroundStyle(ALMAColor.accent.opacity(0.4)))
                }
                
                if memory.hasVoiceNote {
                    HStack(spacing: 3) {
                        Image(systemName: "waveform").font(.system(size: 9, weight: .bold))
                        Text("Audio").font(.system(size: 9, weight: .bold))
                    }
                    .foregroundStyle(.white).padding(.horizontal, 8).padding(.vertical, 5)
                    .background(Capsule().fill(.black.opacity(0.5))).padding(8)
                }
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(memory.title).font(.system(size: 14, weight: .bold)).foregroundStyle(ALMAColor.text).lineLimit(2)
                if !memory.note.isEmpty {
                    Text(memory.note).font(.system(size: 12, weight: .medium)).foregroundStyle(ALMAColor.textTer).lineLimit(2)
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 10)
        }
        .background(ALMAColor.surface)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(ALMAColor.border, lineWidth: 1))
    }
}

// MARK: - Memory Detail View (CON MODO EDICIÓN + IA)
struct MemoryDetailView: View {
    let memory: Memory
    @Bindable var store: CaregiverStore
    @Environment(\.dismiss) private var dismiss
    
    @State private var isEditing = false
    @State private var editedTitle = ""
    @State private var editedNote = ""
    @State private var editedPhoto: UIImage?
    @State private var editedVideoURL: URL?
    @State private var editedLinkedFamilyMemberIDs: Set<UUID> = []
    @State private var isDetectingFaces = false
    
    @State private var photoItem: PhotosPickerItem?
    @State private var showCamera = false
    @State private var showVideoCamera = false
    @State private var audioPlayer = AudioRecorderManager()

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    mediaSection
                    
                    VStack(spacing: 16) {
                        textSection.padding(.top, 20)

                        VStack(alignment: .leading, spacing: 0) {
                            if isEditing || !audioPlayer.hasRecording {
                                VoiceRecorderView(recorder: audioPlayer, label: "Narración o Canción", hint: audioPlayer.hasRecording ? "Re-graba o importa." : "Graba un audio.")
                            } else {
                                audioPlaybackSection
                            }
                        }
                        .padding(18)
                        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(ALMAColor.surface))
                        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(ALMAColor.border, lineWidth: 1))

                        if !isEditing {
                            Button(role: .destructive) { store.removeMemory(memory); dismiss() } label: {
                                HStack(spacing: 8) { Image(systemName: "trash"); Text("Eliminar recuerdo") }
                                    .font(.system(size: 15, weight: .semibold)).foregroundStyle(.red).frame(maxWidth: .infinity).padding(.vertical, 14)
                                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(.red.opacity(0.06)))
                            }
                            .padding(.top, 8)
                        }
                    }
                    .padding(.horizontal, 20).padding(.bottom, 32)
                }
            }
            .background(ALMAColor.bg.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline).toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").font(.system(size: 14, weight: .bold)).foregroundStyle(ALMAColor.textSec)
                            .padding(8).background(Circle().fill(ALMAColor.surface.opacity(0.9)))
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button { if isEditing { saveEdits() } else { startEditing() } } label: {
                        Text(isEditing ? "Guardar" : "Editar").font(.system(size: 15, weight: .bold))
                            .foregroundStyle(isEditing ? .white : ALMAColor.accent)
                            .padding(.horizontal, 16).padding(.vertical, 8)
                            .background(Capsule().fill(isEditing ? ALMAColor.accent : ALMAColor.accentSoft))
                    }
                }
            }
            .onAppear { if let url = memory.voiceNoteURL { audioPlayer.loadFromURL(url) } }
            .onChange(of: photoItem) { _, v in Task { await loadMedia(from: v) } }
            .fullScreenCover(isPresented: $showCamera) { CameraView(image: $editedPhoto).ignoresSafeArea() }
            .fullScreenCover(isPresented: $showVideoCamera) { VideoRecordingView(videoURL: $editedVideoURL).ignoresSafeArea() }
            .onChange(of: editedPhoto) { _, newVal in if newVal != nil { editedVideoURL = nil } }
            .onChange(of: editedVideoURL) { _, newVal in if newVal != nil { editedPhoto = nil } }
        }
    }
    
    @ViewBuilder
    private var mediaSection: some View {
        VStack(spacing: 0) {
            let currentVideo = isEditing ? editedVideoURL : memory.videoURL
            let currentPhoto = isEditing ? editedPhoto : memory.photo
            
            if let videoURL = currentVideo {
                VideoPlayer(player: AVPlayer(url: videoURL))
                    .frame(height: 280).frame(maxWidth: .infinity)
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: 24, bottomTrailingRadius: 24, topTrailingRadius: 0, style: .continuous))
            } else if let photo = currentPhoto {
                Image(uiImage: photo).resizable().scaledToFit().frame(maxWidth: .infinity)
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: 24, bottomTrailingRadius: 24, topTrailingRadius: 0, style: .continuous))
                
                if isEditing && isDetectingFaces {
                    HStack(spacing: 6) {
                        ProgressView().controlSize(.small).tint(ALMAColor.accent)
                        Text("ALMA Sentinel analizando rostros...").font(.system(size: 13, weight: .semibold)).foregroundStyle(ALMAColor.accent)
                    }.padding(.top, 8)
                }
            }
            
            if isEditing {
                HStack(spacing: 10) {
                    Button { showCamera = true } label: { MediaButton(icon: "camera.fill", label: "Foto") }
                    Button { showVideoCamera = true } label: { MediaButton(icon: "video.fill", label: "Video") }
                    PhotosPicker(selection: $photoItem, matching: .any(of: [.images, .videos])) {
                        MediaButton(icon: "photo.on.rectangle", label: "Galería")
                    }
                }.padding(.horizontal, 20).padding(.top, 16)
            }
        }
    }
    
    @ViewBuilder
    private var textSection: some View {
        VStack(spacing: 8) {
            if isEditing {
                TextField("Título del recuerdo", text: $editedTitle)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center).foregroundStyle(ALMAColor.text)
                
                TextField("Descripción o nota (Opcional)", text: $editedNote)
                    .font(.system(size: 16, weight: .medium))
                    .multilineTextAlignment(.center).foregroundStyle(ALMAColor.textSec)
                
                if !store.familyMembers.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("¿Quiénes aparecen aquí?").font(.system(size: 14, weight: .semibold)).foregroundStyle(ALMAColor.textSec).padding(.top, 10)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                Button { editedLinkedFamilyMemberIDs.removeAll() } label: {
                                    VStack(spacing: 6) {
                                        ZStack {
                                            Circle().fill(editedLinkedFamilyMemberIDs.isEmpty ? ALMAColor.accent : ALMAColor.surfaceDim).frame(width: 52, height: 52)
                                            Image(systemName: "person.slash").font(.system(size: 18, weight: .bold)).foregroundStyle(editedLinkedFamilyMemberIDs.isEmpty ? .white : ALMAColor.textTer)
                                        }
                                        Text("Ninguno").font(.system(size: 11, weight: .semibold)).foregroundStyle(editedLinkedFamilyMemberIDs.isEmpty ? ALMAColor.accent : ALMAColor.textTer)
                                    }
                                }.buttonStyle(.plain)

                                ForEach(store.familyMembers) { member in
                                    let isSelected = editedLinkedFamilyMemberIDs.contains(member.id)
                                    Button {
                                        if isSelected { editedLinkedFamilyMemberIDs.remove(member.id) }
                                        else { editedLinkedFamilyMemberIDs.insert(member.id) }
                                    } label: {
                                        VStack(spacing: 6) {
                                            ZStack {
                                                Image(uiImage: member.photo ?? UIImage()).resizable().scaledToFill().frame(width: 52, height: 52).clipShape(Circle())
                                                if isSelected { Circle().stroke(ALMAColor.accent, lineWidth: 3).frame(width: 56, height: 56) }
                                            }
                                            Text(member.name).font(.system(size: 11, weight: .semibold)).foregroundStyle(isSelected ? ALMAColor.accent : ALMAColor.text).lineLimit(1)
                                        }.frame(width: 64)
                                    }.buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
            } else {
                Text(memory.title).font(.system(size: 26, weight: .bold, design: .rounded)).foregroundStyle(ALMAColor.text).multilineTextAlignment(.center)
                if !memory.note.isEmpty {
                    Text(memory.note).font(.system(size: 16, weight: .medium)).foregroundStyle(ALMAColor.textSec).multilineTextAlignment(.center).lineSpacing(3)
                }

                if !memory.linkedFamilyMemberIDs.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(memory.linkedFamilyMemberIDs, id: \.self) { memberID in
                                if let member = store.familyMembers.first(where: { $0.id == memberID }) {
                                    HStack(spacing: 10) {
                                        Image(uiImage: member.photo ?? UIImage()).resizable().scaledToFill().frame(width: 32, height: 32).clipShape(Circle())
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text("Aparece").font(.system(size: 11, weight: .medium)).foregroundStyle(ALMAColor.textTer)
                                            Text(member.name).font(.system(size: 14, weight: .bold)).foregroundStyle(ALMAColor.text)
                                        }
                                    }
                                    .padding(.horizontal, 14).padding(.vertical, 8).background(Capsule().fill(ALMAColor.surfaceDim)).padding(.top, 6)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    
    private var audioPlaybackSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Narración / Canción", systemImage: "waveform").font(.system(size: 15, weight: .bold)).foregroundStyle(ALMAColor.text)
            HStack(spacing: 12) {
                Button { audioPlayer.isPlaying ? audioPlayer.stopPlaying() : audioPlayer.play() } label: {
                    ZStack {
                        Circle().fill(ALMAColor.accent).frame(width: 48, height: 48)
                        Image(systemName: audioPlayer.isPlaying ? "stop.fill" : "play.fill").font(.system(size: 18, weight: .bold)).foregroundStyle(.white)
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(ALMAColor.accent.opacity(0.15))
                            Capsule().fill(ALMAColor.accent).frame(width: max(0, geo.size.width * audioPlayer.playbackProgress))
                        }
                    }.frame(height: 5).clipShape(Capsule())
                    HStack {
                        Text(audioPlayer.isPlaying ? audioPlayer.formattedPlayback : "Escuchar").font(.system(size: 13, weight: .medium)).foregroundStyle(ALMAColor.textSec)
                        Spacer()
                        Text(audioPlayer.formattedDuration).font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundStyle(ALMAColor.textTer).monospacedDigit()
                    }
                }
            }
        }
    }

    private func startEditing() {
        editedTitle = memory.title; editedNote = memory.note
        editedPhoto = memory.photo; editedVideoURL = memory.videoURL
        editedLinkedFamilyMemberIDs = Set(memory.linkedFamilyMemberIDs)
        isEditing = true
    }
    
    private func saveEdits() {
        var m = memory
        m.title = editedTitle.trimmed; m.note = editedNote.trimmed
        m.photo = editedPhoto; m.videoURL = editedVideoURL
        m.linkedFamilyMemberIDs = Array(editedLinkedFamilyMemberIDs)
        if let url = audioPlayer.recordingURL, url != memory.voiceNoteURL { m.voiceNoteURL = url }
        store.updateMemory(m); isEditing = false
    }
    
    private func loadMedia(from item: PhotosPickerItem?) async {
        guard let item else { return }
        if let movie = try? await item.loadTransferable(type: MovieFile.self) {
            await MainActor.run { self.editedVideoURL = movie.url; self.editedPhoto = nil }
            return
        }
        if let data = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: data) {
            await MainActor.run { self.editedPhoto = img.croppedTo916(); self.editedVideoURL = nil; self.isDetectingFaces = true }
            let matches = await ALMAFaceRecognizer.shared.findMatchingFamilyMembers(in: img, familyMembers: store.familyMembers)
            await MainActor.run {
                for id in matches { self.editedLinkedFamilyMemberIDs.insert(id) }
                self.isDetectingFaces = false
            }
        }
    }
}

// MARK: - Add Memory Sheet (CON AUTO-DETECCIÓN)
struct AddMemorySheet: View {
    @Bindable var store: CaregiverStore
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""; @State private var note = ""
    @State private var photo: UIImage?; @State private var videoURL: URL?
    @State private var photoItem: PhotosPickerItem?
    @State private var showCamera = false; @State private var showVideoCamera = false
    @State private var voiceRecorder = AudioRecorderManager()
    @State private var linkedFamilyMemberIDs: Set<UUID> = []
    @State private var isDetectingFaces = false
    @FocusState private var focused: String?
    
    private var canSave: Bool { !title.trimmed.isEmpty && (photo != nil || videoURL != nil || voiceRecorder.hasRecording) }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    VStack(spacing: 14) {
                        if let videoURL {
                            VideoPlayer(player: AVPlayer(url: videoURL)).frame(height: 280).frame(maxWidth: .infinity).clipShape(RoundedRectangle(cornerRadius: 20))
                        } else if let photo {
                            Image(uiImage: photo).resizable().scaledToFit().frame(maxWidth: .infinity).frame(maxHeight: 280).clipShape(RoundedRectangle(cornerRadius: 20))
                            if isDetectingFaces {
                                HStack(spacing: 6) {
                                    ProgressView().controlSize(.small).tint(ALMAColor.accent)
                                    Text("ALMA Sentinel analizando rostros...").font(.system(size: 13, weight: .semibold)).foregroundStyle(ALMAColor.accent)
                                }.padding(.top, 4)
                            }
                        }
                        
                        HStack(spacing: 10) {
                            Button { showCamera = true } label: { MediaButton(icon: "camera.fill", label: "Foto") }
                            Button { showVideoCamera = true } label: { MediaButton(icon: "video.fill", label: "Video") }
                        }
                        PhotosPicker(selection: $photoItem, matching: .any(of: [.images, .videos])) { MediaButton(icon: "photo.on.rectangle", label: "Galería completa") }
                    }
                    
                    SectionContainer {
                        VStack(spacing: 16) {
                            ALMAField(title: "Título", placeholder: "Ej. Boda 1978", text: $title).focused($focused, equals: "title")
                            EmpathyTextEditor(title: "Descripción", text: $note, placeholder: "Describe el momento", context: .memory, height: 100).focused($focused, equals: "note")
                            
                            if !store.familyMembers.isEmpty {
                                VStack(alignment: .leading, spacing: 10) {
                                    Text("¿Quiénes aparecen aquí?").font(.system(size: 14, weight: .semibold)).foregroundStyle(ALMAColor.textSec)
                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack(spacing: 10) {
                                            Button { linkedFamilyMemberIDs.removeAll() } label: {
                                                VStack(spacing: 6) {
                                                    ZStack {
                                                        Circle().fill(linkedFamilyMemberIDs.isEmpty ? ALMAColor.accent : ALMAColor.surfaceDim).frame(width: 52, height: 52)
                                                        Image(systemName: "person.slash").font(.system(size: 18, weight: .bold)).foregroundStyle(linkedFamilyMemberIDs.isEmpty ? .white : ALMAColor.textTer)
                                                    }
                                                    Text("Ninguno").font(.system(size: 11, weight: .semibold)).foregroundStyle(linkedFamilyMemberIDs.isEmpty ? ALMAColor.accent : ALMAColor.textTer)
                                                }
                                            }.buttonStyle(.plain)

                                            ForEach(store.familyMembers) { member in
                                                let isSelected = linkedFamilyMemberIDs.contains(member.id)
                                                Button {
                                                    if isSelected { linkedFamilyMemberIDs.remove(member.id) }
                                                    else { linkedFamilyMemberIDs.insert(member.id) }
                                                } label: {
                                                    VStack(spacing: 6) {
                                                        ZStack {
                                                            Image(uiImage: member.photo ?? UIImage()).resizable().scaledToFill().frame(width: 52, height: 52).clipShape(Circle())
                                                            if isSelected { Circle().stroke(ALMAColor.accent, lineWidth: 3).frame(width: 56, height: 56) }
                                                        }
                                                        Text(member.name).font(.system(size: 11, weight: .semibold)).foregroundStyle(isSelected ? ALMAColor.accent : ALMAColor.text).lineLimit(1)
                                                    }.frame(width: 64)
                                                }.buttonStyle(.plain)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    SectionContainer { VoiceRecorderView(recorder: voiceRecorder, label: "Narración o Canción", hint: "Graba la historia.") }
                }.padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 32)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(ALMAColor.bg.ignoresSafeArea()).navigationTitle("Nuevo recuerdo")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Guardar") { save() }.font(.system(size: 16, weight: .bold)).disabled(!canSave) }
                ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Listo") { dismissKeyboard() }.font(.system(size: 16, weight: .bold)).foregroundStyle(ALMAColor.accent) }
            }
            .ignoresSafeArea(.keyboard)
            .onChange(of: photoItem) { _, v in Task { await loadMedia(from: v) } }
            .fullScreenCover(isPresented: $showCamera) { CameraView(image: $photo).ignoresSafeArea() }
            .fullScreenCover(isPresented: $showVideoCamera) { VideoRecordingView(videoURL: $videoURL).ignoresSafeArea() }
            .onChange(of: photo) { _, newVal in if newVal != nil { videoURL = nil } }
            .onChange(of: videoURL) { _, newVal in if newVal != nil { photo = nil } }
        }
    }
    
    private func save() {
        store.addMemory(Memory(title: title.trimmed, note: note.trimmed, photo: photo, videoURL: videoURL, voiceNoteURL: voiceRecorder.recordingURL, voiceNoteDuration: voiceRecorder.duration, linkedFamilyMemberIDs: Array(linkedFamilyMemberIDs)))
        dismiss()
    }
    
    private func loadMedia(from item: PhotosPickerItem?) async {
        guard let item else { return }
        if let movie = try? await item.loadTransferable(type: MovieFile.self) {
            await MainActor.run { self.videoURL = movie.url; self.photo = nil }
            return
        }
        if let data = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: data) {
            await MainActor.run { self.photo = img.croppedTo916(); self.videoURL = nil; self.isDetectingFaces = true }
            let matches = await ALMAFaceRecognizer.shared.findMatchingFamilyMembers(in: img, familyMembers: store.familyMembers)
            await MainActor.run {
                for id in matches { self.linkedFamilyMemberIDs.insert(id) }
                self.isDetectingFaces = false
            }
        }
    }
}
