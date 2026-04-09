//
//  RoutinesView.swift
//  ALMA
//

import SwiftUI
import PhotosUI
import AVKit
import UniformTypeIdentifiers

struct RoutinesView: View {
    @Bindable var store: CaregiverStore
    @State private var showAddSheet = false
    @State private var selectedRoutine: Routine?

    var body: some View {
        NavigationStack {
            ZStack {
                ALMAColor.bg.ignoresSafeArea()
                if store.routines.isEmpty { emptyState } else { routinesContent }
            }
            .navigationTitle("Rutinas")
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(ALMAColor.bg, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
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
            .sheet(isPresented: $showAddSheet) { AddRoutineSheet(store: store) }
            .sheet(item: $selectedRoutine) { r in RoutineDetailView(routine: r, store: store) }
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
                Image(systemName: "clock.fill")
                    .font(.system(size: 42, weight: .medium))
                    .foregroundStyle(ALMAColor.accent.opacity(0.45))
            }
            .padding(.bottom, 28)

            VStack(spacing: 10) {
                Text("Sin rutinas aún")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(ALMAColor.text)
                Text("Los recordatorios guían al paciente\ndurante el día con fotos y mensajes\nconcretos y cariñosos.")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(ALMAColor.textSec)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
            }
            .padding(.bottom, 32)

            Button { showAddSheet = true } label: {
                HStack(spacing: 8) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 15, weight: .bold))
                    Text("Crear rutina")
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

    // MARK: - Routines Content

    private var routinesContent: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 24) {
                routinesBanner

                VStack(spacing: 14) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("RUTINAS CONFIGURADAS")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(ALMAColor.textTer)
                            .tracking(0.8)
                        Spacer()
                        Text("\(store.activeRoutinesCount) de \(store.routines.count) activas")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(ALMAColor.accent.opacity(0.7))
                    }

                    LazyVStack(spacing: 12) {
                        ForEach(store.routines) { routine in
                            Button { selectedRoutine = routine } label: {
                                RoutineCard(routine: routine) { store.toggleRoutine(routine) } onDelete: { withAnimation { store.removeRoutine(routine) } }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                addRoutineCTA
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 40)
        }
    }

    // MARK: - Routines Banner

    private var routinesBanner: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(.white.opacity(0.2))
                    .frame(width: 50, height: 50)
                Image(systemName: "clock.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.95))
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("Rutinas del día")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("Los recordatorios se muestran al paciente en el momento exacto que los configuraste.")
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

    private var addRoutineCTA: some View {
        Button { showAddSheet = true } label: {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(ALMAColor.accent.opacity(0.10))
                        .frame(width: 48, height: 48)
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(ALMAColor.accent)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text("Nueva rutina")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(ALMAColor.accent)
                    Text("Hora, mensaje e instrucción visual")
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

struct RoutineCard: View {
    let routine: Routine
    let onToggle: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            VStack(spacing: 2) {
                Text(routine.formattedTime).font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(routine.isActive ? ALMAColor.accent : ALMAColor.textTer).monospacedDigit()
                Text(routine.weekdays.count == 7 ? "Diario" : "\(routine.weekdays.count)d")
                    .font(.system(size: 10, weight: .bold)).foregroundStyle(ALMAColor.textTer).textCase(.uppercase)
            }.frame(width: 70)

            if routine.videoURL != nil {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous).fill(ALMAColor.accentSoft)
                    Image(systemName: "play.rectangle.fill").font(.system(size: 22)).foregroundStyle(ALMAColor.accent)
                }.frame(width: 52, height: 52)
            } else if let photo = routine.photo {
                Image(uiImage: photo).resizable().scaledToFill()
                    .frame(width: 52, height: 52).clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous).fill(ALMAColor.surfaceDim)
                    Image(systemName: "bell.fill").font(.system(size: 20)).foregroundStyle(ALMAColor.textTer)
                }.frame(width: 52, height: 52)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(routine.title).font(.system(size: 15, weight: .bold)).foregroundStyle(routine.isActive ? ALMAColor.text : ALMAColor.textTer)
                Text(routine.message).font(.system(size: 13, weight: .medium)).foregroundStyle(ALMAColor.textSec).lineLimit(2)
            }

            Spacer(minLength: 4)

            Toggle("", isOn: Binding(get: { routine.isActive }, set: { _ in onToggle() }))
                .toggleStyle(SwitchToggleStyle(tint: ALMAColor.accent)).labelsHidden().fixedSize()
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(ALMAColor.surface))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(ALMAColor.border, lineWidth: 1))
        .opacity(routine.isActive ? 1 : 0.65)
        .contextMenu { Button(role: .destructive) { onDelete() } label: { Label("Eliminar", systemImage: "trash") } }
    }
}

// MARK: - Routine Detail (editable)

struct RoutineDetailView: View {
    let routine: Routine
    @Bindable var store: CaregiverStore
    @Environment(\.dismiss) private var dismiss

    @State private var title: String = ""
    @State private var message: String = ""
    @State private var time: Date = .now
    @State private var weekdays: Set<Int> = Set(1...7)
    @State private var isActive: Bool = true
    @State private var photo: UIImage? = nil
    @State private var videoURL: URL? = nil

    @State private var photoItem: PhotosPickerItem?
    @State private var showCamera = false
    @State private var showVideoCamera = false
    @FocusState private var focused: String?

    private var canSave: Bool { !title.trimmed.isEmpty && !message.trimmed.isEmpty }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    SectionContainer {
                        VStack(spacing: 16) {
                            ALMAField(title: "Nombre", placeholder: "Ej. Medicina de la mañana", text: $title)
                                .focused($focused, equals: "title")

                            EmpathyTextEditor(
                                title: "Mensaje para el paciente",
                                text: $message,
                                placeholder: "Ej. Tómate la pastilla para la presión.",
                                context: .routine,
                                height: 100
                            )

                            VStack(alignment: .leading, spacing: 8) {
                                Text("Hora").font(.system(size: 14, weight: .semibold)).foregroundStyle(ALMAColor.textSec)
                                DatePicker("", selection: $time, displayedComponents: .hourAndMinute)
                                    .labelsHidden().datePickerStyle(.wheel).frame(height: 120)
                            }

                            WeekdayPicker(selected: $weekdays)

                            HStack {
                                Text("Activa").font(.system(size: 14, weight: .semibold)).foregroundStyle(ALMAColor.textSec)
                                Spacer()
                                Toggle("", isOn: $isActive)
                                    .toggleStyle(SwitchToggleStyle(tint: ALMAColor.accent)).labelsHidden()
                            }
                        }
                    }

                    SectionContainer {
                        VStack(alignment: .leading, spacing: 14) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Instrucción visual").font(.system(size: 16, weight: .bold)).foregroundStyle(ALMAColor.text)
                                Text("Foto o video mostrando la instrucción.").font(.system(size: 13, weight: .medium)).foregroundStyle(ALMAColor.textTer)
                            }

                            if let videoURL {
                                ZStack(alignment: .topTrailing) {
                                    VideoPlayer(player: AVPlayer(url: videoURL))
                                        .frame(height: 200).frame(maxWidth: .infinity)
                                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                    removeMediaButton { self.videoURL = nil }
                                }
                            } else if let photo {
                                ZStack(alignment: .topTrailing) {
                                    Image(uiImage: photo).resizable().scaledToFit()
                                        .frame(maxWidth: .infinity).frame(maxHeight: 200)
                                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                    removeMediaButton { self.photo = nil }
                                }
                            }

                            HStack(spacing: 10) {
                                Button { showCamera = true } label: { MediaButton(icon: "camera.fill", label: "Foto") }
                                Button { showVideoCamera = true } label: { MediaButton(icon: "video.fill", label: "Video") }
                            }
                            PhotosPicker(selection: $photoItem, matching: .any(of: [.images, .videos])) {
                                MediaButton(icon: "photo.on.rectangle", label: "Galería completa")
                            }
                        }
                    }

                    Button(role: .destructive) { store.removeRoutine(routine); dismiss() } label: {
                        HStack(spacing: 8) { Image(systemName: "trash"); Text("Eliminar rutina") }
                            .font(.system(size: 15, weight: .semibold)).foregroundStyle(.red)
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(.red.opacity(0.06)))
                    }
                }
                .padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 32)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(ALMAColor.bg.ignoresSafeArea())
            .navigationTitle("Editar rutina").navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(ALMAColor.bg, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") { save() }
                        .font(.system(size: 16, weight: .bold)).disabled(!canSave)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Listo") { dismissKeyboard() }
                        .font(.system(size: 16, weight: .bold)).foregroundStyle(ALMAColor.accent)
                }
            }
            .ignoresSafeArea(.keyboard)
            .onAppear { populate() }
            .onChange(of: photoItem) { _, v in Task { await loadMedia(from: v) } }
            .fullScreenCover(isPresented: $showCamera) { CameraView(image: $photo).ignoresSafeArea() }
            .fullScreenCover(isPresented: $showVideoCamera) { VideoRecordingView(videoURL: $videoURL).ignoresSafeArea() }
        }
    }

    private func removeMediaButton(action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: "xmark.circle.fill")
                .font(.system(size: 22)).foregroundStyle(.white)
                .shadow(radius: 3)
        }
        .padding(8)
    }

    private func populate() {
        title    = routine.title
        message  = routine.message
        time     = routine.time
        weekdays = routine.weekdays
        isActive = routine.isActive
        photo    = routine.photo
        videoURL = routine.videoURL
    }

    private func save() {
        var updated = routine
        updated.title    = title.trimmed
        updated.message  = message.trimmed
        updated.time     = time
        updated.weekdays = weekdays
        updated.isActive = isActive
        updated.photo    = photo
        updated.videoURL = videoURL
        store.updateRoutine(updated)
        dismiss()
    }

    private func loadMedia(from item: PhotosPickerItem?) async {
        guard let item else { return }
        if let movie = try? await item.loadTransferable(type: MovieFile.self) {
            await MainActor.run { videoURL = movie.url; photo = nil }
            return
        }
        if let data = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: data) {
            await MainActor.run { photo = img; videoURL = nil }
        }
    }
}

// MARK: - Add Routine Sheet

struct AddRoutineSheet: View {
    @Bindable var store: CaregiverStore
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""; @State private var message = ""
    @State private var time = Calendar.current.date(bySettingHour: 8, minute: 0, second: 0, of: .now) ?? .now
    @State private var weekdays: Set<Int> = Set(1...7)
    
    // Media States
    @State private var photo: UIImage?
    @State private var videoURL: URL?
    
    @State private var photoItem: PhotosPickerItem?
    @State private var showCamera = false
    @State private var showVideoCamera = false
    @FocusState private var focused: String?
    
    private var canSave: Bool { !title.trimmed.isEmpty && !message.trimmed.isEmpty }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    SectionContainer {
                        VStack(spacing: 16) {
                            ALMAField(title: "Nombre", placeholder: "Ej. Medicina de la mañana", text: $title).focused($focused, equals: "title")
                            
                            EmpathyTextEditor(
                                title: "Mensaje para el paciente",
                                text: $message,
                                placeholder: "Ej. Tómate la pastilla para la presión ya.",
                                context: .routine,
                                height: 100
                            )
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Hora").font(.system(size: 14, weight: .semibold)).foregroundStyle(ALMAColor.textSec)
                                DatePicker("", selection: $time, displayedComponents: .hourAndMinute).labelsHidden().datePickerStyle(.wheel).frame(height: 120)
                            }
                            WeekdayPicker(selected: $weekdays)
                        }
                    }
                    SectionContainer {
                        VStack(alignment: .leading, spacing: 14) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Instrucción visual").font(.system(size: 16, weight: .bold)).foregroundStyle(ALMAColor.text)
                                Text("Foto o video mostrando la instrucción.").font(.system(size: 13, weight: .medium)).foregroundStyle(ALMAColor.textTer)
                            }
                            
                            // Visualizador dinámico
                            if let videoURL {
                                VideoPlayer(player: AVPlayer(url: videoURL))
                                    .frame(height: 200).frame(maxWidth: .infinity)
                                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            } else if let photo {
                                Image(uiImage: photo).resizable().scaledToFit().frame(maxWidth: .infinity).frame(maxHeight: 200)
                                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            }
                            
                            HStack(spacing: 10) {
                                Button { showCamera = true } label: { MediaButton(icon: "camera.fill", label: "Foto") }
                                Button { showVideoCamera = true } label: { MediaButton(icon: "video.fill", label: "Video") }
                            }
                            PhotosPicker(selection: $photoItem, matching: .any(of: [.images, .videos])) { MediaButton(icon: "photo.on.rectangle", label: "Galería completa") }
                        }
                    }
                }
                .padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 32)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(ALMAColor.bg.ignoresSafeArea()).navigationTitle("Nueva rutina").navigationBarTitleDisplayMode(.inline).toolbarBackground(ALMAColor.bg, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Guardar") { save() }.font(.system(size: 16, weight: .bold)).disabled(!canSave) }
                ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Listo") { dismissKeyboard() }.font(.system(size: 16, weight: .bold)).foregroundStyle(ALMAColor.accent) }
            }
            .ignoresSafeArea(.keyboard)
            .onChange(of: photoItem) { _, v in Task { await loadMedia(from: v) } }
            .fullScreenCover(isPresented: $showCamera) { CameraView(image: $photo).ignoresSafeArea() }
            .fullScreenCover(isPresented: $showVideoCamera) { VideoRecordingView(videoURL: $videoURL).ignoresSafeArea() }
        }
    }
    
    private func save() {
        store.addRoutine(Routine(title: title.trimmed, message: message.trimmed, time: time, weekdays: weekdays, photo: photo, videoURL: videoURL))
        dismiss()
    }
    
    private func loadMedia(from item: PhotosPickerItem?) async {
        guard let item else { return }
        
        // Intentar extraer como Video primero
        if let movie = try? await item.loadTransferable(type: MovieFile.self) {
            await MainActor.run {
                self.videoURL = movie.url
                self.photo = nil
            }
            return
        }
        
        // Si no es video, intentamos como Foto
        if let data = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: data) {
            await MainActor.run { self.photo = img; self.videoURL = nil }
        }
    }
}

// MARK: - Weekday Picker

struct WeekdayPicker: View {
    @Binding var selected: Set<Int>

    // Calendar weekday order: 2=Lun 3=Mar 4=Mié 5=Jue 6=Vie 7=Sáb 1=Dom
    private let order: [Int] = [2, 3, 4, 5, 6, 7, 1]
    private let labels: [Int: String] = [1: "D", 2: "L", 3: "M", 4: "X", 5: "J", 6: "V", 7: "S"]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Días").font(.system(size: 14, weight: .semibold)).foregroundStyle(ALMAColor.textSec)
            HStack(spacing: 6) {
                ForEach(order, id: \.self) { wd in
                    let on = selected.contains(wd)
                    Button {
                        if on, selected.count > 1 { selected.remove(wd) }
                        else if !on { selected.insert(wd) }
                    } label: {
                        Text(labels[wd] ?? "")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(on ? .white : ALMAColor.textSec)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(on ? ALMAColor.accent : ALMAColor.surfaceDim)
                            )
                    }
                    .buttonStyle(.plain)
                    .animation(.easeInOut(duration: 0.15), value: on)
                }
            }
        }
    }
}

// MARK: - Video Helpers Mágicos (Blindados contra sobreescritura)

/// Permite cargar videos de la galería moviendo el archivo temporal a una ruta única y segura.
struct MovieFile: Transferable {
    let url: URL
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { movie in
            SentTransferredFile(movie.url)
        } importing: { received in
            // ¡MAGIA! Creamos un nombre de archivo único con UUID
            let uniqueFilename = UUID().uuidString + "_" + received.file.lastPathComponent
            let copy = FileManager.default.temporaryDirectory.appendingPathComponent(uniqueFilename)
            
            try? FileManager.default.removeItem(at: copy)
            try? FileManager.default.copyItem(at: received.file, to: copy)
            return Self.init(url: copy)
        }
    }
}

/// Cámara nativa de iOS configurada exclusivamente para grabar Video de forma segura.
struct VideoRecordingView: UIViewControllerRepresentable {
    @Binding var videoURL: URL?
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.mediaTypes = [UTType.movie.identifier]
        picker.cameraCaptureMode = .video
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: VideoRecordingView
        init(_ parent: VideoRecordingView) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let originalURL = info[.mediaURL] as? URL {
                // ¡MAGIA! Guardamos el video de la cámara con un nombre único
                let uniqueFilename = UUID().uuidString + "_" + originalURL.lastPathComponent
                let copyURL = FileManager.default.temporaryDirectory.appendingPathComponent(uniqueFilename)
                
                try? FileManager.default.removeItem(at: copyURL)
                try? FileManager.default.copyItem(at: originalURL, to: copyURL)
                
                parent.videoURL = copyURL
            }
            parent.dismiss()
        }
        
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
