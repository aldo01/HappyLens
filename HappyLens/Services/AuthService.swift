import Foundation

// MARK: - Auth Service

struct OTPRequest: Encodable  { let phone: String }
struct OTPVerify: Encodable   { let phone: String; let otp: String }
struct AuthTokenResponse: Decodable { let token: String; let user: User }

// MARK: - Phone validation

enum PhoneValidationError: LocalizedError {
    case tooShort, tooLong, invalidCharacters, missingCountryCode

    var errorDescription: String? {
        switch self {
        case .tooShort:           return "Phone number is too short."
        case .tooLong:            return "Phone number is too long."
        case .invalidCharacters:  return "Phone number contains invalid characters."
        case .missingCountryCode: return "Please include your country code (e.g. +91)."
        }
    }
}

@MainActor
final class AuthService: ObservableObject {
    static let shared = AuthService()

    @Published private(set) var currentUser: User?
    @Published private(set) var isAuthenticated = false
    @Published private(set) var isLoading = false
    @Published var error: String?

    // Result of Bloom-filter pre-check (drives login vs sign-up routing)
    @Published private(set) var userExistence: UserExistenceService.ExistenceResult?

    private let tokenKey = "hl_auth_token"
    private let keychain = Keychain()
    private let existence = UserExistenceService.shared

    private init() {
        restoreSession()
    }

    // MARK: - Bloom filter: pre-check before OTP send

    /// Call this as the user finishes typing their phone number (e.g. on blur / Next tap).
    /// Uses Bloom filter for instant O(1) "definitely new" detection; falls back to server
    /// only when the filter returns "possibly exists".
    func checkUserExistence(phone: String) async {
        guard let normalised = try? Self.validatePhone(phone) else { return }
        userExistence = existence.quickCheck(normalised) // instant, no network
        // If not definitive, confirm async in background
        if case .possiblyExists = userExistence {
            userExistence = await existence.check(normalised)
        }
    }

    // MARK: - OTP Login / Sign-Up

    func sendOTP(phone: String) async {
        error = nil
        do {
            let normalised = try Self.validatePhone(phone)
            isLoading = true
            defer { isLoading = false }
            let _: EmptyResponse = try await NetworkClient.shared.post(
                "/auth/login",
                body: OTPRequest(phone: normalised)
            )
        } catch let validationErr as PhoneValidationError {
            self.error = validationErr.localizedDescription
        } catch {
            self.error = error.localizedDescription
        }
    }

    func verifyOTP(phone: String, otp: String) async {
        error = nil
        guard !otp.isEmpty, otp.count == 6, otp.allSatisfy(\.isNumber) else {
            self.error = "Please enter the 6-digit code."
            return
        }
        isLoading = true
        defer { isLoading = false }
        do {
            let normalised = try Self.validatePhone(phone)
            let response: AuthTokenResponse = try await NetworkClient.shared.post(
                "/auth/verify-otp",
                body: OTPVerify(phone: normalised, otp: otp)
            )
            try saveToken(response.token)
            currentUser = response.user
            isAuthenticated = true
            // Register in Bloom filter so future checks are instant
            existence.markRegistered(normalised)
        } catch let validationErr as PhoneValidationError {
            self.error = validationErr.localizedDescription
        } catch {
            self.error = error.localizedDescription
        }
    }

    func logout() async {
        do {
            let _: EmptyResponse = try await NetworkClient.shared.post("/auth/logout")
        } catch { /* best effort */ }
        clearSession()
    }

    func fetchMe() async {
        do {
            let user: User = try await NetworkClient.shared.get("/me")
            currentUser = user
            isAuthenticated = true
        } catch {
            clearSession()
        }
    }

    // MARK: - Phone validation (E.164 subset)

    /// Returns the normalised phone string or throws `PhoneValidationError`.
    static func validatePhone(_ raw: String) throws -> String {
        let stripped = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: "(", with: "")
            .replacingOccurrences(of: ")", with: "")
        let allowed = CharacterSet.decimalDigits.union(CharacterSet(charactersIn: "+"))
        guard stripped.unicodeScalars.allSatisfy({ allowed.contains($0) }) else {
            throw PhoneValidationError.invalidCharacters
        }
        guard stripped.hasPrefix("+") else { throw PhoneValidationError.missingCountryCode }
        let digits = stripped.filter(\.isNumber)
        if digits.count < 7  { throw PhoneValidationError.tooShort }
        if digits.count > 15 { throw PhoneValidationError.tooLong }
        return stripped
    }

    // MARK: - Private helpers

    private func restoreSession() {
        guard let token = keychain.get(tokenKey) else { return }
        NetworkClient.shared.setAuthToken(token)
        Task {
            await fetchMe()
            await existence.refreshIfNeeded()
        }
    }

    private func saveToken(_ token: String) throws {
        try keychain.set(token, forKey: tokenKey)
        NetworkClient.shared.setAuthToken(token)
    }

    private func clearSession() {
        try? keychain.delete(tokenKey)
        NetworkClient.shared.setAuthToken(nil)
        currentUser = nil
        isAuthenticated = false
        userExistence = nil
    }
}
