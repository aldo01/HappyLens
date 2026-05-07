import SwiftUI

@main
struct HappyLensApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var authService = AuthService.shared

    var body: some Scene {
        WindowGroup {
            Group {
                switch appState.route {
                case .login:
                    PhoneLoginView()
                        .environmentObject(appState)
                        .transition(.opacity)
                case .onboarding:
                    OnboardingView()
                        .environmentObject(appState)
                        .transition(.opacity)
                case .home:
                    HomeView()
                        .environmentObject(appState)
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.4), value: appState.route)
            .preferredColorScheme(.dark)
            .errorToast()
        }
    }
}
