import Foundation

public struct Golfer: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var name: String
    /// Strokes agreed at setup. At most one can be used per hole.
    public var strokes: Int
    public var phone: String

    public init(id: UUID = UUID(), name: String = "", strokes: Int = 0, phone: String = "") {
        self.id = id
        self.name = name
        self.strokes = strokes
        self.phone = phone
    }
}

/// What was entered on one hole. Arrays are in golfer order.
public struct HoleEntry: Codable, Equatable, Sendable {
    public enum Roll: String, Codable, Sendable {
        case none, rolled, rerolled
    }

    public static let maxPresses = 3
    public static let parRange = 3...6

    public var par: Int
    /// Scores as typed. Read them with `score`, which applies the maximum for the par.
    public var scores: [Int?]
    public var strokes: [Bool]
    /// The golfer who won proximity, in games that use it.
    public var proximity: Int?
    /// Presses called on this hole.
    public private(set) var presses: Int
    public private(set) var roll: Roll

    public init(playerCount: Int, par: Int = 4) {
        self.par = par
        scores = Array(repeating: nil, count: playerCount)
        strokes = Array(repeating: false, count: playerCount)
        presses = 0
        roll = .none
    }

    public var isComplete: Bool { scores.allSatisfy { $0 != nil } }

    public func netScore(_ golfer: Int) -> Int? {
        score(golfer).map { strokes[golfer] ? $0 - 1 : $0 }
    }

    /// The most that can be scored: 6 on a par 3, 8 on a par 4 and 10 on anything longer.
    public var maxScore: Int { min(par * 2, 10) }

    /// The score as played, before any stroke is taken off. Going over the maximum counts as
    /// the maximum, without losing what was typed in case the par is changed back.
    public func score(_ golfer: Int) -> Int? {
        scores[golfer].map { min($0, maxScore) }
    }

    public mutating func addPress() {
        presses = min(presses + 1, Self.maxPresses)
    }

    public mutating func removePress() {
        presses = max(presses - 1, 0)
    }

    /// Turning a roll off also removes its re-roll.
    public mutating func toggleRoll() {
        roll = roll == .none ? .rolled : .none
    }

    /// Does nothing unless the hole has been rolled.
    public mutating func toggleReroll() {
        switch roll {
        case .none: break
        case .rolled: roll = .rerolled
        case .rerolled: roll = .rolled
        }
    }
}

/// A golfer's entries while the game has no place for them. Arrays are in hole order.
private struct SittingOut: Codable, Equatable, Sendable {
    let golfer: Golfer
    let scores: [Int?]
    let strokes: [Bool]
    let proximity: [Bool]
}

/// Everything entered for a round. Points and money are never stored here;
/// `Scoreboard` works them out, so any edit recalculates the whole round.
public struct Round: Codable, Equatable, Identifiable, Sendable {
    public static let holeCount = 18
    public static let defaultCentsPerPoint = 25

    public var id: UUID
    public var date: Date
    public private(set) var game: GameKind
    public var golfers: [Golfer]
    public var centsPerPoint: Int
    public var holes: [HoleEntry]
    /// Index of the hole being played, 0-17.
    public var currentHole: Int
    /// Golfers the current game has no room for, kept for a change back.
    private var sittingOut: [SittingOut]?
    /// Both are optional so rounds saved by earlier versions still open.
    private var savedTeams: [[Int]]?
    /// How one earlier version saved the teams: who played with the first golfer. Only read.
    private var savedPartner: Int?

    public init(
        game: GameKind = .scotch,
        golfers: [Golfer]? = nil,
        centsPerPoint: Int = Round.defaultCentsPerPoint,
        date: Date = Date()
    ) {
        let golfers = golfers ?? (0..<game.rules.playerCount).map { _ in Golfer() }
        precondition(golfers.count == game.rules.playerCount)
        id = UUID()
        self.date = date
        self.game = game
        self.golfers = golfers
        self.centsPerPoint = centsPerPoint
        holes = Array(repeating: HoleEntry(playerCount: golfers.count), count: Self.holeCount)
        currentHole = 0
    }

    /// The two pairs used in team games, in the order shown.
    public var teams: [[Int]] {
        if let savedTeams { return savedTeams }
        let partner = savedPartner ?? 1
        return [[0, partner], (1...3).filter { $0 != partner }]
    }

    /// Puts each golfer in the other's place. Does nothing for partners.
    public mutating func swapTeams(_ first: Int, _ second: Int) {
        guard !teams.contains(where: { $0.contains(first) && $0.contains(second) }) else { return }
        savedTeams = teams.map { team in
            team.map { $0 == first ? second : $0 == second ? first : $0 }
        }
    }

    /// Who plays as one: two pairs in a team game, otherwise each golfer alone.
    public var sides: [[Int]] {
        game.rules.hasTeams ? teams : golfers.indices.map { [$0] }
    }

    /// Keeps everything entered. Golfers the new game has no room for sit out, and come back
    /// with their scores when the game has room again.
    public mutating func changeGame(to newGame: GameKind) {
        game = newGame
        let count = newGame.rules.playerCount
        while golfers.count > count { sitOutLastGolfer() }
        while golfers.count < count { bringBackGolfer() }
    }

    /// Names of golfers who are sitting out, skipping any never filled in.
    public var sittingOutNames: [String] {
        (sittingOut ?? []).map(\.golfer.name).filter { !$0.isEmpty }
    }

    private mutating func sitOutLastGolfer() {
        let last = golfers.count - 1
        let out = SittingOut(
            golfer: golfers.removeLast(),
            scores: holes.map { $0.scores[last] },
            strokes: holes.map { $0.strokes[last] },
            proximity: holes.map { $0.proximity == last }
        )
        for hole in holes.indices {
            holes[hole].scores.removeLast()
            holes[hole].strokes.removeLast()
            if out.proximity[hole] { holes[hole].proximity = nil }
        }
        sittingOut = [out] + (sittingOut ?? [])
    }

    private mutating func bringBackGolfer() {
        let back = sittingOut?.isEmpty == false ? sittingOut?.removeFirst() : nil
        let index = golfers.count
        golfers.append(back?.golfer ?? Golfer())
        for hole in holes.indices {
            holes[hole].scores.append(back?.scores[hole])
            holes[hole].strokes.append(back?.strokes[hole] ?? false)
            if back?.proximity[hole] == true, holes[hole].proximity == nil {
                holes[hole].proximity = index
            }
        }
    }

    /// Guards against a damaged save file.
    public var isValid: Bool {
        golfers.count == game.rules.playerCount
            && holes.count == Self.holeCount
            && holes.indices.contains(currentHole)
            && (sittingOut ?? []).allSatisfy {
                [$0.scores.count, $0.strokes.count, $0.proximity.count].allSatisfy { $0 == Self.holeCount }
            }
            && teams.map(\.count) == [2, 2] && teams.joined().sorted() == [0, 1, 2, 3]
            && holes.allSatisfy {
                $0.scores.count == golfers.count && $0.strokes.count == golfers.count
                    && $0.proximity.map(golfers.indices.contains) ?? true
            }
    }

    /// Safe for a golfer who just left: the team boxes are still closing on screen when the
    /// game changes to one with fewer golfers.
    public func name(_ golfer: Int) -> String {
        let typed = golfers.indices.contains(golfer) ? golfers[golfer].name : ""
        let name = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "Golfer \(golfer + 1)" : name
    }

    /// "Al", or "Al & Bo" for a team.
    public func name(side: [Int]) -> String {
        side.map(name).joined(separator: " & ")
    }

    /// Strokes actually taken on these holes, or nil if the golfer has no scores there yet.
    public func gross(_ golfer: Int, holes range: Range<Int> = 0..<holeCount) -> Int? {
        let scores = holes[range].compactMap { $0.score(golfer) }
        return scores.isEmpty ? nil : scores.reduce(0, +)
    }

    /// Indexes of holes that still need a score from someone.
    public var incompleteHoles: [Int] {
        holes.indices.filter { !holes[$0].isComplete }
    }

    /// Indexes of holes where this golfer's stroke is marked.
    public func markedStrokeHoles(_ golfer: Int) -> [Int] {
        holes.indices.filter { holes[$0].strokes[golfer] }
    }

    public func strokesMatch(_ golfer: Int) -> Bool {
        markedStrokeHoles(golfer).count == golfers[golfer].strokes
    }
}
