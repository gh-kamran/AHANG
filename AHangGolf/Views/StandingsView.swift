import GolfScoring
import SwiftUI

/// Each game as a box of bar charts, then gross scores and head to head. Fits on one screen
/// where it can; scrolls only when the phone is too small.
struct StandingsView: View {
    let round: Round

    var body: some View {
        let board = Scoreboard(round)
        ViewThatFits(in: .vertical) {
            content(board)
            ScrollView { content(board) }
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .screenFrame("Standings")
    }

    private func content(_ board: Scoreboard) -> some View {
        VStack(spacing: 8) {
            GameChart(
                title: "Game 1: \(round.game.rules.name)",
                each: round.game.rules.hasTeams,
                rows: board.ranking.map {
                    .init(name: round.name(side: $0), points: board.totals[$0[0]], cents: board.gameCents[$0[0]])
                }
            )

            if let stableford = board.stableford {
                GameChart(
                    title: "Game 2: \(round.stableford.name)",
                    each: stableford.sides.count == 2,
                    rows: GolfScoring.StablefordTable.ranking(stableford).map { side in
                        let golfers = stableford.sides[side]
                        return .init(
                            name: round.name(side: golfers),
                            points: stableford.sidePoints[side],
                            cents: stableford.cents[golfers[0]]
                        )
                    }
                )
            }

            Card(padding: 9) {
                VStack(spacing: 2) {
                    GrossRow(title: "Gross score", front: "Front 9", back: "Back 9", total: "Total")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    ForEach(round.golfers.indices, id: \.self) { golfer in
                        GrossRow(
                            title: round.name(golfer),
                            front: text(round.gross(golfer, holes: 0..<9)),
                            back: text(round.gross(golfer, holes: 9..<18)),
                            total: text(round.gross(golfer))
                        )
                    }
                }
            }

            // With two teams the totals already say it all.
            if board.sides.count > 2 {
                Card(padding: 9) {
                    VStack(spacing: 2) {
                        ResultHeader(title: "Head to head")
                        ForEach(board.headToHead, id: \.self) { pair in
                            // The leader is named first, so the numbers are never negative.
                            let leads = pair.points >= 0
                            let leader = round.name(side: board.sides[leads ? pair.first : pair.second])
                            let other = round.name(side: board.sides[leads ? pair.second : pair.first])
                            ResultRow(
                                title: pair.points == 0 ? "\(leader) even with \(other)" : "\(leader) over \(other)",
                                points: "\(abs(pair.points))",
                                money: Money.plain(pair.cents)
                            )
                        }
                    }
                }
            }

            Text("\(board.holesCounted) of \(Round.holeCount) holes counted")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .font(.subheadline)
        .padding(.horizontal)
        .padding(.top, Theme.topGap)
        .padding(.bottom, 6)
        // Full-size text; if that doesn't fit, the screen scrolls instead of shrinking it.
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private func text(_ gross: Int?) -> String {
        gross.map(String.init) ?? "-"
    }
}

/// One game: for each golfer or team, best first, a bar for points and a bar for money
/// that grows right in green for winnings and left in red for losses.
struct GameChart: View {
    struct Row {
        let name: String
        let points: Int
        let cents: Int
    }

    let title: String
    let each: Bool
    let rows: [Row]

    var body: some View {
        let mostPoints = max(rows.map(\.points).max() ?? 0, 1)
        let mostMoney = max(rows.map { abs($0.cents) }.max() ?? 0, 1)
        Card(padding: 9) {
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(title).fontWeight(.bold).lineLimit(1).minimumScaleFactor(0.8)
                    Spacer()
                    Text(each ? "Points · Money each" : "Points · Money")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                ForEach(rows.indices, id: \.self) { index in
                    let row = rows[index]
                    VStack(spacing: 2) {
                        HStack {
                            Text(row.name).lineLimit(1).minimumScaleFactor(0.7)
                            Spacer()
                            Text(pointsText(row.points))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 60, alignment: .trailing)
                            Text(Money.signed(row.cents))
                                .fontWeight(.semibold)
                                .foregroundStyle(row.cents < 0 ? Theme.loss : row.cents > 0 ? Theme.win : Theme.ink)
                                .frame(minWidth: 86, alignment: .trailing)
                        }
                        .monospacedDigit()
                        HStack(spacing: 10) {
                            PointsBar(fraction: Double(row.points) / Double(mostPoints))
                            MoneyBar(fraction: Double(row.cents) / Double(mostMoney))
                        }
                        .frame(height: 7)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(row.name), \(row.points) points, \(Money.signed(row.cents))")
                }
            }
        }
    }
}

/// Fills from the left in navy, out of the most points in the game.
private struct PointsBar: View {
    let fraction: Double

    var body: some View {
        GeometryReader { size in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.pill)
                Capsule().fill(Theme.ink).frame(width: size.size.width * max(0, min(fraction, 1)))
            }
        }
    }
}

/// Starts in the middle: green to the right for winnings, red to the left for losses.
private struct MoneyBar: View {
    /// -1 to 1, out of the largest amount won or lost.
    let fraction: Double

    var body: some View {
        GeometryReader { size in
            let half = size.size.width / 2
            let length = half * min(abs(fraction), 1)
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.pill)
                Capsule()
                    .fill(fraction < 0 ? Theme.loss : Theme.lime)
                    .frame(width: length)
                    .offset(x: fraction < 0 ? half - length : half)
                Rectangle().fill(.secondary).frame(width: 1).offset(x: half)
            }
        }
    }
}

private struct GrossRow: View {
    let title: String
    let front: String
    let back: String
    let total: String

    var body: some View {
        HStack {
            Text(title)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(front).frame(minWidth: 56, alignment: .trailing)
            Text(back).frame(minWidth: 56, alignment: .trailing)
            Text(total).frame(minWidth: 56, alignment: .trailing)
        }
        .monospacedDigit()
        .accessibilityElement(children: .combine)
    }
}
