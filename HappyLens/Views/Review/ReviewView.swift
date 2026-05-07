import SwiftUI

// MARK: - Review View (Post Confidence + AI Coaching)

struct ReviewView: View {
    let project: MediaProject

    @StateObject private var vm: ReviewViewModel
    @State private var showDetailedBreakdown = false
    @State private var showCaptions          = false
    @State private var showExport            = false
    @Environment(\.dismiss) private var dismiss

    init(project: MediaProject) {
        self.project = project
        _vm = StateObject(wrappedValue: ReviewViewModel(project: project))
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            backgroundOrbs

            if vm.isAnalyzing {
                analyzingState
            } else if let analysis = vm.analysis {
                reviewContent(analysis: analysis)
            } else {
                analyzingState  // pre-analysis state
            }
        }
        .navigationBarHidden(true)
        .task { await vm.analyze() }
        .sheet(isPresented: $showDetailedBreakdown) {
            if let analysis = vm.analysis {
                DetailedAIView(analysis: analysis)
            }
        }
        .sheet(isPresented: $showCaptions) {
            CaptionSelectionView(captions: $vm.captions, onSelect: vm.selectCaption)
        }
        .fullScreenCover(isPresented: $showExport) {
            ExportView(project: project, caption: vm.selectedCaption)
        }
    }

    // MARK: - Analyzing State

    private var analyzingState: some View {
        VStack(spacing: 24) {
            Spacer()
            // Animated logo
            ZStack {
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .stroke(LinearGradient.hlBrand, lineWidth: 2)
                        .frame(width: CGFloat(60 + i * 30), height: CGFloat(60 + i * 30))
                        .opacity(0.3 - Double(i) * 0.08)
                        .scaleEffect(vm.isAnalyzing ? 1.1 : 0.9)
                        .animation(.easeInOut(duration: 1.2).repeatForever().delay(Double(i) * 0.25),
                                   value: vm.isAnalyzing)
                }
                Image(systemName: "sparkles")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(LinearGradient.hlBrand)
            }

            VStack(spacing: 8) {
                Text("Your AI Director is reviewing...")
                    .font(.hlHeadline)
                    .foregroundColor(.white)
                Text("Hook • Lighting • Audio • Caption • Platform Fit")
                    .font(.hlCaption)
                    .foregroundColor(.white.opacity(0.45))
                    .multilineTextAlignment(.center)
            }
            Spacer()
        }
    }

    // MARK: - Review Content

    private func reviewContent(analysis: AIAnalysis) -> some View {
        VStack(spacing: 0) {
            // Top bar
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .foregroundColor(.white)
                        .padding(10)
                        .background(Color.white.opacity(0.08))
                        .clipShape(Circle())
                }
                Spacer()
                Text("AI Review")
                    .font(.hlSubheadline)
                    .foregroundColor(.white)
                Spacer()
                Button { showDetailedBreakdown = true } label: {
                    Text("Details")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white.opacity(0.7))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Color.white.opacity(0.08))
                        .clipShape(Capsule())
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 60)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    // Score ring + label
                    scoreSection(analysis)
                    // Positive highlight
                    positiveCard(analysis)
                    // Top 3 insights
                    insightsSection
                    // Auto-fix all
                    if !vm.topInsights.isEmpty {
                        autoFixButton
                    }
                    // Caption preview
                    captionPreview
                    Spacer(minLength: 120)
                }
                .padding(.top, 24)
            }

            // Bottom CTA
            bottomCTA(analysis)
        }
    }

    // MARK: - Score Section

    private func scoreSection(_ analysis: AIAnalysis) -> some View {
        VStack(spacing: 16) {
            ScoreRingView(score: analysis.overallScore, size: 180, lineWidth: 16)
            ConfidenceBadge(label: analysis.confidenceLabel)
        }
    }

    // MARK: - Positive Highlight

    private func positiveCard(_ analysis: AIAnalysis) -> some View {
        HStack(spacing: 14) {
            Text("✨")
                .font(.system(size: 26))
            VStack(alignment: .leading, spacing: 3) {
                Text("What's great")
                    .font(.hlCaption)
                    .foregroundColor(.white.opacity(0.5))
                Text(analysis.positiveHighlight)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
            }
            Spacer()
        }
        .padding(16)
        .background(Color.hlSuccess.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.hlSuccess.opacity(0.25), lineWidth: 1)
        )
        .padding(.horizontal, 20)
    }

    // MARK: - Insights

    private var insightsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Top Improvements")
                .font(.hlSubheadline)
                .foregroundColor(.white.opacity(0.7))
                .padding(.horizontal, 20)

            ForEach(vm.topInsights) { insight in
                AIInsightCard(insight: insight, isApplying: vm.isApplyingFix) {
                    Task { await vm.applyAutoFix(insight) }
                }
                .padding(.horizontal, 20)
            }
        }
    }

    // MARK: - Auto-Fix All

    private var autoFixButton: some View {
        Button {
            Task {
                for insight in vm.topInsights where insight.autoFixAvailable {
                    await vm.applyAutoFix(insight)
                }
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "wand.and.stars")
                Text("Auto-Fix All (\(vm.topInsights.filter(\.autoFixAvailable).count) fixes)")
                    .font(.system(size: 15, weight: .bold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(LinearGradient.hlGoldGradient)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Caption Preview

    private var captionPreview: some View {
        Button { showCaptions = true } label: {
            HStack(spacing: 12) {
                Image(systemName: "text.bubble.fill")
                    .font(.title3)
                    .foregroundStyle(LinearGradient.hlBrand)

                VStack(alignment: .leading, spacing: 4) {
                    Text(vm.selectedCaption == nil ? "Generate Caption" : "Caption Selected ✓")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                    if let cap = vm.selectedCaption {
                        Text(cap.captionText)
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.55))
                            .lineLimit(1)
                    } else {
                        Text("Tap to pick the perfect caption")
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.45))
                    }
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundColor(.white.opacity(0.3))
                    .font(.system(size: 13, weight: .semibold))
            }
            .padding(16)
            .background(Color(white: 0.13))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(vm.selectedCaption != nil ? Color.hlSuccess.opacity(0.4) : Color.white.opacity(0.07), lineWidth: 1)
            )
            .padding(.horizontal, 20)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Bottom CTA

    private func bottomCTA(_ analysis: AIAnalysis) -> some View {
        VStack(spacing: 10) {
            Button { showExport = true } label: {
                HStack(spacing: 8) {
                    Image(systemName: "square.and.arrow.up")
                    Text(analysis.isReadyToPost ? "Export & Post 🚀" : "Export Anyway")
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(analysis.isReadyToPost ? LinearGradient.hlBrand : LinearGradient.hlGoldGradient)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .shadow(color: Color(red: 0.58, green: 0.26, blue: 1.00).opacity(analysis.isReadyToPost ? 0.5 : 0), radius: 20, y: 8)
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 36)
        .background(
            LinearGradient(
                colors: [Color.black.opacity(0), Color.black.opacity(0.95)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
        )
    }

    private var backgroundOrbs: some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [Color(red: 0.58, green: 0.26, blue: 1.00).opacity(0.15), .clear], center: .center, startRadius: 0, endRadius: 250))
                .frame(width: 500, height: 500)
                .offset(x: -100, y: -250)
                .blur(radius: 70)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

// MARK: - AI Insight Card

struct AIInsightCard: View {
    let insight: AIInsight
    let isApplying: Bool
    let onFix: () -> Void

    @State private var applied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                // Category icon
                categoryIcon
                    .frame(width: 40, height: 40)
                    .background(categoryColor.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(insight.category.displayTitle)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(categoryColor)
                        Spacer()
                        severityBadge
                    }
                    Text(insight.message)
                        .font(.system(size: 14))
                        .foregroundColor(.white.opacity(0.85))
                }
            }

            if insight.autoFixAvailable && !applied {
                Button {
                    applied = true
                    onFix()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "wand.and.stars")
                        Text(insight.suggestedAction)
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(categoryColor.opacity(0.25))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(categoryColor.opacity(0.4), lineWidth: 1)
                    )
                }
            } else if applied {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                    Text("Applied!")
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.hlSuccess)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Color.hlSuccess.opacity(0.10))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
        }
        .padding(16)
        .background(Color(white: 0.12))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.07), lineWidth: 1)
        )
    }

    private var categoryIcon: some View {
        Image(systemName: insight.category.systemIcon)
            .font(.system(size: 18))
            .foregroundColor(categoryColor)
    }

    private var categoryColor: Color {
        switch insight.severity {
        case .critical: return .hlDanger
        case .high:     return .hlWarning
        case .medium:   return Color(red: 0.58, green: 0.26, blue: 1.00)
        case .low:      return .hlSuccess
        }
    }

    private var severityBadge: some View {
        Text(insight.severity.rawValue.capitalized)
            .font(.system(size: 10, weight: .bold))
            .foregroundColor(categoryColor)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(categoryColor.opacity(0.15))
            .clipShape(Capsule())
    }
}

extension InsightCategory {
    var displayTitle: String {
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

    var systemIcon: String {
        switch self {
        case .hook:        return "bolt.fill"
        case .visual:      return "eye.fill"
        case .lighting:    return "sun.max.fill"
        case .audio:       return "waveform"
        case .background:  return "photo.fill"
        case .caption:     return "text.bubble.fill"
        case .thumbnail:   return "photo.circle.fill"
        case .platformFit: return "checkmark.seal.fill"
        case .safety:      return "shield.fill"
        }
    }
}

// MARK: - Detailed AI Breakdown View

struct DetailedAIView: View {
    let analysis: AIAnalysis
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 0) {
                // Handle
                Capsule()
                    .fill(Color.white.opacity(0.2))
                    .frame(width: 40, height: 4)
                    .padding(.top, 12)

                Text("AI Breakdown")
                    .font(.hlHeadline)
                    .foregroundColor(.white)
                    .padding(.top, 16)
                    .padding(.bottom, 24)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        ScoreRingView(score: analysis.overallScore, size: 160)
                        ConfidenceBadge(label: analysis.confidenceLabel)
                            .padding(.bottom, 8)

                        VStack(spacing: 12) {
                            ScoreBarView(label: "Hook", score: analysis.hookScore, icon: "🪝")
                            ScoreBarView(label: "Visual Quality", score: analysis.visualScore, icon: "👁️")
                            ScoreBarView(label: "Lighting", score: analysis.lightingScore, icon: "💡")
                            ScoreBarView(label: "Audio", score: analysis.audioScore, icon: "🎙️")
                            ScoreBarView(label: "Caption", score: analysis.captionScore, icon: "💬")
                            ScoreBarView(label: "Thumbnail", score: analysis.thumbnailScore, icon: "🖼️")
                            ScoreBarView(label: "Platform Fit", score: analysis.platformFitScore, icon: "✅")
                        }
                        .padding(20)
                        .background(Color(white: 0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .padding(.horizontal, 20)

                        // Risk level
                        riskCard

                        Spacer(minLength: 40)
                    }
                }
            }
        }
    }

    private var riskCard: some View {
        HStack(spacing: 14) {
            Image(systemName: "shield.fill")
                .font(.title2)
                .foregroundColor(analysis.riskScore < 20 ? .hlSuccess : .hlWarning)
            VStack(alignment: .leading, spacing: 3) {
                Text("Safety Check")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white)
                Text(analysis.riskScore < 20 ? "Content looks safe to post ✓" : "Review flagged content before posting")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.6))
            }
            Spacer()
            Text("Risk: \(Int(analysis.riskScore))")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(analysis.riskScore < 20 ? .hlSuccess : .hlWarning)
        }
        .padding(16)
        .background(Color(white: 0.12))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .padding(.horizontal, 20)
    }
}

#Preview {
    ReviewView(project: MediaProject(
        id: "preview",
        userId: "u1",
        projectType: .reel,
        sourceType: .recorded,
        status: .draft,
        title: nil,
        originalMediaURL: nil,
        processedMediaURL: nil,
        thumbnailURL: nil,
        duration: 15,
        aspectRatio: .nineBysixteen,
        language: "en",
        contentCategory: .comedy,
        targetPlatform: .instagramReel,
        createdAt: Date(),
        updatedAt: Date(),
        analysis: nil,
        selectedCaption: nil,
        selectedThumbnailIndex: nil
    ))
}
