import Foundation

// MARK: - Caption Models

enum CaptionTone: String, Codable, CaseIterable {
    case funny        = "funny"
    case savage       = "savage"
    case emotional    = "emotional"
    case professional = "professional"
    case minimal      = "minimal"
    case storytelling = "storytelling"
    case creator      = "creator"
    case sales        = "sales"
    case luxury       = "luxury"
    case hindi        = "hindi"
    case hinglish     = "hinglish"

    var displayTitle: String {
        switch self {
        case .funny:        return "Funny"
        case .savage:       return "Savage"
        case .emotional:    return "Emotional"
        case .professional: return "Professional"
        case .minimal:      return "Minimal"
        case .storytelling: return "Storytelling"
        case .creator:      return "Creator Vibe"
        case .sales:        return "Sales/CTA"
        case .luxury:       return "Luxury"
        case .hindi:        return "Hindi"
        case .hinglish:     return "Hinglish"
        }
    }

    var emoji: String {
        switch self {
        case .funny:        return "😂"
        case .savage:       return "🔥"
        case .emotional:    return "💙"
        case .professional: return "💼"
        case .minimal:      return "✨"
        case .storytelling: return "📖"
        case .creator:      return "🎬"
        case .sales:        return "📢"
        case .luxury:       return "💎"
        case .hindi:        return "🇮🇳"
        case .hinglish:     return "🌶"
        }
    }
}

struct CaptionSuggestion: Identifiable, Codable {
    let id: String
    var projectId: String
    var platform: ExportPlatform
    var tone: CaptionTone
    var language: String
    var captionText: String
    var hashtags: [String]
    var cta: String?               // Call to action
    var score: Double              // AI quality score 0-100
    var isSelected: Bool
    var hookLine: String?          // The strong opening line
}

// MARK: - Export Models

enum ExportPlatform: String, Codable, CaseIterable, Identifiable {
    case instagramReel  = "instagram_reel"
    case instagramStory = "instagram_story"
    case facebookReel   = "facebook_reel"
    case tiktok         = "tiktok"
    case youtubeShorts  = "youtube_shorts"
    case whatsapp       = "whatsapp"
    case snapchat       = "snapchat"
    case linkedin       = "linkedin"
    case gallery        = "gallery"

    var id: String { rawValue }

    var displayTitle: String {
        switch self {
        case .instagramReel:  return "Instagram Reel"
        case .instagramStory: return "Instagram Story"
        case .facebookReel:   return "Facebook Reel"
        case .tiktok:         return "TikTok"
        case .youtubeShorts:  return "YouTube Shorts"
        case .whatsapp:       return "WhatsApp Status"
        case .snapchat:       return "Snapchat"
        case .linkedin:       return "LinkedIn"
        case .gallery:        return "Save to Gallery"
        }
    }

    var icon: String {
        switch self {
        case .instagramReel, .instagramStory: return "instagram"
        case .facebookReel:  return "facebook"
        case .tiktok:        return "tiktok"
        case .youtubeShorts: return "youtube"
        case .whatsapp:      return "whatsapp"
        case .snapchat:      return "snapchat"
        case .linkedin:      return "linkedin"
        case .gallery:       return "photo.on.rectangle"
        }
    }

    var recommendedAspectRatio: AspectRatio {
        switch self {
        case .instagramReel, .instagramStory, .tiktok,
             .youtubeShorts, .whatsapp, .snapchat, .facebookReel:
            return .nineBysixteen
        case .linkedin:
            return .oneByOne
        case .gallery:
            return .nineBysixteen
        }
    }
}

enum AspectRatio: String, Codable {
    case nineBysixteen = "9:16"
    case oneByOne      = "1:1"
    case fourByFive    = "4:5"
    case sixteenByNine = "16:9"

    var cgRatio: Double {
        switch self {
        case .nineBysixteen: return 9.0 / 16.0
        case .oneByOne:      return 1.0
        case .fourByFive:    return 4.0 / 5.0
        case .sixteenByNine: return 16.0 / 9.0
        }
    }
}

enum ExportStatus: String, Codable {
    case pending   = "pending"
    case preparing = "preparing"
    case ready     = "ready"
    case shared    = "shared"
    case failed    = "failed"
}

struct ExportJob: Identifiable, Codable {
    let id: String
    var projectId: String
    var platform: ExportPlatform
    var format: String            // "mp4", "jpg"
    var status: ExportStatus
    var finalMediaURL: String?
    var captionCopied: Bool
    var shareStatus: String?
    var createdAt: Date
    var completedAt: Date?
}

// MARK: - Feedback Models

enum AudienceType: String, Codable {
    case aiOnly       = "ai_only"
    case closeFriends = "close_friends"
    case anonymous    = "anonymous"
}

struct FeedbackRequest: Identifiable, Codable {
    let id: String
    var projectId: String
    var audienceType: AudienceType
    var sampleSize: Int
    var status: String
    var createdAt: Date
    var completedAt: Date?
}

struct FeedbackResponse: Identifiable, Codable {
    let id: String
    var feedbackId: String
    var responderId: String?
    var reactionTags: [String]
    var rating: Int               // 1–5
    var comment: String?
    var isSafe: Bool
    var createdAt: Date
}

// MARK: - Template

struct Template: Identifiable, Codable {
    let id: String
    var category: ContentCategory
    var platform: ExportPlatform
    var language: String
    var title: String
    var scriptStructure: String
    var shotList: [String]
    var musicMood: String?
    var captionStyle: CaptionTone
}

// MARK: - Achievement / Badge

enum Badge: String, CaseIterable {
    case firstPostReady  = "first_post_ready"
    case cameraConfident = "camera_confident"
    case betterHook      = "better_hook"
    case clearVoice      = "clear_voice"
    case cleanEdit       = "clean_edit"
    case storyReady      = "story_ready"
    case reelReady       = "reel_ready"

    var displayTitle: String {
        switch self {
        case .firstPostReady:  return "First Post Ready"
        case .cameraConfident: return "Camera Confident"
        case .betterHook:      return "Better Hook"
        case .clearVoice:      return "Clear Voice"
        case .cleanEdit:       return "Clean Edit"
        case .storyReady:      return "Story Ready"
        case .reelReady:       return "Reel Ready"
        }
    }

    var icon: String {
        switch self {
        case .firstPostReady:  return "🌟"
        case .cameraConfident: return "📸"
        case .betterHook:      return "🪝"
        case .clearVoice:      return "🎙️"
        case .cleanEdit:       return "✂️"
        case .storyReady:      return "📖"
        case .reelReady:       return "🎬"
        }
    }
}
