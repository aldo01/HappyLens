import SwiftUI

// MARK: - Onboarding Container

struct OnboardingView: View {
    @StateObject private var vm = OnboardingViewModel()
    @EnvironmentObject private var appState: AppState

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            // Background gradient orbs
            backgroundOrbs

            Group {
                switch vm.step {
                case .contentType:
                    ContentTypeSelectionView(vm: vm)
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal: .move(edge: .leading).combined(with: .opacity)
                        ))
                case .confidenceLevel:
                    ConfidenceLevelView(vm: vm)
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal: .move(edge: .leading).combined(with: .opacity)
                        ))
                case .creationMode:
                    CreationModeView(vm: vm) {
                        vm.finish { appState.onOnboardingComplete() }
                    }
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .move(edge: .leading).combined(with: .opacity)
                    ))
                }
            }
            .animation(.spring(response: 0.45, dampingFraction: 0.85), value: vm.step)
        }
    }

    private var backgroundOrbs: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(colors: [Color(red: 0.58, green: 0.26, blue: 1.00).opacity(0.35), .clear],
                                   center: .center, startRadius: 0, endRadius: 300)
                )
                .frame(width: 600, height: 600)
                .offset(x: -120, y: -300)
                .blur(radius: 60)

            Circle()
                .fill(
                    RadialGradient(colors: [Color(red: 1.00, green: 0.27, blue: 0.70).opacity(0.25), .clear],
                                   center: .center, startRadius: 0, endRadius: 250)
                )
                .frame(width: 500, height: 500)
                .offset(x: 160, y: 350)
                .blur(radius: 60)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

// MARK: - Step 1: Content Type

struct ContentTypeSelectionView: View {
    @ObservedObject var vm: OnboardingViewModel

    private let columns = [GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        VStack(spacing: 0) {
            // Header
            VStack(spacing: 12) {
                Text("👋")
                    .font(.system(size: 56))
                    .padding(.top, 60)
                GradientText("What are you\ntrying to post?", font: .hlTitle)
                    .multilineTextAlignment(.center)
                Text("We'll tailor everything just for you.")
                    .font(.hlBody)
                    .foregroundColor(.white.opacity(0.55))
            }
            .padding(.bottom, 32)

            // Grid
            ScrollView {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(ContentCategory.allCases, id: \.self) { cat in
                        ContentTypeTile(
                            category: cat,
                            isSelected: vm.selectedCategory == cat
                        )
                        .onTapGesture { vm.selectCategory(cat) }
                    }
                }
                .padding(.horizontal, 20)
            }

            // CTA
            Button("Continue") { vm.proceedToConfidence() }
                .buttonStyle(HLPrimaryButtonStyle())
                .disabled(!vm.canProceedFromContentType)
                .opacity(vm.canProceedFromContentType ? 1 : 0.4)
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
                .padding(.top, 16)
        }
    }
}

private struct ContentTypeTile: View {
    let category: ContentCategory
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 8) {
            Text(category.emoji)
                .font(.system(size: 32))
            Text(category.displayTitle)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundColor(isSelected ? .white : .white.opacity(0.75))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(isSelected
                      ? LinearGradient.hlBrand
                      : LinearGradient(colors: [Color(white: 0.14)], startPoint: .top, endPoint: .bottom))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(isSelected ? Color.clear : Color.white.opacity(0.08), lineWidth: 1)
        )
        .scaleEffect(isSelected ? 1.04 : 1)
        .animation(.spring(response: 0.3), value: isSelected)
    }
}

// MARK: - Step 2: Confidence Level

struct ConfidenceLevelView: View {
    @ObservedObject var vm: OnboardingViewModel

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 12) {
                Text("📊")
                    .font(.system(size: 56))
                    .padding(.top, 60)
                GradientText("How confident are\nyou about posting?", font: .hlTitle)
                    .multilineTextAlignment(.center)
                Text("No judgment here — we're your AI director.")
                    .font(.hlBody)
                    .foregroundColor(.white.opacity(0.55))
            }
            .padding(.bottom, 36)

            VStack(spacing: 12) {
                ForEach(ConfidenceLevel.allCases, id: \.self) { level in
                    ConfidenceRow(level: level, isSelected: vm.selectedConfidence == level)
                        .onTapGesture { vm.selectConfidence(level) }
                }
            }
            .padding(.horizontal, 20)

            Spacer()

            Button("Continue") { vm.proceedToCreationMode() }
                .buttonStyle(HLPrimaryButtonStyle())
                .disabled(!vm.canProceedFromConfidence)
                .opacity(vm.canProceedFromConfidence ? 1 : 0.4)
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
        }
    }
}

private struct ConfidenceRow: View {
    let level: ConfidenceLevel
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 16) {
            Text(level.emoji)
                .font(.system(size: 28))
            Text(level.displayTitle)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white)
            Spacer()
            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(LinearGradient.hlBrand)
                    .font(.title3)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(isSelected ? Color(white: 0.18) : Color(white: 0.12))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(isSelected
                        ? LinearGradient.hlBrand
                        : LinearGradient(colors: [Color.white.opacity(0.07)], startPoint: .top, endPoint: .bottom),
                        lineWidth: isSelected ? 1.5 : 1)
        )
        .scaleEffect(isSelected ? 1.02 : 1)
        .animation(.spring(response: 0.3), value: isSelected)
    }
}

// MARK: - Step 3: Creation Mode

struct CreationModeView: View {
    @ObservedObject var vm: OnboardingViewModel
    let onFinish: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 12) {
                Text("🎬")
                    .font(.system(size: 56))
                    .padding(.top, 60)
                GradientText("How would you like\nto start?", font: .hlTitle)
                    .multilineTextAlignment(.center)
                Text("You can always change this later.")
                    .font(.hlBody)
                    .foregroundColor(.white.opacity(0.55))
            }
            .padding(.bottom, 36)

            VStack(spacing: 14) {
                ForEach(CreationMode.allCases, id: \.self) { mode in
                    CreationModeRow(mode: mode, isSelected: vm.selectedMode == mode)
                        .onTapGesture { vm.selectedMode = mode }
                }
            }
            .padding(.horizontal, 20)

            Spacer()

            Button("Let's Go 🚀") {
                vm.selectedMode = vm.selectedMode ?? .recordNow
                onFinish()
            }
            .buttonStyle(HLPrimaryButtonStyle())
            .padding(.horizontal, 24)
            .padding(.bottom, 40)
        }
    }
}

private struct CreationModeRow: View {
    let mode: CreationMode
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: mode.icon)
                .font(.title2)
                .foregroundStyle(isSelected ? LinearGradient.hlBrand : LinearGradient(colors: [.white.opacity(0.5)], startPoint: .top, endPoint: .bottom))
                .frame(width: 44, height: 44)
                .background(Color.white.opacity(0.07))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            Text(mode.displayTitle)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white)

            Spacer()

            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(LinearGradient.hlBrand)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(isSelected ? Color(white: 0.17) : Color(white: 0.11))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(isSelected ? Color.white.opacity(0.25) : Color.white.opacity(0.07), lineWidth: 1)
        )
        .animation(.spring(response: 0.3), value: isSelected)
    }
}

#Preview {
    OnboardingView()
        .environmentObject(AppState())
}
