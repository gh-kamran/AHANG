import GolfScoring
import SwiftUI

/// Filled when on, outlined when off.
struct ToggleButtonStyle: ButtonStyle {
    let isOn: Bool
    var fillsWidth = true
    /// Text color when off, if not the usual navy, e.g. red for a button that erases.
    var offText: Color? = nil
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, 10)
            .frame(maxWidth: fillsWidth ? .infinity : nil, minHeight: fillsWidth ? 44 : 36)
            .foregroundStyle(isOn ? Theme.onLime : offText ?? Theme.ink)
            .background(isOn ? Theme.lime : Theme.pill, in: .capsule)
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
            .fontWeight(isOn ? .bold : .regular)
            .foregroundStyle(isOn ? Theme.onLime : isDimmed ? .secondary : Theme.ink)
            .background(isOn ? Theme.lime : Theme.pill, in: .rect(cornerRadius: 10))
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
                money: Money.signed(board.gameCents[side[0]])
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
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(points).frame(minWidth: 50, alignment: .trailing)
            Text(money).frame(minWidth: 90, alignment: .trailing)
        }
        .monospacedDigit()
        .accessibilityElement(children: .combine)
    }
}

/// Each golfer's or team's Stableford points and money, best first.
struct StablefordTable: View {
    let round: Round
    let result: StablefordResult

    var body: some View {
        ForEach(GolfScoring.StablefordTable.ranking(result), id: \.self) { side in
            ResultRow(
                title: round.name(side: result.sides[side]),
                points: "\(result.sidePoints[side])",
                money: Money.signed(result.cents[result.sides[side][0]])
            )
        }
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
    /// What every screen shares: its name at the top and the credit at the bottom.
    func screenFrame(
        _ title: String, background: Color = Theme.page
    ) -> some View {
        navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .scrollContentBackground(.hidden)
            .background(background)
            .toolbarBackground(Theme.navy, for: .navigationBar)
            .toolbarBackgroundVisibility(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                // The crest on the left of the navy bar, after the back button where there is one.
                ToolbarItem(placement: .topBarLeading) {
                    Image(.crest)
                        .resizable()
                        .scaledToFit()
                        .frame(height: 32)
                        .accessibilityLabel("A-HANG Golf Games")
                }
                .sharedBackgroundVisibility(.hidden)
            }
            .modifier(CreditModifier(background: background))
    }
}

private struct CreditModifier: ViewModifier {
    /// "2.0", from the version Xcode puts in the app.
    static let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""

    let background: Color
    @State private var keyboardIsUp = false

    func body(content: Content) -> some View {
        content
            .safeAreaInset(edge: .bottom, spacing: 0) {
                // Left out while typing, or it would ride up on top of the keyboard.
                if !keyboardIsUp {
                    VStack(spacing: 0) {
                        Text("A-HANG Golf Games v\(Self.version)")
                        Text("Developed by KH")
                    }
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .dynamicTypeSize(...DynamicTypeSize.xLarge)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 2)
                        .background(background)
                }
            }
            .onReceive(NotificationCenter.default.publisher(
                for: UIResponder.keyboardWillShowNotification)) { _ in keyboardIsUp = true }
            .onReceive(NotificationCenter.default.publisher(
                for: UIResponder.keyboardWillHideNotification)) { _ in keyboardIsUp = false }
    }
}

/// Round white - and + buttons in a pale blue capsule. A button greys out when its action
/// is nil, because there is nowhere further to go.
struct PillStepper: View {
    let label: String
    let decrement: (() -> Void)?
    let increment: (() -> Void)?

    var body: some View {
        HStack(spacing: 6) {
            button("minus", "Lower \(label)", decrement)
            button("plus", "Raise \(label)", increment)
        }
        .padding(4)
        .background(Theme.pill, in: .capsule)
    }

    private func button(_ icon: String, _ name: String, _ action: (() -> Void)?) -> some View {
        Button { action?() } label: {
            Image(systemName: icon)
                .font(.subheadline.weight(.bold))
                .frame(width: 34, height: 34)
                .background(Theme.card, in: .circle)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .foregroundStyle(Theme.ink)
        .disabled(action == nil)
        .opacity(action == nil ? 0.35 : 1)
        .accessibilityLabel(name)
    }
}
