import Testing
@testable import HappyLensCore

// ============================================================
// MARK: - Scoring Engine Tests
// ============================================================

final class ScoringEngineTests: XCTestCase {

    // Default weights must sum to exactly 1.0
    func test_defaultWeightsSum() {
        let w = ScoringWeights.default
        XCTAssertEqual(w.sum, 1.0, accuracy: 0.001,
                       "Default scoring weights must sum to 1.0 (got \(w.sum))")
    }

    // Comedy weights must also sum to 1.0
    func test_contentTypeWeightsSum() {
        for category in ContentCategory.allCases {
            let w = category.scoringWeights
            XCTAssertEqual(w.sum, 1.0, accuracy: 0.001,
                           "\(category.displayTitle) weights sum to \(w.sum), expected 1.0")
        }
    }

    // Perfect scores → 100
    func test_perfectScoreProduces100() {
        let score = ScoringEngine.computeOverall(
            hook: 100, visual: 100, audio: 100, lighting: 100,
            background: 100, caption: 100, thumbnail: 100, platformFit: 100
        )
        XCTAssertEqual(score, 100)
    }

    // Zero scores → 0
    func test_zeroScoreProduces0() {
        let score = ScoringEngine.computeOverall(
            hook: 0, visual: 0, audio: 0, lighting: 0,
            background: 0, caption: 0, thumbnail: 0, platformFit: 0
        )
        XCTAssertEqual(score, 0)
    }

    // Known formula cross-check using default weights
    func test_knownScoreCalculation() {
        // 20%*80 + 15%*70 + 15%*90 + 10%*60 + 10%*80 + 10%*75 + 10%*85 + 10%*88 = ?
        let expected = (0.20*80 + 0.15*70 + 0.15*90 + 0.10*60 +
                        0.10*80 + 0.10*75 + 0.10*85 + 0.10*88).rounded()
        let actual = ScoringEngine.computeOverall(
            hook: 80, visual: 70, audio: 90, lighting: 60,
            background: 80, caption: 75, thumbnail: 85, platformFit: 88
        )
        XCTAssertEqual(actual, expected, accuracy: 0.5)
    }

    // Risk penalty reduces score
    func test_riskPenaltyReducesScore() {
        let base   = ScoringEngine.computeOverall(
            hook: 80, visual: 80, audio: 80, lighting: 80,
            background: 80, caption: 80, thumbnail: 80, platformFit: 80)
        let risky  = ScoringEngine.computeOverall(
            hook: 80, visual: 80, audio: 80, lighting: 80,
            background: 80, caption: 80, thumbnail: 80, platformFit: 80,
            riskPenalty: 15)
        XCTAssertEqual(base - risky, 15, accuracy: 1.0)
    }

    // Score is clamped between 0–100
    func test_scoreClamped() {
        let over = ScoringEngine.computeOverall(
            hook: 150, visual: 150, audio: 150, lighting: 150,
            background: 150, caption: 150, thumbnail: 150, platformFit: 150)
        XCTAssertEqual(over, 100)

        let under = ScoringEngine.computeOverall(
            hook: -50, visual: -50, audio: -50, lighting: -50,
            background: -50, caption: -50, thumbnail: -50, platformFit: -50)
        XCTAssertEqual(under, 0)
    }

    // Re-scoring after fix boosts dimension and recalculates overall
    func test_reScoreBoostsDimension() {
        let analysis = ScoringEngine.mockAnalysis(projectId: "test")
        let before = analysis.hookScore
        let after  = ScoringEngine.reScore(analysis: analysis, fixedCategory: .hook, boost: 10)
        XCTAssertEqual(after.hookScore, min(100, before + 10), accuracy: 0.1)
        XCTAssertGreaterThan(after.overallScore, analysis.overallScore - 1)
    }

    // Re-score should not exceed 100 per dimension
    func test_reScoreNeverExceeds100() {
        var a = ScoringEngine.mockAnalysis(projectId: "test")
        a.hookScore = 97
        let after = ScoringEngine.reScore(analysis: a, fixedCategory: .hook, boost: 10)
        XCTAssertLessThanOrEqual(after.hookScore, 100)
    }

    // Re-score updates confidence label consistently
    func test_reScoreUpdatesConfidenceLabel() {
        var a = ScoringEngine.mockAnalysis(projectId: "test")
        a.overallScore = 63  // needsWork
        a.confidenceLabel = .needsWork
        // Boost all dimensions to push score above 75
        var boosted = a
        boosted = ScoringEngine.reScore(analysis: boosted, fixedCategory: .hook, boost: 20)
        XCTAssertEqual(boosted.confidenceLabel, ConfidenceLabel.from(score: boosted.overallScore))
    }
}

// ============================================================
// MARK: - ConfidenceLabel Tests
// ============================================================

final class ConfidenceLabelTests: XCTestCase {

    func test_labelBoundaries() {
        XCTAssertEqual(ConfidenceLabel.from(score: 0),   .notReady)
        XCTAssertEqual(ConfidenceLabel.from(score: 49),  .notReady)
        XCTAssertEqual(ConfidenceLabel.from(score: 50),  .needsWork)
        XCTAssertEqual(ConfidenceLabel.from(score: 64),  .needsWork)
        XCTAssertEqual(ConfidenceLabel.from(score: 65),  .almostThere)
        XCTAssertEqual(ConfidenceLabel.from(score: 74),  .almostThere)
        XCTAssertEqual(ConfidenceLabel.from(score: 75),  .lookingGood)
        XCTAssertEqual(ConfidenceLabel.from(score: 84),  .lookingGood)
        XCTAssertEqual(ConfidenceLabel.from(score: 85),  .postReady)
        XCTAssertEqual(ConfidenceLabel.from(score: 94),  .postReady)
        XCTAssertEqual(ConfidenceLabel.from(score: 95),  .exceptional)
        XCTAssertEqual(ConfidenceLabel.from(score: 100), .exceptional)
    }

    func test_allLabelsHaveDisplayTitle() {
        for label in [ConfidenceLabel.notReady, .needsWork, .almostThere,
                      .lookingGood, .postReady, .exceptional] {
            XCTAssertFalse(label.displayTitle.isEmpty)
            XCTAssertFalse(label.emoji.isEmpty)
        }
    }

    func test_isReadyToPost() {
        let ready = AIAnalysis(
            id: "r", projectId: "p", overallScore: 72,
            hookScore: 80, visualScore: 80, lightingScore: 80, audioScore: 80,
            captionScore: 80, thumbnailScore: 80, platformFitScore: 80,
            riskScore: 10, confidenceLabel: .lookingGood, insights: [],
            positiveHighlight: "", analyzedAt: Date()
        )
        XCTAssertTrue(ready.isReadyToPost)

        let notReady = AIAnalysis(
            id: "nr", projectId: "p", overallScore: 60,
            hookScore: 60, visualScore: 60, lightingScore: 60, audioScore: 60,
            captionScore: 60, thumbnailScore: 60, platformFitScore: 60,
            riskScore: 5, confidenceLabel: .needsWork, insights: [],
            positiveHighlight: "", analyzedAt: Date()
        )
        XCTAssertFalse(notReady.isReadyToPost)

        let risky = AIAnalysis(
            id: "ri", projectId: "p", overallScore: 80,
            hookScore: 80, visualScore: 80, lightingScore: 80, audioScore: 80,
            captionScore: 80, thumbnailScore: 80, platformFitScore: 80,
            riskScore: 25, confidenceLabel: .lookingGood, insights: [],
            positiveHighlight: "", analyzedAt: Date()
        )
        XCTAssertFalse(risky.isReadyToPost, "High risk score should block readiness")
    }
}

// ============================================================
// MARK: - Mock Data Tests
// ============================================================

final class MockDataTests: XCTestCase {

    func test_mockAnalysisStructure() {
        let a = ScoringEngine.mockAnalysis(projectId: "abc")
        XCTAssertEqual(a.projectId, "abc")
        XCTAssertGreaterThan(a.overallScore, 0)
        XCTAssertLessThanOrEqual(a.overallScore, 100)
        XCTAssertFalse(a.insights.isEmpty)
        XCTAssertFalse(a.positiveHighlight.isEmpty)
    }

    func test_mockAnalysisInsightsSortedByPriority() {
        let a = ScoringEngine.mockAnalysis(projectId: "x")
        let sorted = a.insights.sorted { $0.severity.priority > $1.severity.priority }
        XCTAssertEqual(a.insights.map(\.id), sorted.map(\.id),
                       "Mock insights should already be in priority order")
    }

    func test_mockCaptionsCount() {
        let caps = ScoringEngine.mockCaptions(projectId: "p", platform: .instagramReel, category: .comedy)
        XCTAssertEqual(caps.count, 5, "Should generate 5 mock captions")
    }

    func test_mockCaptionsAllHaveText() {
        let caps = ScoringEngine.mockCaptions(projectId: "p", platform: .tiktok, category: .dance)
        caps.forEach {
            XCTAssertFalse($0.captionText.isEmpty, "Caption text must not be empty")
            XCTAssertFalse($0.hashtags.isEmpty,    "Hashtags must not be empty")
        }
    }

    func test_mockCaptionsScoresInRange() {
        let caps = ScoringEngine.mockCaptions(projectId: "p", platform: .instagramReel, category: .food)
        caps.forEach {
            XCTAssertGreaterThanOrEqual($0.score, 0)
            XCTAssertLessThanOrEqual($0.score, 100)
        }
    }

    func test_mockCaptionsUniqueTones() {
        let caps = ScoringEngine.mockCaptions(projectId: "p", platform: .instagramReel, category: .reel)
        let tones = Set(caps.map(\.tone))
        XCTAssertGreaterThanOrEqual(tones.count, 4, "Should have at least 4 different tones")
    }
}

// ============================================================
// MARK: - Onboarding State Machine Tests
// ============================================================

final class OnboardingStateTests: XCTestCase {

    func test_initialState() {
        let state = OnboardingState()
        XCTAssertEqual(state.step, .contentType)
        XCTAssertNil(state.selectedCategory)
        XCTAssertNil(state.selectedConfidence)
        XCTAssertFalse(state.canProceedFromContentType)
        XCTAssertFalse(state.canProceedFromConfidence)
        XCTAssertFalse(state.isComplete)
    }

    func test_cannotProceedWithoutSelection() {
        var state = OnboardingState()
        let result = state.proceedToConfidence()
        XCTAssertFalse(result)
        XCTAssertEqual(state.step, .contentType, "Step should not advance without selection")
    }

    func test_proceedToConfidenceAfterCategorySelection() {
        var state = OnboardingState()
        state.selectCategory(.comedy)
        XCTAssertTrue(state.canProceedFromContentType)
        let result = state.proceedToConfidence()
        XCTAssertTrue(result)
        XCTAssertEqual(state.step, .confidenceLevel)
    }

    func test_cannotProceedToCreationModeWithoutConfidence() {
        var state = OnboardingState()
        state.selectCategory(.reel)
        _ = state.proceedToConfidence()
        let result = state.proceedToCreationMode()
        XCTAssertFalse(result)
        XCTAssertEqual(state.step, .confidenceLevel)
    }

    func test_fullOnboardingFlow() {
        var state = OnboardingState()
        state.selectCategory(.travel)
        XCTAssertTrue(state.proceedToConfidence())
        state.selectConfidence(.creator)
        XCTAssertTrue(state.proceedToCreationMode())
        state.selectMode(.recordNow)
        XCTAssertEqual(state.step, .creationMode)
        XCTAssertTrue(state.isComplete)
        XCTAssertEqual(state.selectedCategory,  .travel)
        XCTAssertEqual(state.selectedConfidence, .creator)
        XCTAssertEqual(state.selectedMode,       .recordNow)
    }

    func test_allCategoriesHaveEmoji() {
        ContentCategory.allCases.forEach {
            XCTAssertFalse($0.emoji.isEmpty, "\($0.rawValue) has no emoji")
        }
    }

    func test_allConfidenceLevelsHaveEmoji() {
        ConfidenceLevel.allCases.forEach {
            XCTAssertFalse($0.emoji.isEmpty)
            XCTAssertFalse($0.displayTitle.isEmpty)
        }
    }

    func test_allCreationModesHaveTitle() {
        CreationMode.allCases.forEach {
            XCTAssertFalse($0.displayTitle.isEmpty)
        }
    }
}

// ============================================================
// MARK: - Export Platform Tests
// ============================================================

final class ExportPlatformTests: XCTestCase {

    func test_allPlatformsHavePostingSteps() {
        ExportPlatform.allCases.forEach {
            XCTAssertFalse($0.postingSteps.isEmpty,
                           "\($0.displayTitle) has no posting steps")
        }
    }

    func test_allPlatformsHaveDisplayTitle() {
        ExportPlatform.allCases.forEach {
            XCTAssertFalse($0.displayTitle.isEmpty)
        }
    }

    func test_videoPlaftormsUse916() {
        let videoPlatforms: [ExportPlatform] = [
            .instagramReel, .instagramStory, .tiktok, .youtubeShorts, .whatsapp, .facebookReel
        ]
        videoPlatforms.forEach {
            XCTAssertEqual($0.recommendedAspectRatio, .nineBySixteen,
                           "\($0.displayTitle) should use 9:16")
        }
    }

    func test_linkedInUsesSquare() {
        XCTAssertEqual(ExportPlatform.linkedin.recommendedAspectRatio, .oneByOne)
    }

    func test_aspectRatioValues() {
        XCTAssertEqual(AspectRatio.nineBySixteen.cgRatio, 9.0/16.0, accuracy: 0.001)
        XCTAssertEqual(AspectRatio.oneByOne.cgRatio,      1.0,       accuracy: 0.001)
        XCTAssertEqual(AspectRatio.fourByFive.cgRatio,    4.0/5.0,   accuracy: 0.001)
        XCTAssertEqual(AspectRatio.sixteenByNine.cgRatio, 16.0/9.0,  accuracy: 0.001)
    }
}

// ============================================================
// MARK: - Caption Tone Tests
// ============================================================

final class CaptionToneTests: XCTestCase {

    func test_allTonesHaveDisplayTitle() {
        CaptionTone.allCases.forEach {
            XCTAssertFalse($0.displayTitle.isEmpty)
            XCTAssertFalse($0.emoji.isEmpty)
        }
    }

    func test_captionSuggestionCodable() throws {
        let cap = CaptionSuggestion(
            id: "c1", projectId: "p1", platform: .tiktok, tone: .funny,
            language: "en", captionText: "Hello world", hashtags: ["#test"],
            cta: "Follow!", score: 85, isSelected: false, hookLine: "Hello"
        )
        let data    = try JSONEncoder().encode(cap)
        let decoded = try JSONDecoder().decode(CaptionSuggestion.self, from: data)
        XCTAssertEqual(decoded.id,          cap.id)
        XCTAssertEqual(decoded.captionText, cap.captionText)
        XCTAssertEqual(decoded.tone,        cap.tone)
        XCTAssertEqual(decoded.hashtags,    cap.hashtags)
    }
}

// ============================================================
// MARK: - AI Insight Tests
// ============================================================

final class AIInsightTests: XCTestCase {

    func test_severityPriorityOrder() {
        XCTAssertGreaterThan(InsightSeverity.critical.priority, InsightSeverity.high.priority)
        XCTAssertGreaterThan(InsightSeverity.high.priority,     InsightSeverity.medium.priority)
        XCTAssertGreaterThan(InsightSeverity.medium.priority,   InsightSeverity.low.priority)
    }

    func test_allInsightCategoriesHaveDisplayTitle() {
        let cats: [InsightCategory] = [.hook, .visual, .lighting, .audio, .background,
                                        .caption, .thumbnail, .platformFit, .safety]
        cats.forEach {
            XCTAssertFalse($0.displayTitle.isEmpty)
        }
    }

    func test_insightCodable() throws {
        let insight = AIInsight(
            id: "i1", analysisId: "a1", category: .hook, severity: .high,
            message: "Slow start", suggestedAction: "Trim 2s",
            autoFixAvailable: true, autoFixParams: ["trim": "2.0"]
        )
        let data    = try JSONEncoder().encode(insight)
        let decoded = try JSONDecoder().decode(AIInsight.self, from: data)
        XCTAssertEqual(decoded.id,       insight.id)
        XCTAssertEqual(decoded.category, insight.category)
        XCTAssertEqual(decoded.severity, insight.severity)
        XCTAssertEqual(decoded.autoFixParams?["trim"], "2.0")
    }
}

// ============================================================
// MARK: - Hook & Daily Prompt Tests
// ============================================================

final class PromptLibraryTests: XCTestCase {

    func test_hookPromptNeverEmpty() {
        for i in 0..<HookPromptLibrary.prompts.count {
            XCTAssertFalse(HookPromptLibrary.prompts[i].isEmpty)
        }
    }

    func test_dailyPromptNeverEmpty() {
        XCTAssertFalse(DailyPromptEngine.prompt().isEmpty)
    }

    func test_dailyPromptIsDeterministicForSameDay() {
        let date = Date()
        let p1 = DailyPromptEngine.prompt(for: date)
        let p2 = DailyPromptEngine.prompt(for: date)
        XCTAssertEqual(p1, p2)
    }

    func test_dailyPromptIndexWraps() {
        // Make sure all days in a year produce a valid prompt without crashing
        let calendar = Calendar.current
        var components = DateComponents()
        components.year = 2026
        for day in 1...365 {
            components.dayOfYear = day
            if let date = calendar.date(from: components) {
                let prompt = DailyPromptEngine.prompt(for: date)
                XCTAssertFalse(prompt.isEmpty, "Day \(day) produced empty prompt")
            }
        }
    }
}

// ============================================================
// MARK: - Codable Round-Trip Tests
// ============================================================

final class CodableTests: XCTestCase {

    func test_mediaProjectRoundTrip() throws {
        let project = MediaProject(
            id: "p1", userId: "u1", projectType: .reel, sourceType: .recorded,
            status: .analyzed, title: "My First Reel", originalMediaURL: "file://video.mp4",
            processedMediaURL: nil, thumbnailURL: nil, duration: 15.5,
            aspectRatio: .nineBySixteen, language: "en", contentCategory: .comedy,
            targetPlatform: .instagramReel, createdAt: Date(), updatedAt: Date(),
            analysis: nil, selectedCaption: nil, selectedThumbnailIndex: nil
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(project)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(MediaProject.self, from: data)

        XCTAssertEqual(decoded.id,              project.id)
        XCTAssertEqual(decoded.contentCategory, project.contentCategory)
        XCTAssertEqual(decoded.duration,        project.duration)
        XCTAssertEqual(decoded.aspectRatio,     project.aspectRatio)
        XCTAssertEqual(decoded.status,          project.status)
    }

    func test_aiAnalysisRoundTrip() throws {
        let analysis = ScoringEngine.mockAnalysis(projectId: "rt")
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(analysis)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(AIAnalysis.self, from: data)

        XCTAssertEqual(decoded.projectId,    analysis.projectId)
        XCTAssertEqual(decoded.overallScore, analysis.overallScore)
        XCTAssertEqual(decoded.insights.count, analysis.insights.count)
    }

    func test_exportPlatformRawValueStability() {
        // These raw values are used in API calls — must not change
        XCTAssertEqual(ExportPlatform.instagramReel.rawValue,  "instagram_reel")
        XCTAssertEqual(ExportPlatform.instagramStory.rawValue, "instagram_story")
        XCTAssertEqual(ExportPlatform.tiktok.rawValue,         "tiktok")
        XCTAssertEqual(ExportPlatform.youtubeShorts.rawValue,  "youtube_shorts")
        XCTAssertEqual(ExportPlatform.whatsapp.rawValue,       "whatsapp")
        XCTAssertEqual(ExportPlatform.gallery.rawValue,        "gallery")
    }

    func test_confidenceLabelRawValueStability() {
        XCTAssertEqual(ConfidenceLevel.firstTime.rawValue,  "first_time")
        XCTAssertEqual(ConfidenceLevel.nervous.rawValue,    "nervous")
        XCTAssertEqual(ConfidenceLevel.creator.rawValue,    "creator")
        XCTAssertEqual(ConfidenceLevel.business.rawValue,   "business")
    }
}
