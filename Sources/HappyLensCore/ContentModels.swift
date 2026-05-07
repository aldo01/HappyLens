import Foundation

// MARK: - Content Category

public enum ContentCategory: String, Codable, CaseIterable, Sendable {
    case photo, reel, story, singing, comedy, dance, outfit, travel, food
    case linkedin, dating, smallBiz = "small_business", publicSpeak = "public_speaking"
    case randomIdea = "random_idea"

    public var displayTitle: String {
        switch self {
        case .photo:       return "Photo"
        case .reel:        return "Reel"
        case .story:       return "Story"
        case .singing:     return "Singing"
        case .comedy:      return "Comedy"
        case .dance:       return "Dance"
        case .outfit:      return "Outfit"
        case .travel:      return "Travel"
        case .food:        return "Food"
        case .linkedin:    return "LinkedIn Post"
        case .dating:      return "Dating Profile"
        case .smallBiz:    return "Small Business"
        case .publicSpeak: return "Public Speaking"
        case .randomIdea:  return "Random Idea"
        }
    }

    public var emoji: String {
        switch self {
        case .photo:       return "📸"
        case .reel:        return "🎬"
        case .story:       return "📖"
        case .singing:     return "🎵"
        case .comedy:      return "😂"
        case .dance:       return "💃"
        case .outfit:      return "👗"
        case .travel:      return "✈️"
        case .food:        return "🍜"
        case .linkedin:    return "💼"
        case .dating:      return "💕"
        case .smallBiz:    return "🏪"
        case .publicSpeak: return "🎤"
        case .randomIdea:  return "💡"
        }
    }

    public var scoringWeights: ScoringWeights {
        switch self {
        case .comedy:
            return ScoringWeights(hook: 0.30, visual: 0.10, audio: 0.15, lighting: 0.08,
                                  background: 0.07, caption: 0.12, thumbnail: 0.10, platformFit: 0.08)
        case .singing:
            return ScoringWeights(hook: 0.10, visual: 0.12, audio: 0.35, lighting: 0.10,
                                  background: 0.07, caption: 0.10, thumbnail: 0.08, platformFit: 0.08)
        case .outfit, .dance:
            return ScoringWeights(hook: 0.15, visual: 0.28, audio: 0.08, lighting: 0.18,
                                  background: 0.10, caption: 0.10, thumbnail: 0.08, platformFit: 0.08)
        case .smallBiz, .linkedin:
            return ScoringWeights(hook: 0.15, visual: 0.12, audio: 0.15, lighting: 0.08,
                                  background: 0.08, caption: 0.20, thumbnail: 0.10, platformFit: 0.12)
        default:
            return ScoringWeights.default
        }
    }
}

public struct ScoringWeights: Sendable {
    public var hook: Double
    public var visual: Double
    public var audio: Double
    public var lighting: Double
    public var background: Double
    public var caption: Double
    public var thumbnail: Double
    public var platformFit: Double

    public init(hook: Double, visual: Double, audio: Double, lighting: Double,
                background: Double, caption: Double, thumbnail: Double, platformFit: Double) {
        self.hook        = hook
        self.visual      = visual
        self.audio       = audio
        self.lighting    = lighting
        self.background  = background
        self.caption     = caption
        self.thumbnail   = thumbnail
        self.platformFit = platformFit
    }

    public static let `default` = ScoringWeights(
        hook: 0.20, visual: 0.15, audio: 0.15,
        lighting: 0.10, background: 0.10, caption: 0.10,
        thumbnail: 0.10, platformFit: 0.10
    )

    public var sum: Double {
        hook + visual + audio + lighting + background + caption + thumbnail + platformFit
    }
}

// MARK: - Export Platform

public enum ExportPlatform: String, Codable, CaseIterable, Identifiable, Sendable {
    case instagramReel  = "instagram_reel"
    case instagramStory = "instagram_story"
    case facebookReel   = "facebook_reel"
    case tiktok         = "tiktok"
    case youtubeShorts  = "youtube_shorts"
    case whatsapp       = "whatsapp"
    case snapchat       = "snapchat"
    case linkedin       = "linkedin"
    case gallery        = "gallery"

    public var id: String { rawValue }

    public var displayTitle: String {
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

    public var recommendedAspectRatio: AspectRatio {
        switch self {
        case .instagramReel, .instagramStory, .tiktok,
             .youtubeShorts, .whatsapp, .snapchat, .facebookReel:
            return .nineBySixteen
        case .linkedin:
            return .oneByOne
        case .gallery:
            return .nineBySixteen
        }
    }

    public var postingSteps: [String] {
        switch self {
        case .instagramReel:
            return ["Tap + in Instagram", "Select Reel", "Choose from gallery", "Paste your caption", "Add hashtags & share"]
        case .instagramStory:
            return ["Tap + in Instagram", "Select Story", "Choose your video/photo", "Add stickers & share"]
        case .tiktok:
            return ["Tap + in TikTok", "Upload from gallery", "Paste caption", "Add music & post"]
        case .youtubeShorts:
            return ["Tap + in YouTube", "Create a Short", "Upload from gallery", "Add title & description"]
        case .whatsapp:
            return ["Open WhatsApp", "Tap Status tab", "Tap camera icon", "Select video & share"]
        default:
            return ["Save to gallery", "Open the app", "Upload & paste caption"]
        }
    }
}

public enum AspectRatio: String, Codable, Sendable {
    case nineBySixteen = "9:16"
    case oneByOne      = "1:1"
    case fourByFive    = "4:5"
    case sixteenByNine = "16:9"

    public var cgRatio: Double {
        switch self {
        case .nineBySixteen: return 9.0 / 16.0
        case .oneByOne:      return 1.0
        case .fourByFive:    return 4.0 / 5.0
        case .sixteenByNine: return 16.0 / 9.0
        }
    }
}

// MARK: - Caption

public enum CaptionTone: String, Codable, CaseIterable, Sendable {
    case funny, savage, emotional, professional, minimal
    case storytelling, creator, sales, luxury, hindi, hinglish

    public var displayTitle: String {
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

    public var emoji: String {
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

public struct CaptionSuggestion: Identifiable, Codable, Sendable {
    public let id: String
    public var projectId: String
    public var platform: ExportPlatform
    public var tone: CaptionTone
    public var language: String
    public var captionText: String
    public var hashtags: [String]
    public var cta: String?
    public var score: Double
    public var isSelected: Bool
    public var hookLine: String?

    public init(id: String, projectId: String, platform: ExportPlatform, tone: CaptionTone,
                language: String, captionText: String, hashtags: [String], cta: String?,
                score: Double, isSelected: Bool, hookLine: String?) {
        self.id = id; self.projectId = projectId; self.platform = platform
        self.tone = tone; self.language = language; self.captionText = captionText
        self.hashtags = hashtags; self.cta = cta; self.score = score
        self.isSelected = isSelected; self.hookLine = hookLine
    }
}

// MARK: - Media Project

public enum ProjectType: String, Codable, Sendable {
    case reel, story, photo, shortVideo = "short_video"
}

public enum SourceType: String, Codable, Sendable {
    case recorded, imported, template
}

public enum ProjectStatus: String, Codable, Sendable {
    case draft, uploading, processing, analyzed, edited, exported

    public var displayTitle: String {
        switch self {
        case .draft:      return "Draft"
        case .uploading:  return "Uploading..."
        case .processing: return "Processing..."
        case .analyzed:   return "Analyzed"
        case .edited:     return "Edited"
        case .exported:   return "Exported"
        }
    }
}

public struct MediaProject: Identifiable, Codable, Sendable {
    public let id: String
    public var userId: String
    public var projectType: ProjectType
    public var sourceType: SourceType
    public var status: ProjectStatus
    public var title: String?
    public var originalMediaURL: String?
    public var processedMediaURL: String?
    public var thumbnailURL: String?
    public var duration: Double?
    public var aspectRatio: AspectRatio
    public var language: String
    public var contentCategory: ContentCategory
    public var targetPlatform: ExportPlatform?
    public var createdAt: Date
    public var updatedAt: Date
    public var analysis: AIAnalysis?
    public var selectedCaption: CaptionSuggestion?
    public var selectedThumbnailIndex: Int?

    public init(id: String, userId: String, projectType: ProjectType, sourceType: SourceType,
                status: ProjectStatus, title: String?, originalMediaURL: String?,
                processedMediaURL: String?, thumbnailURL: String?, duration: Double?,
                aspectRatio: AspectRatio, language: String, contentCategory: ContentCategory,
                targetPlatform: ExportPlatform?, createdAt: Date, updatedAt: Date,
                analysis: AIAnalysis?, selectedCaption: CaptionSuggestion?,
                selectedThumbnailIndex: Int?) {
        self.id = id; self.userId = userId; self.projectType = projectType
        self.sourceType = sourceType; self.status = status; self.title = title
        self.originalMediaURL = originalMediaURL; self.processedMediaURL = processedMediaURL
        self.thumbnailURL = thumbnailURL; self.duration = duration
        self.aspectRatio = aspectRatio; self.language = language
        self.contentCategory = contentCategory; self.targetPlatform = targetPlatform
        self.createdAt = createdAt; self.updatedAt = updatedAt
        self.analysis = analysis; self.selectedCaption = selectedCaption
        self.selectedThumbnailIndex = selectedThumbnailIndex
    }
}

// MARK: - Badge

public enum Badge: String, CaseIterable, Sendable {
    case firstPostReady, cameraConfident, betterHook, clearVoice, cleanEdit, storyReady, reelReady

    public var displayTitle: String {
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
}
