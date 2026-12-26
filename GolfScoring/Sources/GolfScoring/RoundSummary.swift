import Foundation

/// What the Final results screen shows, kept after the round ends: totals for each game and
/// who pays whom. Names are stored as text, and nothing else from the round is kept.
public struct RoundSummary: Codable, Equatable, Identifiable, Sendable {
    /// One golfer or team: their points and what each of them wins or owes.
    public struct Line: Codable, Equatable, Hashable, Sendable {
        public let name: String
        public let points: Int
        public let cents: Int
    }

    public struct Owed: Codable, Equatable, Hashable, Sendable {
        public let from: String
        public let to: String
        public let cents: Int
    }

    public let id: UUID
    public let date: Date
    public let game: String
    public let centsPerPoint: Int
    /// True when money is per golfer on a team.
    public let moneyIsEach: Bool
    /// Best first.
    public let totals: [Line]
    /// The Stableford game's name, or nil when it wasn't played.
    public let secondGame: String?
    public let potCents: Int?
    /// How the second game paid, such as "4th pays 1st $20.00, 3rd pays 2nd $10.00".
    /// Missing from rounds saved before payouts by place, which always split a pot.
    public let secondGameTerms: String?
    public let secondGameMoneyIsEach: Bool
    /// Best first; empty without a second game.
    public let secondGameTotals: [Line]
    /// Both games together.
    public let payments: [Owed]
    public let holesCounted: Int

    public init(_ round: Round) {
        let board = Scoreboard(round)
        id = round.id
        date = round.date
        game = round.game.rules.name
        centsPerPoint = round.centsPerPoint
        moneyIsEach = round.game.rules.hasTeams
        totals = board.ranking.map {
            Line(name: round.name(side: $0), points: board.totals[$0[0]], cents: board.gameCents[$0[0]])
        }
        if let stableford = board.stableford {
            secondGame = round.stableford.name
            potCents = round.stablefordPotCents
            secondGameTerms = round.stablefordTerms
            secondGameMoneyIsEach = stableford.sides.count == 2
            secondGameTotals = StablefordTable.ranking(stableford).map { side in
                let golfers = stableford.sides[side]
                return Line(
                    name: round.name(side: golfers),
                    points: stableford.sidePoints[side],
                    cents: stableford.cents[golfers[0]]
                )
            }
        } else {
            secondGame = nil
            potCents = nil
            secondGameTerms = nil
            secondGameMoneyIsEach = false
            secondGameTotals = []
        }
        payments = board.payments.map {
            Owed(from: round.name($0.from), to: round.name($0.to), cents: $0.cents)
        }
        holesCounted = board.holesCounted
    }

    /// The text message for a past round: the same as Final results, without points per hole.
    public var message: String {
        var lines = ["AHANG: \(game), \(Money.plain(centsPerPoint)) a point"]
        lines.append(date.formatted(date: .abbreviated, time: .omitted))
        if holesCounted < Round.holeCount {
            lines.append("\(holesCounted) of \(Round.holeCount) holes counted")
        }
        let each = moneyIsEach ? " each" : ""
        lines += ["", "Totals"] + totals.map { "\($0.name): \(pointsText($0.points)), \(Money.signed($0.cents))\(each)" }
        if let secondGame, let potCents {
            let each = secondGameMoneyIsEach ? " each" : ""
            lines += ["", "\(secondGame), \(secondGameTerms ?? "\(Money.plain(potCents)) each")"]
            lines += secondGameTotals.map { "\($0.name): \(pointsText($0.points)), \(Money.signed($0.cents))\(each)" }
        }
        lines += ["", "Payments"]
        lines += payments.isEmpty ? ["All even"] : payments.map { "\($0.from) pays \($0.to) \(Money.plain($0.cents))" }
        return lines.joined(separator: "\n")
    }
}
