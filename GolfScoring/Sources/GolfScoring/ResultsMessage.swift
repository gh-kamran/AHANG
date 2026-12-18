import Foundation

/// The text message sent to the golfers after a round.
public enum ResultsMessage {
    public static func text(for round: Round) -> String {
        let board = Scoreboard(round)
        var lines = [
            "AGG: \(round.game.rules.name), \(Money.plain(round.centsPerPoint)) a point",
        ]
        if board.holesCounted < Round.holeCount {
            lines.append("\(board.holesCounted) of \(Round.holeCount) holes counted")
        }

        lines += ["", "Totals"]
        let each = round.game.rules.hasTeams ? " each" : ""
        lines += board.ranking.map {
            "\(round.name(side: $0)): \(board.totals[$0[0]]) pts, \(Money.signed(board.gameCents[$0[0]]))\(each)"
        }

        if let stableford = board.stableford {
            lines += ["", "\(round.stableford.name), \(Money.plain(round.stablefordPotCents)) each"]
            for side in StablefordTable.ranking(stableford) {
                let golfer = stableford.sides[side][0]
                lines.append("\(round.name(side: stableford.sides[side])): \(stableford.sidePoints[side]) pts, "
                    + "\(Money.signed(stableford.cents[golfer]))\(stableford.sides[side].count > 1 ? " each" : "")")
            }
        }

        lines += ["", "Payments"]
        lines += board.payments.isEmpty ? ["All even"] : board.payments.map {
            "\(round.name($0.from)) pays \(round.name($0.to)) \(Money.plain($0.cents))"
        }

        lines += ["", "Points per hole"]
        for side in board.sides {
            lines.append(round.name(side: side))
            lines.append("1-9: " + holes(0..<9, side[0], board))
            lines.append("10-18: " + holes(9..<18, side[0], board))
        }
        return lines.joined(separator: "\n")
    }

    /// Phone numbers to send to, skipping golfers without one.
    public static func recipients(for round: Round) -> [String] {
        round.golfers
            .map { $0.phone.filter { "+0123456789".contains($0) } }
            .filter { !$0.isEmpty }
    }

    private static func holes(_ range: Range<Int>, _ golfer: Int, _ board: Scoreboard) -> String {
        range.map { board.holePoints[$0].map { "\($0[golfer])" } ?? "-" }.joined(separator: " ")
    }
}

public enum StablefordTable {
    /// Sides from most points to fewest; ties keep setup order.
    public static func ranking(_ result: StablefordResult) -> [Int] {
        result.sides.indices.sorted {
            (-result.sidePoints[$0], result.sides[$0][0]) < (-result.sidePoints[$1], result.sides[$1][0])
        }
    }
}
