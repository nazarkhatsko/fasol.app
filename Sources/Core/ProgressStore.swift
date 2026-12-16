import Foundation
import Observation

/// The best result for one melody.
public struct MelodyRecord: Codable, Equatable, Sendable {
    public var bestAccuracy: Double
    public var bestStars: Int
    public var plays: Int
    public var lastPlayed: Date

    public init(bestAccuracy: Double = 0, bestStars: Int = 0, plays: Int = 0, lastPlayed: Date = Date()) {
        self.bestAccuracy = bestAccuracy
        self.bestStars = bestStars
        self.plays = plays
        self.lastPlayed = lastPlayed
    }
}

/// Practice history: the best score of every melody, persisted as JSON.
@MainActor
@Observable
public final class ProgressStore {
    public private(set) var records: [String: MelodyRecord] = [:]

    public let fileURL: URL

    /// ~/Library/Application Support/Fasol
    public nonisolated static var defaultDirectory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Fasol", isDirectory: true)
    }

    public init(directory: URL = ProgressStore.defaultDirectory) {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        fileURL = directory.appendingPathComponent("progress.json")
        load()
    }

    public func record(for melodyID: String) -> MelodyRecord? { records[melodyID] }

    public func stars(for melodyID: String) -> Int { records[melodyID]?.bestStars ?? 0 }

    /// Total stars earned across the library.
    public var totalStars: Int { records.values.reduce(0) { $0 + $1.bestStars } }

    /// Saves a finished run. Returns true when it beat the previous best.
    @discardableResult
    public func save(_ score: Score, for melodyID: String, at date: Date = Date()) -> Bool {
        var record = records[melodyID] ?? MelodyRecord(lastPlayed: date)
        let improved = score.accuracy > record.bestAccuracy
        record.bestAccuracy = max(record.bestAccuracy, score.accuracy)
        record.bestStars = max(record.bestStars, score.stars)
        record.plays += 1
        record.lastPlayed = date
        records[melodyID] = record
        persist()
        return improved
    }

    public func reset() {
        records = [:]
        persist()
    }

    // MARK: Persistence

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let decoded = try? decoder.decode([String: MelodyRecord].self, from: data) {
            records = decoded
        } else {
            // Never overwrite a corrupted file — keep a backup copy.
            let backup = fileURL.deletingPathExtension()
                .appendingPathExtension("broken-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.copyItem(at: fileURL, to: backup)
        }
    }

    private func persist() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        do {
            try encoder.encode(records).write(to: fileURL, options: .atomic)
        } catch {
            NSLog("Fasol: failed to save progress: \(error)")
        }
    }
}
