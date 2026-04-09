//
//  ALMAModels.swift
//  ALMA
//
//  Modelos de datos principales de ALMA.
//  Compartidos entre el cuidador y el modo paciente.
//

import SwiftUI
import AVFoundation

struct FamilyMember: Identifiable {
    let id = UUID()
    var name: String
    var relationship: String
    var photo: UIImage?         // Foto recortada (para las tarjetas)
    var originalPhoto: UIImage? // Foto completa (para el carrusel)
    var videoURL: URL?
    var voiceNoteURL: URL?
    var detectedFromPhotos: Bool = false
    var dateAdded: Date = .now
    
    var displaySubtitle: String {
        relationship.isEmpty ? "Sin relación asignada" : relationship
    }
}

// MARK: - Recuerdo

struct Memory: Identifiable {
    let id = UUID()
    var title: String
    var note: String
    var photo: UIImage?
    var videoURL: URL?
    var voiceNoteURL: URL?
    var voiceNoteDuration: TimeInterval = 0
    var linkedFamilyMemberIDs: [UUID] = []
    var dateAdded: Date = .now
    
    var hasVoiceNote: Bool { voiceNoteURL != nil }
    
    var mediaType: MemoryMediaType {
        if videoURL != nil { return .video }
        if photo != nil { return .photo }
        return .none
    }
}

enum MemoryMediaType {
    case photo, video, none
    
    var icon: String {
        switch self {
        case .photo: return "photo.fill"
        case .video: return "video.fill"
        case .none:  return "doc.fill"
        }
    }
}

// MARK: - Rutina

struct Routine: Identifiable {
    let id = UUID()
    var title: String
    var message: String
    var time: Date
    /// Días de la semana activos. Usa el convenio de Calendar.weekday: 1=Dom, 2=Lun … 7=Sáb
    var weekdays: Set<Int> = Set(1...7)
    var photo: UIImage?
    var videoURL: URL?
    var isActive: Bool = true
    var dateAdded: Date = .now

    var formattedTime: String {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        f.locale = Locale(identifier: "es_MX")
        return f.string(from: time)
    }

    var hasMedia: Bool { photo != nil || videoURL != nil }

    /// ¿Está programada para el día de hoy?
    var isScheduledToday: Bool {
        weekdays.contains(Calendar.current.component(.weekday, from: .now))
    }

    /// Etiquetas cortas de los días activos (en orden L-D)
    var weekdayLabels: String {
        if weekdays.count == 7 { return "Todos los días" }
        // Orden de visualización: Lun(2) Mar(3) Mié(4) Jue(5) Vie(6) Sáb(7) Dom(1)
        let order = [2, 3, 4, 5, 6, 7, 1]
        let abbr  = [2: "Lun", 3: "Mar", 4: "Mié", 5: "Jue", 6: "Vie", 7: "Sáb", 1: "Dom"]
        return order.filter { weekdays.contains($0) }.compactMap { abbr[$0] }.joined(separator: ", ")
    }
}

// MARK: - Estado global del cuidador

@Observable
final class CaregiverStore {
    var draft: CaregiverDraft
    var welcomeMessage: String
    
    var familyMembers: [FamilyMember] = []
    var memories: [Memory] = []
    var routines: [Routine] = []
    
    var isCompanionModeActive = false
    
    init(draft: CaregiverDraft = CaregiverDraft(), welcomeMessage: String = "") {
        self.draft = draft
        self.welcomeMessage = welcomeMessage
    }
    
    // MARK: - Familiares
    
    func addFamilyMember(_ member: FamilyMember) {
        familyMembers.append(member)
    }
    
    func removeFamilyMember(_ member: FamilyMember) {
        if let url = member.voiceNoteURL {
            try? FileManager.default.removeItem(at: url)
        }
        if let url = member.videoURL {
             try? FileManager.default.removeItem(at: url)
        }
        familyMembers.removeAll { $0.id == member.id }
    }
    
    func updateFamilyMember(_ member: FamilyMember) {
        if let i = familyMembers.firstIndex(where: { $0.id == member.id }) {
            familyMembers[i] = member
        }
    }
    
    // MARK: - Recuerdos
    
    func addMemory(_ memory: Memory) {
        memories.append(memory)
    }
    
    func removeMemory(_ memory: Memory) {
        // Limpieza de archivos temporales (Optimización de memoria)
        if let url = memory.voiceNoteURL {
            try? FileManager.default.removeItem(at: url)
        }
        if let url = memory.videoURL {
            try? FileManager.default.removeItem(at: url)
        }
        memories.removeAll { $0.id == memory.id }
    }
    
    // NUEVA FUNCIÓN AÑADIDA PARA PERMITIR EDICIÓN DE RECUERDOS
    func updateMemory(_ memory: Memory) {
        if let i = memories.firstIndex(where: { $0.id == memory.id }) {
            memories[i] = memory
        }
    }
    
    // MARK: - Rutinas
    
    func addRoutine(_ routine: Routine) {
        routines.append(routine)
    }
    
    func removeRoutine(_ routine: Routine) {
        // Limpieza de archivos temporales (Optimización de memoria)
        if let url = routine.videoURL {
            try? FileManager.default.removeItem(at: url)
        }
        routines.removeAll { $0.id == routine.id }
    }
    
    func updateRoutine(_ routine: Routine) {
        if let i = routines.firstIndex(where: { $0.id == routine.id }) {
            routines[i] = routine
        }
    }

    func toggleRoutine(_ routine: Routine) {
        if let i = routines.firstIndex(where: { $0.id == routine.id }) {
            routines[i].isActive.toggle()
        }
    }
    
    // MARK: - Stats
    
    var activeRoutinesCount: Int { routines.filter(\.isActive).count }
    
    var nextRoutine: Routine? {
        let cal = Calendar.current
        let nowMins = cal.component(.hour, from: .now) * 60 + cal.component(.minute, from: .now)
        return routines.filter { $0.isActive && $0.isScheduledToday }.min { a, b in
            let aM = cal.component(.hour, from: a.time) * 60 + cal.component(.minute, from: a.time)
            let bM = cal.component(.hour, from: b.time) * 60 + cal.component(.minute, from: b.time)
            return ((aM - nowMins + 1440) % 1440) < ((bM - nowMins + 1440) % 1440)
        }
    }
}
