import Foundation

// MARK: - AI Analysis

public enum InsightSeverity: String, Codable, Sendable {
    case critical, high, medium, low

    public var priority: Int {
        switch self {
        case .critical: return 4
        case .high:     return 3
        case .medium:   return 2
        case .low:      return 1
        }
    }
}

public enum InsightCategory: String, Codable, Sendable {
    case hook, visual, lighting, audio, background, caption, thumbnail, platformFit, safety

    public var displayTitle: String {
        switch self {
        case .hook:        return "Hook"
        case .visual:      return "Visual"
        case .lighting:    return "Lighting"
        case .audio:       return "Audio"
        case .background:  return "Background"
        case .caption:     return "Caption"
        case .thumbnail:   return "Thumbnail"
        case .platformFit: return "Platform Fit"
        case .safety:      return "Safety"
        }
    }
}

public struct AIInsight: Identifiable, Codable, Sendable {
    public let id: String
    public var analysisId: String
    public var category: InsightCategory
    public var severity: InsightSeverity
    public var message: String
    public var suggestedAction: String
    public var autoFixAvailable: Bool
    public var autoFixParams: [String: String]?

    public init(id: String, analysisId: String, category: InsightCategory,
                severity: InsightSeverity, message: String, suggestedAction: String,
                autoFixAvailable: Bool, autoFixParams: [String: String]?) {
        self.id = id; self.analysisId = analysisId; self.category = category
        self.severity = severity; self.message = message
        self.suggestedAction = suggestedAction; self.autoFixAvailable = autoFixAvailable
        self.autoFixParams = autoFixParams
    }
}

public enum ConfidenceLabel: String, Codable, Sendable {
    case notReady, needsWork, almostThere, lookingGood, postReady, exceptional

    public var displayTitle: String {
        switch self {
        case .notReady:    return "Needs More Work"
        case .needsWork:   return "Getting There"
        case .almostThere: return "Almost There!"
        case .lookingGood: return "Looking Good"
        case .postReady:   return "Post Ready ✓"
        case .exceptional: return "Exceptional ✨"
        }
    }

    public var emoji: String {
        switch self {
        case .notReady:    return "🔧"
        case .needsWork:   return "📈"
        case .almostThere: return "⚡"
        case .lookingGood: return "🌟"
        case .postReady:   return "✅"
        case .exceptional: return "🚀"
        }
    }

    public static func from(score: Double) -> ConfidenceLabel {
        switch score {
        case 95...:    return .exceptional
        case 85..<95:  return .postReady
        case 75..<85:  return .lookingGood
        case 65..<75:  return .almostThere
        case 50..<65:  return .needsWork
        default:       return .notReady
        }
    }
}

public struct AIAnalysis: Identifiable, Codable, Sendable {
    public let id: String
    public var projectId: String
    public var overallScore: Double
    public var hookScore: Double
    public var visualScore: Double
    public var lightingScore: Double
    public var audioScore: Double
    public var captionScore: Double
    public var thumbnailScore: Double
    public var platformFitScore: Double
    public var riskScore: Double
    public var confidenceLabel: ConfidenceLabel
    public var insights: [AIInsight]
    public var positiveHighlight: String
    public var analyzedAt: Date

    public var isReadyToPost: Bool { overallScore >= 70 && riskScore <= 20 }

    public init(id: String, projectId: String, overallScore: Double, hookScore: Double,
                visualScore: Double, lightingScore: Double, audioScore: Double,
                captionScore: Double, thumbnailScore: Double, platformFitScore: Double,
                riskScore: Double, confidenceLabel: ConfidenceLabel, insights: [AIInsight],
                positiveHighlight: String, analyzedAt: Date) {
        self.id = id; self.projectId = projectId; self.overallScore = overallScore
        self.hookScore = hookScore; self.visualScore = visualScore
        self.lightingScore = lightingScore; self.audioScore = audioScore
        self.captionScore = captionScore; self.thumbnailScore = thumbnailScore
        self.platformFitScore = platformFitScore; self.riskScore = riskScore
        self.confidenceLabel = confidenceLabel; self.insights = insights
        self.positiveHighlight = positiveHighlight; self.analyzedAt = analyzedAt
    }
}

// MARK: - Scoring Engine

public struct ScoringEngine {
    /// Compute overall Post Confidence score from component scores + weights.
    public static func computeOverall(
        hook: Double, visual: Double, audio: Double, lighting: Double,
        background: Double, caption: Double, thumbnail: Double, platformFit: Double,
        weights: ScoringWeights = .default,
        riskPenalty: Double = 0
    ) -> Double {
        let raw = hook        * weights.hook
                + visual      * weights.visual
                + audio       * weights.audio
                + lighting    * weights.lighting
                + background  * weights.background
                + caption     * weights.caption
                + thumbnail   * weights.thumbnail
                + platformFit * weights.platformFit
        return max(0, min(100, raw - riskPenalty)).rounded()
    }

    /// Re-score after applying a fix — boosts the affected dimension by `boost` points.
    public static func reScore(analysis: AIAnalysis, fixedCategory: InsightCategory,
                                boost: Double = 8.0,
                                weights: ScoringWeights = .default) -> AIAnalysis {
        var a = analysis
        switch fixedCategory {
        case .hook:        a.hookScore        = min(100, a.hookScore        + boost)
        case .lighting:    a.lightingScore    = min(100, a.lightingScore    + boost)
        case .audio:       a.audioScore       = min(100, a.audioScore       + boost)
        case .caption:     a.captionScore     = min(100, a.captionScore     + boost)
        case .thumbnail:   a.thumbnailScore   = min(100, a.thumbnailScore   + boost)
        case .platformFit: a.platformFitScore = min(100, a.platformFitScore + boost)
        case .visual:      a.visualScore      = min(100, a.visualScore      + boost)
        case .background, .safety: break
        }
        a.overallScore = computeOverall(
            hook: a.hookScore, visual: a.visualScore, audio: a.audioScore,
            lighting: a.lightingScore, background: 80,
            caption: a.captionScore, thumbnail: a.thumbnailScore,
            platformFit: a.platformFitScore, weights: weights
        )
        a.confidenceLabel = ConfidenceLabel.from(score: a.overallScore)
        return a
    }

    /// Generate mock analysis (used in development & offline mode).
    public static func mockAnalysis(projectId: String) -> AIAnalysis {
        let insights: [AIInsight] = [
            AIInsight(id: "i1", analysisId: "mock", category: .hook, severity: .high,
                      message: "The first 3 seconds are slow. Start where the energy begins!",
                      suggestedAction: "Cut the first 2.4 seconds",
                      autoFixAvailable: true, autoFixParams: ["trim_start_seconds": "2.4"]),
            AIInsight(id: "i2", analysisId: "mock", category: .lighting, severity: .medium,
                      message: "Your face has a slight shadow on the left side.",
                      suggestedAction: "Try moving slightly to face the light source",
                      autoFixAvailable: true, autoFixParams: ["apply_lighting_fix": "true"]),
            AIInsight(id: "i3", analysisId: "mock", category: .audio, severity: .low,
                      message: "There's minor background noise that can be cleaned up.",
                      suggestedAction: "Apply noise reduction",
                      autoFixAvailable: true, autoFixParams: ["remove_noise": "true"])
        ]
        return AIAnalysis(
            id: "mock_\(projectId)", projectId: projectId,
            overallScore: 78, hookScore: 65, visualScore: 80, lightingScore: 72,
            audioScore: 84, captionScore: 70, thumbnailScore: 82, platformFitScore: 88,
            riskScore: 5, confidenceLabel: .lookingGood,
            insights: insights,
            positiveHighlight: "Your expression is natural and the topic is super relatable 💪",
            analyzedAt: Date()
        )
    }

    /// Generate mock captions for a project.
    public static func mockCaptions(projectId: String, platform: ExportPlatform,
                                     category: ContentCategory) -> [CaptionSuggestion] {
        let entries: [(CaptionTone, String, String?, [String])] = [
            (.funny,        "Me trying to be productive vs what actually happens 😂",
             "Save this for your relatable mood 👇",
             ["#relatable", "#humor", "#viral", "#fyp"]),
            (.minimal,      "Living in the moment ✨", nil,
             ["#vibes", "#aesthetic", "#minimal"]),
            (.storytelling, "This moment reminded me that small things matter the most.",
             "What's your version of this? Tell me below 👇",
             ["#storytelling", "#moments", "#life", "#real"]),
            (.creator,      "POV: You just unlocked the creator era 🔥", "Follow for more →",
             ["#creator", "#contentcreator", "#reels", "#explore"]),
            (.professional, "Sharing something I've been working on. Feedback welcome.", nil,
             ["#work", "#growth", "#linkedin"])
        ]
        return entries.map { (tone, text, cta, hashtags) in
            CaptionSuggestion(
                id: UUID().uuidString, projectId: projectId, platform: platform,
                tone: tone, language: "en", captionText: text, hashtags: hashtags,
                cta: cta, score: Double.random(in: 72...95), isSelected: false,
                hookLine: String(text.split(separator: " ").prefix(5).joined(separator: " "))
            )
        }
    }
}
