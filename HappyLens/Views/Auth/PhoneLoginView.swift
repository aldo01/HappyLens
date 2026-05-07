import SwiftUI

// MARK: - Phone Login View
// Bloom filter pre-check → instant "New user" vs "Welcome back" routing
// without a server round-trip in the happy path.

struct PhoneLoginView: View {
    @StateObject private var vm = PhoneLoginViewModel()
    @EnvironmentObject private var appState: AppState

    var body: some View {
        ZStack {
            Color.hlBackground.ignoresSafeArea()
            backgroundOrbs

            VStack(spacing: 0) {
                Spacer()

                // Logo / branding
                VStack(spacing: 12) {
                    Image(systemName: "camera.aperture")
                        .font(.system(size: 52, weight: .thin))
                        .foregroundStyle(LinearGradient.hlBrand)

                    Text("HappyLens")
                        .font(.hlTitle)
                        .foregroundColor(.hlTextPrimary)

                    Text("Your AI Director Before You Post")
                        .font(.hlCaption)
                        .foregroundColor(.hlTextMuted)
                }
                .padding(.bottom, 52)

                // Phone input card
                VStack(spacing: 20) {
                    if vm.step == .phone {
                        phoneStep
                            .transition(.move(edge: .leading).combined(with: .opacity))
                    } else {
                        otpStep
                            .transition(.move(edge: .trailing).combined(with: .opacity))
                    }
                }
                .padding(24)
                .background(Color.hlSurface)
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .padding(.horizontal, 24)
                .animation(.spring(response: 0.4, dampingFraction: 0.85), value: vm.step)

                Spacer()
                Spacer()
            }
        }
        .onChange(of: vm.isAuthenticated) { _, authenticated in
            if authenticated { appState.onAuthComplete() }
        }
    }

    // MARK: - Phone step

    private var phoneStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Dynamic title based on Bloom filter result
            VStack(alignment: .leading, spacing: 4) {
                Text(vm.screenTitle)
                    .font(.hlHeadline)
                    .foregroundColor(.hlTextPrimary)
                    .animation(.easeInOut(duration: 0.2), value: vm.screenTitle)

                Text(vm.screenSubtitle)
                    .font(.hlCaption)
                    .foregroundColor(.hlTextMuted)
                    .animation(.easeInOut(duration: 0.2), value: vm.screenSubtitle)
            }

            // Phone field
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("+91")
                        .font(.hlBody)
                        .foregroundColor(.hlTextSecondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 14)
                        .background(Color.hlSurface2)
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                    TextField("Phone number", text: $vm.phone)
                        .keyboardType(.phonePad)
                        .font(.hlBody)
                        .foregroundColor(.hlTextPrimary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .background(Color.hlSurface2)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .onChange(of: vm.phone) { _, newValue in
                            vm.onPhoneChanged(newValue)
                        }
                }

                // Bloom-filter status indicator
                if let hint = vm.existenceHint {
                    HStack(spacing: 6) {
                        Image(systemName: hint.icon)
                            .font(.caption)
                        Text(hint.message)
                            .font(.hlCaption)
                    }
                    .foregroundColor(hint.color)
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
                    .animation(.easeInOut(duration: 0.25), value: vm.existenceHint?.message)
                }
            }

            if let error = vm.error {
                errorBanner(error)
            }

            Button {
                Task { await vm.sendOTP() }
            } label: {
                HStack {
                    if vm.isLoading {
                        ProgressView().tint(.white)
                    } else {
                        Text(vm.ctaTitle)
                            .font(.hlHeadline)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
            }
            .buttonStyle(HLPrimaryButtonStyle())
            .disabled(!vm.canSend || vm.isLoading)
        }
    }

    // MARK: - OTP step

    private var otpStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Enter verification code")
                    .font(.hlHeadline)
                    .foregroundColor(.hlTextPrimary)
                Text("Sent to \(vm.displayPhone)")
                    .font(.hlCaption)
                    .foregroundColor(.hlTextMuted)
            }

            TextField("6-digit code", text: $vm.otp)
                .keyboardType(.numberPad)
                .font(.system(size: 28, weight: .semibold, design: .monospaced))
                .foregroundColor(.hlTextPrimary)
                .multilineTextAlignment(.center)
                .padding(.vertical, 18)
                .background(Color.hlSurface2)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .onChange(of: vm.otp) { _, val in
                    // Clamp to 6 digits
                    if val.count > 6 { vm.otp = String(val.prefix(6)) }
                }

            if let error = vm.error {
                errorBanner(error)
            }

            Button {
                Task { await vm.verifyOTP() }
            } label: {
                HStack {
                    if vm.isLoading {
                        ProgressView().tint(.white)
                    } else {
                        Text("Verify")
                            .font(.hlHeadline)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
            }
            .buttonStyle(HLPrimaryButtonStyle())
            .disabled(vm.otp.count != 6 || vm.isLoading)

            // Resend
            Button {
                vm.step = .phone
                vm.otp  = ""
                vm.error = nil
            } label: {
                Text("← Change number")
                    .font(.hlCaption)
                    .foregroundColor(.hlTextMuted)
            }
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Error banner

    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.circle.fill")
            Text(message)
                .font(.hlCaption)
        }
        .foregroundColor(.hlDanger)
        .padding(12)
        .background(Color.hlDanger.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    // MARK: - Background orbs

    private var backgroundOrbs: some View {
        ZStack {
            Circle()
                .fill(RadialGradient(
                    colors: [Color(red: 0.58, green: 0.26, blue: 1.00).opacity(0.3), .clear],
                    center: .center, startRadius: 0, endRadius: 300))
                .frame(width: 600, height: 600)
                .offset(x: -120, y: -300)
                .blur(radius: 60)
            Circle()
                .fill(RadialGradient(
                    colors: [Color(red: 1.00, green: 0.27, blue: 0.70).opacity(0.2), .clear],
                    center: .center, startRadius: 0, endRadius: 250))
                .frame(width: 500, height: 500)
                .offset(x: 160, y: 350)
                .blur(radius: 60)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

// MARK: - ViewModel

@MainActor
final class PhoneLoginViewModel: ObservableObject {
    enum LoginStep { case phone, otp }

    @Published var step: LoginStep = .phone
    @Published var phone: String   = ""
    @Published var otp: String     = ""
    @Published var isLoading       = false
    @Published var error: String?
    @Published var isAuthenticated = false

    // Bloom filter result drives UI hints
    @Published private(set) var existenceResult: UserExistenceService.ExistenceResult?

    private let auth      = AuthService.shared
    private let existence = UserExistenceService.shared
    private var checkTask: Task<Void, Never>?

    // MARK: - Computed

    var canSend: Bool { phone.count >= 7 }

    var displayPhone: String { "+91 \(phone)" }

    var screenTitle: String {
        switch existenceResult {
        case .definitelyNew:           return "Create your account"
        case .confirmed(exists: false): return "Create your account"
        case .confirmed(exists: true), .possiblyExists: return "Welcome back!"
        case nil:                      return "Get started"
        }
    }

    var screenSubtitle: String {
        switch existenceResult {
        case .definitelyNew, .confirmed(exists: false):
            return "Enter your number to sign up"
        case .confirmed(exists: true), .possiblyExists:
            return "Enter your number to log in"
        case nil:
            return "We'll send a verification code"
        }
    }

    var ctaTitle: String {
        switch existenceResult {
        case .definitelyNew, .confirmed(exists: false): return "Create Account"
        case .confirmed(exists: true), .possiblyExists:  return "Log In"
        case nil: return "Continue"
        }
    }

    // MARK: - Existence hint chip

    struct ExistenceHint: Equatable {
        let icon: String
        let message: String
        let color: Color
    }

    var existenceHint: ExistenceHint? {
        guard phone.count >= 7 else { return nil }
        switch existenceResult {
        case .definitelyNew, .confirmed(exists: false):
            return ExistenceHint(icon: "person.badge.plus",
                                 message: "New account will be created",
                                 color: .hlSuccess)
        case .confirmed(exists: true):
            return ExistenceHint(icon: "checkmark.circle",
                                 message: "Account found — logging you in",
                                 color: .hlAccent1)
        case .possiblyExists:
            return ExistenceHint(icon: "arrow.triangle.2.circlepath",
                                 message: "Checking…",
                                 color: .hlTextMuted)
        case nil:
            return nil
        }
    }

    // MARK: - Actions

    /// Debounced phone-change handler — runs Bloom check after user stops typing.
    func onPhoneChanged(_ newValue: String) {
        error = nil
        checkTask?.cancel()
        guard newValue.count >= 7 else {
            existenceResult = nil
            return
        }
        checkTask = Task {
            // 400 ms debounce
            try? await Task.sleep(nanoseconds: 400_000_000)
            guard !Task.isCancelled else { return }
            let full = "+91\(newValue)"
            // Instant Bloom check (O(k), no network)
            let quick = existence.quickCheck(full)
            existenceResult = quick
            // If possibly exists, confirm async
            if case .possiblyExists = quick {
                existenceResult = await existence.check(full)
            }
        }
    }

    func sendOTP() async {
        let full = "+91\(phone)"
        isLoading = true
        defer { isLoading = false }
        error = nil
        await auth.sendOTP(phone: full)
        if let err = auth.error {
            error = err
        } else {
            withAnimation { step = .otp }
        }
    }

    func verifyOTP() async {
        let full = "+91\(phone)"
        isLoading = true
        defer { isLoading = false }
        error = nil
        await auth.verifyOTP(phone: full, otp: otp)
        if let err = auth.error {
            error = err
        } else {
            isAuthenticated = true
        }
    }
}
