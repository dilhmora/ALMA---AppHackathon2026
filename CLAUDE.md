# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Build & Run

This is a native iOS/SwiftUI project. All development happens in Xcode:

- **Open project:** `open ALMA.xcodeproj`
- **Build:** `Cmd+B` in Xcode, or `xcodebuild -project ALMA.xcodeproj -scheme ALMA -sdk iphonesimulator build`
- **Run tests:** `Cmd+U` in Xcode
- **Run single test:** Focus a test method and press `Ctrl+Option+Cmd+U`

No package manager (SPM/CocoaPods) dependencies are present — the project relies entirely on Apple system frameworks.

## Architecture

**Dual-mode app** for Alzheimer/dementia care with two distinct UX contexts:

1. **Caregiver Mode** — Dashboard for managing the patient's care data
2. **Patient (Companion) Mode** — Full-screen immersive carousel shown to the patient

### Navigation Flow

```
SplashView → CaregiverOnboardingView → CaregiverTabView ↔ PatientCompanionView
```

`ContentView.swift` owns the `AppScreen` state enum and orchestrates all top-level transitions. `CaregiverStore` is the single `@Observable` source of truth passed through the entire tree.

### State Management

`CaregiverStore` (`Almamodels.swift`) holds all runtime state:
- `familyMembers: [FamilyMember]` — registered family members with photos/audio
- `memories: [Memory]` — care memories with optional media
- `routines: [Routine]` — scheduled daily routines
- `draft: CaregiverDraft` — onboarding-captured patient profile

Data is **in-memory only** — there is no persistence layer (no CoreData, no UserDefaults). All data resets on app restart.

### AI & On-Device ML

- **`ALMAIntelligence.swift`** — wraps Apple's `FoundationModels` framework (`LanguageModelSession`) for on-device LLM. Used for: welcome message generation, chat responses (caregiver assistant), and empathic text rewriting. Always retries up to 3 times with 0.8s delays to handle cold-start latency.
- **`ALMAFaceRecognizer.swift`** — on-device face recognition using a bundled CoreML model (`ReconocedorFamiliar.mlpackage`). Uses FaceNet-style embeddings (160×160 input, cosine similarity ≥ 0.70 threshold).
- **`ALMAVision.swift`** — alternate face matching using `VNGenerateImageFeaturePrintRequest` (Vision framework feature prints, Euclidean distance < 2.5 threshold). Used separately from FaceRecognizer.
- **`ReconocedorVoz.mlpackage`** — bundled voice/sound classifier model used by `ALMAAudioSentinel`.

### Sentinel Systems

- **`ALMASentinelView.swift`** — real-time camera feed (AVFoundation) that runs `ALMAFaceRecognizer` on each frame at 1 fps to identify family members.
- **`ALMAAudioSentinel.swift`** — `SoundAnalysis` framework listener that detects human speech (confidence > 0.70). Has an `isMuted` flag to suppress self-detection during media playback.

### Shared UI

- **`Almacomponents.swift`** — shared design system: `ALMAColor` palette, `SectionContainer`, `MediaButton`, `MemberBadge`, `EmpathyTextEditor` (text field with inline AI rewrite button), `CameraView`.
- **`CaregiverOnboardingView.swift`** defines its own local `ALMAPalette` (identical values) — these are intentionally duplicated to keep onboarding self-contained.

### Patient Companion Carousel

`PatientCompanionView.swift` builds a `[CompanionCard]` array from the store (`.greeting`, `.familyMember`, `.memory`, `.routine`, `.closing`) and presents them as a full-screen swipeable immersive carousel. `ALMAAudioSentinel` runs during this mode and mutes itself (`isMuted = true`) while the app is playing audio/video from a card.

### Onboarding → Store Migration

When onboarding completes, `ContentView.migrateOnboardingData(_:)` copies the `CaregiverDraft` data into the live `CaregiverStore` (important person → `familyMembers`, initial routine → `routines`, calm anchor → `memories`).

## Language

All user-facing strings, comments, and variable names are in **Spanish (Mexico)**. Code logic and Swift APIs are in English. Keep this convention.
