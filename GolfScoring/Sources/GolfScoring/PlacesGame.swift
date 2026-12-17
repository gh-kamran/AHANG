/// Every golfer for themselves: points for each place by net score, with ties splitting
/// the points for the places they share.
public struct PlacesGame: GolfGame {
    public let name: String
    /// Points for first place, second place and so on. Every possible tie must split evenly.
    let placePoints: [Int]

    public var playerCount: Int { placePoints.count }

    public func basePoints(hole: Int, in round: Round) -> [Int]? {
        let entry = round.holes[hole]
        let nets = round.golfers.indices.compactMap { entry.netScore($0) }
        guard nets.count == playerCount else { return nil }
        return nets.map { net in
            let firstPlace = nets.count { $0 < net }
            let tied = nets.count { $0 == net }
            return placePoints[firstPlace..<(firstPlace + tied)].reduce(0, +) / tied
        }
    }
}
