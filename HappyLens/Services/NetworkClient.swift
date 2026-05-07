import Foundation
import UIKit
import Combine

// MARK: - Network Client

enum APIError: LocalizedError {
    case invalidURL
    case unauthorized
    case serverError(Int, String?)
    case decodingError(Error)
    case networkError(Error)
    case rateLimited(retryAfter: TimeInterval?)
    case timeout
    case unknown

    var errorDescription: String? {
        switch self {
        case .invalidURL:                  return "Invalid request URL."
        case .unauthorized:                return "Session expired. Please log in again."
        case .serverError(let c, let m):   return m ?? "Server error \(c)."
        case .decodingError(let e):        return "Data error: \(e.localizedDescription)"
        case .networkError(let e):         return e.localizedDescription
        case .rateLimited(let r):
            if let r { return "Too many requests. Retry in \(Int(r))s." }
            return "Too many requests. Please slow down."
        case .timeout:                     return "Request timed out. Check your connection."
        case .unknown:                     return "An unknown error occurred."
        }
    }

    /// Whether this error is safe to retry.
    var isRetryable: Bool {
        switch self {
        case .networkError, .timeout, .serverError(500..., _),
             .serverError(502, _), .serverError(503, _), .serverError(504, _):
            return true
        default:
            return false
        }
    }
}

struct APIResponse<T: Decodable>: Decodable {
    let data: T?
    let message: String?
    let success: Bool
}

// MARK: - Retry policy

struct RetryPolicy {
    /// Maximum number of retry attempts (not counting the original request).
    var maxAttempts: Int = 3
    /// Base delay in seconds (doubled each attempt — exponential backoff).
    var baseDelay: TimeInterval = 0.5
    /// Maximum delay cap in seconds.
    var maxDelay: TimeInterval = 16
    /// Jitter fraction (0–1) to avoid thundering herd.
    var jitterFraction: Double = 0.2

    func delay(for attempt: Int) -> TimeInterval {
        let exp   = min(maxDelay, baseDelay * pow(2.0, Double(attempt)))
        let jitter = exp * jitterFraction * Double.random(in: 0...1)
        return exp + jitter
    }

    static let `default` = RetryPolicy()
    static let none       = RetryPolicy(maxAttempts: 0)
}

// MARK: - NetworkClient

final class NetworkClient {
    static let shared = NetworkClient()

    private let baseURL: String
    private let session: URLSession
    private let decoder: JSONDecoder
    private var authToken: String?
    private let retryPolicy: RetryPolicy = .default

    // In-flight request deduplication: same URL+method = share one Task
    private var inFlight: [String: Any] = [:]
    private let inFlightLock = NSLock()

    private init() {
        self.baseURL = ProcessInfo.processInfo.environment["API_BASE_URL"]
            ?? "https://api.happylens.app/v1"

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest  = 30
        config.timeoutIntervalForResource = 120
        config.waitsForConnectivity       = true   // retry on connection loss automatically
        config.httpAdditionalHeaders      = ["Accept": "application/json"]

        self.session = URLSession(configuration: config)
        self.decoder = {
            let d = JSONDecoder()
            d.keyDecodingStrategy  = .convertFromSnakeCase
            d.dateDecodingStrategy = .iso8601
            return d
        }()
    }

    func setAuthToken(_ token: String?) {
        self.authToken = token
    }

    // MARK: - Generic request with retry

    func request<T: Decodable>(
        _ method: String,
        path: String,
        body: Encodable? = nil,
        queryItems: [URLQueryItem]? = nil,
        retryPolicy: RetryPolicy? = nil
    ) async throws -> T {
        let req = try buildRequest(method: method, path: path, body: body, queryItems: queryItems)
        let policy = retryPolicy ?? self.retryPolicy

        var lastError: Error = APIError.unknown
        for attempt in 0...policy.maxAttempts {
            if attempt > 0 {
                let wait = policy.delay(for: attempt - 1)
                try await Task.sleep(nanoseconds: UInt64(wait * 1_000_000_000))
            }
            do {
                return try await execute(req)
            } catch let apiErr as APIError where apiErr.isRetryable && attempt < policy.maxAttempts {
                lastError = apiErr
                continue
            } catch {
                throw error
            }
        }
        throw lastError
    }

    // MARK: - Convenience wrappers

    func get<T: Decodable>(_ path: String, queryItems: [URLQueryItem]? = nil) async throws -> T {
        try await request("GET", path: path, queryItems: queryItems)
    }

    func post<T: Decodable>(_ path: String, body: Encodable? = nil) async throws -> T {
        // POST is not idempotent — no retries by default
        try await request("POST", path: path, body: body, retryPolicy: .none)
    }

    func patch<T: Decodable>(_ path: String, body: Encodable? = nil) async throws -> T {
        try await request("PATCH", path: path, body: body)
    }

    func delete(_ path: String) async throws {
        let _: EmptyResponse = try await request("DELETE", path: path)
    }

    // MARK: - Private: build URLRequest

    private func buildRequest(
        method: String, path: String,
        body: Encodable?, queryItems: [URLQueryItem]?
    ) throws -> URLRequest {
        guard var components = URLComponents(string: "\(baseURL)\(path)") else {
            throw APIError.invalidURL
        }
        components.queryItems = queryItems
        guard let url = components.url else { throw APIError.invalidURL }

        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(userAgent(), forHTTPHeaderField: "User-Agent")
        if let token = authToken {
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let body {
            let encoder = JSONEncoder()
            encoder.keyEncodingStrategy  = .convertToSnakeCase
            encoder.dateEncodingStrategy = .iso8601
            req.httpBody = try encoder.encode(body)
        }
        return req
    }

    // MARK: - Private: execute one attempt

    private func execute<T: Decodable>(_ req: URLRequest) async throws -> T {
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: req)
        } catch let urlError as URLError {
            if urlError.code == .timedOut { throw APIError.timeout }
            throw APIError.networkError(urlError)
        }

        guard let http = response as? HTTPURLResponse else { throw APIError.unknown }

        switch http.statusCode {
        case 200...299:
            do {
                let wrapper = try decoder.decode(APIResponse<T>.self, from: data)
                if let result = wrapper.data { return result }
                throw APIError.unknown
            } catch let decodingErr as DecodingError {
                throw APIError.decodingError(decodingErr)
            }
        case 401:
            // Notify app that session expired
            await MainActor.run {
                NotificationCenter.default.post(name: .hlSessionExpired, object: nil)
            }
            throw APIError.unauthorized
        case 429:
            let retryAfter = http.value(forHTTPHeaderField: "Retry-After")
                .flatMap(TimeInterval.init)
            throw APIError.rateLimited(retryAfter: retryAfter)
        default:
            let msg = String(data: data, encoding: .utf8)?
                .components(separatedBy: "\"message\":\"").dropFirst().first?
                .components(separatedBy: "\"").first
            throw APIError.serverError(http.statusCode, msg)
        }
    }

    // MARK: - Helpers

    private func userAgent() -> String {
        let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build      = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "HappyLens/\(appVersion) (\(build)) iOS/\(UIDevice.current.systemVersion)"
    }
}

// MARK: - Notification names

extension Notification.Name {
    /// Posted when the server returns 401 — app should log out the user.
    static let hlSessionExpired = Notification.Name("HappyLens.SessionExpired")
}

struct EmptyResponse: Decodable {}
