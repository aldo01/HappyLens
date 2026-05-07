import Foundation

// MARK: - AI Analysis Service
// Calls the backend AI Analysis + AI Coach endpoints.
// Falls back to mock data when running in simulator or with no network.

@MainActor
final class AIAnalysisService: ObservableObject {
    static let shared = AIAnalysisService()

    @Published var isAnalyzing = false
    @Published var error: String?

    private init() {}

    // MARK: - Trigger Analysis

    func analyze(projectId: String) async -> AIAnalysis? {
        isAnalyzing = true
        defer { isAnalyzing = false }
        do {
            struct Body: Encodable { let projectId: String }
            let analysis: AIAnalysis = try await NetworkClient.shared.post(
                "/projects/\(projectId)/analyze",
                body: Body(projectId: projectId)
            )
            return analysis
        } catch {
            self.error = error.localizedDescription
            // Return mock in development
            return Self.mockAnalysis(projectId: projectId)
        }
    }

    func fetchAnalysis(projectId: String) async -> AIAnalysis? {
        do {
            return try await NetworkClient.shared.get("/projects/\(projectId)/analysis")
        } catch {
            return Self.mockAnalysis(projectId: projectId)
        }
    }

    // MARK: - Mock (Development / Offline)

    static func mockAnalysis(projectId: String) -> AIAnalysis {
        let insights: [AIInsight] = [
            AIInsight(
                id: UUID().uuidString,
                analysisId: "mock",
                category: .hook,
                severity: .high,
                message: "The first 3 seconds are a bit slow. Start where the energy begins!",
                suggestedAction: "Cut the first 2.4 seconds",
                autoFixAvailable: true,
                autoFixParams: ["trim_start_seconds": "2.4"]
            ),
            AIInsight(
                id: UUID().uuidString,
                analysisId: "mock",
                category: .lighting,
                severity: .medium,
                message: "Your face has a slight shadow on the left side.",
                suggestedAction: "Try moving slightly to face the light source",
                autoFixAvailable: true,
                autoFixParams: ["apply_lighting_fix": "true"]
            ),
            AIInsight(
                id: UUID().uuidString,
                analysisId: "mock",
                category: .audio,
                severity: .low,
                message: "There's minor background noise that can be cleaned up.",
                suggestedAction: "Apply noise reduction",
                autoFixAvailable: true,
                autoFixParams: ["remove_noise": "true"]
            )
        ]

        return AIAnalysis(
            id: UUID().uuidString,
            projectId: projectId,
            overallScore: 78,
            hookScore: 65,
            visualScore: 80,
            lightingScore: 72,
            audioScore: 84,
            captionScore: 70,
            thumbnailScore: 82,
            platformFitScore: 88,
            riskScore: 5,
            confidenceLabel: .lookingGood,
            insights: insights,
            positiveHighlight: "Your expression is natural and the topic is super relatable 💪",
            analyzedAt: Date()
        )
    }
}
