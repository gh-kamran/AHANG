import GolfScoring
import SwiftUI

/// Game 1's boxes and the value per point. Shared by the first page and settings.
struct Game1Picker: View {
    @Binding var round: Round

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(GameKind.allCases, id: \.self) { game in
                GameBox(title: game.rules.name, scoring: game.scoring, isSelected: round.game == game) {
                    round.changeGame(to: game)
                }
            }
            if !sittingOut.isEmpty {
                Text("\(sittingOut) is sitting out and comes back in a 4-golfer game.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)
            }
            Card { PointValueRow(cents: $round.centsPerPoint) }
        }
    }

    private var sittingOut: String { round.sittingOutNames.joined(separator: " and ") }
}

/// Game 2's boxes and the Stableford payout. Shared by the second page and settings.
struct Game2Picker: View {
    @Binding var round: Round

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(StablefordMode.allCases, id: \.self) { mode in
                GameBox(title: mode.name, scoring: mode.scoring, isSelected: shownMode == mode) {
                    round.stableford = mode
                }
                .disabled(mode == .team && round.golfers.count != 4)
            }
            if round.stableford != .off { Card { payout } }
        }
    }

    /// Team Stableford needs four golfers; with three it is played as Individual.
    private var shownMode: StablefordMode {
        round.stableford == .team && round.golfers.count != 4 ? .individual : round.stableford
    }

    @ViewBuilder
    private var payout: some View {
        VStack(spacing: 10) {
            if round.stablefordSides?.count != 2 {
                Picker("Payout", selection: $round.stablefordPayout) {
                    ForEach(StablefordPayout.allCases, id: \.self) { Text($0.name).tag($0) }
                }
                .pickerStyle(.segmented)
            }
            if round.stablefordPayout == .places {
                AmountStepper(title: "\(round.golfers.count == 4 ? "4th" : "3rd") pays 1st", cents: $round.firstPlaceCents)
                if round.golfers.count == 4 {
                    Divider()
                    AmountStepper(title: "3rd pays 2nd", cents: $round.secondPlaceCents)
                }
                note("Golfers tied on points share what their places pay. If everyone ties, no one pays.")
            } else {
                AmountStepper(title: "Pot, each golfer", cents: $round.stablefordPotCents)
                note("The \(Money.plain(round.stablefordPotCents * round.golfers.count)) pot goes to the most "
                    + "points; a tie for the lead splits it. If everyone ties, no one pays.")
            }
        }
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A large tappable box: the game's name and how it is scored. Outlined when chosen.
private struct GameBox: View {
    let title: String
    let scoring: String
    let isSelected: Bool
    let select: () -> Void
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: select) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline.weight(.bold))
                    Text(scoring)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(isSelected ? Theme.onLime : Color(.tertiaryLabel), isSelected ? Theme.lime : .clear)
            }
            .padding(14)
            .background(Theme.card, in: .rect(cornerRadius: 18))
            .overlay {
                RoundedRectangle(cornerRadius: 18)
                    .strokeBorder(isSelected ? Theme.lime : .clear, lineWidth: 3)
            }
            .contentShape(.rect)
            .opacity(isEnabled ? 1 : 0.45)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// A plain box matching `GameBox`, for controls.
struct Card<Content: View>: View {
    var padding: CGFloat = 14
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(.horizontal, 14)
            .padding(.vertical, padding)
            .background(Theme.card, in: .rect(cornerRadius: 18))
    }
}

/// The first page after the logo: Game 1 and the value per point.
struct GamesView: View {
    let store: RoundStore
    @Binding var path: [Screen]
    @State private var confirmingNewRound = false

    var body: some View {
        @Bindable var store = store
        ScrollView {
            VStack(spacing: 12) {
                if let round = store.round {
                    Card {
                        LabeledContent("Round in progress", value: "Hole \(round.currentHole + 1)")
                    }
                }
                Game1Picker(round: $store.current)
                HStack(spacing: 8) {
                    if !store.history.isEmpty {
                        NavigationLink(value: Screen.pastRounds) {
                            Text("Past rounds (\(store.history.count))")
                        }
                        .buttonStyle(ToggleButtonStyle(isOn: false))
                    }
                    if store.round != nil {
                        Button("Start a new round", role: .destructive) { confirmingNewRound = true }
                            .buttonStyle(ToggleButtonStyle(isOn: false, offText: Theme.loss))
                    }
                }
                .padding(.top, 4)
            }
            .padding(.horizontal)
            .padding(.top, Theme.topGap)
            .padding(.bottom, 8)
        }
        .screenFrame("Game 1")
        .navigationSubtitle(store.round == nil ? "Choose the main game" : "Changes apply to this round")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Next") { path = [.game2] }
            }
        }
        .popup(
            "Start a new round?",
            isPresented: $confirmingNewRound,
            message: "This erases the golfers, phones, strokes, point value and every score."
        ) {
            Button("Cancel") { confirmingNewRound = false }
                .buttonStyle(ToggleButtonStyle(isOn: false))
            Button("Erase everything") {
                confirmingNewRound = false
                store.eraseRound()
            }
            .buttonStyle(ToggleButtonStyle(isOn: false, offText: Theme.loss))
        }
    }
}

/// The second page: Game 2 and its payout, then on to the golfers.
struct Game2View: View {
    let store: RoundStore
    @Binding var path: [Screen]

    var body: some View {
        @Bindable var store = store
        ScrollView {
            Game2Picker(round: $store.current)
                .padding(.horizontal)
                .padding(.top, Theme.topGap)
                .padding(.bottom, 8)
        }
        .screenFrame("Game 2")
        .navigationSubtitle("With \(store.current.game.shortName)")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Next") { path.append(.golfers) }
            }
        }
    }
}

/// Game 1 or Game 2, opened from settings during a round.
struct GameSettingsPage: View {
    @Binding var round: Round
    let second: Bool

    var body: some View {
        ScrollView {
            Group {
                if second { Game2Picker(round: $round) } else { Game1Picker(round: $round) }
            }
            .padding(.horizontal)
            .padding(.top, Theme.topGap)
            .padding(.bottom, 8)
        }
        .screenFrame(second ? "Game 2" : "Game 1")
    }
}

struct PointValueRow: View {
    @Binding var cents: Int

    var body: some View {
        // Each button greys out when there is nowhere further to go.
        HStack {
            Text("Value per point")
            Spacer()
            Text(Money.plain(cents)).monospacedDigit().fontWeight(.semibold)
            PillStepper(label: "value per point", decrement: step(up: false), increment: step(up: true))
        }
        .accessibilityElement(children: .contain)
        .accessibilityValue(Money.plain(cents))
    }

    private func step(up: Bool) -> (() -> Void)? {
        let next = Money.stepPointValue(cents, up: up)
        return next == cents ? nil : { cents = next }
    }
}

/// A dollar amount that goes up and down by $5.
struct AmountStepper: View {
    let title: String
    @Binding var cents: Int

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Text(Money.plain(cents)).monospacedDigit().fontWeight(.semibold)
            PillStepper(label: title, decrement: step(up: false), increment: step(up: true))
        }
        .accessibilityElement(children: .contain)
        .accessibilityValue(Money.plain(cents))
    }

    private func step(up: Bool) -> (() -> Void)? {
        let next = Money.stepPot(cents, up: up)
        return next == cents ? nil : { cents = next }
    }
}
