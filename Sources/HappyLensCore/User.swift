import Foundation

// MARK: - User & Profile Models

public enum PersonaType: String, Codable, CaseIterable, Sendable {
    case firstTimePoster = "first_time_poster"
    case collegeStudent  = "college_student"
    case smallCreator    = "small_creator"
    case influencer      = "influencer"
    case smallBusiness   = "small_business"
    case datingProfile   = "dating_profile"
    case career          = "career"
}

public enum ConfidenceLevel: String, Codable, CaseIterable, Sendable {
    case firstTime  = "first_time"
    case nervous    = "nervous"
    case occasional = "occasional"
    case creator    = "creator"
    case business   = "business"

    public var displayTitle: String {
        switch self {
        case .firstTime:  return "Posting for the first time"
        case .nervous:    return "A bit nervous"
        case .occasional: return "Occasional poster"
        case .creator:    return "Content creator"
        case .business:   return "Business user"
        }
    }

    public var emoji: String {
        switch self {
        case .firstTime:  return "🌱"
        case .nervous:    return "😅"
        case .occasional: return "📱"
        case .creator:    return "🎬"
        case .business:   return "💼"
        }
    }
}

public enum AuthProvider: String, Codable, Sendable {
    case phone, google, apple
}

public enum AITonePreference: String, Codable, CaseIterable, Sendable {
    case supportive   = "supportive"
    case direct       = "direct"
    case professional = "professional"
}

public enum PrivacyPreference: String, Codable, Sendable {
    case privateOnly  = "private"
    case closeFriends = "close_friends"
    case publicReady  = "public"
}

public struct User: Identifiable, Codable, Sendable {
    public let id: String
    public var name: String
    public var phone: String?
    public var email: String?
    public var authProvider: AuthProvider
    public var personaType: PersonaType
    public var confidenceLevel: ConfidenceLevel
    public var preferredLanguage: String
    public var creatorCategory: ContentCategory?
    public var onboardingCompleted: Bool
    public var createdAt: Date
    public var lastActiveAt: Date
}
