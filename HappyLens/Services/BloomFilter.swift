import Foundation
import CryptoKit

// ============================================================
// MARK: - BloomFilter
// ============================================================
// A space-efficient probabilistic data structure for membership
// testing.
//
// Guarantees:
//   • False negatives: IMPOSSIBLE — if insert(x) was called, contains(x) is always true.
//   • False positives: POSSIBLE at rate ≈ p (configurable, default 0.5 %).
//
// Sizing math (standard formula):
//   m = ceil(-n * ln(p) / ln(2)^2)   — bit-array size
//   k = round(m/n * ln(2))           — number of hash probes
//
// For n = 2,000,000 users, p = 0.005 (0.5 %):
//   m ≈ 19,170,117 bits ≈ 2.3 MB   k = 8 probes
// This fits easily in RAM and survives app restarts via Codable persistence.

public struct BloomFilter: Codable {

    // MARK: - Stored properties

    private var bits: [UInt64]          // backing bit-array stored as 64-bit words
    private let bitCount: Int           // total number of bits (m)
    private let hashCount: Int          // number of hash probes (k)
    private(set) var insertedCount: Int // rough element count (for monitoring)

    // MARK: - Init

    /// - Parameters:
    ///   - expectedCount: Maximum number of unique elements (n).
    ///   - falsePositiveRate: Desired false-positive probability (p). Default 0.5 %.
    public init(expectedCount n: Int, falsePositiveRate p: Double = 0.005) {
        precondition(n > 0)
        precondition(p > 0 && p < 1)
        let ln2 = log(2.0)
        let m = Int(ceil(-Double(n) * log(p) / (ln2 * ln2)))
        let k = max(1, Int(round(Double(m) / Double(n) * ln2)))
        self.bitCount     = m
        self.hashCount    = k
        self.bits         = [UInt64](repeating: 0, count: (m + 63) / 64)
        self.insertedCount = 0
    }

    // MARK: - Mutation

    /// Insert a normalised key (lowercased, trimmed).
    public mutating func insert(_ element: String) {
        let key = Self.normalise(element)
        for seed in 0..<hashCount {
            let idx = hash(key, seed: seed)
            setBit(idx)
        }
        insertedCount += 1
    }

    /// Insert many elements at once (e.g. bulk seed from server).
    public mutating func insertAll(_ elements: [String]) {
        elements.forEach { insert($0) }
    }

    // MARK: - Query

    /// Returns `false`  → element is DEFINITELY NOT in the set (safe to treat as new user).
    /// Returns `true`   → element MIGHT be in the set — do a server round-trip to confirm.
    public func mightContain(_ element: String) -> Bool {
        let key = Self.normalise(element)
        return (0..<hashCount).allSatisfy { seed in
            getBit(hash(key, seed: seed))
        }
    }

    // MARK: - Estimated false-positive rate

    /// Current observed false-positive probability given `insertedCount` insertions.
    public var currentFPR: Double {
        guard bitCount > 0 && insertedCount > 0 else { return 0 }
        let ratio = Double(insertedCount) / Double(bitCount)
        return pow(1.0 - exp(-Double(hashCount) * ratio), Double(hashCount))
    }

    // MARK: - Merge / union (used when receiving partial server deltas)

    /// Merge another Bloom filter of the same size into this one (bitwise OR).
    /// Both filters MUST have identical bitCount and hashCount.
    public mutating func merge(_ other: BloomFilter) {
        guard other.bitCount == bitCount, other.hashCount == hashCount else {
            assertionFailure("Cannot merge Bloom filters with different parameters")
            return
        }
        for i in bits.indices { bits[i] |= other.bits[i] }
        insertedCount += other.insertedCount
    }

    // MARK: - Private helpers

    private mutating func setBit(_ position: Int) {
        let wordIdx = position / 64
        let bitIdx  = position % 64
        bits[wordIdx] |= (1 << bitIdx)
    }

    private func getBit(_ position: Int) -> Bool {
        let wordIdx = position / 64
        let bitIdx  = position % 64
        return (bits[wordIdx] >> bitIdx) & 1 == 1
    }

    /// Double-hashing scheme: h(i) = h1(key) + i * h2(key)  (mod bitCount)
    /// Uses SHA-256 for h1 and a FNV-1a variant for h2 — no dependency on seed.
    private func hash(_ key: String, seed: Int) -> Int {
        let data = key.data(using: .utf8)!

        // h1: first 8 bytes of SHA-256
        let sha   = SHA256.hash(data: data)
        var h1    = sha.withUnsafeBytes { $0.load(as: UInt64.self) }

        // h2: FNV-1a over key bytes XOR seed
        var h2: UInt64 = 14695981039346656037
        for byte in data { h2 = (h2 ^ UInt64(byte)) &* 16777619 }
        h2 ^= UInt64(bitPattern: Int64(seed) &* 2654435761)

        let combined = (h1 &+ UInt64(seed) &* h2) % UInt64(bitCount)
        return Int(combined)
    }

    private static func normalise(_ s: String) -> String {
        s.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
