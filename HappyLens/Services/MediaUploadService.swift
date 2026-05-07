import Foundation
import UIKit

// MARK: - Media Upload Service

struct UploadInitResponse: Decodable {
    let uploadId: String
    let signedURL: String
}

struct UploadCompleteResponse: Decodable {
    let mediaURL: String
}

final class MediaUploadService {
    static let shared = MediaUploadService()
    private init() {}

    /// Uploads local media file via signed URL and returns the hosted media URL.
    func uploadMedia(projectId: String, fileURL: URL) async throws -> String {
        // 1. Init upload — get signed URL
        struct InitBody: Encodable { let fileType: String; let fileSizeMB: Double }
        let fileSizeMB = (try? fileURL.resourceValues(forKeys: [.fileSizeKey]).fileSize.map { Double($0) / 1_000_000 }) ?? 0
        let ext = fileURL.pathExtension.lowercased()
        let body = InitBody(fileType: ext == "jpg" || ext == "jpeg" || ext == "png" ? "image/\(ext)" : "video/mp4",
                            fileSizeMB: fileSizeMB ?? 0)

        let initResp: UploadInitResponse = try await NetworkClient.shared.post(
            "/projects/\(projectId)/upload/init",
            body: body
        )

        // 2. PUT file data to signed URL
        let data = try Data(contentsOf: fileURL)
        var putReq = URLRequest(url: URL(string: initResp.signedURL)!)
        putReq.httpMethod = "PUT"
        putReq.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
        putReq.httpBody = data
        _ = try await URLSession.shared.data(for: putReq)

        // 3. Complete upload
        struct CompleteBody: Encodable { let uploadId: String }
        let complete: UploadCompleteResponse = try await NetworkClient.shared.post(
            "/projects/\(projectId)/upload/complete",
            body: CompleteBody(uploadId: initResp.uploadId)
        )
        return complete.mediaURL
    }
}
