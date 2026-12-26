import Testing
@testable import GolfScoring

@Suite struct ResultsMessageTests {
    @Test func messageHasTotalsPaymentsAndHoles() {
        var round = makeRound()
        for hole in 1...18 { round.play(hole, [4, 4, 4, 4]) }
        round.play(1, [4, 4, 6, 6])
        #expect(ResultsMessage.text(for: round) == """
        AHANG: 4-man 12 point scotch, $0.50 a point

        Totals
        Al: 56 pts, +$4.00
        Bo: 56 pts, +$4.00
        Cy: 52 pts, -$4.00
        Di: 52 pts, -$4.00

        Payments
        Cy pays Al $4.00
        Di pays Bo $4.00

        Points per hole
        Al
        1-9: 5 3 3 3 3 3 3 3 3
        10-18: 3 3 3 3 3 3 3 3 3
        Bo
        1-9: 5 3 3 3 3 3 3 3 3
        10-18: 3 3 3 3 3 3 3 3 3
        Cy
        1-9: 1 3 3 3 3 3 3 3 3
        10-18: 3 3 3 3 3 3 3 3 3
        Di
        1-9: 1 3 3 3 3 3 3 3 3
        10-18: 3 3 3 3 3 3 3 3 3
        """)
    }

    @Test func unfinishedRoundSaysSo() {
        let text = ResultsMessage.text(for: makeRound())
        #expect(text.contains("0 of 18 holes counted"))
        #expect(text.contains("All even"))
        #expect(text.contains("1-9: - - - - - - - - -"))
    }

    @Test func recipientsSkipBlankNumbers() {
        var round = makeRound()
        round.golfers[0].phone = "(555) 010-1234"
        round.golfers[2].phone = "+1 555 010 9999"
        round.golfers[3].phone = "  "
        #expect(ResultsMessage.recipients(for: round) == ["5550101234", "+15550109999"])
    }
}
