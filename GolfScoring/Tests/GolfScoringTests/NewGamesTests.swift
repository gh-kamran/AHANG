import Foundation
import Testing
@testable import GolfScoring

@Suite struct NinePointTests {
    @Test(arguments: [
        ([3, 4, 5], [5, 3, 1]),
        ([5, 4, 3], [1, 3, 5]),
        ([4, 4, 5], [4, 4, 1]),
        ([4, 4, 4], [3, 3, 3]),
        ([3, 4, 4], [5, 2, 2]),
    ])
    func placesAndTies(scores: [Int], expected: [Int]) {
        var round = makeRound(.ninePoint)
        round.play(1, scores)
        #expect(round.points(1) == expected)
    }

    @Test func moneyStrokesAndRoll() {
        var round = makeRound(.ninePoint)
        round.play(1, [4, 5, 5])
        round.holes[0].strokes[1] = true
        round.holes[0].roll = true
        let board = Scoreboard(round)
        #expect(board.totals == [8, 8, 2])
        #expect(board.netCents == [300, 300, -600])
        #expect(board.headToHead.count == 3)
    }
}

/// Al and Bo against Cy and Di on a par 4 unless a test says otherwise.
@Suite struct TeamScotchTests {
    @Test(arguments: [
        // Low man and low team.
        ([4, 5, 5, 5], nil, [4, 4, 0, 0]),
        // Low man for one, low team for the other.
        ([4, 7, 5, 5], nil, [2, 2, 2, 2]),
        // Everything tied.
        ([4, 5, 5, 4], nil, [0, 0, 0, 0]),
        // Proximity alone, won by either partner.
        ([4, 4, 4, 4], 1, [1, 1, 0, 0]),
        ([4, 4, 4, 4], 2, [0, 0, 1, 1]),
        // Birdie, low man and low team without proximity.
        ([3, 4, 4, 4], nil, [5, 5, 0, 0]),
        // Both teams birdie, so nobody gets that point.
        ([3, 4, 3, 5], nil, [2, 2, 0, 0]),
        // All but the birdie is 5, not an umbrella.
        ([4, 5, 5, 5], 0, [5, 5, 0, 0]),
        // Umbrella.
        ([3, 4, 4, 4], 0, [12, 12, 0, 0]),
        ([4, 4, 2, 4], 3, [0, 0, 12, 12]),
        // The other team's proximity stops it.
        ([3, 4, 4, 4], 2, [5, 5, 1, 1]),
    ] as [([Int], Int?, [Int])])
    func holePoints(scores: [Int], proximity: Int?, expected: [Int]) {
        var round = makeRound(.teamSixPoint)
        round.play(1, scores)
        round.holes[0].proximity = proximity
        #expect(round.points(1) == expected)
    }

    @Test func strokesCountForLowManAndTeamButNotBirdie() {
        var round = makeRound(.teamSixPoint)
        round.play(1, [4, 4, 4, 4])
        round.holes[0].strokes[0] = true
        #expect(round.points(1) == [4, 4, 0, 0])
    }

    @Test func umbrellaIsDoubledByRoll() {
        var round = makeRound(.teamSixPoint)
        round.play(1, [3, 4, 4, 4])
        round.holes[0].proximity = 0
        round.holes[0].roll = true
        #expect(round.points(1) == [24, 24, 0, 0])
    }

    @Test func pairingDecidesTheTeams() {
        var round = makeRound(.teamSixPoint)
        round.play(1, [4, 5, 4, 5])
        round.holes[0].proximity = 2
        #expect(round.points(1) == [0, 0, 1, 1])
        round.swapTeams(1, 2)
        #expect(round.sides == [[0, 2], [1, 3]])
        #expect(round.points(1) == [5, 0, 5, 0])
        // The first golfer can change boxes too.
        round.swapTeams(0, 3)
        #expect(round.sides == [[3, 2], [1, 0]])
        // Partners have nothing to swap.
        round.swapTeams(2, 3)
        #expect(round.sides == [[3, 2], [1, 0]])
        #expect(round.isValid)
    }

    @Test func eachLoserPaysTheDifferenceOnce() {
        var round = makeRound(.teamSixPoint)
        round.play(1, [3, 4, 4, 4])
        round.play(2, [4, 5, 5, 5])
        let board = Scoreboard(round)
        #expect(board.totals == [9, 9, 0, 0])
        #expect(board.netCents == [450, 450, -450, -450])
        #expect(board.payments.count == 2)
        #expect(board.payments.allSatisfy { $0.cents == 450 })
        #expect(board.headToHead.count == 1)
        let text = ResultsMessage.text(for: round)
        #expect(text.contains("Al & Bo: 9 pts, +$4.50 each"))
        #expect(text.contains("Cy & Di\n1-9: 0 0 -"))
    }
}

@Suite struct ChangingGameTests {
    /// The team boxes still ask for all four names while they close.
    @Test func teamNamesAreSafeAfterChangingToThreeGolfers() {
        var round = makeRound(.teamSixPoint)
        round.changeGame(to: .ninePoint)
        #expect(round.teams.joined().map(round.name).count == 4)
        #expect(round.name(3) == "Golfer 4")
    }

    @Test func fourManGamesKeepEverything() {
        var round = makeRound()
        round.play(1, [4, 5, 5, 5])
        round.changeGame(to: .teamSixPoint)
        #expect(round.isValid)
        #expect(round.points(1) == [4, 4, 0, 0])
    }

    @Test func fourthGolferSitsOutAndComesBackWithEverything() throws {
        var round = makeRound(.teamSixPoint)
        round.golfers[3].strokes = 4
        round.play(1, [4, 5, 6, 3])
        round.play(2, [4, 5, 6, 3])
        round.holes[0].proximity = 3
        round.holes[1].proximity = 1
        round.holes[1].strokes[3] = true
        let before = Scoreboard(round)

        round.changeGame(to: .ninePoint)
        #expect(round.isValid)
        #expect(round.points(1) == [5, 3, 1])
        #expect(round.sittingOutNames == ["Di"])

        // Still there after the app has been closed and opened.
        round = try JSONDecoder().decode(Round.self, from: JSONEncoder().encode(round))
        round.changeGame(to: .scotch)
        #expect(round.isValid)
        #expect(round.points(1) == [4, 2, 0, 6])
        #expect(round.sittingOutNames.isEmpty)
        round.changeGame(to: .teamSixPoint)
        #expect(Scoreboard(round) == before)
        #expect(round.golfers[3].strokes == 4)
    }

    @Test func aNewFourthGolferStartsBlank() {
        var round = makeRound(.ninePoint)
        round.play(1, [4, 5, 6])
        round.changeGame(to: .scotch)
        #expect(round.isValid)
        #expect(round.holes[0].scores == [4, 5, 6, nil])
        #expect(round.points(1) == nil)
    }

}

@Suite struct ScoreTests {
    @Test func parIsThreeFourOrFive() throws {
        #expect(HoleEntry.parRange == 3...5)
        let json = #"{"par":6,"scores":[11,null,null,null],"strokes":[false,false,false,false]}"#
        let entry = try JSONDecoder().decode(HoleEntry.self, from: Data(json.utf8))
        #expect(entry.par == 5 && entry.score(0) == 10)
    }

    @Test(arguments: [(3, 6), (4, 8), (5, 10)])
    func maximumDependsOnPar(par: Int, most: Int) {
        var entry = HoleEntry(playerCount: 4, par: par)
        entry.scores = [most, most + 1, 2, nil]
        #expect(entry.maxScore == most)
        #expect((0..<4).map { entry.score($0) } == [most, most, 2, nil])
    }

    @Test func changingParBackRestoresTheScore() {
        var round = makeRound()
        round.play(1, [8, 7, 5, 4])
        round.holes[0].choosePar(3)
        #expect(round.points(1) == [1, 1, 4, 6])
        round.holes[0].choosePar(4)
        #expect(round.points(1) == [0, 2, 4, 6])
    }

    @Test func grossIgnoresStrokesAndMissingHoles() {
        var round = makeRound()
        round.play(1, [4, 5, 6, nil])
        round.play(9, [5, 5, 5, nil])
        round.play(10, [3, nil, 4, nil])
        round.holes[0].strokes[0] = true
        #expect(round.gross(0, holes: 0..<9) == 9)
        #expect(round.gross(0, holes: 9..<18) == 3)
        #expect(round.gross(0) == 12)
        #expect(round.gross(1, holes: 9..<18) == nil)
        #expect(round.gross(1) == 10)
        #expect(round.gross(3) == nil)
    }

    @Test func roundsSavedByTheFirstVersionStillOpen() throws {
        var round = makeRound()
        round.play(1, [4, 4, 6, 6])
        let json = String(decoding: try JSONEncoder().encode(round), as: UTF8.self)
        #expect(json.contains(#""game":"scotch""#))
        #expect(!json.contains("artner") && !json.contains("savedTeams") && !json.contains("proximity"))
        #expect(try JSONDecoder().decode(Round.self, from: Data(json.utf8)).isValid)
    }

    @Test func pairingSavedByThePreviousVersionIsKept() throws {
        var json = String(decoding: try JSONEncoder().encode(makeRound(.teamSixPoint)), as: UTF8.self)
        json.replace(#""game""#, with: #""savedPartner":3,"game""#)
        let round = try JSONDecoder().decode(Round.self, from: Data(json.utf8))
        #expect(round.isValid)
        #expect(round.sides == [[0, 3], [1, 2]])
    }

    @Test func pairingAndProximityAreSaved() throws {
        var round = makeRound(.teamSixPoint)
        round.swapTeams(0, 2)
        round.holes[4].proximity = 2
        #expect(try JSONDecoder().decode(Round.self, from: JSONEncoder().encode(round)) == round)
    }
}
