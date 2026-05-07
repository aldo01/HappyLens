import SwiftUI

// MARK: - Home View

struct HomeView: View {
    @StateObject private var vm   = HomeViewModel()
    @State private var showCamera = false
    @State private var showReview: MediaProject?

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                Color.black.ignoresSafeArea()
                backgroundOrbs

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        headerSection
                        dailyPromptCard
                        quickActions
                        if vm.projects.isEmpty && !vm.isLoading {
                            emptyDraftsState
                        } else {
                            draftsSection
                        }
                        Spacer(minLength: 100)
                    }
                    .padding(.top, 60)
                }
            }
            .overlay(alignment: .bottom) { bottomRecordButton }
            .navigationBarHidden(true)
            .fullScreenCover(isPresented: $showCamera) { CameraView() }
            .sheet(item: $showReview) { project in ReviewView(project: project) }
            .refreshable { await vm.refresh() }
            .task { await vm.refresh() }
            .errorToast()
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text("HappyLens")
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .foregroundStyle(LinearGradient.hlBrand)
                Text("Your AI Director Before You Post")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.45))
            }
            Spacer()
            Button {
                // Profile
            } label: {
                Circle()
                    .fill(LinearGradient.hlBrand)
                    .frame(width: 40, height: 40)
                    .overlay(
                        Text("H")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                    )
            }
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Daily Prompt

    private var dailyPromptCard: some View {
        HStack(spacing: 14) {
            Text("💡")
                .font(.system(size: 30))
            VStack(alignment: .leading, spacing: 4) {
                Text("Today's Idea")
                    .font(.hlCaption)
                    .foregroundColor(.white.opacity(0.5))
                Text(vm.dailyPrompt)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                    .lineLimit(2)
            }
            Spacer()
            Button {
                showCamera = true
            } label: {
                Text("Try it")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(LinearGradient.hlBrand)
                    .clipShape(Capsule())
            }
        }
        .padding(16)
        .background(Color(white: 0.12))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
        .padding(.horizontal, 20)
    }

    // MARK: - Quick Actions Grid

    private var quickActions: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Quick Start")
                .font(.hlSubheadline)
                .foregroundColor(.white.opacity(0.7))
                .padding(.horizontal, 20)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                QuickActionTile(icon: "video.circle.fill",   title: "Record Reel",      gradient: LinearGradient.hlBrand) { showCamera = true }
                QuickActionTile(icon: "square.and.arrow.up", title: "Import Draft",     gradient: LinearGradient.hlGoldGradient) { showCamera = true }
                QuickActionTile(icon: "text.bubble.fill",    title: "Generate Caption", gradient: LinearGradient(colors: [.hlSuccess, Color(red: 0.10, green: 0.75, blue: 0.35)], startPoint: .topLeading, endPoint: .bottomTrailing)) { }
                QuickActionTile(icon: "rectangle.on.rectangle", title: "First Post Mode", gradient: LinearGradient(colors: [Color(red: 0.20, green: 0.60, blue: 1.00), Color(red: 0.10, green: 0.30, blue: 0.90)], startPoint: .topLeading, endPoint: .bottomTrailing)) { showCamera = true }
            }
            .padding(.horizontal, 20)
        }
    }

    // MARK: - Empty state

    private var emptyDraftsState: some View {
        VStack(spacing: 16) {
            Image(systemName: "video.slash")
                .font(.system(size: 44, weight: .thin))
                .foregroundColor(.hlTextMuted)
            Text("No drafts yet")
                .font(.hlSubheadline)
                .foregroundColor(.hlTextMuted)
            Text("Hit Record to create your first reel")
                .font(.hlCaption)
                .foregroundColor(.hlTextMuted.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    // MARK: - Drafts

    private var draftsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Your Drafts")
                    .font(.hlSubheadline)
                    .foregroundColor(.white.opacity(0.7))
                Spacer()
                Text("\(vm.projects.count)")
                    .font(.hlCaption)
                    .foregroundColor(.white.opacity(0.4))
            }
            .padding(.horizontal, 20)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(vm.projects) { project in
                        DraftCard(project: project)
                            .onTapGesture { showReview = project }
                            .onAppear {
                                Task { await vm.loadMoreIfNeeded(currentItem: project) }
                            }
                    }
                    // Infinite scroll loader
                    if vm.isLoadingMore {
                        ProgressView()
                            .tint(.hlTextMuted)
                            .padding(.horizontal, 20)
                    }
                }
                .padding(.horizontal, 20)
            }
        }
    }

    // MARK: - Bottom Record Button

    private var bottomRecordButton: some View {
        Button {
            showCamera = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "video.circle.fill")
                    .font(.title3)
                Text("Record Now")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(LinearGradient.hlBrand)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: Color(red: 0.58, green: 0.26, blue: 1.00).opacity(0.5), radius: 20, y: 8)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 30)
    }

    // MARK: - Background orbs

    private var backgroundOrbs: some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [Color(red: 0.58, green: 0.26, blue: 1.00).opacity(0.18), .clear],
                                     center: .center, startRadius: 0, endRadius: 280))
                .frame(width: 560, height: 560)
                .offset(x: 150, y: -200)
                .blur(radius: 80)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

// MARK: - Quick Action Tile

private struct QuickActionTile: View {
    let icon: String
    let title: String
    let gradient: LinearGradient
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(gradient)
                Text(title)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(Color(white: 0.12))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.white.opacity(0.07), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Draft Card

private struct DraftCard: View {
    let project: MediaProject

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Thumbnail placeholder
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(LinearGradient.hlBrand.opacity(0.3))
                .frame(width: 120, height: 160)
                .overlay(
                    VStack {
                        Text(project.contentCategory.emoji)
                            .font(.system(size: 32))
                        Text(project.status.displayTitle)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white.opacity(0.7))
                    }
                )

            Text(project.contentCategory.displayTitle)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white.opacity(0.8))
                .frame(width: 120, alignment: .leading)
                .lineLimit(1)

            if let score = project.analysis?.overallScore {
                Text("\(Int(score)) score")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundColor(score.scoreColor)
            }
        }
    }
}

extension ProjectStatus {
    var displayTitle: String {
        switch self {
        case .draft:      return "Draft"
        case .uploading:  return "Uploading..."
        case .processing: return "Processing..."
        case .analyzed:   return "Analyzed"
        case .edited:     return "Edited"
        case .exported:   return "Exported"
        }
    }
}

#Preview {
    HomeView()
}
