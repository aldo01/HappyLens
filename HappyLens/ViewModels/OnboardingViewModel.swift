import Foundation
import Combine

// MARK: - Onboarding ViewModel

enum OnboardingStep {
    case contentType
    case confidenceLevel
    case creationMode
}

enum CreationMode: String, CaseIterable {
    case recordNow      = "record_now"
    case uploadDraft    = "upload_draft"
    case useTemplate    = "use_template"
    case generateIdea   = "generate_idea"

    var displayTitle: String {
        switch self {
        case .recordNow:    return "Record Now"
        case .uploadDraft:  return "Upload Draft"
        case .useTemplate:  return "Use a Template"
        case .generateIdea: return "Generate an Idea"
        }
    }

    var icon: String {
        switch self {
        case .recordNow:    return "video.circle.fill"
        case .uploadDraft:  return "arrow.up.circle.fill"
        case .useTemplate:  return "square.grid.2x2.fill"
        case .generateIdea: return "sparkles"
        }
    }
}

@MainActor
final class OnboardingViewModel: ObservableObject {
    @Published var step: OnboardingStep = .contentType
    @Published var selectedCategory: ContentCategory?
    @Published var selectedConfidence: ConfidenceLevel?
    @Published var selectedMode: CreationMode?
    @Published var isLoading = false

    var canProceedFromContentType: Bool { selectedCategory != nil }
    var canProceedFromConfidence: Bool  { selectedConfidence != nil }

    func selectCategory(_ cat: ContentCategory) {
        selectedCategory = cat
    }

    func selectConfidence(_ level: ConfidenceLevel) {
        selectedConfidence = level
    }

    func proceedToConfidence() {
        guard canProceedFromContentType else { return }
        step = .confidenceLevel
    }

    func proceedToCreationMode() {
        guard canProceedFromConfidence else { return }
        step = .creationMode
    }

    func finish(onComplete: @escaping () -> Void) {
        guard let category = selectedCategory,
              let confidence = selectedConfidence else { return }
        isLoading = true

        // Persist preferences locally
        UserDefaults.standard.set(category.rawValue,   forKey: "hl_content_category")
        UserDefaults.standard.set(confidence.rawValue, forKey: "hl_confidence_level")
        UserDefaults.standard.set(true,                forKey: "hl_onboarding_done")

        isLoading = false
        onComplete()
    }
}
