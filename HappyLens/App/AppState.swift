import Foundation
import Combine

// MARK: - App State (Root ViewModel)

enum AppRoute {
    case login          // Phone auth (Bloom filter-powered)
    case onboarding     // Persona / interest selection (new users)
    case home           // Main app
}

@MainActor
final class AppState: ObservableObject {
    @Published var route: AppRoute = .login
    @Published var selectedProject: MediaProject?

    private let auth = AuthService.shared
    private var cancellables = Set<AnyCancellable>()

    init() {
        // Restore session on cold start
        if auth.isAuthenticated {
            route = auth.currentUser?.onboardingCompleted == true ? .home : .onboarding
        }
        // React to future auth state changes (e.g. session expiry)
        auth.$isAuthenticated
            .receive(on: DispatchQueue.main)
            .sink { [weak self] authenticated in
                guard let self else { return }
                if !authenticated { self.route = .login }
            }
            .store(in: &cancellables)
    }

    func onAuthComplete() {
        // After successful login, check if onboarding is done
        let completed = auth.currentUser?.onboardingCompleted ?? false
        route = completed ? .home : .onboarding
    }

    func onOnboardingComplete() {
        route = .home
    }
}
