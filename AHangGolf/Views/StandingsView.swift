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

            Divider().padding(.vertical, 6)

            Group {
                GrossRow(
                    title: "Gross score", front: "Front 9", back: "Back 9", total: "Total",
                    stableford: board.stableford.map { _ in "Stableford" }
                )
                .font(.footnote)
                .foregroundStyle(.secondary)
                ForEach(round.golfers.indices, id: \.self) { golfer in
                    GrossRow(
                        title: round.name(golfer),
                        front: text(round.gross(golfer, holes: 0..<9)),
                        back: text(round.gross(golfer, holes: 9..<18)),
                        total: text(round.gross(golfer)),
                        stableford: board.stableford.map { "\($0.points[golfer])" }
                    )
                }
                if let stableford = board.stableford, stableford.sides.count == 2 {
                    Text(teamStableford(stableford))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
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

    /// "Team Stableford: Al & Cy 34, Bo & Di 30, Al & Cy lead"
    private func teamStableford(_ result: StablefordResult) -> String {
        let teams = result.sides.indices.map { "\(round.name(side: result.sides[$0])) \(result.sidePoints[$0])" }
        let lead = result.winners.first.map { "\(round.name(side: result.sides[$0])) lead" } ?? "tied"
        return "Team Stableford: " + teams.joined(separator: ", ") + ", " + lead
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
    /// Only shown when the Stableford game is played.
    let stableford: String?

    var body: some View {
        HStack {
            Text(title)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .leading)
            // Narrower columns make room for long names when Stableford is shown.
            let width: CGFloat = stableford == nil ? 56 : 50
            Text(front).frame(minWidth: width, alignment: .trailing)
            Text(back).frame(minWidth: width, alignment: .trailing)
            Text(total).frame(minWidth: width, alignment: .trailing)
            if let stableford {
                Text(stableford).frame(minWidth: 76, alignment: .trailing)
            }
        }
        .monospacedDigit()
        .accessibilityElement(children: .combine)
    }
}
