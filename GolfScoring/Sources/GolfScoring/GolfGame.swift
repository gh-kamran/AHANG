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

    /// Presses and re-presses double from their hole to the end of that nine; rolls and
    /// re-rolls double one hole. All stack.
    public func multiplier(hole: Int, in round: Round) -> Int {
        let presses = pressHoles(upTo: hole).reduce(0) {
            $0 + (round.holes[$1].press ? 1 : 0) + (round.holes[$1].repress ? 1 : 0)
        }
        let entry = round.holes[hole]
        let rolls = (entry.roll ? 1 : 0) + (entry.reroll ? 1 : 0)
        return 1 << (presses + rolls)
    }

    /// Why the multiplier is what it is, such as "press on 3".
    public func multiplierReasons(hole: Int, in round: Round) -> [String] {
        var reasons: [String] = []
        for index in pressHoles(upTo: hole) {
            if round.holes[index].press { reasons.append("press on \(index + 1)") }
            if round.holes[index].repress { reasons.append("re-press on \(index + 1)") }
        }
        if round.holes[hole].roll { reasons.append("roll") }
        if round.holes[hole].reroll { reasons.append("re-roll") }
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

    /// Short enough for the top of a screen.
    public var shortName: String {
        switch self {
        case .scotch: "4-man scotch"
        case .ninePoint: "3-man scotch"
        case .teamSixPoint: "Team scotch"
        }
    }

    /// How points are won, as the game boxes show it.
    public var scoring: String {
        switch self {
        case .scotch:
            "Each hole by net score: 1st 6 points, 2nd 4, 3rd 2, 4th 0. Ties split the points "
                + "for their places. Each pair of golfers settles the difference in points."
        case .ninePoint:
            "Each hole by net score: 1st 5 points, 2nd 3, 3rd 1. Ties split the points for "
                + "their places. Each pair of golfers settles the difference in points."
        case .teamSixPoint:
            "Two teams of two, 6 points a hole: low man 2, low team total 2, proximity 1, "
                + "birdie 1. Win all four for an umbrella, worth 12. Ties win nothing."
        }
    }
}
