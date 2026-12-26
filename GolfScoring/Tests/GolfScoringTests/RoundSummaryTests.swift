import Foundation
import Testing
@testable import GolfScoring

@Suite struct RoundSummaryTests {
    @Test func keepsWhatFinalResultsShows() {
        var round = makeRound()
        round.stableford = .individual
        round.stablefordPayout = .pot
        round.play(1, [3, 4, 4, 5])
        let summary = RoundSummary(round)
        #expect(summary.game == "4-man 12 point scotch" && summary.centsPerPoint == 50)
        #expect(summary.totals.first == .init(name: "Al", points: 6, cents: 600))
        #expect(summary.totals.map(\.name) == ["Al", "Bo", "Cy", "Di"])
        #expect(summary.secondGame == "Individual Stableford" && summary.potCents == 500)
        #expect(summary.secondGameTotals.first == .init(name: "Al", points: 3, cents: 1500))
        #expect(summary.payments.reduce(0) { $0 + $1.cents } == 2100)
        #expect(summary.holesCounted == 1)
    }

    @Test func teamGameNamesBothPartners() {
        var round = makeRound(.teamSixPoint)
        round.play(1, [3, 4, 4, 5])
        let summary = RoundSummary(round)
        #expect(summary.moneyIsEach && summary.totals.count == 2)
        #expect(summary.totals[0].name == "Al & Bo")
        #expect(summary.secondGame == nil && summary.secondGameTotals.isEmpty)
    }

    @Test func savedAndReadBack() throws {
        var round = makeRound()
        round.play(1, [3, 4, 4, 5])
        let summary = RoundSummary(round)
        let copy = try JSONDecoder().decode(RoundSummary.self, from: JSONEncoder().encode(summary))
        #expect(copy == summary)
        #expect(try JSONEncoder().encode([summary]).count < 1024)
    }

    @Test func messageMatchesFinalResults() {
        var round = makeRound()
        for hole in 1...18 { round.play(hole, [4, 4, 4, 4]) }
        round.play(1, [4, 4, 6, 6])
        let lines = RoundSummary(round).message.components(separatedBy: "\n")
        #expect(lines[0] == "AHANG: 4-man 12 point scotch, $0.50 a point")
        #expect(Array(lines.dropFirst(2)) == [
            "", "Totals", "Al: 56 pts, +$4.00", "Bo: 56 pts, +$4.00", "Cy: 52 pts, -$4.00", "Di: 52 pts, -$4.00",
            "", "Payments", "Cy pays Al $4.00", "Di pays Bo $4.00",
        ])
    }
}
