import Foundation

// MARK: - Project Service

@MainActor
final class ProjectService: ObservableObject {
    static let shared = ProjectService()

    @Published private(set) var projects: [MediaProject] = []
    @Published private(set) var isLoading    = false
    @Published private(set) var isLoadingMore = false
    @Published private(set) var hasMore      = true
    @Published var error: String?

    private let cacheKey   = "hl_projects_cache"
    private let pageSize   = 20
    private var currentPage = 1
    private let network    = NetworkClient.shared
    private var sessionObserver: NSObjectProtocol?

    private init() {
        loadCache()
        sessionObserver = NotificationCenter.default.addObserver(
            forName: .hlSessionExpired, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.projects = []
                self?.saveCache([])
            }
        }
    }

    deinit {
        if let obs = sessionObserver {
            NotificationCenter.default.removeObserver(obs)
        }
    }

    // MARK: - Fetch (first page)

    func fetchProjects() async {
        currentPage = 1
        hasMore     = true
        isLoading   = true
        defer { isLoading = false }
        error = nil
        do {
            let fetched: [MediaProject] = try await network.get(
                "/projects",
                queryItems: [
                    URLQueryItem(name: "page", value: "1"),
                    URLQueryItem(name: "limit", value: "\(pageSize)")
                ]
            )
            projects = fetched
            hasMore  = fetched.count == pageSize
            saveCache(fetched)
        } catch {
            self.error = error.localizedDescription
            ErrorBus.shared.post(error) { [weak self] in await self?.fetchProjects() }
        }
    }

    // MARK: - Fetch next page (infinite scroll)

    func fetchNextPage() async {
        guard !isLoadingMore, hasMore else { return }
        isLoadingMore = true
        defer { isLoadingMore = false }
        let nextPage = currentPage + 1
        do {
            let fetched: [MediaProject] = try await network.get(
                "/projects",
                queryItems: [
                    URLQueryItem(name: "page", value: "\(nextPage)"),
                    URLQueryItem(name: "limit", value: "\(pageSize)")
                ]
            )
            let existingIDs = Set(projects.map(\.id))
            let newItems = fetched.filter { !existingIDs.contains($0.id) }
            projects.append(contentsOf: newItems)
            hasMore     = fetched.count == pageSize
            currentPage = nextPage
            saveCache(projects)
        } catch {
            self.error = error.localizedDescription
        }
    }

    // MARK: - CRUD

    func createProject(category: ContentCategory, platform: ExportPlatform) async -> MediaProject? {
        struct Body: Encodable {
            let contentCategory: String
            let targetPlatform: String
            let sourceType: String
            let projectType: String
        }
        error = nil
        do {
            let body = Body(
                contentCategory: category.rawValue,
                targetPlatform: platform.rawValue,
                sourceType: SourceType.recorded.rawValue,
                projectType: ProjectType.reel.rawValue
            )
            let project: MediaProject = try await network.post("/projects", body: body)
            projects.insert(project, at: 0)
            saveCache(projects)
            return project
        } catch {
            self.error = error.localizedDescription
            ErrorBus.shared.post(error)
            return nil
        }
    }

    func updateProject(_ project: MediaProject) async {
        error = nil
        // Optimistic update
        if let idx = projects.firstIndex(where: { $0.id == project.id }) {
            projects[idx] = project
        }
        do {
            let updated: MediaProject = try await network.patch(
                "/projects/\(project.id)", body: project)
            if let idx = projects.firstIndex(where: { $0.id == updated.id }) {
                projects[idx] = updated
            }
            saveCache(projects)
        } catch {
            self.error = error.localizedDescription
            ErrorBus.shared.post(error)
            await fetchProjects()  // rollback
        }
    }

    func deleteProject(id: String) async {
        error = nil
        let snapshot = projects
        projects.removeAll { $0.id == id }
        do {
            try await network.delete("/projects/\(id)")
            saveCache(projects)
        } catch {
            self.error = error.localizedDescription
            ErrorBus.shared.post(error)
            projects = snapshot  // rollback
        }
    }

    // MARK: - Disk cache

    private func loadCache() {
        guard let data = UserDefaults.standard.data(forKey: cacheKey),
              let cached = try? JSONDecoder().decode([MediaProject].self, from: data)
        else { return }
        projects = cached
    }

    private func saveCache(_ list: [MediaProject]) {
        guard let data = try? JSONEncoder().encode(list) else { return }
        UserDefaults.standard.set(data, forKey: cacheKey)
    }
}
