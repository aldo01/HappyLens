import Foundation

// MARK: - Content & Category Models

enum ContentCategory: String, Codable, CaseIterable {
    case photo        = "photo"
    case reel         = "reel"
    case story        = "story"
    case singing      = "singing"
    case comedy       = "comedy"
    case dance        = "dance"
    case outfit       = "outfit"
    case travel       = "travel"
    case food         = "food"
    case linkedin     = "linkedin"
    case dating       = "dating"
    case smallBiz     = "small_business"
    case publicSpeak  = "public_speaking"
    case randomIdea   = "random_idea"

    var displayTitle: String {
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

    var emoji: String {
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

    /// Scoring weight overrides for this content type.
    var scoringWeights: ScoringWeights {
        switch self {
        case .comedy:
            return ScoringWeights(hook: 0.30, visual: 0.10, audio: 0.15, lighting: 0.08, background: 0.07, caption: 0.12, thumbnail: 0.10, platformFit: 0.08)
        case .singing:
            return ScoringWeights(hook: 0.10, visual: 0.12, audio: 0.35, lighting: 0.10, background: 0.07, caption: 0.10, thumbnail: 0.08, platformFit: 0.08)
        case .outfit, .dance:
            return ScoringWeights(hook: 0.15, visual: 0.28, audio: 0.08, lighting: 0.18, background: 0.10, caption: 0.10, thumbnail: 0.08, platformFit: 0.08)
        case .smallBiz, .linkedin:
            return ScoringWeights(hook: 0.15, visual: 0.12, audio: 0.15, lighting: 0.08, background: 0.08, caption: 0.20, thumbnail: 0.10, platformFit: 0.12)
        default:
            return ScoringWeights.default
        }
    }
}

struct ScoringWeights {
    var hook: Double
    var visual: Double
    var audio: Double
    var lighting: Double
    var background: Double
    var caption: Double
    var thumbnail: Double
    var platformFit: Double

    static let `default` = ScoringWeights(
        hook: 0.20, visual: 0.15, audio: 0.15,
        lighting: 0.10, background: 0.10, caption: 0.10,
        thumbnail: 0.10, platformFit: 0.10
    )
}

// MARK: - Media Project Models

enum ProjectType: String, Codable {
    case reel, story, photo, shortVideo = "short_video"
}

enum SourceType: String, Codable {
    case recorded = "recorded"
    case imported = "imported"
    case template = "template"
}

enum ProjectStatus: String, Codable {
    case draft         = "draft"
    case uploading     = "uploading"
    case processing    = "processing"
    case analyzed      = "analyzed"
    case edited        = "edited"
    case exported      = "exported"
}

struct MediaProject: Identifiable, Codable {
    let id: String
    var userId: String
    var projectType: ProjectType
    var sourceType: SourceType
    var status: ProjectStatus
    var title: String?
    var originalMediaURL: String?
    var processedMediaURL: String?
    var thumbnailURL: String?
    var duration: Double?          // seconds
    var aspectRatio: AspectRatio
    var language: String
    var contentCategory: ContentCategory
    var targetPlatform: ExportPlatform?
    var createdAt: Date
    var updatedAt: Date
    var analysis: AIAnalysis?
    var selectedCaption: CaptionSuggestion?
    var selectedThumbnailIndex: Int?
}

struct MediaAsset: Identifiable, Codable {
    let id: String
    var projectId: String
    var assetType: String        // video, audio, frame, thumbnail
    var storageURL: String
    var codec: String?
    var resolution: String?
    var sizeMB: Double
    var duration: Double?
    var checksum: String?
    var createdAt: Date
}
