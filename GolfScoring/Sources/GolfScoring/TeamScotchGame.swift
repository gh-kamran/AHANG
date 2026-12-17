/// 2-man team scotch, 6 points a hole: proximity 1, low man 2, low team 2, birdie 1.
/// A team that wins all 6 has an umbrella, worth 12. Tied points go to nobody.
public struct TeamScotchGame: GolfGame {
    public enum Award: String, CaseIterable, Sendable {
        case proximity
        case lowMan = "low man"
        case lowTeam = "low team"
        case birdie

        var points: Int {
            switch self {
            case .proximity, .birdie: 1
            case .lowMan, .lowTeam: 2
            }
        }
    }

    static let umbrellaPoints = 12

    public let name = "2-man team 6 point scotch"
    public let playerCount = 4
    public let hasTeams = true

    public init() {}

    public func basePoints(hole: Int, in round: Round) -> [Int]? {
        guard let awards = awards(hole: hole, in: round) else { return nil }
        return round.golfers.indices.map { golfer in
            let side = round.sides.firstIndex { $0.contains(golfer) }!
            return Self.points(for: awards[side])
        }
    }

    /// What each team won on the hole, or nil if a score is missing.
    public func awards(hole: Int, in round: Round) -> [[Award]]? {
        let entry = round.holes[hole]
        guard entry.isComplete else { return nil }
        let nets = round.sides.map { $0.compactMap { entry.netScore($0) } }
        // Birdies are by the score as played; a stroke doesn't turn a par into one.
        let birdies = round.sides.map { $0.contains { entry.scores[$0]! < entry.par } }
        let winners: [(Award, Int?)] = [
            (.proximity, round.sides.firstIndex { side in entry.proximity.map(side.contains) ?? false }),
            (.lowMan, Self.lower(nets.map { $0.min()! })),
            (.lowTeam, Self.lower(nets.map { $0.reduce(0, +) })),
            (.birdie, birdies[0] == birdies[1] ? nil : birdies[0] ? 0 : 1),
        ]
        return round.sides.indices.map { side in
            winners.filter { $0.1 == side }.map(\.0)
        }
    }

    public static func isUmbrella(_ awards: [Award]) -> Bool {
        awards.count == Award.allCases.count
    }

    private static func points(for awards: [Award]) -> Int {
        isUmbrella(awards) ? umbrellaPoints : awards.reduce(0) { $0 + $1.points }
    }

    /// The team with the lower number, or nil when tied.
    private static func lower(_ values: [Int]) -> Int? {
        values[0] == values[1] ? nil : values[0] < values[1] ? 0 : 1
    }
}
