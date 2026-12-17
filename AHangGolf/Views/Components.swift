import GolfScoring
import SwiftUI

/// Filled when on, outlined when off.
struct ToggleButtonStyle: ButtonStyle {
    let isOn: Bool
    var fillsWidth = true
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.medium))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, 10)
            .frame(maxWidth: fillsWidth ? .infinity : nil, minHeight: fillsWidth ? 44 : 36)
            .foregroundStyle(isOn ? Color(.systemBackground) : .primary)
            .background(isOn ? Color.primary : Color(.secondarySystemBackground), in: .rect(cornerRadius: 8))
            .contentShape(.rect)
            .opacity(isEnabled ? (configuration.isPressed ? 0.6 : 1) : 0.35)
    }
}

/// Holes 1-18 in two rows of nine.
struct HoleGrid<Cell: View>: View {
    @ViewBuilder let cell: (Int) -> Cell

    var body: some View {
        VStack(spacing: 6) {
            ForEach([0, 9], id: \.self) { start in
                HStack(spacing: 4) {
                    ForEach(start..<(start + 9), id: \.self) { cell($0) }
                }
            }
        }
        .buttonStyle(.plain)
    }
}

struct HoleChip: View {
    let hole: Int
    let isOn: Bool
    var isDimmed = false

    var body: some View {
        Text("\(hole + 1)")
            .font(.subheadline)
            .monospacedDigit()
            .frame(maxWidth: .infinity, minHeight: 36)
            .foregroundStyle(isOn ? Color(.systemBackground) : isDimmed ? .secondary : .primary)
            .background(isOn ? Color.primary : Color(.secondarySystemBackground), in: .rect(cornerRadius: 6))
            .contentShape(.rect)
    }
}

/// Each golfer's or team's points and money, best first.
struct TotalsTable: View {
    let round: Round
    let board: Scoreboard

    var body: some View {
        ForEach(board.ranking, id: \.self) { side in
            ResultRow(
                title: round.name(side: side),
                points: "\(board.totals[side[0]])",
                money: Money.signed(board.netCents[side[0]])
            )
        }
    }
}

struct ResultRow: View {
    let title: String
    let points: String
    let money: String

    var body: some View {
        HStack {
            Text(title)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(points).frame(minWidth: 50, alignment: .trailing)
            Text(money).frame(minWidth: 90, alignment: .trailing)
        }
        .monospacedDigit()
        .accessibilityElement(children: .combine)
    }
}

/// Column headings matching `ResultRow`.
struct ResultHeader: View {
    let title: String
    var moneyTitle = "Money"

    var body: some View {
        ResultRow(title: title, points: "Points", money: moneyTitle)
            .font(.footnote)
            .foregroundStyle(.secondary)
    }
}

extension View {
    /// The title bar used on every screen: the logo on the left, then the screen's name.
    /// The first screen hides its name, since the logo already says it.
    func logoTitle(_ title: String, showsTitle: Bool = true) -> some View {
        navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Image(.logo).accessibilityLabel("A-HANG Golf Games")
                }
                .sharedBackgroundVisibility(.hidden)
                ToolbarItem(placement: .principal) {
                    Text(showsTitle ? title : "")
                        .font(.headline)
                        .lineLimit(1)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityHidden(!showsTitle)
                }
            }
    }
}
