import Foundation
import AVFoundation
import SwiftUI
import Combine

// MARK: - Camera ViewModel

enum CameraMode {
    case video, photo
}

enum RecordingState {
    case idle, countdown(Int), recording, paused, reviewing
}

@MainActor
final class CameraViewModel: ObservableObject {
    @Published var mode: CameraMode = .video
    @Published var recordingState: RecordingState = .idle
    @Published var recordedFileURL: URL?
    @Published var capturedImage: UIImage?
    @Published var recordingDuration: Double = 0
    @Published var selectedPlatform: ExportPlatform = .instagramReel
    @Published var selectedAspectRatio: AspectRatio = .nineBysixteen
    @Published var isFlashOn = false
    @Published var isFrontCamera = false
    @Published var selectedFilter: FilterPreset = .natural
    @Published var showGrid = true
    @Published var teleprompterText: String = ""
    @Published var showTeleprompter = false

    // Live AI guidance indicators
    @Published var lightingWarning: String?
    @Published var framingTip: String?
    @Published var hookPrompt: String?

    let session = CameraSession()
    private var durationTimer: Timer?

    init() {
        hookPrompt = HookPromptLibrary.random()
    }

    func startCamera() async {
        await session.configure(front: isFrontCamera)
    }

    func toggleCamera() {
        isFrontCamera.toggle()
        Task { await session.switchCamera(front: isFrontCamera) }
    }

    func startCountdown() {
        var count = 3
        recordingState = .countdown(count)
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] timer in
            guard let self else { timer.invalidate(); return }
            count -= 1
            if count <= 0 {
                timer.invalidate()
                Task { @MainActor in
                    self.recordingState = .recording
                    self.session.startRecording()
                    self.startDurationTimer()
                }
            } else {
                Task { @MainActor in
                    self.recordingState = .countdown(count)
                }
            }
        }
    }

    func stopRecording() {
        durationTimer?.invalidate()
        session.stopRecording { [weak self] url in
            Task { @MainActor [weak self] in
                self?.recordedFileURL = url
                self?.recordingState = .reviewing
            }
        }
    }

    func capturePhoto() {
        session.capturePhoto { [weak self] image in
            Task { @MainActor [weak self] in
                self?.capturedImage = image
                self?.recordingState = .reviewing
            }
        }
    }

    func retake() {
        recordedFileURL = nil
        capturedImage = nil
        recordingDuration = 0
        recordingState = .idle
    }

    func refreshHookPrompt() {
        hookPrompt = HookPromptLibrary.random()
    }

    private func startDurationTimer() {
        recordingDuration = 0
        durationTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.recordingDuration += 0.1
            }
        }
    }
}

// MARK: - Filter Presets

enum FilterPreset: String, CaseIterable {
    case natural, cinematic, cleanCreator, collegeCasual, fitness, foodWarm
    case luxury, nightMode, streetVlog, professionalLinkedin, datingProfile
    case comedyPunch, travelBright, productShowcase

    var displayTitle: String {
        switch self {
        case .natural:             return "Natural"
        case .cinematic:           return "Cinematic"
        case .cleanCreator:        return "Clean Creator"
        case .collegeCasual:       return "College Casual"
        case .fitness:             return "Fitness"
        case .foodWarm:            return "Food Warm"
        case .luxury:              return "Luxury"
        case .nightMode:           return "Night Mode"
        case .streetVlog:          return "Street Vlog"
        case .professionalLinkedin: return "LinkedIn Pro"
        case .datingProfile:       return "Dating"
        case .comedyPunch:         return "Comedy"
        case .travelBright:        return "Travel"
        case .productShowcase:     return "Product"
        }
    }
}

// MARK: - Hook Prompt Library

struct HookPromptLibrary {
    private static let prompts = [
        "Start with your biggest surprise 😲",
        "Ask a question your audience is already thinking...",
        "Begin with the result, not the story 🔥",
        "\"Nobody talks about this...\"",
        "\"Wait till the end →\"",
        "\"I was wrong about this...\"",
        "Show the most dramatic frame first",
        "\"3 things I wish I knew earlier...\"",
        "Open with a relatable struggle",
        "Start mid-action — skip the intro!",
    ]

    static func random() -> String {
        prompts.randomElement() ?? prompts[0]
    }
}
