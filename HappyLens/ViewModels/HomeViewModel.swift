import Foundation
import Combine

// MARK: - Home ViewModel

@MainActor
final class HomeViewModel: ObservableObject {
    @Published var projects: [MediaProject] = []
    @Published var isLoading      = false
    @Published var isLoadingMore  = false
    @Published var hasMore        = true
    @Published var dailyPrompt: String = ""

    private let projectService = ProjectService.shared
    private var cancellables   = Set<AnyCancellable>()

    init() {
        dailyPrompt = Self.todayPrompt()
        // Mirror service state reactively so views stay in sync
        projectService.$projects
            .receive(on: DispatchQueue.main)
            .assign(to: &$projects)
        projectService.$isLoading
            .receive(on: DispatchQueue.main)
            .assign(to: &$isLoading)
        projectService.$isLoadingMore
            .receive(on: DispatchQueue.main)
            .assign(to: &$isLoadingMore)
        projectService.$hasMore
            .receive(on: DispatchQueue.main)
            .assign(to: &$hasMore)
    }

    // MARK: - Data loading

    /// Initial load / pull-to-refresh.
    func refresh() async {
        await projectService.fetchProjects()
    }

    /// Triggered when user scrolls near the bottom.
    func loadMoreIfNeeded(currentItem item: MediaProject) async {
        guard let last = projects.last, last.id == item.id else { return }
        await projectService.fetchNextPage()
    }

    func deleteProject(id: String) async {
        await projectService.deleteProject(id: id)
    }

    // MARK: - Daily creation prompt

    static func todayPrompt() -> String {
        let prompts = [
            "Show your morning routine in 15 seconds 🌅",
            "What's one thing you learned this week? 💡",
            "POV: Your most productive work setup 💻",
            "Your favorite meal — make it a reel 🍜",
            "Before vs After — any transformation story ✨",
            "One tip that changed your life 🔥",
            "Your reaction to something that made you smile today 😊",
            "Walk us through your favorite spot in your city 🏙️",
        ]
        let dayIndex = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 0
        return prompts[dayIndex % prompts.count]
    }
}
