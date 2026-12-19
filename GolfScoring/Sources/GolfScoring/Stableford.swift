/// The Stableford game: points for each hole by net score against par, most points wins.
/// Paid by place or as a pot the winners share; if every side ties, everyone keeps their money.
public struct StablefordResult: Equatable, Sendable {
    /// Who plays as one, as in `Round.stablefordSides`.
    public let sides: [[Int]]
    /// Each golfer's points, in golfer order.
    public let points: [Int]
    /// Each side's points: a team adds its partners' points together.
    public let sidePoints: [Int]
    /// Indexes into `sides` of those with the most points, or empty when all are tied.
    public let winners: [Int]
    /// What each golfer wins (positive) or loses (negative), in golfer order.
    public let cents: [Int]

    /// Double bogey or worse 0, bogey 1, par 2, birdie 3, eagle 4, albatross 5.
    public static func points(net: Int, par: Int) -> Int {
        max(0, 2 + par - net)
    }

    /// Nil when the round has no Stableford game.
    public init?(_ round: Round) {
        guard let sides = round.stablefordSides else { return nil }
        let points = round.golfers.indices.map { golfer in
            round.holes.reduce(0) { total, entry in
                total + (entry.netScore(golfer).map { Self.points(net: $0, par: entry.par) } ?? 0)
            }
        }
        let sidePoints = sides.map { $0.reduce(0) { $0 + points[$1] } }
        let best = sidePoints.max() ?? 0
        let leaders = sides.indices.filter { sidePoints[$0] == best }
        let winners = leaders.count == sides.count ? [] : leaders

        var cents = Array(repeating: 0, count: points.count)
        let winningGolfers = winners.flatMap { sides[$0] }.sorted()
        if round.stablefordPayout == .places {
            if !winners.isEmpty { cents = Self.byPlace(sides: sides, sidePoints: sidePoints, places: round.placeCents) }
        } else if !winningGolfers.isEmpty {
            // Everyone puts in, and the winning golfers split the pot. Odd cents go to the first.
            let pot = round.stablefordPotCents
            let total = pot * points.count
            let share = total / winningGolfers.count
            let extra = total % winningGolfers.count
            cents = cents.map { _ in -pot }
            for (place, golfer) in winningGolfers.enumerated() {
                cents[golfer] += share + (place < extra ? 1 : 0)
            }
        }

        self.sides = sides
        self.points = points
        self.sidePoints = sidePoints
        self.winners = winners
        self.cents = cents
    }

    /// Each side gets its place's amount. Sides tied on points share the amounts of the places
    /// they cover, so a tie for 1st and 2nd splits both. Odd cents go to the first of them.
    private static func byPlace(sides: [[Int]], sidePoints: [Int], places: [Int]) -> [Int] {
        var cents = Array(repeating: 0, count: sides.flatMap(\.self).count)
        let order = sides.indices.sorted { sidePoints[$0] > sidePoints[$1] || (sidePoints[$0] == sidePoints[$1] && $0 < $1) }
        var start = 0
        while start < order.count {
            var end = start
            while end + 1 < order.count, sidePoints[order[end + 1]] == sidePoints[order[start]] { end += 1 }
            let total = places[start...end].reduce(0, +)
            let tied = order[start...end].sorted()
            let share = total / tied.count
            var extra = total - share * tied.count
            for side in tied {
                let odd = extra > 0 ? 1 : extra < 0 ? -1 : 0
                extra -= odd
                for golfer in sides[side] { cents[golfer] = share + odd }
            }
            start = end + 1
        }
        return cents
    }
}
