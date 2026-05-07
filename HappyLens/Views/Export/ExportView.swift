import SwiftUI

// MARK: - Export View

struct ExportView: View {
    let project: MediaProject
    let caption: CaptionSuggestion?

    @StateObject private var exportSvc = ExportService.shared
    @Environment(\.dismiss) private var dismiss

    @State private var selectedPlatform: ExportPlatform = .instagramReel
    @State private var captionCopied = false
    @State private var isExporting   = false
    @State private var exportDone    = false

    private var captionText: String {
        guard let cap = caption else { return "" }
        var parts = [cap.captionText]
        if let cta = cap.cta { parts.append(cta) }
        parts.append(cap.hashtags.joined(separator: " "))
        return parts.joined(separator: "\n\n")
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 0) {
                header
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        platformGrid
                        if caption != nil { captionBlock }
                        exportButton
                        fallbackOptions
                        Spacer(minLength: 60)
                    }
                    .padding(.top, 24)
                }
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .foregroundColor(.white)
                    .padding(10)
                    .background(Color.white.opacity(0.08))
                    .clipShape(Circle())
            }
            Spacer()
            Text("Export")
                .font(.hlSubheadline)
                .foregroundColor(.white)
            Spacer()
            Color.clear.frame(width: 44, height: 44)
        }
        .padding(.horizontal, 20)
        .padding(.top, 60)
    }

    // MARK: - Platform Grid

    private var platformGrid: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Choose Platform")
                .font(.hlSubheadline)
                .foregroundColor(.white.opacity(0.7))
                .padding(.horizontal, 20)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(ExportPlatform.allCases) { platform in
                    PlatformTile(platform: platform, isSelected: selectedPlatform == platform) {
                        selectedPlatform = platform
                    }
                }
            }
            .padding(.horizontal, 20)
        }
    }

    // MARK: - Caption Block

    private var captionBlock: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Caption Ready")
                    .font(.hlSubheadline)
                    .foregroundColor(.white.opacity(0.7))
                Spacer()
                Button {
                    UIPasteboard.general.string = captionText
                    captionCopied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { captionCopied = false }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: captionCopied ? "checkmark" : "doc.on.doc")
                        Text(captionCopied ? "Copied!" : "Copy")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundColor(captionCopied ? .hlSuccess : .white.opacity(0.6))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.07))
                    .clipShape(Capsule())
                }
            }

            Text(captionText)
                .font(.system(size: 14))
                .foregroundColor(.white.opacity(0.85))
                .lineSpacing(5)
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(white: 0.12))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Export Button

    private var exportButton: some View {
        Button {
            handleExport()
        } label: {
            HStack(spacing: 8) {
                if isExporting {
                    ProgressView().tint(.white)
                } else if exportDone {
                    Image(systemName: "checkmark.circle.fill")
                } else {
                    Image(systemName: "square.and.arrow.up")
                }
                Text(exportDone ? "Opened! Copy caption & paste →" : "Share to \(selectedPlatform.displayTitle)")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(exportDone ? LinearGradient(colors: [.hlSuccess, Color(red: 0.10, green: 0.75, blue: 0.35)], startPoint: .leading, endPoint: .trailing) : LinearGradient.hlBrand)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: Color(red: 0.58, green: 0.26, blue: 1.00).opacity(0.45), radius: 18, y: 8)
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Fallback Options

    private var fallbackOptions: some View {
        VStack(spacing: 10) {
            Text("More Options")
                .font(.hlCaption)
                .foregroundColor(.white.opacity(0.4))

            HStack(spacing: 12) {
                fallbackButton(icon: "photo.on.rectangle", title: "Save to Gallery") {
                    // Save to Photos
                }
                fallbackButton(icon: "doc.on.doc", title: "Copy Caption") {
                    UIPasteboard.general.string = captionText
                    captionCopied = true
                }
                fallbackButton(icon: "square.and.arrow.up", title: "Share Sheet") {
                    exportSvc.shareToGallery(fileURL: URL(string: "https://happylens.app")!, caption: captionText)
                }
            }
            .padding(.horizontal, 20)

            // Step-by-step guide
            postingGuide
        }
    }

    private func fallbackButton(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundColor(.white.opacity(0.7))
                Text(title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white.opacity(0.5))
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color(white: 0.12))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    private var postingGuide: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("How to post on \(selectedPlatform.displayTitle)")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.white.opacity(0.6))
            ForEach(Array(selectedPlatform.postingSteps.enumerated()), id: \.offset) { i, step in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(i + 1)")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(.white.opacity(0.4))
                        .frame(width: 20)
                    Text(step)
                        .font(.system(size: 13))
                        .foregroundColor(.white.opacity(0.55))
                }
            }
        }
        .padding(16)
        .background(Color(white: 0.10))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .padding(.horizontal, 20)
    }

    // MARK: - Export handler

    private func handleExport() {
        isExporting = true
        switch selectedPlatform {
        case .instagramReel, .instagramStory:
            exportSvc.openInstagramReel(fileURL: URL(string: "https://happylens.app")!)
        case .tiktok:
            exportSvc.openTikTok(fileURL: URL(string: "https://happylens.app")!)
        case .whatsapp:
            exportSvc.openWhatsApp(fileURL: URL(string: "https://happylens.app")!)
        default:
            exportSvc.shareToGallery(fileURL: URL(string: "https://happylens.app")!, caption: captionText)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            isExporting = false
            exportDone  = true
        }
    }
}

// MARK: - Platform Tile

struct PlatformTile: View {
    let platform: ExportPlatform
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: platform.sfIcon)
                    .font(.system(size: 22))
                    .foregroundStyle(isSelected ? LinearGradient.hlBrand : LinearGradient(colors: [.white.opacity(0.5)], startPoint: .top, endPoint: .bottom))
                Text(platform.shortTitle)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(isSelected ? .white : .white.opacity(0.6))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(isSelected ? Color(white: 0.18) : Color(white: 0.11))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(isSelected ? Color.white.opacity(0.3) : Color.white.opacity(0.07), lineWidth: 1)
            )
            .scaleEffect(isSelected ? 1.04 : 1)
            .animation(.spring(response: 0.3), value: isSelected)
        }
    }
}

extension ExportPlatform {
    var shortTitle: String {
        switch self {
        case .instagramReel:  return "IG Reel"
        case .instagramStory: return "IG Story"
        case .facebookReel:   return "FB Reel"
        case .tiktok:         return "TikTok"
        case .youtubeShorts:  return "YT Shorts"
        case .whatsapp:       return "WhatsApp"
        case .snapchat:       return "Snapchat"
        case .linkedin:       return "LinkedIn"
        case .gallery:        return "Gallery"
        }
    }

    var sfIcon: String {
        switch self {
        case .instagramReel, .instagramStory: return "camera.filters"
        case .facebookReel:  return "person.2.circle.fill"
        case .tiktok:        return "music.note.list"
        case .youtubeShorts: return "play.rectangle.fill"
        case .whatsapp:      return "message.circle.fill"
        case .snapchat:      return "camera.circle.fill"
        case .linkedin:      return "briefcase.fill"
        case .gallery:       return "photo.on.rectangle.angled"
        }
    }

    var postingSteps: [String] {
        switch self {
        case .instagramReel:
            return ["Tap + in Instagram", "Select Reel", "Choose from gallery", "Paste your caption", "Add hashtags & share"]
        case .instagramStory:
            return ["Tap + in Instagram", "Select Story", "Choose your video/photo", "Add stickers & share"]
        case .tiktok:
            return ["Tap + in TikTok", "Upload from gallery", "Paste caption", "Add music & post"]
        case .youtubeShorts:
            return ["Tap + in YouTube", "Create a Short", "Upload from gallery", "Add title & description"]
        case .whatsapp:
            return ["Open WhatsApp", "Tap Status tab", "Tap camera icon", "Select video & share"]
        default:
            return ["Save to gallery", "Open the app", "Upload & paste caption"]
        }
    }
}

#Preview {
    ExportView(project: MediaProject(
        id: "p1", userId: "u1", projectType: .reel, sourceType: .recorded,
        status: .analyzed, title: nil, originalMediaURL: nil,
        processedMediaURL: nil, thumbnailURL: nil, duration: 15,
        aspectRatio: .nineBysixteen, language: "en", contentCategory: .comedy,
        targetPlatform: .instagramReel, createdAt: Date(), updatedAt: Date(),
        analysis: nil, selectedCaption: nil, selectedThumbnailIndex: nil
    ), caption: nil)
}
