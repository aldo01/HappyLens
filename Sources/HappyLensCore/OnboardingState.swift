import Foundation

// MARK: - Onboarding State Machine

public enum OnboardingStep: Equatable, Sendable {
    case contentType
    case confidenceLevel
    case creationMode
}

public enum CreationMode: String, CaseIterable, Sendable {
    case recordNow    = "record_now"
    case uploadDraft  = "upload_draft"
    case useTemplate  = "use_template"
    case generateIdea = "generate_idea"

    public var displayTitle: String {
        switch self {
        case .recordNow:    return "Record Now"
        case .uploadDraft:  return "Upload Draft"
        case .useTemplate:  return "Use a Template"
        case .generateIdea: return "Generate an Idea"
        }
    }
}

/// Pure value-type state machine for onboarding — testable without SwiftUI.
public struct OnboardingState: Sendable {
    public var step: OnboardingStep = .contentType
    public var selectedCategory: ContentCategory?
    public var selectedConfidence: ConfidenceLevel?
    public var selectedMode: CreationMode?

    public init() {}

    public var canProceedFromContentType: Bool { selectedCategory != nil }
    public var canProceedFromConfidence: Bool  { selectedConfidence != nil }
    public var isComplete: Bool {
        selectedCategory != nil && selectedConfidence != nil && selectedMode != nil
    }

    public mutating func selectCategory(_ cat: ContentCategory) { selectedCategory = cat }
    public mutating func selectConfidence(_ level: ConfidenceLevel) { selectedConfidence = level }
    public mutating func selectMode(_ mode: CreationMode) { selectedMode = mode }

    public mutating func proceedToConfidence() -> Bool {
        guard canProceedFromContentType else { return false }
        step = .confidenceLevel
        return true
    }

    public mutating func proceedToCreationMode() -> Bool {
        guard canProceedFromConfidence else { return false }
        step = .creationMode
        return true
    }
}

// MARK: - Hook Prompt Library

public struct HookPromptLibrary: Sendable {
    public static let prompts: [String] = [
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

    public static func prompt(for date: Date = Date()) -> String {
        let dayIndex = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 0
        return prompts[dayIndex % prompts.count]
    }
}

// MARK: - Daily Prompt Engine

public struct DailyPromptEngine: Sendable {
    public static let prompts: [String] = [
        "Show your morning routine in 15 seconds 🌅",
        "What's one thing you learned this week? 💡",
        "POV: Your most productive work setup 💻",
        "Your favorite meal — make it a reel 🍜",
        "Before vs After — any transformation story ✨",
        "One tip that changed your life 🔥",
        "Your reaction to something that made you smile today 😊",
        "Walk us through your favourite spot in your city 🏙️",
    ]

    public static func prompt(for date: Date = Date()) -> String {
        let dayIndex = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 0
        return prompts[dayIndex % prompts.count]
    }
}
