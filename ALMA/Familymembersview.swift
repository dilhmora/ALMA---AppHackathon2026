//
//  FamilyMembersView.swift
//  ALMA
//

import SwiftUI
import PhotosUI

struct FamilyMembersView: View {
    @Bindable var store: CaregiverStore
    @State private var showAddSheet = false
    @State private var selectedMember: FamilyMember?
    @State private var showEditPatient = false
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        NavigationStack {
            ZStack {
                ALMAColor.bg.ignoresSafeArea()
                mainScrollView
            }
            .navigationTitle("Familiares")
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
            .sheet(isPresented: $showAddSheet) { AddFamilyMemberSheet(store: store) }
            .sheet(item: $selectedMember) { m in FamilyMemberDetailView(member: m, store: store) }
            .sheet(isPresented: $showEditPatient) { EditPatientSheet(store: store) }
        }
    }

    // MARK: - Scroll principal (siempre visible con tarjeta del paciente)

    private var mainScrollView: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 24) {
                circleBanner

                // ── Tarjeta del paciente ──────────────────────────
                VStack(spacing: 10) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("PACIENTE")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(ALMAColor.textTer)
                            .tracking(0.8)
                        Spacer()
                        Button { showEditPatient = true } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "pencil")
                                    .font(.system(size: 11, weight: .bold))
                                Text("Editar")
                                    .font(.system(size: 12, weight: .semibold))
                            }
                            .foregroundStyle(ALMAColor.accent)
                        }
                        .buttonStyle(.plain)
                    }

                    PatientCard(draft: store.draft) { showEditPatient = true }
                }

                // ── Familiares ────────────────────────────────────
                if store.familyMembers.isEmpty {
                    familyEmptyInline
                } else {
                    familyGrid
                }

                addFamiliarCTA
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 40)
        }
    }

    // MARK: - Empty inline (sin Spacers, dentro del scroll)

    private var familyEmptyInline: some View {
        VStack(spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                Text("CÍRCULO DE CONFIANZA")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(ALMAColor.textTer)
                    .tracking(0.8)
                Spacer()
            }

            VStack(spacing: 10) {
                ZStack {
                    Circle().fill(ALMAColor.accent.opacity(0.07)).frame(width: 80, height: 80)
                    Circle().fill(ALMAColor.accent.opacity(0.04)).frame(width: 56, height: 56)
                    Image(systemName: "person.2.fill")
                        .font(.system(size: 24, weight: .medium))
                        .foregroundStyle(ALMAColor.accent.opacity(0.45))
                }

                Text("El círculo está vacío")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(ALMAColor.text)

                Text("Agrega a las personas más cercanas.\nALMA las reconocerá y las presentará\ncuando el paciente las vea.")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(ALMAColor.textSec)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
            }
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(ALMAColor.surface))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(ALMAColor.border, lineWidth: 1))
        }
    }

    // MARK: - Grid de familiares

    private var gridColumns: [GridItem] {
        sizeClass == .regular
            ? [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)]
            : [GridItem(.flexible(), spacing: 16)]
    }

    private var familyGrid: some View {
        VStack(spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text("CÍRCULO DE CONFIANZA")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(ALMAColor.textTer)
                    .tracking(0.8)
                Spacer()
                Text("\(store.familyMembers.count) personas")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(ALMAColor.accent.opacity(0.7))
            }

            LazyVGrid(columns: gridColumns, spacing: 16) {
                ForEach(store.familyMembers) { member in
                    Button { selectedMember = member } label: {
                        FamilyVisualCard(member: member, memoriesCount: memoriesCount(for: member))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Circle Banner

    private var circleBanner: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(.white.opacity(0.2))
                    .frame(width: 50, height: 50)
                Image(systemName: "person.2.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.95))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Círculo de confianza")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                Text("Estas personas aparecen en el modo paciente cuando ALMA detecta sus rostros.")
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

    private var addFamiliarCTA: some View {
        Button { showAddSheet = true } label: {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(ALMAColor.accent.opacity(0.10))
                        .frame(width: 48, height: 48)
                    Image(systemName: "person.badge.plus")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(ALMAColor.accent)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("Añadir al círculo")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(ALMAColor.accent)
                    Text("Con foto y nota de voz")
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

    // MARK: - Helpers

    private func memoriesCount(for member: FamilyMember) -> Int {
        store.memories.filter { $0.linkedFamilyMemberIDs.contains(member.id) }.count
    }
}

// MARK: - Patient Card

struct PatientCard: View {
    let draft: CaregiverDraft
    var onEdit: () -> Void

    var body: some View {
        Button(action: onEdit) {
            Color.clear
                .aspectRatio(16/10, contentMode: .fit)
                .overlay {
                    ZStack {
                        if let photo = draft.profileImage {
                            Image(uiImage: photo)
                                .resizable()
                                .scaledToFill()
                        } else {
                            LinearGradient(
                                colors: [ALMAColor.heroStart.opacity(0.7), ALMAColor.heroEnd.opacity(0.5)],
                                startPoint: .topLeading, endPoint: .bottomTrailing
                            )
                            Image(systemName: "person.fill")
                                .font(.system(size: 44))
                                .foregroundStyle(.white.opacity(0.3))
                        }
                    }
                }
                .overlay(alignment: .topTrailing) {
                    HStack(spacing: 4) {
                        Image(systemName: "pencil")
                            .font(.system(size: 9, weight: .bold))
                        Text("Editar foto")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 9).padding(.vertical, 5)
                    .background(Capsule().fill(.black.opacity(0.45)))
                    .padding(10)
                }
                .overlay(alignment: .bottomLeading) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("PACIENTE".uppercased())
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white.opacity(0.75))
                            .tracking(1.2)
                        Text(draft.preferredName.trimmed.isEmpty ? "Sin nombre" : draft.preferredName.trimmed)
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        LinearGradient(
                            colors: [.clear, .black.opacity(0.2), .black.opacity(0.65)],
                            startPoint: .top, endPoint: .bottom
                        )
                    )
                }
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .shadow(color: .black.opacity(0.08), radius: 10, y: 5)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Edit Patient Sheet

struct EditPatientSheet: View {
    @Bindable var store: CaregiverStore
    @Environment(\.dismiss) private var dismiss

    @State private var name: String = ""
    @State private var photoItem: PhotosPickerItem?
    @State private var rawPhoto: UIImage?
    @State private var showCamera = false
    @State private var showCropper = false
    @State private var isProcessing = false
    @FocusState private var nameFocused: Bool

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    // Preview de foto
                    ZStack(alignment: .bottomTrailing) {
                        Group {
                            if let photo = store.draft.profileImage {
                                Image(uiImage: photo)
                                    .resizable()
                                    .scaledToFill()
                            } else {
                                LinearGradient(
                                    colors: [ALMAColor.heroStart.opacity(0.6), ALMAColor.heroEnd.opacity(0.4)],
                                    startPoint: .topLeading, endPoint: .bottomTrailing
                                )
                                .overlay(
                                    Image(systemName: "person.fill")
                                        .font(.system(size: 40))
                                        .foregroundStyle(.white.opacity(0.4))
                                )
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 220)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .clipped()

                        if store.draft.profileOriginalImage != nil {
                            Button { showCropper = true } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "crop")
                                    Text("Ajustar")
                                }
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10).padding(.vertical, 6)
                                .background(Capsule().fill(.black.opacity(0.5)))
                            }
                            .padding(12)
                        }
                    }

                    HStack(spacing: 10) {
                        PhotosPicker(selection: $photoItem, matching: .images) {
                            MediaButton(icon: "photo.on.rectangle", label: "Galería")
                        }
                        .buttonStyle(.plain)
                        Button { showCamera = true } label: {
                            MediaButton(icon: "camera.fill", label: "Cámara")
                        }
                    }

                    SectionContainer {
                        ALMAField(
                            title: "Nombre preferido",
                            placeholder: "Ej. Don Pepe",
                            text: $name,
                            capitalization: .words
                        )
                        .focused($nameFocused)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 32)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(ALMAColor.bg.ignoresSafeArea())
            .navigationTitle("Editar paciente")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(ALMAColor.bg, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") { save() }
                        .font(.system(size: 16, weight: .bold))
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Listo") { dismissKeyboard() }
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(ALMAColor.accent)
                }
            }
            .ignoresSafeArea(.keyboard)
            .onAppear { name = store.draft.preferredName }
            .onChange(of: photoItem) { _, v in Task { await loadPhoto(from: v) } }
            .onChange(of: rawPhoto) { _, nv in
                if nv != nil && !isProcessing {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { showCropper = true }
                }
            }
            .imageCropper(isPresented: $showCropper, image: store.draft.profileOriginalImage, aspectRatio: 16/10) { cropped in
                store.draft.profileImage = cropped
            }
            .fullScreenCover(isPresented: $showCamera) {
                CameraView(image: Binding(
                    get: { store.draft.profileOriginalImage },
                    set: { store.draft.profileOriginalImage = $0 }
                )).ignoresSafeArea()
            }
            .overlay {
                if isProcessing {
                    ZStack {
                        Color.black.opacity(0.3).ignoresSafeArea()
                        VStack(spacing: 16) {
                            ProgressView().tint(.white).scaleEffect(1.2)
                            Text("Preparando foto...")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(.white)
                        }
                        .padding(24)
                        .background(RoundedRectangle(cornerRadius: 16).fill(Color.black.opacity(0.8)))
                    }
                }
            }
        }
    }

    private func save() {
        store.draft.preferredName = name.trimmed
        dismiss()
    }

    private func loadPhoto(from item: PhotosPickerItem?) async {
        guard let item else { return }
        await MainActor.run { isProcessing = true }
        if let data = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: data) {
            await MainActor.run {
                rawPhoto = img.croppedTo916()
                store.draft.profileOriginalImage = img.croppedTo916()
                isProcessing = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { showCropper = true }
            }
        } else {
            await MainActor.run { isProcessing = false }
        }
    }
}

// MARK: - Visual Card

struct FamilyVisualCard: View {
    let member: FamilyMember
    let memoriesCount: Int

    var body: some View {
        Color.clear
            .aspectRatio(16/10, contentMode: .fit)
            .overlay {
                ZStack {
                    if let photo = member.photo {
                        Image(uiImage: photo).resizable().scaledToFill()
                    } else {
                        LinearGradient(colors: [Color.purple.opacity(0.15), Color.purple.opacity(0.08)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        Image(systemName: "person.fill").font(.system(size: 40)).foregroundStyle(Color.purple.opacity(0.25))
                    }
                }
            }
            .overlay(alignment: .topTrailing) {
                HStack(spacing: 6) {
                    if member.voiceNoteURL != nil { cardBadge(icon: "waveform", text: nil) }
                    if memoriesCount > 0 { cardBadge(icon: "photo.fill", text: "\(memoriesCount)") }
                }
                .padding(10)
            }
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(member.relationship.uppercased()).font(.system(size: 10, weight: .bold)).foregroundStyle(.white.opacity(0.75)).tracking(1.2)
                    Text(member.name).font(.system(size: 22, weight: .bold, design: .rounded)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.8)
                }
                .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                .background(LinearGradient(colors: [.clear, .black.opacity(0.2), .black.opacity(0.65)], startPoint: .top, endPoint: .bottom))
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: .black.opacity(0.08), radius: 10, y: 5)
    }

    private func cardBadge(icon: String, text: String?) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon).font(.system(size: 9, weight: .bold))
            if let text { Text(text).font(.system(size: 10, weight: .bold)) }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 8).padding(.vertical, 5)
        .background(Capsule().fill(.black.opacity(0.45)))
    }
}

// MARK: - Detail

struct FamilyMemberDetailView: View {
    let member: FamilyMember
    @Bindable var store: CaregiverStore
    @Environment(\.dismiss) private var dismiss
    @State private var editedName = ""
    @State private var editedRelationship = ""
    @State private var isEditing = false
    @State private var audioPlayer = AudioRecorderManager()
    @State private var editedPhoto: UIImage?
    @State private var editedOriginalPhoto: UIImage?
    @State private var photoItem: PhotosPickerItem?
    @State private var showCamera = false
    @State private var showCropper = false
    @State private var isProcessingPhoto = false

    private var linkedMemories: [Memory] {
        store.memories.filter { $0.linkedFamilyMemberIDs.contains(member.id) }
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    let displayPhoto = isEditing ? (editedPhoto ?? member.photo) : (member.originalPhoto ?? member.photo)
                    if let photo = displayPhoto {
                        ZStack(alignment: .bottomTrailing) {
                            Image(uiImage: photo).resizable().scaledToFit().frame(maxWidth: .infinity)
                                .clipShape(UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: 24, bottomTrailingRadius: 24, topTrailingRadius: 0, style: .continuous))
                            if isEditing && editedOriginalPhoto != nil {
                                Button { showCropper = true } label: {
                                    HStack(spacing: 4) { Image(systemName: "crop"); Text("Ajustar") }
                                        .font(.system(size: 12, weight: .bold)).foregroundStyle(.white)
                                        .padding(.horizontal, 10).padding(.vertical, 6)
                                        .background(Capsule().fill(.black.opacity(0.5)))
                                }.padding(12)
                            }
                        }
                    } else if isEditing {
                        ZStack {
                            LinearGradient(colors: [Color.purple.opacity(0.15), Color.purple.opacity(0.08)], startPoint: .topLeading, endPoint: .bottomTrailing)
                            Image(systemName: "person.fill").font(.system(size: 44)).foregroundStyle(Color.purple.opacity(0.25))
                        }
                        .frame(maxWidth: .infinity).frame(height: 200)
                        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: 24, bottomTrailingRadius: 24, topTrailingRadius: 0, style: .continuous))
                    }
                    if isEditing {
                        HStack(spacing: 10) {
                            PhotosPicker(selection: $photoItem, matching: .images) {
                                MediaButton(icon: "photo.on.rectangle", label: "Galería")
                            }
                            .buttonStyle(.plain)
                            Button { showCamera = true } label: {
                                MediaButton(icon: "camera.fill", label: "Cámara")
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 12)
                    }

                    VStack(spacing: 18) {
                        // Nombre
                        VStack(spacing: 6) {
                            if isEditing {
                                TextField("Nombre", text: $editedName).font(.system(size: 28, weight: .bold, design: .rounded))
                                    .multilineTextAlignment(.center).foregroundStyle(ALMAColor.text).textInputAutocapitalization(.words)
                                TextField("Relación", text: $editedRelationship).font(.system(size: 17, weight: .medium))
                                    .multilineTextAlignment(.center).foregroundStyle(ALMAColor.textSec).textInputAutocapitalization(.words)
                            } else {
                                Text(member.name).font(.system(size: 28, weight: .bold, design: .rounded)).foregroundStyle(ALMAColor.text)
                                Text(member.relationship).font(.system(size: 17, weight: .medium)).foregroundStyle(ALMAColor.textSec)
                            }
                        }
                        .padding(.top, 20)

                        // Stats
                        if !isEditing {
                            HStack(spacing: 10) {
                                familiarStat(icon: "photo.fill", value: "\(linkedMemories.count)", label: "Recuerdos")
                                familiarStat(icon: "waveform", value: member.voiceNoteURL != nil ? "Sí" : "No", label: "Audio")
                                familiarStat(icon: "calendar", value: member.dateAdded.formatted(.dateTime.day().month(.abbreviated)), label: "Desde")
                            }
                        }

                        // Audio
                        VStack(alignment: .leading, spacing: 0) {
                            if isEditing || !audioPlayer.hasRecording {
                                VoiceRecorderView(recorder: audioPlayer, label: "Nota de voz", hint: audioPlayer.hasRecording ? "Re-graba o importa." : "Graba un saludo.")
                            } else {
                                audioPlaybackSection
                            }
                        }
                        .padding(18)
                        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(ALMAColor.surface))
                        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(ALMAColor.border, lineWidth: 1))

                        // Recuerdos
                        if !linkedMemories.isEmpty && !isEditing {
                            linkedMemoriesSection
                        }

                        if !isEditing {
                            Button(role: .destructive) { store.removeFamilyMember(member); dismiss() } label: {
                                HStack(spacing: 8) { Image(systemName: "trash"); Text("Eliminar familiar") }
                                    .font(.system(size: 15, weight: .semibold)).foregroundStyle(.red).frame(maxWidth: .infinity).padding(.vertical, 14)
                                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(.red.opacity(0.06)))
                            }.padding(.top, 4)
                        }
                    }
                    .padding(.horizontal, 20).padding(.bottom, 32)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .background(ALMAColor.bg.ignoresSafeArea())
            .ignoresSafeArea(.keyboard)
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
            .onAppear { if let url = member.voiceNoteURL { audioPlayer.loadFromURL(url) } }
            .onChange(of: photoItem) { _, v in Task { await loadMemberPhoto(from: v) } }
            .onChange(of: showCamera) { _, isShowing in
                if !isShowing, let raw = editedOriginalPhoto, raw !== (member.originalPhoto as AnyObject?) {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { showCropper = true }
                }
            }
            .imageCropper(isPresented: $showCropper, image: editedOriginalPhoto, aspectRatio: 16/10) { cropped in
                editedPhoto = cropped
            }
            .fullScreenCover(isPresented: $showCamera) {
                CameraView(image: Binding(
                    get: { editedOriginalPhoto },
                    set: { if let img = $0 { editedOriginalPhoto = img } }
                )).ignoresSafeArea()
            }
            .overlay {
                if isProcessingPhoto {
                    ZStack {
                        Color.black.opacity(0.3).ignoresSafeArea()
                        VStack(spacing: 16) {
                            ProgressView().tint(.white).scaleEffect(1.2)
                            Text("Preparando foto...").font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                        }
                        .padding(24).background(RoundedRectangle(cornerRadius: 16).fill(Color.black.opacity(0.8)))
                    }
                }
            }
        }
    }

    private func loadMemberPhoto(from item: PhotosPickerItem?) async {
        guard let item else { return }
        await MainActor.run { isProcessingPhoto = true }
        if let data = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: data) {
            await MainActor.run {
                editedOriginalPhoto = img.croppedTo916()
                isProcessingPhoto = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { showCropper = true }
            }
        } else {
            await MainActor.run { isProcessingPhoto = false }
        }
    }

    private func familiarStat(icon: String, value: String, label: String) -> some View {
        VStack(spacing: 5) {
            HStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 10, weight: .bold)).foregroundStyle(ALMAColor.accent)
                Text(value).font(.system(size: 17, weight: .bold, design: .rounded)).foregroundStyle(ALMAColor.text)
            }
            Text(label).font(.system(size: 10, weight: .semibold)).foregroundStyle(ALMAColor.textTer)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(ALMAColor.surface))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(ALMAColor.border, lineWidth: 1))
    }

    private var linkedMemoriesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Recuerdos con \(member.name)", systemImage: "photo.on.rectangle")
                    .font(.system(size: 15, weight: .bold)).foregroundStyle(ALMAColor.text)
                Spacer()
                Text("\(linkedMemories.count)").font(.system(size: 12, weight: .bold)).foregroundStyle(ALMAColor.textTer)
                    .padding(.horizontal, 8).padding(.vertical, 3).background(Capsule().fill(ALMAColor.surfaceDim))
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(linkedMemories) { memory in
                        VStack(alignment: .leading, spacing: 8) {
                            ZStack {
                                if let photo = memory.photo {
                                    Image(uiImage: photo).resizable().scaledToFill()
                                        .frame(width: 140, height: 100).clipped()
                                } else {
                                    Rectangle().fill(ALMAColor.surfaceDim).frame(width: 140, height: 100)
                                        .overlay(Image(systemName: memory.hasVoiceNote ? "music.note" : "photo.fill")
                                            .font(.system(size: 22)).foregroundStyle(ALMAColor.textTer))
                                }
                                if memory.hasVoiceNote {
                                    VStack { HStack { Spacer()
                                        Image(systemName: "waveform").font(.system(size: 8, weight: .bold)).foregroundStyle(.white)
                                            .padding(5).background(Circle().fill(.black.opacity(0.5))).padding(6)
                                    }; Spacer() }
                                }
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                            Text(memory.title).font(.system(size: 13, weight: .semibold)).foregroundStyle(ALMAColor.text)
                                .lineLimit(1).frame(width: 140, alignment: .leading)
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(ALMAColor.surface))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(ALMAColor.border, lineWidth: 1))
    }

    private var audioPlaybackSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Nota de voz", systemImage: "waveform").font(.system(size: 15, weight: .bold)).foregroundStyle(ALMAColor.text)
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
                        Text(audioPlayer.isPlaying ? audioPlayer.formattedPlayback : "Voz del familiar").font(.system(size: 13, weight: .medium)).foregroundStyle(ALMAColor.textSec)
                        Spacer()
                        Text(audioPlayer.formattedDuration).font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundStyle(ALMAColor.textTer).monospacedDigit()
                    }
                }
            }
        }
    }

    private func startEditing() {
        editedName = member.name
        editedRelationship = member.relationship
        editedPhoto = member.photo
        editedOriginalPhoto = member.originalPhoto
        isEditing = true
    }
    private func saveEdits() {
        var u = member
        u.name = editedName.trimmed
        u.relationship = editedRelationship.trimmed
        if let newPhoto = editedPhoto { u.photo = newPhoto }
        if let newOriginal = editedOriginalPhoto { u.originalPhoto = newOriginal }
        if let url = audioPlayer.recordingURL, url != member.voiceNoteURL { u.voiceNoteURL = url }
        store.updateFamilyMember(u)
        isEditing = false
        dismiss()
    }
}

// MARK: - Add Sheet

struct AddFamilyMemberSheet: View {
    @Bindable var store: CaregiverStore
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""; @State private var relationship = ""
    @State private var photo: UIImage?; @State private var photoItem: PhotosPickerItem?
    @State private var rawPhoto: UIImage?; @State private var showCropper = false
    @State private var showCamera = false; @State private var voiceRecorder = AudioRecorderManager()
    @FocusState private var focused: String?; @State private var isProcessingPhoto = false
    private var canSave: Bool { !name.trimmed.isEmpty && photo != nil }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    VStack(spacing: 14) {
                        if let photo {
                            ZStack(alignment: .bottomTrailing) {
                                Image(uiImage: photo).resizable().scaledToFit().frame(maxWidth: .infinity).frame(maxHeight: 280)
                                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                                Button { if rawPhoto != nil { showCropper = true } } label: {
                                    HStack(spacing: 4) { Image(systemName: "crop"); Text("Ajustar") }
                                        .font(.system(size: 12, weight: .bold)).foregroundStyle(.white)
                                        .padding(.horizontal, 10).padding(.vertical, 6)
                                        .background(Capsule().fill(.black.opacity(0.5)))
                                }.padding(12)
                            }
                        }
                        HStack(spacing: 10) {
                            PhotosPicker(selection: $photoItem, matching: .images) { MediaButton(icon: "photo.on.rectangle", label: "Galería") }
                            Button { showCamera = true } label: { MediaButton(icon: "camera.fill", label: "Cámara") }
                        }
                    }
                    SectionContainer {
                        VStack(spacing: 16) {
                            ALMAField(title: "Nombre", placeholder: "Ej. Ana", text: $name, capitalization: .words).focused($focused, equals: "name")
                            ALMAField(title: "Relación", placeholder: "Ej. Hija, Esposa, Nieto", text: $relationship, capitalization: .words).focused($focused, equals: "rel")
                        }
                    }
                    SectionContainer { VoiceRecorderView(recorder: voiceRecorder, label: "Nota de voz del familiar", hint: "Graba un saludo con la voz real.") }
                }
                .padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 32)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(ALMAColor.bg.ignoresSafeArea())
            .navigationTitle("Nuevo familiar").navigationBarTitleDisplayMode(.inline).toolbarBackground(ALMAColor.bg, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Guardar") { save() }.font(.system(size: 16, weight: .bold)).disabled(!canSave) }
                ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Listo") { dismissKeyboard() }.font(.system(size: 16, weight: .bold)).foregroundStyle(ALMAColor.accent) }
            }
            .ignoresSafeArea(.keyboard)
            .onChange(of: photoItem) { _, v in Task { await loadPhoto(from: v) } }
            .fullScreenCover(isPresented: $showCamera) { CameraView(image: $rawPhoto).ignoresSafeArea() }
            .onChange(of: rawPhoto) { _, nv in if nv != nil && !isProcessingPhoto { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { showCropper = true } } }
            .imageCropper(isPresented: $showCropper, image: rawPhoto, aspectRatio: 16/10) { cropped in photo = cropped }
            .overlay {
                if isProcessingPhoto {
                    ZStack {
                        Color.black.opacity(0.3).ignoresSafeArea()
                        VStack(spacing: 16) { ProgressView().tint(.white).scaleEffect(1.2); Text("Preparando foto...").font(.system(size: 15, weight: .bold)).foregroundStyle(.white) }
                            .padding(24).background(RoundedRectangle(cornerRadius: 16).fill(Color.black.opacity(0.8)))
                    }
                }
            }
        }
    }
    // rawPhoto siempre es 9:16 (cámara lo hace automático; galería lo aplica aquí)
    private func save() { store.addFamilyMember(FamilyMember(name: name.trimmed, relationship: relationship.trimmed, photo: photo, originalPhoto: rawPhoto, voiceNoteURL: voiceRecorder.recordingURL)); dismiss() }
    private func loadPhoto(from item: PhotosPickerItem?) async {
        guard let item else { return }
        await MainActor.run { isProcessingPhoto = true }
        if let data = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: data) {
            await MainActor.run { rawPhoto = img.croppedTo916(); isProcessingPhoto = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { showCropper = true } }
        } else { await MainActor.run { isProcessingPhoto = false } }
    }
}
