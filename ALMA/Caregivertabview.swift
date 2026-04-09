//
//  CaregiverTabView.swift
//  ALMA
//
//  Tab Bar del cuidador + Dashboard.
//  Incluye panel de Sugerencias Proactivas con IA.
//

import SwiftUI

// MARK: - Paleta única (usada por TODA la app)

enum ALMAColor {
    static let bg          = Color(red: 0.965, green: 0.97, blue: 0.98)
    static let surface     = Color.white
    static let surfaceDim  = Color(red: 0.945, green: 0.95, blue: 0.96)
    static let accent      = Color(red: 0.18, green: 0.52, blue: 0.88)
    static let accentLight = Color(red: 0.22, green: 0.58, blue: 0.94)
    static let accentSoft  = Color(red: 0.91, green: 0.945, blue: 1.0)
    static let text        = Color(red: 0.08, green: 0.10, blue: 0.16)
    static let textSec     = Color(red: 0.36, green: 0.40, blue: 0.48)
    static let textTer     = Color(red: 0.56, green: 0.60, blue: 0.66)
    static let border      = Color(red: 0.90, green: 0.91, blue: 0.93)
    static let heroStart   = Color(red: 0.13, green: 0.42, blue: 0.80)
    static let heroEnd     = Color(red: 0.26, green: 0.60, blue: 0.95)
}

// MARK: - Tab View

struct CaregiverTabView: View {
    @Bindable var store: CaregiverStore
    var onStartCompanion: () -> Void

    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Inicio", systemImage: "house.fill", value: 0) {
                CaregiverHomeView(store: store, onStartCompanion: onStartCompanion)
            }
            Tab("Familiares", systemImage: "person.2.fill", value: 1) {
                FamilyMembersView(store: store)
            }
            Tab("Recuerdos", systemImage: "photo.on.rectangle.angled", value: 2) {
                MemoriesView(store: store)
            }
            Tab("Rutinas", systemImage: "clock.fill", value: 3) {
                RoutinesView(store: store)
            }
            Tab("Asistente", systemImage: "waveform.path.ecg", value: 4) {
                ALMAChatView(store: store)
            }
        }
        .tint(ALMAColor.accent)
    }
}

// MARK: - Home / Dashboard

struct CaregiverHomeView: View {
    @Bindable var store: CaregiverStore
    var onStartCompanion: () -> Void

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: .now)
        if hour < 12 { return "Buenos días" }
        if hour < 19 { return "Buenas tardes" }
        return "Buenas noches"
    }

    private var patientName: String {
        store.draft.preferredName.trimmed.isEmpty ? "Paciente" : store.draft.preferredName
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    // Saludo con contexto
                    greetingHeader

                    // Paciente + botón companion
                    patientHeroCard

                    // Stats
                    statsRow

                    // Sugerencias Inteligentes de ALMA
                    almaSuggestionsCard

                    // Familiares rápido
                    if !store.familyMembers.isEmpty {
                        familyPreview
                    }
                    
                    // Próxima rutina
                    if let next = store.nextRoutine {
                        nextRoutineCard(next)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 4)
                .padding(.bottom, 32)
            }
            .background(ALMAColor.bg.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(ALMAColor.accent)
                            .frame(width: 7, height: 7)
                        Text("ALMA")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(ALMAColor.accent)
                            .tracking(1.0)
                    }
                }
            }
        }
    }

    // MARK: - Saludo

    private var greetingHeader: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .stroke(
                        LinearGradient(
                            colors: [ALMAColor.accent, ALMAColor.accentLight],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 2.5
                    )
                    .frame(width: 52, height: 52)

                if let img = store.draft.profileImage {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 46, height: 46)
                        .clipShape(Circle())
                } else {
                    Circle()
                        .fill(ALMAColor.accentSoft)
                        .frame(width: 46, height: 46)
                        .overlay(
                            Image(systemName: "person.fill")
                                .font(.system(size: 18))
                                .foregroundStyle(ALMAColor.accent)
                        )
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(greeting)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(ALMAColor.textSec)

                Text("Cuidando a \(patientName)")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(ALMAColor.text)
            }

            Spacer()
        }
        .padding(.top, 8)
    }

    // MARK: - Hero Card (paciente + botón)

    private var patientHeroCard: some View {
        Button(action: onStartCompanion) {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Modo Acompañamiento")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)

                    Text("Inicia la experiencia guiada para \(patientName)")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white.opacity(0.82))
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 6) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 10, weight: .bold))
                        Text("Iniciar")
                            .font(.system(size: 13, weight: .bold))
                    }
                    .foregroundStyle(ALMAColor.heroStart)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(.white))
                    .padding(.top, 4)
                }

                Spacer()

                ZStack {
                    Circle()
                        .fill(.white.opacity(0.12))
                        .frame(width: 64, height: 64)

                    Image(systemName: "heart.circle.fill")
                        .font(.system(size: 32, weight: .light))
                        .foregroundStyle(.white.opacity(0.9))
                }
            }
            .padding(22)
            .background(
                ZStack {
                    LinearGradient(
                        colors: [ALMAColor.heroStart, ALMAColor.heroEnd],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )

                    Circle()
                        .fill(.white.opacity(0.06))
                        .frame(width: 180, height: 180)
                        .blur(radius: 40)
                        .offset(x: 60, y: -40)
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: ALMAColor.accent.opacity(0.22), radius: 16, x: 0, y: 8)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Stats

    private var statsRow: some View {
        HStack(spacing: 10) {
            HomeStatCard(icon: "person.2.fill", value: "\(store.familyMembers.count)", label: "Familiares", color: .purple)
            HomeStatCard(icon: "photo.fill", value: "\(store.memories.count)", label: "Recuerdos", color: .orange)
            HomeStatCard(icon: "clock.fill", value: "\(store.activeRoutinesCount)", label: "Rutinas", color: .teal)
        }
    }
    
    // MARK: - Sugerencias Dinámicas de ALMA
    
    // 🧠 Lógica que lee tu base de datos y sugiere qué hacer
    private var dynamicSuggestion: (title: String, message: String, icon: String, color: Color) {
        if store.familyMembers.isEmpty {
            return ("Primer paso", "Agrega a un familiar en el Círculo de Confianza para que ALMA empiece a reconocer rostros.", "person.badge.plus", ALMAColor.accent)
        } else if let missingVoice = store.familyMembers.first(where: { $0.voiceNoteURL == nil }) {
            return ("Sugerencia: Falta voz", "A \(missingVoice.name) le falta una nota de voz. Grábala para que ALMA personalice los saludos.", "mic.badge.plus", .purple)
        } else if store.memories.count < 3 {
            return ("Estimulación visual", "Sube un par de recuerdos más. La estimulación visual constante ayuda mucho a la memoria.", "photo.on.rectangle.angled", .orange)
        } else {
            return ("Todo en orden", "ALMA tiene suficiente contexto. Tómate 5 minutos para respirar hoy, estás haciendo un trabajo increíble.", "cup.and.saucer.fill", .teal)
        }
    }
    
    private var almaSuggestionsCard: some View {
        let suggestion = dynamicSuggestion
        
        return HStack(alignment: .top, spacing: 14) {
            ZStack {
                Circle().fill(suggestion.color.opacity(0.15)).frame(width: 40, height: 40)
                Image(systemName: suggestion.icon)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(suggestion.color)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(suggestion.title)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(ALMAColor.text)
                
                Text(suggestion.message)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(ALMAColor.textSec)
                    .lineSpacing(2)
            }
            Spacer()
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(ALMAColor.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(ALMAColor.border, lineWidth: 1)
        )
    }

    // MARK: - Próxima rutina

    private func nextRoutineCard(_ routine: Routine) -> some View {
        HStack(spacing: 14) {
            if let photo = routine.photo {
                Image(uiImage: photo)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 50, height: 50)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.teal.opacity(0.1))
                        .frame(width: 50, height: 50)
                    Image(systemName: "clock.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.teal)
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("PRÓXIMA RUTINA")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.teal)
                    .tracking(0.6)

                Text(routine.title)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(ALMAColor.text)

                Text(routine.formattedTime)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(ALMAColor.textSec)
                    .monospacedDigit()
            }
            Spacer()
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(ALMAColor.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(ALMAColor.border, lineWidth: 1)
        )
    }

    // MARK: - Familiares preview

    private var familyPreview: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Familiares")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(ALMAColor.text)
                Spacer()
                Text("\(store.familyMembers.count)")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(ALMAColor.textTer)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(store.familyMembers) { member in
                        VStack(spacing: 8) {
                            if let photo = member.photo {
                                Image(uiImage: photo)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 56, height: 56)
                                    .clipShape(Circle())
                            } else {
                                Circle()
                                    .fill(Color.purple.opacity(0.1))
                                    .frame(width: 56, height: 56)
                                    .overlay(
                                        Image(systemName: "person.fill")
                                            .foregroundStyle(Color.purple.opacity(0.4))
                                    )
                            }

                            Text(member.name)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(ALMAColor.text)
                                .lineLimit(1)

                            Text(member.relationship)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(ALMAColor.textTer)
                                .lineLimit(1)
                        }
                        .frame(width: 72)
                    }
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(ALMAColor.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(ALMAColor.border, lineWidth: 1)
        )
    }
}

// MARK: - Stat Card

struct HomeStatCard: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(color.opacity(0.1))
                    .frame(width: 34, height: 34)

                Image(systemName: icon)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(color)
            }

            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(ALMAColor.text)

            Text(label)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(ALMAColor.textTer)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(ALMAColor.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(ALMAColor.border, lineWidth: 1)
        )
    }
}
