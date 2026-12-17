import Foundation
import GolfScoring
import Observation

/// Holds the current round and writes it to the phone after every change.
@Observable final class RoundStore {
    var round: Round? {
        didSet { if round != oldValue { save() } }
    }
    /// Shown to the user when the round can't be saved or read.
    var problem: String?

    @ObservationIgnored private let file: URL

    init(file: URL = .applicationSupportDirectory.appending(path: "round.json")) {
        self.file = file
        load()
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
