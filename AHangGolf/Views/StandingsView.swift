import GolfScoring
import SwiftUI

/// Everything on one screen, so rows share the height instead of scrolling.
struct StandingsView: View {
    let round: Round

    var body: some View {
        let board = Scoreboard(round)
        VStack(spacing: 0) {
            Group {
                ResultHeader(title: "Game 1: \(round.game.rules.name)", moneyTitle: round.game.rules.hasTeams ? "Money each" : "Money")
                TotalsTable(round: round, board: board)
            }
            .frame(maxHeight: 40)

            if let stableford = board.stableford {
                Divider().padding(.vertical, 6)
                Group {
                    ResultHeader(
                        title: "Game 2: \(round.stableford.name)",
                        moneyTitle: stableford.sides.count == 2 ? "Money each" : "Money"
                    )
                    StablefordTable(round: round, result: stableford)
                }
                .frame(maxHeight: 40)
            }

            Divider().padding(.vertical, 6)

            Group {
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
            .frame(maxHeight: 40)

            // With two teams the totals already say it all.
            if board.sides.count > 2 {
                Divider().padding(.vertical, 6)

                Group {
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
                .frame(maxHeight: 40)
            }

            Text("\(board.holesCounted) of \(Round.holeCount) holes counted")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.top, 8)
            Spacer(minLength: 0)
        }
        .padding(.horizontal)
        .padding(.top, 8)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .screenFrame("Standings", background: Color(.systemBackground))
    }

    private func text(_ gross: Int?) -> String {
        gross.map(String.init) ?? "-"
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
