import SwiftUI
import AVFoundation

// MARK: - Camera View

struct CameraView: View {
    @StateObject private var vm = CameraViewModel()
    @Environment(\.dismiss) private var dismiss

    @State private var showReview   = false
    @State private var showFilters  = false
    @State private var showSettings = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            // Live preview
            CameraPreviewView(session: vm.session.captureSession)
                .ignoresSafeArea()
                .onTapGesture(coordinateSpace: .global) { point in
                    // Focus tap — placeholder; real impl needs previewLayer ref
                }

            // Guided framing overlay
            GuidedFramingOverlay(aspectRatio: vm.selectedAspectRatio, showGrid: vm.showGrid)
                .ignoresSafeArea()
                .allowsHitTesting(false)

            // Controls
            VStack(spacing: 0) {
                topBar
                Spacer()
                if let hookPrompt = vm.hookPrompt {
                    hookBanner(hookPrompt)
                }
                aiIndicators
                bottomControls
            }

            // Countdown overlay
            if case .countdown(let n) = vm.recordingState {
                countdownOverlay(n)
            }

            // Reviewing: navigate to review
            NavigationLink(isActive: $showReview) {
                // Create a temporary project for review demo
                ReviewView(project: previewProject)
            } label: { EmptyView() }
        }
        .navigationBarHidden(true)
        .task { await vm.startCamera() }
        .onDisappear { vm.session.stop() }
        .onChange(of: vm.recordingState) { _, state in
            if case .reviewing = state { showReview = true }
        }
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack(spacing: 0) {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(12)
                    .background(Color.black.opacity(0.35))
                    .clipShape(Circle())
            }
            Spacer()
            platformSelector
            Spacer()
            HStack(spacing: 14) {
                cameraControlButton(systemName: vm.isFlashOn ? "bolt.fill" : "bolt.slash.fill") {
                    vm.isFlashOn.toggle()
                    vm.session.setTorch(on: vm.isFlashOn)
                }
                cameraControlButton(systemName: "grid") {
                    vm.showGrid.toggle()
                }
                cameraControlButton(systemName: "text.alignleft") {
                    vm.showTeleprompter.toggle()
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 60)
    }

    private var platformSelector: some View {
        Menu {
            ForEach(ExportPlatform.allCases.filter { $0 != .gallery && $0 != .linkedin }) { platform in
                Button(platform.displayTitle) { vm.selectedPlatform = platform }
            }
        } label: {
            HStack(spacing: 6) {
                Text(vm.selectedPlatform.displayTitle)
                    .font(.system(size: 13, weight: .bold))
                Image(systemName: "chevron.down")
                    .font(.system(size: 10, weight: .bold))
            }
            .foregroundColor(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Color.black.opacity(0.45))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.2), lineWidth: 1))
        }
    }

    // MARK: - AI Indicators

    private var aiIndicators: some View {
        VStack(spacing: 8) {
            if let warning = vm.lightingWarning {
                AITipBanner(icon: "sun.max.fill", text: warning, color: .hlWarning)
            }
            if let tip = vm.framingTip {
                AITipBanner(icon: "viewfinder", text: tip, color: .hlAccent1)
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    // MARK: - Hook Banner

    private func hookBanner(_ prompt: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "sparkles")
                .foregroundStyle(LinearGradient.hlBrand)
            Text(prompt)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white)
            Spacer()
            Button { vm.refreshHookPrompt() } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white.opacity(0.5))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.black.opacity(0.55))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
    }

    // MARK: - Bottom Controls

    private var bottomControls: some View {
        VStack(spacing: 20) {
            // Filter strip
            filterStrip

            HStack(alignment: .center, spacing: 44) {
                // Import / Gallery
                Button {
                    // Photo picker
                } label: {
                    Image(systemName: "photo.on.rectangle")
                        .font(.system(size: 26))
                        .foregroundColor(.white)
                        .frame(width: 50, height: 50)
                }

                // Record button
                recordButton

                // Flip camera
                Button { vm.toggleCamera() } label: {
                    Image(systemName: "camera.rotate")
                        .font(.system(size: 26))
                        .foregroundColor(.white)
                        .frame(width: 50, height: 50)
                }
            }

            // Photo / Video mode toggle
            modePicker
        }
        .padding(.bottom, 40)
    }

    private var recordButton: some View {
        Button {
            switch vm.recordingState {
            case .idle:
                if vm.mode == .video { vm.startCountdown() } else { vm.capturePhoto() }
            case .recording:
                vm.stopRecording()
            default: break
            }
        } label: {
            ZStack {
                Circle()
                    .stroke(Color.white, lineWidth: 3)
                    .frame(width: 80, height: 80)
                if case .recording = vm.recordingState {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.hlDanger)
                        .frame(width: 34, height: 34)
                } else {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 66, height: 66)
                }
            }
        }
        .overlay(alignment: .topTrailing) {
            if case .recording = vm.recordingState {
                Text(String(format: "%.0f\"", vm.recordingDuration))
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
                    .padding(5)
                    .background(Color.hlDanger)
                    .clipShape(Capsule())
                    .offset(x: 10, y: -10)
            }
        }
    }

    private var filterStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(FilterPreset.allCases, id: \.self) { filter in
                    FilterChip(filter: filter, isSelected: vm.selectedFilter == filter) {
                        vm.selectedFilter = filter
                    }
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private var modePicker: some View {
        HStack(spacing: 0) {
            ForEach([CameraMode.video, .photo], id: \.self) { mode in
                let isSelected = vm.mode == mode
                Button {
                    vm.mode = mode
                } label: {
                    Text(mode == .video ? "VIDEO" : "PHOTO")
                        .font(.system(size: 13, weight: isSelected ? .bold : .semibold))
                        .foregroundColor(isSelected ? .white : .white.opacity(0.4))
                        .padding(.horizontal, 20)
                        .padding(.vertical, 8)
                }
            }
        }
    }

    // MARK: - Countdown Overlay

    private func countdownOverlay(_ n: Int) -> some View {
        Text("\(n)")
            .font(.system(size: 120, weight: .black, design: .rounded))
            .foregroundStyle(LinearGradient.hlBrand)
            .shadow(color: .black.opacity(0.5), radius: 20)
            .transition(.scale.combined(with: .opacity))
            .id(n)
            .animation(.spring(response: 0.3), value: n)
    }

    // MARK: - Helpers

    private func cameraControlButton(systemName: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 18))
                .foregroundColor(.white)
                .frame(width: 40, height: 40)
                .background(Color.black.opacity(0.35))
                .clipShape(Circle())
        }
    }

    /// Dummy project for preview/navigation during development
    private var previewProject: MediaProject {
        MediaProject(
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
            contentCategory: .reel,
            targetPlatform: .instagramReel,
            createdAt: Date(),
            updatedAt: Date(),
            analysis: nil,
            selectedCaption: nil,
            selectedThumbnailIndex: nil
        )
    }
}

// MARK: - Guided Framing Overlay

struct GuidedFramingOverlay: View {
    let aspectRatio: AspectRatio
    let showGrid: Bool

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Rule-of-thirds grid
                if showGrid {
                    ruleOfThirdsGrid(in: geo.size)
                }
                // Corner brackets (safe-zone framing)
                cornerBrackets(in: geo.size)
            }
        }
    }

    private func ruleOfThirdsGrid(in size: CGSize) -> some View {
        ZStack {
            // Vertical lines
            HStack(spacing: 0) {
                Spacer()
                Rectangle().fill(Color.white.opacity(0.20)).frame(width: 0.5)
                Spacer()
                Rectangle().fill(Color.white.opacity(0.20)).frame(width: 0.5)
                Spacer()
            }
            // Horizontal lines
            VStack(spacing: 0) {
                Spacer()
                Rectangle().fill(Color.white.opacity(0.20)).frame(height: 0.5)
                Spacer()
                Rectangle().fill(Color.white.opacity(0.20)).frame(height: 0.5)
                Spacer()
            }
        }
    }

    private func cornerBrackets(in size: CGSize) -> some View {
        let l: CGFloat = 28
        let t: CGFloat = 2.5
        let inset: CGFloat = 32
        return ZStack {
            // top-left
            CornerBracket(size: l, thickness: t).offset(x: inset, y: inset)
            // top-right
            CornerBracket(size: l, thickness: t).rotation3DEffect(.degrees(180), axis: (0, 1, 0))
                .offset(x: -inset - l, y: inset)
            // bottom-left
            CornerBracket(size: l, thickness: t).rotation3DEffect(.degrees(180), axis: (1, 0, 0))
                .offset(x: inset, y: -inset - l)
            // bottom-right
            CornerBracket(size: l, thickness: t).rotationEffect(.degrees(180))
                .offset(x: -inset - l, y: -inset - l)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct CornerBracket: View {
    let size: CGFloat
    let thickness: CGFloat

    var body: some View {
        ZStack(alignment: .topLeading) {
            Rectangle().fill(Color.white.opacity(0.75)).frame(width: size, height: thickness)
            Rectangle().fill(Color.white.opacity(0.75)).frame(width: thickness, height: size)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Filter Chip

private struct FilterChip: View {
    let filter: FilterPreset
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(filter.displayTitle)
                .font(.system(size: 12, weight: isSelected ? .bold : .medium))
                .foregroundColor(isSelected ? .white : .white.opacity(0.55))
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(isSelected ? LinearGradient.hlBrand : LinearGradient(colors: [Color.white.opacity(0.10)], startPoint: .top, endPoint: .bottom))
                .clipShape(Capsule())
        }
    }
}

// MARK: - AI Tip Banner

private struct AITipBanner: View {
    let icon: String
    let text: String
    let color: Color

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon).foregroundColor(color)
            Text(text)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Color.black.opacity(0.6))
        .clipShape(Capsule())
    }
}

extension CameraMode: Hashable {}

#Preview {
    CameraView()
}
