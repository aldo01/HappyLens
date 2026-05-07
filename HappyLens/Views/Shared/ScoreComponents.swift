import SwiftUI

// MARK: - Score Ring View
// Animated circular progress ring showing the Post Confidence score.

struct ScoreRingView: View {
    let score: Double          // 0–100
    var size: CGFloat = 160
    var lineWidth: CGFloat = 14

    @State private var animatedScore: Double = 0

    private var progress: Double { animatedScore / 100 }

    var body: some View {
        ZStack {
            // Track
            Circle()
                .stroke(Color.white.opacity(0.10), lineWidth: lineWidth)

            // Filled arc
            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    AngularGradient(
                        colors: gradientColors,
                        center: .center,
                        startAngle: .degrees(-90),
                        endAngle: .degrees(270)
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.spring(response: 1.0, dampingFraction: 0.7), value: animatedScore)

            // Score label
            VStack(spacing: 2) {
                Text("\(Int(animatedScore))")
                    .font(.hlScore)
                    .foregroundColor(.white)
                    .contentTransition(.numericText(countsDown: false))
                    .animation(.spring(response: 0.8), value: animatedScore)

                Text("Post Confidence")
                    .font(.hlCaption)
                    .foregroundColor(.white.opacity(0.55))
            }
        }
        .frame(width: size, height: size)
        .onAppear {
            withAnimation(.spring(response: 1.0)) {
                animatedScore = score
            }
        }
        .onChange(of: score) { _, new in
            withAnimation(.spring(response: 0.8)) {
                animatedScore = new
            }
        }
    }

    private var gradientColors: [Color] {
        switch score {
        case 85...: return [.hlSuccess, Color(red: 0.10, green: 0.95, blue: 0.55)]
        case 65..<85: return [.hlWarning, Color(red: 1.00, green: 0.55, blue: 0.10)]
        default: return [.hlDanger, Color(red: 1.00, green: 0.60, blue: 0.30)]
        }
    }
}

// MARK: - Mini Score Bar (for breakdown)

struct ScoreBarView: View {
    let label: String
    let score: Double
    var icon: String = ""

    @State private var animated: Double = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                if !icon.isEmpty {
                    Text(icon).font(.caption)
                }
                Text(label)
                    .font(.hlCaption)
                    .foregroundColor(.white.opacity(0.75))
                Spacer()
                Text("\(Int(score))")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(score.scoreColor)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.08)).frame(height: 6)
                    Capsule()
                        .fill(score.scoreColor)
                        .frame(width: geo.size.width * (animated / 100), height: 6)
                        .animation(.spring(response: 0.8, dampingFraction: 0.7), value: animated)
                }
            }
            .frame(height: 6)
        }
        .onAppear {
            withAnimation { animated = score }
        }
        .onChange(of: score) { _, new in
            withAnimation { animated = new }
        }
    }
}

// MARK: - Confidence Badge

struct ConfidenceBadge: View {
    let label: ConfidenceLabel

    var body: some View {
        HStack(spacing: 6) {
            Text(label.emoji)
            Text(label.displayTitle)
                .font(.system(size: 13, weight: .bold, design: .rounded))
        }
        .foregroundColor(.white)
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(badgeColor.opacity(0.22))
        .overlay(
            Capsule().stroke(badgeColor.opacity(0.4), lineWidth: 1)
        )
        .clipShape(Capsule())
    }

    private var badgeColor: Color {
        switch label {
        case .exceptional, .postReady: return .hlSuccess
        case .lookingGood, .almostThere: return .hlWarning
        default: return .hlDanger
        }
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        VStack(spacing: 24) {
            ScoreRingView(score: 78)
            ScoreBarView(label: "Hook", score: 65, icon: "🪝")
            ScoreBarView(label: "Lighting", score: 82, icon: "💡")
            ConfidenceBadge(label: .lookingGood)
        }
        .padding()
    }
}
