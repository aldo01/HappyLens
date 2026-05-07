import Foundation
import UIKit

// MARK: - Export Service
// Handles platform-specific export via iOS Share Sheet.
// Direct API posting only for approved creator/business use cases.

@MainActor
final class ExportService: ObservableObject {
    static let shared = ExportService()

    @Published var isExporting = false
    @Published var exportedJob: ExportJob?
    @Published var error: String?

    private init() {}

    // MARK: - Prepare export job on backend

    func prepareExport(projectId: String, platform: ExportPlatform) async -> ExportJob? {
        isExporting = true
        defer { isExporting = false }

        struct Body: Encodable { let platform: String; let format: String }
        let format = platform == .instagramStory || platform == .whatsapp ? "mp4" : "mp4"
        do {
            let job: ExportJob = try await NetworkClient.shared.post(
                "/projects/\(projectId)/export",
                body: Body(platform: platform.rawValue, format: format)
            )
            exportedJob = job
            return job
        } catch {
            self.error = error.localizedDescription
            return nil
        }
    }

    // MARK: - Share via iOS Share Sheet

    func shareToGallery(fileURL: URL, caption: String?) {
        var activityItems: [Any] = [fileURL]
        if let caption { activityItems.append(caption) }
        DispatchQueue.main.async {
            guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                  let root = scene.windows.first?.rootViewController else { return }
            let ac = UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
            root.present(ac, animated: true)
        }
    }

    // MARK: - Instagram deep-link

    func openInstagramReel(fileURL: URL) {
        // iOS Instagram SDK deep link
        let instagramURL = URL(string: "instagram://")!
        if UIApplication.shared.canOpenURL(instagramURL) {
            UIPasteboard.general.url = fileURL
            UIApplication.shared.open(URL(string: "instagram://share")!)
        }
    }

    // MARK: - TikTok deep-link placeholder

    func openTikTok(fileURL: URL) {
        let tiktokURL = URL(string: "tiktok://")!
        if UIApplication.shared.canOpenURL(tiktokURL) {
            UIApplication.shared.open(tiktokURL)
        }
    }

    // MARK: - WhatsApp Status

    func openWhatsApp(fileURL: URL) {
        let whatsappURL = URL(string: "whatsapp://")!
        if UIApplication.shared.canOpenURL(whatsappURL) {
            UIApplication.shared.open(whatsappURL)
        }
    }

    // MARK: - Mark share complete

    func markShared(exportId: String) async {
        do {
            let _: EmptyResponse = try await NetworkClient.shared.post("/exports/\(exportId)/share")
        } catch { /* best effort */ }
    }
}
