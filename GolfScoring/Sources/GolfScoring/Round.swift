import Foundation

public struct Golfer: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var name: String
    /// Strokes agreed at setup. At most one can be used per hole.
    public var strokes: Int
    public var phone: String

    public init(id: UUID = UUID(), name: String = "", strokes: Int = 0, phone: String = "") {
        self.id = id
        self.name = name
        self.strokes = strokes
        self.phone = phone
    }
}

/// What was entered on one hole. Arrays are in golfer order.
public struct HoleEntry: Equatable, Sendable {
    public static let parRange = 3...5

    /// Starts at 4 but counts only once `parChosen`.
    public private(set) var par: Int
    /// Scores can't be entered until the par is picked for the hole.
    public private(set) var parChosen = false
    /// Scores as typed. Read them with `score`, which applies the maximum for the par.
    /// Changing a golfer's score here means it no longer follows the par.
    public var scores: [Int?] {
        didSet {
            followsPar = scores.indices.map { index in
                index < oldValue.count && oldValue[index] == scores[index]
                    && index < followsPar.count && followsPar[index]
            }
        }
    }
    /// Golfers whose score was filled in with the par and hasn't been changed or saved yet.
    /// The hole screen shows these in grey.
    public private(set) var followsPar: [Bool]
    public var strokes: [Bool]
    /// The golfer who won proximity, in games that use it.
    public var proximity: Int?
    /// The press or re-press was made on this hole. Both last to the end of the nine, so read
    /// them with `Round.pressHole` and `repressHole`, and change them with `pressNine`,
    /// `repressNine` and their undos.
    public var press = false
    public var repress = false
    /// Each doubles the points on this hole only. A re-roll needs a roll: turning the roll off
    /// takes the re-roll with it.
    public var roll = false {
        didSet { if !roll { reroll = false } }
    }
    public var reroll = false {
        didSet { if !roll { reroll = false } }
    }

    /// Without a par, the hole starts at 4 and waits for the par to be chosen.
    public init(playerCount: Int, par: Int? = nil) {
        self.par = par ?? 4
        parChosen = par != nil
        scores = Array(repeating: nil, count: playerCount)
        followsPar = Array(repeating: false, count: playerCount)
        strokes = Array(repeating: false, count: playerCount)
    }

    public var isComplete: Bool { scores.allSatisfy { $0 != nil } }

    /// Picking the par, or changing it, gives every golfer the new par, so the points count
    /// straight away. Scores entered on this hole are replaced. Tapping the same par again
    /// changes nothing.
    public mutating func choosePar(_ newPar: Int) {
        let newPar = min(max(newPar, Self.parRange.lowerBound), Self.parRange.upperBound)
        guard !parChosen || newPar != par else { return }
        par = newPar
        parChosen = true
        scores = Array(repeating: par, count: scores.count)
        followsPar = Array(repeating: true, count: scores.count)
    }

    /// Saves the hole: every golfer without a score gets the par, and no score follows the par
    /// any more. Does nothing until the par is chosen.
    public mutating func fillMissingWithPar() {
        guard parChosen else { return }
        scores = scores.map { $0 ?? par }
        followsPar = Array(repeating: false, count: scores.count)
    }

    public func netScore(_ golfer: Int) -> Int? {
        score(golfer).map { strokes[golfer] ? $0 - 1 : $0 }
    }

    /// The most that can be scored: 6 on a par 3, 8 on a par 4 and 10 on a par 5.
    public var maxScore: Int { par * 2 }

    /// The score as played, before any stroke is taken off. Going over the maximum counts as
    /// the maximum, without losing what was typed in case the par is changed back.
    public func score(_ golfer: Int) -> Int? {
        scores[golfer].map { min($0, maxScore) }
    }
}

extension HoleEntry: Codable {
    private enum CodingKeys: String, CodingKey {
        case par, parChosen, scores, followsPar, strokes, proximity, press, repress, roll, reroll
        /// How earlier versions saved presses: a count.
        case presses
    }

    /// How earlier versions saved rolls.
    private enum SavedRoll: String, Decodable {
        case none, rolled, rerolled
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        // Earlier versions allowed a par 6, which now counts as a par 5.
        par = try min(max(c.decode(Int.self, forKey: .par), Self.parRange.lowerBound), Self.parRange.upperBound)
        scores = try c.decode([Int?].self, forKey: .scores)
        let following = try c.decodeIfPresent([Bool].self, forKey: .followsPar) ?? []
        followsPar = scores.indices.map { $0 < following.count && following[$0] }
        strokes = try c.decode([Bool].self, forKey: .strokes)
        // Earlier versions had no par to choose: a hole with a score already has its par.
        parChosen = try c.decodeIfPresent(Bool.self, forKey: .parChosen) ?? scores.contains { $0 != nil }
        proximity = try c.decodeIfPresent(Int.self, forKey: .proximity)
        if let rolled = try? c.decode(SavedRoll.self, forKey: .roll) {
            let presses = try c.decodeIfPresent(Int.self, forKey: .presses) ?? 0
            press = presses >= 1
            repress = presses >= 2
            roll = rolled != .none
            reroll = rolled == .rerolled
        } else {
            press = try c.decodeIfPresent(Bool.self, forKey: .press) ?? false
            repress = try c.decodeIfPresent(Bool.self, forKey: .repress) ?? false
            roll = try c.decodeIfPresent(Bool.self, forKey: .roll) ?? false
            reroll = try roll && (c.decodeIfPresent(Bool.self, forKey: .reroll) ?? false)
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(par, forKey: .par)
        try c.encode(parChosen, forKey: .parChosen)
        try c.encode(scores, forKey: .scores)
        try c.encode(followsPar, forKey: .followsPar)
        try c.encode(strokes, forKey: .strokes)
        try c.encodeIfPresent(proximity, forKey: .proximity)
        try c.encode(press, forKey: .press)
        try c.encode(repress, forKey: .repress)
        try c.encode(roll, forKey: .roll)
        try c.encode(reroll, forKey: .reroll)
    }
}

/// The second game, played alongside the first.
public enum StablefordMode: String, Codable, CaseIterable, Sendable {
    // Saved rounds use these names, so don't rename them.
    case off, individual, team

    public var name: String {
        switch self {
        case .off: "None"
        case .individual: "Individual Stableford"
        case .team: "Team Stableford"
        }
    }

    /// How points are won, as the game boxes show it.
    public var scoring: String {
        let points = "Points each hole by net score: double bogey or worse 0, bogey 1, par 2, birdie 3, eagle 4."
        return switch self {
        case .off: "Play Game 1 only."
        case .individual: "\(points) Most points wins, paid by place or as a pot."
        case .team: "\(points) Partners add their points; the winning team splits the pot. Needs 4 golfers."
        }
    }
}

/// How Individual Stableford pays out.
public enum StablefordPayout: String, Codable, CaseIterable, Sendable {
    // Saved rounds use these names, so don't rename them.
    /// Last place pays first, and with four golfers third pays second.
    case places
    /// Everyone puts in the pot, and the most points takes it.
    case pot

    public var name: String {
        switch self {
        case .places: "By place"
        case .pot: "Winner takes pot"
        }
    }
}

/// A golfer's entries while the game has no place for them. Arrays are in hole order.
private struct SittingOut: Codable, Equatable, Sendable {
    let golfer: Golfer
    let scores: [Int?]
    let strokes: [Bool]
    let proximity: [Bool]
}

/// Everything entered for a round. Points and money are never stored here;
/// `Scoreboard` works them out, so any edit recalculates the whole round.
public struct Round: Codable, Equatable, Identifiable, Sendable {
    public static let holeCount = 18
    public static let defaultCentsPerPoint = 25
    public static let defaultStablefordPotCents = 500
    public static let defaultFirstPlaceCents = 2000
    public static let defaultSecondPlaceCents = 1000

    public var id: UUID
    public var date: Date
    public private(set) var game: GameKind
    public var golfers: [Golfer]
    public var centsPerPoint: Int
    public var holes: [HoleEntry]
    /// Index of the hole being played, 0-17.
    public var currentHole: Int
    /// Golfers the current game has no room for, kept for a change back.
    private var sittingOut: [SittingOut]?
    /// Both are optional so rounds saved by earlier versions still open.
    private var savedTeams: [[Int]]?
    /// How one earlier version saved the teams: who played with the first golfer. Only read.
    private var savedPartner: Int?
    /// Optional so rounds saved by earlier versions still open. Read them below.
    private var savedStableford: StablefordMode?
    private var savedStablefordPot: Int?
    private var savedStablefordPayout: StablefordPayout?
    private var savedFirstPlace: Int?
    private var savedSecondPlace: Int?

    public var stableford: StablefordMode {
        get { savedStableford ?? .off }
        set { savedStableford = newValue }
    }

    /// What each golfer puts in the Stableford pot.
    public var stablefordPotCents: Int {
        get { savedStablefordPot ?? Self.defaultStablefordPotCents }
        set { savedStablefordPot = newValue }
    }

    /// Team Stableford always splits the pot; only Individual can pay by place.
    public var stablefordPayout: StablefordPayout {
        get { stablefordSides?.count == 2 ? .pot : savedStablefordPayout ?? .places }
        set { savedStablefordPayout = newValue }
    }

    /// By place: what last place pays first.
    public var firstPlaceCents: Int {
        get { savedFirstPlace ?? Self.defaultFirstPlaceCents }
        set { savedFirstPlace = newValue }
    }

    /// By place, with four golfers: what third pays second.
    public var secondPlaceCents: Int {
        get { savedSecondPlace ?? Self.defaultSecondPlaceCents }
        set { savedSecondPlace = newValue }
    }

    /// What each place wins or loses, best first, adding up to zero.
    /// Four golfers: 1st +first, 2nd +second, 3rd -second, 4th -first. Fewer: last pays first.
    public var placeCents: [Int] {
        let count = stablefordSides?.count ?? golfers.count
        guard count >= 2 else { return Array(repeating: 0, count: count) }
        var cents = Array(repeating: 0, count: count)
        cents[0] = firstPlaceCents
        cents[count - 1] = -firstPlaceCents
        if count == 4 {
            cents[1] = secondPlaceCents
            cents[2] = -secondPlaceCents
        }
        return cents
    }

    /// The stakes in a few words, as results and texts show them.
    public var stablefordTerms: String {
        switch stablefordPayout {
        case .pot:
            return "\(Money.plain(stablefordPotCents)) each"
        case .places:
            let count = stablefordSides?.count ?? golfers.count
            var terms = ["\(Self.ordinal(count)) pays 1st \(Money.plain(firstPlaceCents))"]
            if count == 4 { terms.append("3rd pays 2nd \(Money.plain(secondPlaceCents))") }
            return terms.joined(separator: ", ")
        }
    }

    private static func ordinal(_ place: Int) -> String {
        switch place {
        case 1: "1st"
        case 2: "2nd"
        case 3: "3rd"
        default: "\(place)th"
        }
    }

    /// Both games, short enough for the top of each screen: "4-man scotch + Stableford".
    public var gamesName: String {
        guard let sides = stablefordSides else { return game.shortName }
        return "\(game.shortName) + \(sides.count == 2 ? "Team Stableford" : "Stableford")"
    }

    /// Who plays as one in the Stableford game, or nil when it isn't played.
    /// Teams need four golfers, so with three it is every golfer for themselves.
    public var stablefordSides: [[Int]]? {
        switch stableford {
        case .off: nil
        case .team where golfers.count == 4: teams
        case .individual, .team: golfers.indices.map { [$0] }
        }
    }

    public init(
        game: GameKind = .scotch,
        golfers: [Golfer]? = nil,
        centsPerPoint: Int = Round.defaultCentsPerPoint,
        date: Date = Date()
    ) {
        let golfers = golfers ?? (0..<game.rules.playerCount).map { _ in Golfer() }
        precondition(golfers.count == game.rules.playerCount)
        id = UUID()
        self.date = date
        self.game = game
        self.golfers = golfers
        self.centsPerPoint = centsPerPoint
        holes = Array(repeating: HoleEntry(playerCount: golfers.count), count: Self.holeCount)
        currentHole = 0
    }

    /// The two pairs used in team games, in the order shown.
    public var teams: [[Int]] {
        if let savedTeams { return savedTeams }
        let partner = savedPartner ?? 1
        return [[0, partner], (1...3).filter { $0 != partner }]
    }

    /// Puts each golfer in the other's place. Does nothing for partners.
    public mutating func swapTeams(_ first: Int, _ second: Int) {
        guard !teams.contains(where: { $0.contains(first) && $0.contains(second) }) else { return }
        savedTeams = teams.map { team in
            team.map { $0 == first ? second : $0 == second ? first : $0 }
        }
    }

    /// Who plays as one: two pairs in a team game, otherwise each golfer alone.
    public var sides: [[Int]] {
        game.rules.hasTeams ? teams : golfers.indices.map { [$0] }
    }

    /// Keeps everything entered. Golfers the new game has no room for sit out, and come back
    /// with their scores when the game has room again.
    public mutating func changeGame(to newGame: GameKind) {
        game = newGame
        let count = newGame.rules.playerCount
        while golfers.count > count { sitOutLastGolfer() }
        while golfers.count < count { bringBackGolfer() }
    }

    /// Names of golfers who are sitting out, skipping any never filled in.
    public var sittingOutNames: [String] {
        (sittingOut ?? []).map(\.golfer.name).filter { !$0.isEmpty }
    }

    private mutating func sitOutLastGolfer() {
        let last = golfers.count - 1
        let out = SittingOut(
            golfer: golfers.removeLast(),
            scores: holes.map { $0.scores[last] },
            strokes: holes.map { $0.strokes[last] },
            proximity: holes.map { $0.proximity == last }
        )
        for hole in holes.indices {
            holes[hole].scores.removeLast()
            holes[hole].strokes.removeLast()
            if out.proximity[hole] { holes[hole].proximity = nil }
        }
        sittingOut = [out] + (sittingOut ?? [])
    }

    private mutating func bringBackGolfer() {
        let back = sittingOut?.isEmpty == false ? sittingOut?.removeFirst() : nil
        let index = golfers.count
        golfers.append(back?.golfer ?? Golfer())
        for hole in holes.indices {
            holes[hole].scores.append(back?.scores[hole])
            holes[hole].strokes.append(back?.strokes[hole] ?? false)
            if back?.proximity[hole] == true, holes[hole].proximity == nil {
                holes[hole].proximity = index
            }
        }
    }

    /// Guards against a damaged save file.
    public var isValid: Bool {
        golfers.count == game.rules.playerCount
            && holes.count == Self.holeCount
            && holes.indices.contains(currentHole)
            && (sittingOut ?? []).allSatisfy {
                [$0.scores.count, $0.strokes.count, $0.proximity.count].allSatisfy { $0 == Self.holeCount }
            }
            && teams.map(\.count) == [2, 2] && teams.joined().sorted() == [0, 1, 2, 3]
            && holes.allSatisfy {
                $0.scores.count == golfers.count && $0.strokes.count == golfers.count
                    && $0.proximity.map(golfers.indices.contains) ?? true
            }
    }

    /// Safe for a golfer who just left: the team boxes are still closing on screen when the
    /// game changes to one with fewer golfers.
    public func name(_ golfer: Int) -> String {
        let typed = golfers.indices.contains(golfer) ? golfers[golfer].name : ""
        let name = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "Golfer \(golfer + 1)" : name
    }

    /// "Al", or "Al & Bo" for a team.
    public func name(side: [Int]) -> String {
        side.map(name).joined(separator: " & ")
    }

    /// Strokes actually taken on these holes, or nil if the golfer has no scores there yet.
    public func gross(_ golfer: Int, holes range: Range<Int> = 0..<holeCount) -> Int? {
        let scores = holes[range].compactMap { $0.score(golfer) }
        return scores.isEmpty ? nil : scores.reduce(0, +)
    }

    /// The hole where the press in effect on this hole was made, or nil without one. A press
    /// lasts to the end of its nine, and a nine has only one.
    public func pressHole(for hole: Int) -> Int? {
        nineSoFar(hole).first { holes[$0].press }
    }

    /// The same for the re-press, which needs a press in effect.
    public func repressHole(for hole: Int) -> Int? {
        nineSoFar(hole).first { holes[$0].repress && pressHole(for: $0) != nil }
    }

    /// Presses from this hole to the end of the nine, replacing any press made later in it.
    public mutating func pressNine(from hole: Int) {
        guard pressHole(for: hole) == nil else { return }
        for index in restOfNine(hole) { holes[index].press = index == hole }
    }

    /// Takes back a press, only on the hole where it was made. Re-presses go with it.
    public mutating func undoPress(on hole: Int) {
        guard pressHole(for: hole) == hole else { return }
        for index in restOfNine(hole) {
            holes[index].press = false
            holes[index].repress = false
        }
    }

    /// Re-presses from this hole to the end of the nine, if a press is in effect.
    public mutating func repressNine(from hole: Int) {
        guard pressHole(for: hole) != nil, repressHole(for: hole) == nil else { return }
        for index in restOfNine(hole) { holes[index].repress = index == hole }
    }

    /// Takes back a re-press, only on the hole where it was made.
    public mutating func undoRepress(on hole: Int) {
        guard repressHole(for: hole) == hole else { return }
        for index in restOfNine(hole) { holes[index].repress = false }
    }

    /// The last hole of the nine this hole is in.
    public static func lastHoleOfNine(_ hole: Int) -> Int { hole / 9 * 9 + 8 }

    private func restOfNine(_ hole: Int) -> ClosedRange<Int> {
        hole...Self.lastHoleOfNine(hole)
    }

    /// The start of the hole's nine through the hole itself.
    private func nineSoFar(_ hole: Int) -> ClosedRange<Int> {
        (hole / 9 * 9)...hole
    }

    /// Indexes of holes that still need a score from someone.
    public var incompleteHoles: [Int] {
        holes.indices.filter { !holes[$0].isComplete }
    }

    /// Indexes of holes where this golfer's stroke is marked.
    public func markedStrokeHoles(_ golfer: Int) -> [Int] {
        holes.indices.filter { holes[$0].strokes[golfer] }
    }

    public func strokesMatch(_ golfer: Int) -> Bool {
        markedStrokeHoles(golfer).count == golfers[golfer].strokes
    }
}
