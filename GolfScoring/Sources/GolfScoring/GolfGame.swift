/// The rules of one game. To add a game, conform a new type to this
/// and add a case to `GameKind`.
public protocol GolfGame: Sendable {
    var name: String { get }
    var playerCount: Int { get }
    /// True when golfers play in pairs, chosen with `Round.swapTeams`.
    var hasTeams: Bool { get }
    /// Points in golfer order before multipliers, or nil if the hole can't be scored yet.
    /// In a team game both partners get the team's points.
    func basePoints(hole: Int, in round: Round) -> [Int]?
}

extension GolfGame {
    public var hasTeams: Bool { false }

    /// Points in golfer order, or nil if the hole can't be scored yet.
    public func points(hole: Int, in round: Round) -> [Int]? {
        let multiplier = multiplier(hole: hole, in: round)
        return basePoints(hole: hole, in: round)?.map { $0 * multiplier }
    }

    /// Presses double from their hole to the end of that nine; rolls double one hole. All stack.
    public func multiplier(hole: Int, in round: Round) -> Int {
        let presses = pressHoles(upTo: hole).reduce(0) { $0 + round.holes[$1].presses }
        let rolls = switch round.holes[hole].roll {
        case .none: 0
        case .rolled: 1
        case .rerolled: 2
        }
        return 1 << (presses + rolls)
    }

    /// Why the multiplier is what it is, such as "press on 3".
    public func multiplierReasons(hole: Int, in round: Round) -> [String] {
        var reasons = pressHoles(upTo: hole).compactMap { index -> String? in
            switch round.holes[index].presses {
            case 0: nil
            case 1: "press on \(index + 1)"
            case let count: "\(count) presses on \(index + 1)"
            }
        }
        if round.holes[hole].roll != .none { reasons.append("roll") }
        if round.holes[hole].roll == .rerolled { reasons.append("re-roll") }
        return reasons
    }

    /// Holes whose presses reach this one: the start of its nine through the hole itself.
    private func pressHoles(upTo hole: Int) -> ClosedRange<Int> {
        (hole / 9 * 9)...hole
    }
}

public enum GameKind: String, Codable, CaseIterable, Sendable {
    // Saved rounds use these names, so don't rename them.
    case scotch, ninePoint, teamSixPoint

    public var rules: any GolfGame {
        switch self {
        case .scotch: PlacesGame(name: "4-man 12 point scotch", placePoints: [6, 4, 2, 0])
        case .ninePoint: PlacesGame(name: "3-man 9 point scotch", placePoints: [5, 3, 1])
        case .teamSixPoint: TeamScotchGame()
        }
    }
}
