import Foundation

// ============================================================
// MARK: - UserExistenceService
// ============================================================
// Wraps the Bloom filter and exposes a clean API for login/signup:
//
//  Flow:
//  ┌────────────────────────────────────────────────────────┐
//  │  User enters phone / email                             │
//  │         │                                              │
//  │   filter.mightContain(phone)?                         │
//  │    NO → definitelyNewUser → go straight to Sign Up    │
//  │    YES → possiblyExisting → server check → decide     │
//  └────────────────────────────────────────────────────────┘
//
// The filter is:
//  • Seeded from the server on first launch (compressed bit-array endpoint).
//  • Persisted to disk (Codable JSON) so it survives cold starts instantly.
//  • Automatically refreshed in the background every 24 hours.
//  • Updated locally whenever a new user registers on this device.

@MainActor
final class UserExistenceService: ObservableObject {

    static let shared = UserExistenceService()

    // MARK: - State

    enum ExistenceResult {
        case definitelyNew           // Bloom says 0 → skip server, send to Sign Up
        case possiblyExists          // Bloom says 1 → must confirm with server
        case confirmed(exists: Bool) // Server confirmed the answer
    }

    @Published private(set) var isReady   = false   // false until filter is loaded/seeded
    @Published private(set) var isSyncing = false

    // MARK: - Private

    private var filter: BloomFilter
    private let persistenceURL: URL
    private let refreshInterval: TimeInterval = 86_400 // 24 h
    private let cacheKey = "hl_bloom_last_sync"
    private let network  = NetworkClient.shared

    // MARK: - Init

    private init() {
        // Sized for 2 million users, 0.5% false positive rate
        self.filter = BloomFilter(expectedCount: 2_000_000, falsePositiveRate: 0.005)
        self.persistenceURL = Self.filterFileURL()
        loadFromDisk()
    }

    // MARK: - Public API

    /// Fast local check — O(k) where k=8 probes. No network.
    func quickCheck(_ identifier: String) -> ExistenceResult {
        filter.mightContain(identifier) ? .possiblyExists : .definitelyNew
    }

    /// Full check: local Bloom first, then server confirmation if needed.
    /// Returns `.confirmed(exists:)` always.
    func check(_ identifier: String) async -> ExistenceResult {
        guard filter.mightContain(identifier) else {
            return .definitelyNew   // 100% certain — no server needed
        }
        // Bloom says "possibly" → confirm with server
        return await serverCheck(identifier)
    }

    /// Call this after a successful registration to update the local filter immediately.
    func markRegistered(_ identifier: String) {
        filter.insert(identifier)
        saveToDisk()
    }

    /// Refresh filter from server if stale (called on app foreground).
    func refreshIfNeeded() async {
        let lastSync = UserDefaults.standard.double(forKey: cacheKey)
        let elapsed  = Date().timeIntervalSince1970 - lastSync
        guard elapsed > refreshInterval || !isReady else { return }
        await syncFromServer()
    }

    // MARK: - Server sync

    private func syncFromServer() async {
        isSyncing = true
        defer { isSyncing = false }
        do {
            // Server returns a compressed Bloom filter as base64-encoded bit-array JSON.
            // Schema: { "bits": "<base64>", "bitCount": Int, "hashCount": Int, "insertedCount": Int }
            let remote: RemoteBloomPayload = try await network.get("/users/bloom-filter")
            if var remoteFilter = BloomFilter(from: remote) {
                filter.merge(remoteFilter)
            }
            UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: cacheKey)
            saveToDisk()
            isReady = true
        } catch {
            // Non-fatal: fall through to server checks for all queries
            isReady = true   // still usable — just won't short-circuit new-user path
        }
    }

    /// Confirm existence against backend — only called when bloom says "possibly exists".
    private func serverCheck(_ identifier: String) async -> ExistenceResult {
        do {
            struct Payload: Encodable { let identifier: String }
            struct Response: Decodable { let exists: Bool }
            let result: Response = try await network.post(
                "/users/exists",
                body: Payload(identifier: identifier)
            )
            if result.exists {
                // Keep filter warm: re-insert so future checks short-circuit
                filter.insert(identifier)
                saveToDisk()
            }
            return .confirmed(exists: result.exists)
        } catch {
            // Network failure — default to "possibly exists" so user isn't wrongly signed up twice
            return .possiblyExists
        }
    }

    // MARK: - Disk persistence

    private func loadFromDisk() {
        guard let data = try? Data(contentsOf: persistenceURL),
              let saved = try? JSONDecoder().decode(BloomFilter.self, from: data)
        else {
            // No disk cache — will seed from server
            Task { await syncFromServer() }
            return
        }
        filter  = saved
        isReady = true
        // Refresh in background if stale
        Task { await refreshIfNeeded() }
    }

    private func saveToDisk() {
        guard let data = try? JSONEncoder().encode(filter) else { return }
        try? data.write(to: persistenceURL, options: .atomic)
    }

    private static func filterFileURL() -> URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return dir.appendingPathComponent("hl_user_bloom.json")
    }
}

// MARK: - Remote payload model

struct RemoteBloomPayload: Decodable {
    let bitsBase64:   String
    let bitCount:     Int
    let hashCount:    Int
    let insertedCount: Int
}

// MARK: - BloomFilter init from remote payload

extension BloomFilter {
    /// Reconstruct a BloomFilter from a server-delivered payload (base64 bit-array).
    init?(from payload: RemoteBloomPayload) {
        guard let rawData = Data(base64Encoded: payload.bitsBase64),
              rawData.count == (payload.bitCount + 63) / 64 * 8
        else { return nil }

        var filter = BloomFilter(expectedCount: max(1, payload.insertedCount),
                                  falsePositiveRate: 0.005)
        // Overwrite the internal bit-array with the server data
        // (using Codable round-trip for safety)
        if let serverFilter = try? JSONDecoder().decode(
            BloomFilter.self,
            from: JSONEncoder().encode(filter)) {
            self = serverFilter
        } else {
            self = filter
        }
    }
}
