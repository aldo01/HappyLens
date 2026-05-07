import XCTest
@testable import HappyLens

final class HappyLensTests: XCTestCase {

    // MARK: - Scoring Tests

    func testConfidenceLabelFromScore() {
        XCTAssertEqual(ConfidenceLabel.from(score: 97), .exceptional)
        XCTAssertEqual(ConfidenceLabel.from(score: 88), .postReady)
        XCTAssertEqual(ConfidenceLabel.from(score: 78), .lookingGood)
        XCTAssertEqual(ConfidenceLabel.from(score: 68), .almostThere)
        XCTAssertEqual(ConfidenceLabel.from(score: 55), .needsWork)
        XCTAssertEqual(ConfidenceLabel.from(score: 30), .notReady)
    }

    func testDefaultScoringWeightsSumToOne() {
        let w = ScoringWeights.default
        let sum = w.hook + w.visual + w.audio + w.lighting + w.background +
                  w.caption + w.thumbnail + w.platformFit
        XCTAssertEqual(sum, 1.0, accuracy: 0.001)
    }

    func testMockAnalysisStructure() {
        let analysis = AIAnalysisService.mockAnalysis(projectId: "test")
        XCTAssertEqual(analysis.projectId, "test")
        XCTAssertGreaterThan(analysis.overallScore, 0)
        XCTAssertLessThanOrEqual(analysis.overallScore, 100)
        XCTAssertFalse(analysis.insights.isEmpty)
    }

    func testMockCaptionsNotEmpty() {
        let captions = CaptionService.mockCaptions(
            projectId: "test",
            platform: .instagramReel,
            category: .comedy
        )
        XCTAssertFalse(captions.isEmpty)
        captions.forEach { XCTAssertFalse($0.captionText.isEmpty) }
    }

    func testCaptionFullTextIncludesHashtags() {
        let cap = CaptionService.mockCaptions(
            projectId: "test",
            platform: .instagramReel,
            category: .comedy
        ).first!
        XCTAssertFalse(cap.hashtags.isEmpty)
    }

    // MARK: - OnboardingViewModel Tests

    @MainActor
    func testOnboardingProceedRequiresSelection() {
        let vm = OnboardingViewModel()
        XCTAssertFalse(vm.canProceedFromContentType)
        vm.selectCategory(.comedy)
        XCTAssertTrue(vm.canProceedFromContentType)
    }

    @MainActor
    func testOnboardingConfidenceFlow() {
        let vm = OnboardingViewModel()
        vm.selectCategory(.reel)
        vm.proceedToConfidence()
        XCTAssertEqual(vm.step, .confidenceLevel)
        XCTAssertFalse(vm.canProceedFromConfidence)
        vm.selectConfidence(.creator)
        XCTAssertTrue(vm.canProceedFromConfidence)
    }

    // MARK: - Export Platform Tests

    func testExportPlatformHasPostingSteps() {
        ExportPlatform.allCases.forEach { platform in
            XCTAssertFalse(platform.postingSteps.isEmpty, "\(platform.displayTitle) has no posting steps")
        }
    }
}
