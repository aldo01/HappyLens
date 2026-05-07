import Foundation

// MARK: - Caption Service

@MainActor
final class CaptionService: ObservableObject {
    static let shared = CaptionService()

    @Published var isGenerating = false
    @Published var error: String?

    private init() {}

    struct GenerateBody: Encodable {
        let platform: String
        let tone: String
        let language: String
        let category: String
    }

    func generateCaptions(projectId: String,
                          platform: ExportPlatform,
                          category: ContentCategory,
                          language: String = "en") async -> [CaptionSuggestion] {
        isGenerating = true
        defer { isGenerating = false }

        // Generate across all major tones
        let tones: [CaptionTone] = [.funny, .minimal, .storytelling, .creator, .professional]
        var suggestions: [CaptionSuggestion] = []

        do {
            for tone in tones {
                let body = GenerateBody(
                    platform: platform.rawValue,
                    tone: tone.rawValue,
                    language: language,
                    category: category.rawValue
                )
                let generated: [CaptionSuggestion] = try await NetworkClient.shared.post(
                    "/projects/\(projectId)/captions/generate",
                    body: body
                )
                suggestions.append(contentsOf: generated)
            }
            return suggestions
        } catch {
            self.error = error.localizedDescription
            return Self.mockCaptions(projectId: projectId, platform: platform, category: category)
        }
    }

    func selectCaption(projectId: String, captionId: String) async {
        struct Body: Encodable { let captionId: String }
        do {
            let _: EmptyResponse = try await NetworkClient.shared.post(
                "/projects/\(projectId)/captions/\(captionId)/select",
                body: Body(captionId: captionId)
            )
        } catch {
            self.error = error.localizedDescription
        }
    }

    // MARK: - Mock

    static func mockCaptions(projectId: String,
                              platform: ExportPlatform,
                              category: ContentCategory) -> [CaptionSuggestion] {
        let entries: [(CaptionTone, String, String?, [String])] = [
            (.funny,        "Me trying to be productive vs what actually happens 😂",
             "Save this for your relatable mood 👇",
             ["#relatable", "#humor", "#viral", "#fyp"]),
            (.minimal,      "Living in the moment ✨",
             nil,
             ["#vibes", "#aesthetic", "#minimal"]),
            (.storytelling, "This moment reminded me that small things matter the most.",
             "What's your version of this? Tell me below 👇",
             ["#storytelling", "#moments", "#life", "#real"]),
            (.creator,      "POV: You just unlocked the creator era 🔥",
             "Follow for more →",
             ["#creator", "#contentcreator", "#reels", "#explore"]),
            (.professional, "Sharing something I've been working on. Feedback welcome.",
             nil,
             ["#work", "#growth", "#linkedin"])
        ]

        return entries.map { (tone, text, cta, hashtags) in
            CaptionSuggestion(
                id: UUID().uuidString,
                projectId: projectId,
                platform: platform,
                tone: tone,
                language: "en",
                captionText: text,
                hashtags: hashtags,
                cta: cta,
                score: Double.random(in: 72...95),
                isSelected: false,
                hookLine: text.components(separatedBy: " ").prefix(5).joined(separator: " ")
            )
        }
    }
}
