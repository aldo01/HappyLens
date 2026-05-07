import Foundation

// MARK: - AI Analysis Models

enum InsightSeverity: String, Codable {
    case critical = "critical"   // must fix
    case high     = "high"       // strongly recommended
    case medium   = "medium"     // suggested improvement
    case low      = "low"        // nice to have
}

enum InsightCategory: String, Codable {
    case hook        = "hook"
    case visual      = "visual"
    case lighting    = "lighting"
    case audio       = "audio"
    case background  = "background"
    case caption     = "caption"
    case thumbnail   = "thumbnail"
    case platformFit = "platform_fit"
    case safety      = "safety"
}

struct AIAnalysis: Identifiable, Codable {
    let id: String
    var projectId: String
    var overallScore: Double        // 0–100
    var hookScore: Double
    var visualScore: Double
    var lightingScore: Double
    var audioScore: Double
    var captionScore: Double
    var thumbnailScore: Double
    var platformFitScore: Double
    var riskScore: Double           // 0 = safe, 100 = flagged
    var confidenceLabel: ConfidenceLabel
    var insights: [AIInsight]
    var positiveHighlight: String   // "What's good" message
    var analyzedAt: Date

    var isReadyToPost: Bool { overallScore >= 70 && riskScore <= 20 }
}

enum ConfidenceLabel: String, Codable {
    case notReady       = "not_ready"       // < 50
    case needsWork      = "needs_work"      // 50–64
    case almostThere    = "almost_there"    // 65–74
    case lookingGood    = "looking_good"    // 75–84
    case postReady      = "post_ready"      // 85–94
    case exceptional    = "exceptional"     // 95+

    var displayTitle: String {
        switch self {
        case .notReady:    return "Needs More Work"
        case .needsWork:   return "Getting There"
        case .almostThere: return "Almost There!"
        case .lookingGood: return "Looking Good"
        case .postReady:   return "Post Ready ✓"
        case .exceptional: return "Exceptional ✨"
        }
    }

    var emoji: String {
        switch self {
        case .notReady:    return "🔧"
        case .needsWork:   return "📈"
        case .almostThere: return "⚡"
        case .lookingGood: return "🌟"
        case .postReady:   return "✅"
        case .exceptional: return "🚀"
        }
    }

    static func from(score: Double) -> ConfidenceLabel {
        switch score {
        case 95...:     return .exceptional
        case 85..<95:   return .postReady
        case 75..<85:   return .lookingGood
        case 65..<75:   return .almostThere
        case 50..<65:   return .needsWork
        default:        return .notReady
        }
    }
}

struct AIInsight: Identifiable, Codable {
    let id: String
    var analysisId: String
    var category: InsightCategory
    var severity: InsightSeverity
    var message: String            // Human-readable, supportive
    var suggestedAction: String
    var autoFixAvailable: Bool
    var autoFixParams: [String: String]?
}

// MARK: - Edit Suggestion

struct EditSuggestion: Identifiable, Codable {
    let id: String
    var projectId: String
    var editType: EditType
    var parametersJSON: [String: String]
    var previewURL: String?
    var applied: Bool
    var displayTitle: String
    var displayDescription: String
}

enum EditType: String, Codable {
    case trimStart     = "trim_start"
    case trimEnd       = "trim_end"
    case cropFrame     = "crop_frame"
    case addCaption    = "add_caption"
    case enhanceAudio  = "enhance_audio"
    case removeNoise   = "remove_noise"
    case removeSilence = "remove_silence"
    case improveLight  = "improve_lighting"
    case blurBg        = "blur_background"
    case applyFilter   = "apply_filter"
    case addThumbnail  = "add_thumbnail"
}
