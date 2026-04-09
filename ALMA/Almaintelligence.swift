//
//  ALMAIntelligence.swift
//  ALMA
//
//  Servicio de generación con Foundation Models (on-device).
//  Con reintentos automáticos (Cold-Start Fix), contexto enriquecido y modo Chat.
//

import Foundation
import FoundationModels

// MARK: - Generador de mensajes ALMA

@Observable
final class ALMAIntelligence {
    
    private(set) var isGenerating = false
    private(set) var lastError: String?
    
    /// Verifica si Foundation Models está disponible en este dispositivo.
    var isAvailable: Bool {
        SystemLanguageModel.default.availability == .available
    }
    
    // MARK: - NUEVO: Modo Chat para el Cuidador
    
    /// Genera una respuesta en el chat utilizando el contexto del paciente.
    func generateChatResponse(message: String, draft: CaregiverDraft) async -> String {
        guard isAvailable else {
            return "Lo siento, mi motor de inteligencia se está inicializando o no está disponible en este momento. Si es una urgencia médica, por favor contacta a tu médico de cabecera o a los servicios de emergencia."
        }
        
        isGenerating = true
        lastError = nil
        defer { isGenerating = false }
        
        let context = buildContext(from: draft)
        
        let session = LanguageModelSession {
            """
            Eres ALMA, un asistente experto, clínico y profundamente empático diseñado para apoyar al cuidador principal de una persona con demencia o Alzheimer.
            
            Aquí tienes el contexto vital del paciente al que están cuidando:
            \(context)
            
            Reglas estrictas para tus respuestas:
            - Sé directo, práctico y compasivo.
            - Si el cuidador pide consejos para manejar una crisis o síntoma, dale pasos claros (usa viñetas).
            - NUNCA recomiendes medicar o sedar al paciente por cuenta propia. Sugiere técnicas de desescalada, distracción y validación emocional.
            - Tono: Profesional, calmado, como un geriatra que también es un amigo cercano.
            - Habla en español de México.
            """
        }
        
        for _ in 0..<3 {
            do {
                let response = try await session.respond(to: "El cuidador pregunta o comenta lo siguiente: \"\(message)\". Por favor, ayúdalo.")
                let text = response.content.trimmingCharacters(in: .whitespacesAndNewlines)
                if !text.isEmpty { return text }
            } catch {
                try? await Task.sleep(nanoseconds: 800_000_000)
            }
        }
        
        return "Tuve un pequeño problema procesando tu consulta. Por favor, intenta de nuevo en unos segundos."
    }
    
    // MARK: - Generación de Carrusel y Empatía
    
    /// Genera una bienvenida cálida usando el contexto del onboarding.
    func generateWelcome(from draft: CaregiverDraft) async -> String {
        guard isAvailable else {
            return buildTemplateFallback(from: draft)
        }
        
        isGenerating = true
        lastError = nil
        defer { isGenerating = false }
        
        let session = LanguageModelSession {
            """
            Eres ALMA, un asistente cálido y empático para familias que viven con Alzheimer.
            Tu propósito es acompañar, orientar y calmar.
            
            Reglas estrictas:
            - Redacta un párrafo fluido, descriptivo y profundamente humano (3 a 4 oraciones).
            - Habla en segunda persona directamente al paciente (usa "tú").
            - Tono cálido, presente, como un abrazo hecho palabras. Nunca clínico.
            - Usa los detalles del contexto proporcionado para hacerle sentir seguro y acompañado.
            - Habla en español de México.
            - No uses emojis. No uses signos de exclamación.
            """
        }
        
        let context = buildContext(from: draft)
        
        for _ in 0..<3 {
            do {
                let response = try await session.respond(
                    to: "Genera una bienvenida cálida para esta persona con estos datos: \(context)"
                )
                let text = response.content.trimmingCharacters(in: .whitespacesAndNewlines)
                if !text.isEmpty { return text }
            } catch {
                try? await Task.sleep(nanoseconds: 800_000_000)
            }
        }
        
        return buildTemplateFallback(from: draft)
    }
    
    /// Genera un mensaje de orientación para un momento específico del carrusel.
    func generateCompanionMessage(
        preferredName: String,
        moment: CompanionMoment,
        contextDetails: String = ""
    ) async -> String {
        guard isAvailable else {
            return moment.fallbackMessage(name: preferredName)
        }
        
        isGenerating = true
        defer { isGenerating = false }
        
        let session = LanguageModelSession {
            """
            Eres ALMA. Estás acompañando a \(preferredName), una persona con deterioro cognitivo.
            Habla directo a esta persona en segunda persona.
            
            Reglas:
            - Redacta 2 o 3 oraciones muy cálidas y afectuosas.
            - Tono calmado, presente, cariñoso.
            - Español de México, sin emojis, sin exclamaciones.
            - No hagas preguntas complejas, enfócate en darle seguridad.
            """
        }
        
        for _ in 0..<3 {
            do {
                let response = try await session.respond(to: moment.prompt(details: contextDetails))
                let text = response.content.trimmingCharacters(in: .whitespacesAndNewlines)
                if !text.isEmpty { return text }
            } catch {
                try? await Task.sleep(nanoseconds: 800_000_000)
            }
        }
        
        return moment.fallbackMessage(name: preferredName)
    }
    
    /// Reescribe un texto del cuidador con tono cálido y empático.
    func rewriteWithEmpathy(_ text: String, context: EmpathyContext = .routine) async -> String {
        guard isAvailable, !text.trimmed.isEmpty else { return text }
        
        isGenerating = true
        defer { isGenerating = false }
        
        let session = LanguageModelSession {
            """
            Eres ALMA, un asistente que le habla directamente a una persona con Alzheimer.
            Tu trabajo es tomar una nota rápida escrita por el cuidador y convertirla en una narrativa hermosa y descriptiva que ALMA le dirá al paciente.
            
            Reglas absolutas:
            - Habla EN SEGUNDA PERSONA dirigiéndote al paciente (usa "tú").
            - NUNCA hables en primera persona del cuidador. Si el texto dice "mis papás", tú debes decir "tú y tu esposa" o "tu familia".
            - Extiéndete un poco más para que no suene seco. Hazlo descriptivo y suave.
            - Español de México. Sin emojis. Sin signos de exclamación.
            - Solo responde con el texto final. Nada más.
            """
        }
        
        for _ in 0..<3 {
            do {
                let response = try await session.respond(to: context.prompt(for: text))
                let result = response.content.trimmingCharacters(in: .whitespacesAndNewlines)
                if !result.isEmpty { return result }
            } catch {
                try? await Task.sleep(nanoseconds: 800_000_000)
            }
        }
        
        return text
    }
    
    // MARK: - Helpers privados (Contexto Enriquecido)
    
    private func buildContext(from draft: CaregiverDraft) -> String {
        var parts: [String] = []
        
        let name = draft.preferredName.trimmed
        if !name.isEmpty {
            parts.append("Se llama \(name)")
        }
        
        let person = draft.importantPersonName.trimmed
        let relation = draft.importantPersonRelationship.trimmed
        if !person.isEmpty && !relation.isEmpty {
            parts.append("Su persona de mayor confianza es su \(relation.lowercased()) que se llama \(person)")
        }
        
        parts.append("Lo que más le da calma en momentos de confusión es: \(draft.comfortOption.rawValue.lowercased())")
        
        let anchor = draft.anchorTitle.trimmed
        let note = draft.anchorNote.trimmed
        if !anchor.isEmpty {
            var anchorText = "Su ancla emocional es una \(draft.anchorType.rawValue.lowercased()) llamada '\(anchor)'"
            if !note.isEmpty {
                anchorText += ". Esta ancla es muy importante porque: \(note)"
            }
            parts.append(anchorText)
        }
        
        return parts.joined(separator: ". ")
    }
    
    private func buildTemplateFallback(from draft: CaregiverDraft) -> String {
        let name = draft.preferredName.trimmed.isEmpty ? "Hola" : draft.preferredName.trimmed
        
        let personPart: String
        if !draft.importantPersonName.trimmed.isEmpty {
            let relation = draft.importantPersonRelationship.trimmed.lowercased()
            personPart = "\(draft.importantPersonName.trimmed) es tu \(relation) y está contigo."
        } else {
            personPart = "Hay alguien que te quiere mucho cerca de ti."
        }
        
        let calmPart: String
        switch draft.comfortOption {
        case .music:   calmPart = "Podemos escuchar algo de música cuando quieras."
        case .voice:   calmPart = "Voy a acompañarte con calma."
        case .photos:  calmPart = "Podemos ver algunas fotos hermosas que te gustan."
        case .phrase:  calmPart = "Estás en un lugar completamente seguro."
        case .silence: calmPart = "Voy a acompañarte aquí, sin prisa."
        }
        
        return "\(name), estás en un lugar seguro. \(personPart) \(calmPart)"
    }
}

// MARK: - Contextos de Empatía

enum EmpathyContext {
    case routine
    case memory
    case anchor
    case general
    
    func prompt(for text: String) -> String {
        switch self {
        case .routine:
            return "El cuidador escribió esta instrucción de rutina: \"\(text)\". Reescríbela como una invitación cálida."
        case .memory:
            return "El cuidador describió este recuerdo: \"\(text)\". Redacta una historia nostálgica (3 a 4 oraciones)."
        case .anchor:
            return "El cuidador escribió sobre el ancla de calma: \"\(text)\". Explícale al paciente por qué esto le da paz."
        case .general:
            return "El cuidador escribió: \"\(text)\". Reescríbelo como ALMA hablándole al paciente con calidez."
        }
    }
}

enum CompanionMoment {
    case greeting
    case showingPerson(name: String, relationship: String)
    case calmAnchor(type: String, title: String)
    case routine(title: String, message: String)
    case closing
    
    func prompt(details: String) -> String {
        switch self {
        case .greeting: return "Saluda a la persona y oriéntala. \(details)"
        case .showingPerson(let name, let relationship): return "Háblale sobre \(name), que es su \(relationship). \(details)"
        case .calmAnchor(let type, let title): return "Ofrécele su ancla de calma: \(title) (una \(type)). \(details)"
        case .routine(_, let message): return "Transmite esta rutina suavemente: '\(message)'. \(details)"
        case .closing: return "Despídete con ternura. \(details)"
        }
    }
    
    func fallbackMessage(name: String) -> String {
        return "Hola \(name). Estás en un lugar seguro. Vamos a pasar un momento agradable juntos."
    }
}
