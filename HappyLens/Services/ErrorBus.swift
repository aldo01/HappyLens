import Foundation
import Combine

// MARK: - App-wide Error Bus
// Any service can post an error here. The UI subscribes once at root level.

@MainActor
final class ErrorBus: ObservableObject {
    static let shared = ErrorBus()

    struct AppError: Identifiable {
        let id = UUID()
        let message: String
        let isRetryable: Bool
        var retryAction: (() async -> Void)?
    }

    @Published var current: AppError?

    private init() {}

    func post(_ message: String, retryAction: (() async -> Void)? = nil) {
        current = AppError(message: message,
                           isRetryable: retryAction != nil,
                           retryAction: retryAction)
    }

    func post(_ error: Error, retryAction: (() async -> Void)? = nil) {
        post(error.localizedDescription, retryAction: retryAction)
    }

    func dismiss() { current = nil }
}

// MARK: - Error Toast Modifier
// Usage: .errorToast()  on root view

struct ErrorToastModifier: ViewModifier {
    @ObservedObject var bus = ErrorBus.shared

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if let err = bus.current {
                    ErrorToastView(error: err) { bus.dismiss() }
                        .padding(.top, 12)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .zIndex(999)
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: bus.current?.id)
    }
}

import SwiftUI

struct ErrorToastView: View {
    let error: ErrorBus.AppError
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.circle.fill")
                .foregroundColor(.hlDanger)

            Text(error.message)
                .font(.hlCaption)
                .foregroundColor(.hlTextPrimary)
                .lineLimit(2)

            Spacer()

            if error.isRetryable, let retry = error.retryAction {
                Button("Retry") {
                    Task {
                        onDismiss()
                        await retry()
                    }
                }
                .font(.caption.bold())
                .foregroundColor(.hlAccent1)
            }

            Button {
                onDismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.caption2.bold())
                    .foregroundColor(.hlTextMuted)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.hlSurface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.3), radius: 12, y: 4)
        .padding(.horizontal, 16)
        .onAppear {
            // Auto-dismiss non-retryable errors after 4 s
            if !error.isRetryable {
                Task {
                    try? await Task.sleep(nanoseconds: 4_000_000_000)
                    onDismiss()
                }
            }
        }
    }
}

extension View {
    func errorToast() -> some View {
        modifier(ErrorToastModifier())
    }
}
