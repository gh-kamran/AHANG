/// Two sides compared. A side is one golfer, or a pair in a team game.
public struct HeadToHead: Hashable, Sendable {
    /// Indexes into `Scoreboard.sides`.
    public let first: Int
    public let second: Int
    /// Positive when `first` is ahead.
    public let points: Int
    /// What each golfer on one side owes one golfer on the other.
    public let cents: Int
}

/// All results for a round, worked out from what was entered.
public struct Scoreboard: Equatable, Sendable {
    /// Golfers who play as one, as in `Round.sides`.
    public let sides: [[Int]]
    /// For each hole, points in golfer order, or nil if it isn't counted yet.
    public let holePoints: [[Int]?]
    public let totals: [Int]
    public let headToHead: [HeadToHead]
    /// What each golfer wins (positive) or owes (negative) in the main game.
    public let gameCents: [Int]
    /// The second game, if one is played.
    public let stableford: StablefordResult?
    /// What each golfer wins (positive) or owes (negative) overall, both games together.
    public let netCents: [Int]
    public let payments: [Payment]

    public init(_ round: Round) {
        let rules = round.game.rules
        let holePoints = round.holes.indices.map { rules.points(hole: $0, in: round) }
        let golfers = round.golfers.indices
        let totals = golfers.map { golfer in
            holePoints.reduce(0) { $0 + ($1?[golfer] ?? 0) }
        }

        let sides = round.sides
        var pairs: [HeadToHead] = []
        var net = Array(repeating: 0, count: totals.count)
        for first in sides.indices {
            for second in sides.indices where second > first {
                let points = totals[sides[first][0]] - totals[sides[second][0]]
                let cents = points * round.centsPerPoint
                pairs.append(HeadToHead(first: first, second: second, points: points, cents: cents))
                for golfer in sides[first] { net[golfer] += cents }
                for golfer in sides[second] { net[golfer] -= cents }
            }
        }

        self.sides = sides
        self.holePoints = holePoints
        self.totals = totals
        headToHead = pairs
        gameCents = net
        let stableford = StablefordResult(round)
        self.stableford = stableford
        netCents = stableford.map { side in zip(net, side.cents).map(+) } ?? net
        payments = Settlement.payments(netCents: netCents)
    }

    public var holesCounted: Int { holePoints.count { $0 != nil } }

    /// Sides from most points to fewest; ties keep setup order.
    public var ranking: [[Int]] {
        sides.sorted { (-totals[$0[0]], $0[0]) < (-totals[$1[0]], $1[0]) }
    }
}
