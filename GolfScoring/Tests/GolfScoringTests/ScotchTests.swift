import Foundation
import Testing
@testable import GolfScoring

@Suite struct ScotchTests {
    @Test(arguments: [
        ([3, 4, 5, 6], [6, 4, 2, 0]),
        ([6, 5, 4, 3], [0, 2, 4, 6]),
        ([4, 4, 6, 6], [5, 5, 1, 1]),
        ([4, 4, 5, 6], [5, 5, 2, 0]),
        ([3, 4, 4, 5], [6, 3, 3, 0]),
        ([3, 4, 5, 5], [6, 4, 1, 1]),
        ([4, 4, 4, 5], [4, 4, 4, 0]),
        ([3, 4, 4, 4], [6, 2, 2, 2]),
        ([4, 4, 4, 4], [3, 3, 3, 3]),
    ])
    func placesAndTies(scores: [Int], expected: [Int]) {
        var round = makeRound()
        round.play(1, scores)
        #expect(round.points(1) == expected)
    }

    @Test func strokeTakesOneOffThatHoleOnly() {
        var round = makeRound()
        round.play(1, [4, 5, 6, 7])
        round.play(2, [4, 5, 6, 7])
        round.holes[0].strokes[1] = true
        #expect(round.points(1) == [5, 5, 2, 0])
        #expect(round.points(2) == [6, 4, 2, 0])
    }

    @Test func holeNeedsAllFourScores() {
        var round = makeRound()
        round.play(1, [4, 5, 6, nil])
        #expect(round.points(1) == nil)
        #expect(Scoreboard(round).totals == [0, 0, 0, 0])
        #expect(round.incompleteHoles.count == 18)
    }

    @Test func pressRunsToTheEndOfTheNine() {
        var round = makeRound()
        round.holes[2].press = true
        #expect((1...18).map { round.multiplier($0) }
            == [1, 1, 2, 2, 2, 2, 2, 2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1])
    }

    @Test func backNinePressRunsToEighteen() {
        var round = makeRound()
        round.holes[9].press = true
        #expect(round.multiplier(9) == 1)
        #expect((10...18).allSatisfy { round.multiplier($0) == 2 })
    }

    @Test func pressOnNineCoversOnlyNine() {
        var round = makeRound()
        round.holes[8].press = true
        #expect((8...10).map { round.multiplier($0) } == [1, 2, 1])
    }

    @Test func aNineHasOnePressAndOneRepress() {
        var round = makeRound()
        round.pressNine(from: 2)
        round.pressNine(from: 4)
        #expect(!round.holes[4].press)
        #expect((1...10).map { round.multiplier($0) } == [1, 1, 2, 2, 2, 2, 2, 2, 2, 1])
        round.repressNine(from: 5)
        round.repressNine(from: 7)
        #expect((1...10).map { round.multiplier($0) } == [1, 1, 2, 2, 2, 4, 4, 4, 4, 1])
        #expect(round.pressHole(for: 8) == 2 && round.repressHole(for: 8) == 5)
    }

    @Test func pressIsUndoneOnlyOnItsOwnHole() {
        var round = makeRound()
        round.pressNine(from: 2)
        round.repressNine(from: 5)
        round.undoPress(on: 5)
        round.undoRepress(on: 6)
        #expect(round.multiplier(7) == 4)
        round.undoRepress(on: 5)
        #expect(round.multiplier(7) == 2)
        round.repressNine(from: 5)
        round.undoPress(on: 2)
        #expect((1...9).allSatisfy { round.multiplier($0) == 1 })
        // The re-press went with the press, so a new press starts without one.
        round.pressNine(from: 2)
        #expect(round.multiplier(7) == 2)
    }

    @Test func undoingAnEarlierPressLeavesNoneBehind() {
        var round = makeRound()
        round.pressNine(from: 4)
        round.pressNine(from: 2)
        #expect(round.pressHole(for: 8) == 2)
        round.undoPress(on: 2)
        #expect(round.pressHole(for: 8) == nil)
    }

    @Test func pressAndRepressStartOverOnTheBackNine() {
        var round = makeRound()
        round.pressNine(from: 0)
        round.repressNine(from: 0)
        #expect(round.pressHole(for: 9) == nil && round.repressHole(for: 9) == nil)
        round.repressNine(from: 9)
        #expect(round.multiplier(10) == 1)
        round.pressNine(from: 11)
        #expect((10...18).map { round.multiplier($0) } == [1, 1, 2, 2, 2, 2, 2, 2, 2])
    }

    /// Before the button stayed on, pressing again on a later hole doubled the points again.
    @Test func pressesRepeatedByEarlierVersionsCountOnce() {
        var round = makeRound()
        round.holes[2].press = true
        round.holes[3].press = true
        round.holes[4].press = true
        #expect(round.multiplier(5) == 2)
    }

    @Test func rollAndRerollAffectOneHole() {
        var round = makeRound()
        round.holes[3].roll = true
        #expect(round.multiplier(4) == 2)
        round.holes[3].reroll = true
        #expect(round.multiplier(4) == 4)
        #expect(round.multiplier(5) == 1)
    }

    @Test func repressAndRerollNeedPressAndRoll() {
        var round = makeRound()
        round.holes[3].repress = true
        round.holes[3].reroll = true
        #expect(round.repressHole(for: 3) == nil && !round.holes[3].reroll)
        #expect(round.multiplier(4) == 1)
        round.holes[3].press = true
        round.holes[3].repress = true
        round.holes[3].roll = true
        round.holes[3].reroll = true
        #expect(round.multiplier(4) == 16)
        round.holes[3].roll = false
        #expect(!round.holes[3].reroll)
        #expect(round.multiplier(4) == 4)
    }

    @Test(arguments: [
        (#""presses":0,"roll":"none""#, [false, false, false, false]),
        (#""presses":1,"roll":"rolled""#, [true, false, true, false]),
        (#""presses":3,"roll":"rerolled""#, [true, true, true, true]),
    ])
    func earlierSavesKeepTheirPressesAndRolls(saved: String, expected: [Bool]) throws {
        let json = #"{"par":4,"scores":[4,null,5,6],"strokes":[false,true,false,false],"# + saved + "}"
        let entry = try JSONDecoder().decode(HoleEntry.self, from: Data(json.utf8))
        #expect([entry.press, entry.repress, entry.roll, entry.reroll] == expected)
        #expect(entry.scores == [4, nil, 5, 6] && entry.strokes[1])
    }

    @Test func allMultipliersStack() {
        var round = makeRound()
        round.holes[1].press = true
        round.holes[1].repress = true
        round.holes[1].roll = true
        round.holes[1].reroll = true
        round.play(2, [4, 4, 6, 6])
        #expect(round.multiplier(2) == 16)
        #expect(round.points(2) == [80, 80, 16, 16])
        #expect(round.game.rules.multiplierReasons(hole: 1, in: round)
            == ["press on 2", "re-press on 2", "roll", "re-roll"])
    }

    @Test func editingAPastHoleRecalculatesLaterOnes() {
        var round = makeRound()
        round.play(1, [3, 4, 5, 6])
        round.play(2, [3, 4, 5, 6])
        #expect(Scoreboard(round).totals == [12, 8, 4, 0])
        round.holes[0].press = true
        round.play(1, [6, 5, 4, 3])
        #expect(Scoreboard(round).totals == [12, 12, 12, 12])
    }

    @Test func strokeCheckComparesMarkedWithSetup() {
        var round = makeRound()
        round.golfers[0].strokes = 2
        round.holes[2].strokes[0] = true
        #expect(!round.strokesMatch(0))
        round.holes[10].strokes[0] = true
        #expect(round.markedStrokeHoles(0) == [2, 10])
        #expect(round.strokesMatch(0))
        #expect(round.strokesMatch(1))
    }

    @Test func roundSurvivesSaving() throws {
        var round = makeRound()
        round.play(1, [4, nil, 5, 6])
        round.holes[0].press = true
        round.holes[0].roll = true
        let copy = try JSONDecoder().decode(Round.self, from: JSONEncoder().encode(round))
        #expect(copy == round)
        #expect(copy.isValid)
    }
}
