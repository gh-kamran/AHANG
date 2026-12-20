import Foundation
import Testing
@testable import GolfScoring

@Suite struct StablefordTests {
    @Test(arguments: [(7, 0), (6, 0), (5, 1), (4, 2), (3, 3), (2, 4), (1, 5)])
    func pointsOnAParFour(net: Int, points: Int) {
        #expect(StablefordResult.points(net: net, par: 4) == points)
    }

    @Test func offUnlessChosen() {
        #expect(StablefordResult(makeRound()) == nil)
        #expect(Scoreboard(makeRound()).stableford == nil)
    }

    @Test func usesNetScoresAndSkipsMissingOnes() {
        var round = makeRound()
        round.stableford = .individual
        round.stablefordPayout = .pot
        round.play(1, [3, 4, 5, 6])
        round.holes[1].choosePar(5)
        round.play(2, [4, 4, nil, 4])
        round.holes[0].strokes[1] = true
        let result = StablefordResult(round)!
        #expect(result.points == [3 + 3, 3 + 3, 1, 0 + 3])
        #expect(result.winners == [0, 1])
    }

    @Test func winnerTakesThePot() {
        var round = makeRound()
        round.stableford = .individual
        round.stablefordPayout = .pot
        round.stablefordPotCents = 500
        round.play(1, [3, 4, 4, 5])
        let board = Scoreboard(round)
        #expect(board.stableford?.cents == [1500, -500, -500, -500])
        #expect(board.gameCents == [600, 0, 0, -600])
        #expect(board.netCents == [2100, -500, -500, -1100])
        #expect(board.payments.reduce(0) { $0 + $1.cents } == 2100)
    }

    @Test func tiedWinnersSplitThePot() {
        var round = makeRound()
        round.stableford = .individual
        round.stablefordPayout = .pot
        round.stablefordPotCents = 500
        round.play(1, [3, 3, 3, 5])
        #expect(StablefordResult(round)?.cents == [167, 167, 166, -500])
    }

    @Test func allTiedMeansNobodyPays() {
        var round = makeRound()
        round.stableford = .individual
        round.stablefordPayout = .pot
        #expect(StablefordResult(round)?.cents == [0, 0, 0, 0])
        round.play(1, [4, 4, 4, 4])
        #expect(StablefordResult(round)?.cents == [0, 0, 0, 0])
    }

    @Test func teamsAddTheirPartnersPoints() {
        var round = makeRound()
        round.stableford = .team
        round.swapTeams(1, 2)
        round.play(1, [3, 4, 5, 4])
        let result = StablefordResult(round)!
        #expect(result.sides == [[0, 2], [1, 3]])
        #expect(result.sidePoints == [3 + 1, 2 + 2])
        #expect(result.cents == [0, 0, 0, 0])
        round.play(2, [4, 4, 4, 5])
        let after = StablefordResult(round)!
        #expect(after.winners == [0])
        #expect(after.cents == [500, -500, 500, -500])
    }

    @Test func teamGameWithThreeGolfersIsEveryoneForThemselves() {
        var round = makeRound()
        round.stableford = .team
        round.changeGame(to: .ninePoint)
        #expect(round.stablefordSides == [[0], [1], [2]])
    }

    @Test func worksWithTheTeamScotchGame() {
        var round = makeRound(.teamSixPoint)
        round.stableford = .individual
        round.stablefordPayout = .pot
        round.play(1, [3, 4, 4, 5])
        let board = Scoreboard(round)
        #expect(board.netCents.reduce(0, +) == 0)
        #expect(board.stableford?.winners == [0])
    }

    @Test func savedAndReadBack() throws {
        var round = makeRound()
        round.stableford = .team
        round.stablefordPotCents = 1000
        let copy = try JSONDecoder().decode(Round.self, from: JSONEncoder().encode(round))
        #expect(copy == round && copy.stableford == .team && copy.stablefordPotCents == 1000)
    }

    @Test func messageListsTheStablefordGame() {
        var round = makeRound()
        round.stableford = .individual
        round.stablefordPayout = .pot
        round.play(1, [3, 4, 4, 5])
        let text = ResultsMessage.text(for: round)
        #expect(text.contains("""

        Individual Stableford, $5.00 each
        Al: 3 pts, +$15.00
        Bo: 2 pts, -$5.00
        Cy: 2 pts, -$5.00
        Di: 1 pt, -$5.00

        Payments
        """))
    }
}

@Suite struct DefaultScoreTests {
    @Test func savingAHoleGivesParToGolfersLeftAlone() {
        var round = makeRound()
        round.holes[2].choosePar(3)
        round.holes[2].scores = [nil, 5, nil, 2]
        round.holes[2].fillMissingWithPar()
        #expect(round.holes[2].scores == [3, 5, 3, 2])
        #expect(round.incompleteHoles.count == 17)
    }
}

/// Marked strokes against strokes from setup, through the changes made during a round.
@Suite struct StrokeCheckTests {
    @Test func countsEveryMarkedHole() {
        var round = makeRound()
        round.golfers[1].strokes = 3
        for hole in [0, 8, 17] { round.holes[hole].strokes[1] = true }
        #expect(round.markedStrokeHoles(1) == [0, 8, 17])
        #expect(round.strokesMatch(1))
        #expect((0..<4).allSatisfy { $0 == 1 || round.markedStrokeHoles($0).isEmpty })
    }

    @Test func survivesTeamSwapsAndSaving() throws {
        var round = makeRound(.teamSixPoint)
        round.golfers[3].strokes = 2
        round.holes[4].strokes[3] = true
        round.holes[12].strokes[3] = true
        round.swapTeams(0, 3)
        let copy = try JSONDecoder().decode(Round.self, from: JSONEncoder().encode(round))
        #expect(copy.strokesMatch(3) && copy.markedStrokeHoles(3) == [4, 12])
        #expect((0..<3).allSatisfy(copy.strokesMatch))
    }

    @Test func golferWhoSatOutComesBackWithTheirStrokes() {
        var round = makeRound()
        round.golfers[3].strokes = 1
        round.holes[6].strokes[3] = true
        round.changeGame(to: .ninePoint)
        #expect((0..<3).allSatisfy(round.strokesMatch))
        round.changeGame(to: .teamSixPoint)
        #expect(round.golfers[3].strokes == 1 && round.markedStrokeHoles(3) == [6])
        #expect((0..<4).allSatisfy(round.strokesMatch))
    }
}

@Suite struct StablefordPlaceTests {
    private func individual(_ scores: [Int?], game: GameKind = .scotch) -> Round {
        var round = makeRound(game)
        round.stableford = .individual
        round.play(1, scores)
        return round
    }

    private func cents(_ round: Round) -> [Int]? { StablefordResult(round)?.cents }

    @Test func individualPaysByPlaceUnlessChanged() {
        let round = individual([3, 4, 5, 6])
        #expect(round.stablefordPayout == .places)
        #expect(cents(round) == [2000, 1000, -1000, -2000])
        #expect(round.stablefordTerms == "4th pays 1st $20.00, 3rd pays 2nd $10.00")
    }

    @Test func amountsCanBeChanged() {
        var round = individual([6, 5, 4, 3])
        round.firstPlaceCents = 3000
        round.secondPlaceCents = 500
        #expect(cents(round) == [-3000, -500, 500, 3000])
    }

    @Test func tiedGolfersSharePlaces() {
        #expect(cents(individual([3, 3, 5, 6])) == [1500, 1500, -1000, -2000])
        #expect(cents(individual([3, 4, 4, 6])) == [2000, 0, 0, -2000])
        #expect(cents(individual([3, 4, 5, 5])) == [2000, 1000, -1500, -1500])
        #expect(cents(individual([4, 4, 4, 4])) == [0, 0, 0, 0])
    }

    @Test func oddCentsStillAddUp() {
        let split = cents(individual([3, 4, 4, 4]))
        #expect(split == [2000, -667, -667, -666])
        #expect(split?.reduce(0, +) == 0)
    }

    @Test func threeGolfersLastPaysFirst() {
        let round = individual([3, 4, 5], game: .ninePoint)
        #expect(cents(round) == [2000, 0, -2000])
        #expect(round.stablefordTerms == "3rd pays 1st $20.00")
    }

    @Test func teamStablefordAlwaysSplitsThePot() {
        var round = makeRound()
        round.stableford = .team
        round.stablefordPayout = .places
        #expect(round.stablefordPayout == .pot)
        #expect(round.stablefordTerms == "$5.00 each")
    }

    @Test func showsInTheText() {
        var round = individual([3, 4, 5, 6])
        #expect(ResultsMessage.text(for: round).contains("Individual Stableford, 4th pays 1st $20.00, 3rd pays 2nd $10.00"))
        round.stablefordPayout = .pot
        #expect(RoundSummary(round).message.contains("Individual Stableford, $5.00 each"))
    }
}

@Suite struct ChooseParTests {
    @Test func parMustBeChosenBeforeParIsFilledIn() {
        var entry = HoleEntry(playerCount: 4)
        #expect(!entry.parChosen && entry.par == 4)
        entry.fillMissingWithPar()
        #expect(entry.scores == [nil, nil, nil, nil])
        entry.choosePar(5)
        entry.scores[1] = 7
        entry.fillMissingWithPar()
        #expect(entry.parChosen && entry.scores == [5, 7, 5, 5])
    }

    @Test func choosingParGivesEveryoneParAndCountsThePoints() {
        var round = makeRound()
        round.holes[0].choosePar(4)
        #expect(round.holes[0].scores == [4, 4, 4, 4])
        #expect(round.points(1) != nil)
        #expect(round.incompleteHoles.count == 17)
    }

    @Test func changingParMovesScoresLeftAlone() {
        var entry = HoleEntry(playerCount: 4)
        entry.choosePar(4)
        entry.scores[2] = 6
        entry.choosePar(5)
        #expect(entry.scores == [5, 5, 6, 5])
        entry.choosePar(3)
        #expect(entry.scores == [3, 3, 6, 3])
    }

    @Test func savedScoresStayWhenParChanges() {
        var entry = HoleEntry(playerCount: 4)
        entry.choosePar(4)
        entry.fillMissingWithPar()
        entry.choosePar(5)
        #expect(entry.scores == [4, 4, 4, 4] && entry.par == 5)
    }

    @Test func scoresLeftAloneStillFollowParAfterReopening() throws {
        var entry = HoleEntry(playerCount: 4)
        entry.choosePar(4)
        entry.scores[0] = 3
        var copy = try JSONDecoder().decode(HoleEntry.self, from: JSONEncoder().encode(entry))
        copy.choosePar(5)
        #expect(copy.scores == [3, 5, 5, 5])
        let older = #"{"par":4,"parChosen":true,"scores":[4,4,4,4],"strokes":[false,false,false,false]}"#
        var old = try JSONDecoder().decode(HoleEntry.self, from: Data(older.utf8))
        old.choosePar(5)
        #expect(old.scores == [4, 4, 4, 4])
    }

    @Test func sittingOutKeepsParFollowingInLine() {
        var round = makeRound(.scotch)
        round.holes[0].choosePar(4)
        round.changeGame(to: .ninePoint)
        round.holes[0].choosePar(5)
        #expect(round.holes[0].scores == [5, 5, 5])
        round.changeGame(to: .scotch)
        #expect(round.holes[0].followsPar.count == 4)
        round.holes[0].choosePar(3)
        // The golfer who sat out comes back with the score they had.
        #expect(round.holes[0].scores == [3, 3, 3, 4])
    }

    @Test func chosenParIsSaved() throws {
        var entry = HoleEntry(playerCount: 4)
        entry.choosePar(3)
        let copy = try JSONDecoder().decode(HoleEntry.self, from: JSONEncoder().encode(entry))
        #expect(copy.parChosen && copy.par == 3)
    }

    @Test func olderHolesWithScoresKeepTheirPar() throws {
        let scored = #"{"par":5,"scores":[5,null,null,null],"strokes":[false,false,false,false]}"#
        let blank = #"{"par":4,"scores":[null,null,null,null],"strokes":[false,false,false,false]}"#
        #expect(try JSONDecoder().decode(HoleEntry.self, from: Data(scored.utf8)).parChosen)
        #expect(try !JSONDecoder().decode(HoleEntry.self, from: Data(blank.utf8)).parChosen)
    }

    @Test func gamesNameNamesBothGames() {
        var round = makeRound()
        #expect(round.gamesName == "4-man scotch")
        round.stableford = .individual
        #expect(round.gamesName == "4-man scotch + Stableford")
        round.stableford = .team
        #expect(round.gamesName == "4-man scotch + Team Stableford")
    }
}

@Suite struct PointsTextTests {
    @Test func singularAndPlural() {
        #expect(pointsText(1) == "1 pt")
        #expect(pointsText(-1) == "-1 pt")
        #expect(pointsText(0) == "0 pts")
        #expect(pointsText(12) == "12 pts")
    }
}
