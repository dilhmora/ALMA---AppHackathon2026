//
//  ContentView.swift
//  ALMA
//
//  Navegación principal:
//  Splash → Onboarding → Dashboard del Cuidador (Tab Bar) ↔ Modo Paciente
//

import SwiftUI

enum AppScreen {
    case splash
    case onboarding
    case caregiverDashboard
    case companionMode
}

struct ContentView: View {
    @State private var currentScreen: AppScreen = .splash
    @State private var store = CaregiverStore()
    
    var body: some View {
        ZStack {
            switch currentScreen {
            case .splash:
                SplashView()
                    .transition(.opacity)
                
            case .onboarding:
                CaregiverOnboardingView(
                    onComplete: { draft, welcome in
                        store.draft = draft
                        store.welcomeMessage = welcome
                        
                        // Migrar datos del onboarding al store
                        migrateOnboardingData(draft)
                        
                        withAnimation(.easeInOut(duration: 0.6)) {
                            currentScreen = .caregiverDashboard
                        }
                    }
                )
                .transition(.opacity)
                
            case .caregiverDashboard:
                CaregiverTabView(
                    store: store,
                    onStartCompanion: {
                        withAnimation(.easeInOut(duration: 0.5)) {
                            currentScreen = .companionMode
                        }
                    }
                )
                .transition(.opacity)
                
            case .companionMode:
                PatientCompanionView(
                    store: store,
                    welcomeMessage: store.welcomeMessage,
                    onCaregiverExit: {
                        withAnimation(.easeInOut(duration: 0.5)) {
                            currentScreen = .caregiverDashboard
                        }
                    }
                )
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.5), value: currentScreen)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 6.5) {
                withAnimation(.easeInOut(duration: 0.8)) {
                    currentScreen = .onboarding
                }
            }
        }
    }
    
    /// Migra los datos capturados en el onboarding al CaregiverStore.
    /// Así la persona importante, la rutina y el ancla del onboarding aparecen
    /// inmediatamente en las tabs correspondientes.
    private func migrateOnboardingData(_ draft: CaregiverDraft) {
        // 1. Persona importante → Familiares (con foto original y audio)
        if !draft.importantPersonName.trimmed.isEmpty {
            let member = FamilyMember(
                name: draft.importantPersonName.trimmed,
                relationship: draft.importantPersonRelationship.trimmed,
                photo: draft.importantPersonImage,
                originalPhoto: draft.importantPersonOriginalImage,
                voiceNoteURL: draft.importantPersonAudioURL
            )
            store.addFamilyMember(member)
        }
        
        // 2. Rutina inicial → Rutinas
                if draft.wantsRoutine && !draft.routineTitle.trimmed.isEmpty {
                    let routine = Routine(
                        title: draft.routineTitle.trimmed,
                        message: draft.routineMessage.trimmed,
                        time: draft.routineTime,
                        photo: draft.routineImage,
                        videoURL: draft.routineVideoURL // <-- ESTO ES CLAVE
                    )
                    store.addRoutine(routine)
                }
                
                // 3. Ancla de calma → Recuerdos
                if !draft.anchorTitle.trimmed.isEmpty {
                    let anchorMemory = Memory(
                        title: draft.anchorTitle.trimmed,
                        note: draft.anchorNote.trimmed,
                        photo: draft.anchorImage,
                        videoURL: draft.anchorVideoURL, // <-- ESTO ES CLAVE
                        voiceNoteURL: draft.anchorAudioURL
                    )
                    store.addMemory(anchorMemory)
                }
    }
}

#Preview {
    ContentView()
}
