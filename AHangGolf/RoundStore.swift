import Foundation
import GolfScoring
import Observation

/// Holds the current round and the results of past ones, and writes them to the phone after
/// every change.
@Observable final class RoundStore {
    var round: Round? {
        didSet { if round != oldValue { save() } }
    }
    /// The Final results of rounds that were ended, newest first.
    private(set) var history: [RoundSummary] = [] {
        didSet { if history != oldValue { saveHistory() } }
    }
    /// Shown to the user when the round can't be saved or read.
    var problem: String?

    @ObservationIgnored private let file: URL
    @ObservationIgnored private let historyFile: URL

    init(file: URL = .applicationSupportDirectory.appending(path: "round.json")) {
        self.file = file
        historyFile = file.deletingLastPathComponent().appending(path: "history.json")
        load()
        loadHistory()
    }

    /// Keeps the round's Final results, unless no hole was ever scored, then clears it.
    func endRound() {
        if let round, Scoreboard(round).holesCounted > 0 {
            history.insert(RoundSummary(round), at: 0)
        }
        round = nil
    }

    func deletePastRounds(at offsets: IndexSet) {
        for index in offsets.sorted(by: >) { history.remove(at: index) }
    }

    private func loadHistory() {
        guard FileManager.default.fileExists(atPath: historyFile.path) else { return }
        do {
            history = try JSONDecoder().decode([RoundSummary].self, from: Data(contentsOf: historyFile))
        } catch {
            // Keep the unreadable file so saving a new round doesn't overwrite it.
            let backup = historyFile.deletingPathExtension().appendingPathExtension("damaged.json")
            try? FileManager.default.removeItem(at: backup)
            try? FileManager.default.moveItem(at: historyFile, to: backup)
            problem = "Past rounds couldn't be read."
        }
    }

    private func saveHistory() {
        do {
            try FileManager.default.createDirectory(
                at: historyFile.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(history).write(to: historyFile, options: .atomic)
        } catch {
            problem = "Past rounds couldn't be saved: \(error.localizedDescription)"
        }
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: file.path) else { return }
        do {
            let saved = try JSONDecoder().decode(Round.self, from: Data(contentsOf: file))
            guard saved.isValid else { throw CocoaError(.coderReadCorrupt) }
            round = saved
        } catch {
            // Keep the unreadable file so a new round doesn't overwrite it.
            let backup = file.deletingPathExtension().appendingPathExtension("damaged.json")
            try? FileManager.default.removeItem(at: backup)
            try? FileManager.default.moveItem(at: file, to: backup)
            problem = "The saved round couldn't be read."
        }
    }

    private func save() {
        do {
            guard let round else {
                if FileManager.default.fileExists(atPath: file.path) {
                    try FileManager.default.removeItem(at: file)
                }
                return
            }
            try FileManager.default.createDirectory(
                at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(round).write(to: file, options: .atomic)
        } catch {
            problem = "The round couldn't be saved: \(error.localizedDescription)"
        }
    }
}
