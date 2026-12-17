@testable import GolfScoring

func makeRound(_ game: GameKind = .scotch, cents: Int = 50) -> Round {
    let names = ["Al", "Bo", "Cy", "Di"].prefix(game.rules.playerCount)
    return Round(game: game, golfers: names.map { Golfer(name: $0) }, centsPerPoint: cents)
}

extension Round {
    /// `hole` is the hole number, 1-18.
    mutating func play(_ hole: Int, _ scores: [Int?]) {
        holes[hole - 1].scores = scores
    }

    func points(_ hole: Int) -> [Int]? { Scoreboard(self).holePoints[hole - 1] }
    func multiplier(_ hole: Int) -> Int { game.rules.multiplier(hole: hole - 1, in: self) }
}
