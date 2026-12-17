import GolfScoring
import SwiftUI

/// Everything on one screen, so rows share the height instead of scrolling.
struct StandingsView: View {
    let round: Round

    var body: some View {
        let board = Scoreboard(round)
        VStack(spacing: 0) {
            Group {
                ResultHeader(title: "Totals", moneyTitle: round.game.rules.hasTeams ? "Money each" : "Money")
                TotalsTable(round: round, board: board)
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
        .logoTitle("Standings")
    }
}
