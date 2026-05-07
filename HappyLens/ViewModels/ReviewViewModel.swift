import Foundation
import Combine

// MARK: - Review ViewModel

@MainActor
final class ReviewViewModel: ObservableObject {
    @Published var analysis: AIAnalysis?
    @Published var captions: [CaptionSuggestion] = []
    @Published var editSuggestions: [EditSuggestion] = []
    @Published var isAnalyzing = false
    @Published var isApplyingFix = false
    @Published var showDetailedBreakdown = false
    @Published var project: MediaProject

    private let aiService   = AIAnalysisService.shared
    private let captionSvc  = CaptionService.shared

    init(project: MediaProject) {
        self.project = project
    }

    // MARK: - Trigger AI Analysis

    func analyze() async {
        isAnalyzing = true
        defer { isAnalyzing = false }
        analysis = await aiService.analyze(projectId: project.id)
        // Also kick off caption generation
        if let analysis {
            _ = analysis  // suppress warning
            captions = await captionSvc.generateCaptions(
                projectId: project.id,
                platform: project.targetPlatform ?? .instagramReel,
                category: project.contentCategory
            )
        }
    }

    // MARK: - Apply auto-fix

    func applyAutoFix(_ insight: AIInsight) async {
        isApplyingFix = true
        defer { isApplyingFix = false }
        // Signal backend to apply fix; update local state optimistically
        let edit = EditSuggestion(
            id: UUID().uuidString,
            projectId: project.id,
            editType: editType(for: insight),
            parametersJSON: insight.autoFixParams ?? [:],
            previewURL: nil,
            applied: true,
            displayTitle: autoFixTitle(for: insight.category),
            displayDescription: insight.suggestedAction
        )
        editSuggestions.append(edit)

        // Re-score locally by boosting relevant score
        if var current = analysis {
            current = boostScore(current, for: insight.category)
            analysis = current
        }
    }

    func selectCaption(_ caption: CaptionSuggestion) {
        for i in captions.indices { captions[i].isSelected = false }
        if let idx = captions.firstIndex(where: { $0.id == caption.id }) {
            captions[idx].isSelected = true
        }
    }

    var selectedCaption: CaptionSuggestion? {
        captions.first(where: { $0.isSelected })
    }

    // MARK: - Top 3 priority insights

    var topInsights: [AIInsight] {
        guard let analysis else { return [] }
        return analysis.insights
            .sorted { $0.severity.priority > $1.severity.priority }
            .prefix(3)
            .map { $0 }
    }

    // MARK: - Helpers

    private func editType(for insight: AIInsight) -> EditType {
        switch insight.category {
        case .hook:       return .trimStart
        case .lighting:   return .improveLight
        case .audio:      return .removeNoise
        case .background: return .blurBg
        case .caption:    return .addCaption
        case .thumbnail:  return .addThumbnail
        default:          return .applyFilter
        }
    }

    private func autoFixTitle(for category: InsightCategory) -> String {
        switch category {
        case .hook:        return "Trimmed weak opening"
        case .lighting:    return "Enhanced lighting"
        case .audio:       return "Noise removed"
        case .background:  return "Background cleaned"
        case .caption:     return "Caption added"
        case .thumbnail:   return "Best thumbnail selected"
        default:           return "Fix applied"
        }
    }

    private func boostScore(_ analysis: AIAnalysis, for category: InsightCategory) -> AIAnalysis {
        var a = analysis
        let boost = 8.0
        switch category {
        case .hook:        a.hookScore        = min(100, a.hookScore + boost)
        case .lighting:    a.lightingScore    = min(100, a.lightingScore + boost)
        case .audio:       a.audioScore       = min(100, a.audioScore + boost)
        case .caption:     a.captionScore     = min(100, a.captionScore + boost)
        case .thumbnail:   a.thumbnailScore   = min(100, a.thumbnailScore + boost)
        case .platformFit: a.platformFitScore = min(100, a.platformFitScore + boost)
        default: break
        }
        // Recompute overall using default weights
        let w = ScoringWeights.default
        a.overallScore = (
            a.hookScore        * w.hook +
            a.visualScore      * w.visual +
            a.audioScore       * w.audio +
            a.lightingScore    * w.lighting +
            a.thumbnailScore   * w.thumbnail +
            a.captionScore     * w.caption +
            a.platformFitScore * w.platformFit
        ).rounded()
        a.confidenceLabel = ConfidenceLabel.from(score: a.overallScore)
        return a
    }
}

extension InsightSeverity {
    var priority: Int {
        switch self {
        case .critical: return 4
        case .high:     return 3
        case .medium:   return 2
        case .low:      return 1
        }
    }
}
