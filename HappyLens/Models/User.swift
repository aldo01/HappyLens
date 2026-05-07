import Foundation

// MARK: - User & Profile Models

enum PersonaType: String, Codable, CaseIterable {
    case firstTimePoster = "first_time_poster"
    case collegeStudent  = "college_student"
    case smallCreator    = "small_creator"
    case influencer      = "influencer"
    case smallBusiness   = "small_business"
    case datingProfile   = "dating_profile"
    case career          = "career"
}

enum ConfidenceLevel: String, Codable, CaseIterable {
    case firstTime  = "first_time"
    case nervous    = "nervous"
    case occasional = "occasional"
    case creator    = "creator"
    case business   = "business"

    var displayTitle: String {
        switch self {
        case .firstTime:  return "Posting for the first time"
        case .nervous:    return "A bit nervous"
        case .occasional: return "Occasional poster"
        case .creator:    return "Content creator"
        case .business:   return "Business user"
        }
    }

    var emoji: String {
        switch self {
        case .firstTime:  return "🌱"
        case .nervous:    return "😅"
        case .occasional: return "📱"
        case .creator:    return "🎬"
        case .business:   return "💼"
        }
    }
}

enum AuthProvider: String, Codable {
    case phone, google, apple
}

enum AITonePreference: String, Codable, CaseIterable {
    case supportive   = "supportive"
    case direct       = "direct"
    case professional = "professional"

    var displayTitle: String {
        switch self {
        case .supportive:   return "Supportive & Encouraging"
        case .direct:       return "Direct & Efficient"
        case .professional: return "Professional & Polished"
        }
    }
}

enum PrivacyPreference: String, Codable {
    case privateOnly  = "private"
    case closeFriends = "close_friends"
    case publicReady  = "public"
}

struct User: Identifiable, Codable {
    let id: String
    var name: String
    var phone: String?
    var email: String?
    var authProvider: AuthProvider
    var personaType: PersonaType
    var confidenceLevel: ConfidenceLevel
    var preferredLanguage: String
    var creatorCategory: ContentCategory?
    var onboardingCompleted: Bool
    var createdAt: Date
    var lastActiveAt: Date
}

struct UserProfile: Identifiable, Codable {
    let id: String
    var userId: String
    var displayName: String
    var avatarURL: String?
    var bio: String?
    var primaryGoal: String?
    var preferredPlatforms: [ExportPlatform]
    var postingFrequency: String?
    var firstTimePosterFlag: Bool
    var privacyPreference: PrivacyPreference
    var aiTonePreference: AITonePreference
}
