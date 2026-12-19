import GolfScoring
import SwiftUI

/// Form for golfers, teams and point value, shared by setup and settings.
/// `header` and `footer` add rows above and below it. Phone numbers are only asked for in
/// settings, so the first screen has room for everything else.
struct GolferForm<Header: View, Footer: View>: View {
    @Binding var round: Round
    var showsPhones = false
    @ViewBuilder let header: Header
    @ViewBuilder let footer: Footer
    @FocusState private var focus: GolferField?

    var body: some View {
        ScrollViewReader { scroller in
            Form {
                header
                Section { PointValueRow(cents: $round.centsPerPoint) }
                StablefordSection(round: $round)
                if round.game.rules.hasTeams || round.stablefordSides?.count == 2 {
                    TeamPicker(round: $round)
                }
                if showsPhones {
                    ForEach(round.golfers.indices, id: \.self) { index in
                        Section { golferRows(index, golfer(index)) }
                    }
                } else {
                    Section {
                        ForEach(round.golfers.indices, id: \.self) { golferRows($0, golfer($0)) }
                    }
                }
                footer
            }
            // Room to lift the last fields clear of the keyboard and its Done button.
            .contentMargins(.bottom, focus == nil ? 0 : 160, for: .scrollContent)
            .listSectionSpacing(.compact)
            .scrollDismissesKeyboard(.immediately)
            // Moving between fields while the keyboard is already up.
            .onChange(of: focus) { showFocusedField(scroller) }
            // The first field tapped: wait until the keyboard has taken its space.
            .onReceive(NotificationCenter.default.publisher(
                for: UIResponder.keyboardDidShowNotification)) { _ in showFocusedField(scroller) }
        }
        .toolbar {
            // Number pads have no return key, so they need another way to close.
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focus = nil }
            }
        }
    }

    /// Stays safe while the last golfer's rows are closing after a change to a smaller game.
    private func golfer(_ index: Int) -> Binding<Golfer> {
        Binding {
            round.golfers.indices.contains(index) ? round.golfers[index] : Golfer()
        } set: {
            if round.golfers.indices.contains(index) { round.golfers[index] = $0 }
        }
    }

    @ViewBuilder
    private func golferRows(_ index: Int, _ golfer: Binding<Golfer>) -> some View {
        HStack {
            TextField("Golfer \(index + 1)", text: golfer.name)
                .textContentType(.name)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .focused($focus, equals: .name(index))
                .submitLabel(index + 1 < round.golfers.count ? .next : .done)
                .onSubmit { focus = index + 1 < round.golfers.count ? .name(index + 1) : nil }
            Stepper(value: golfer.strokes, in: 0...Round.holeCount) {
                Text("Strokes \(golfer.wrappedValue.strokes)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            .fixedSize()
        }
        .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
        .id(GolferField.name(index))

        if showsPhones {
            TextField("Phone (optional)", text: golfer.phone)
                .keyboardType(.phonePad)
                .textContentType(.telephoneNumber)
                .focused($focus, equals: .phone(index))
                .id(GolferField.phone(index))
        }
    }

    private func showFocusedField(_ scroller: ScrollViewProxy) {
        guard let focus else { return }
        withAnimation { scroller.scrollTo(focus, anchor: .center) }
    }
}

private enum GolferField: Hashable {
    case name(Int)
    case phone(Int)
}

private struct PointValueRow: View {
    @Binding var cents: Int

    var body: some View {
        // Each button greys out when there is nowhere further to go.
        Stepper(onIncrement: step(up: true), onDecrement: step(up: false)) {
            LabeledContent("Value per point") {
                Text(Money.plain(cents)).monospacedDigit().foregroundStyle(.primary)
            }
        }
        .accessibilityValue(Money.plain(cents))
    }

    private func step(up: Bool) -> (() -> Void)? {
        let next = Money.stepPointValue(cents, up: up)
        return next == cents ? nil : { cents = next }
    }
}

/// The second game: which kind, and what each golfer puts in the pot.
private struct StablefordSection: View {
    @Binding var round: Round

    var body: some View {
        Section {
            Picker("Second game", selection: mode) {
                ForEach(modes, id: \.self) { Text($0.name).tag($0) }
            }
            .pickerStyle(.menu)
            if round.stableford != .off {
                if !isTeams {
                    Picker("Payout", selection: $round.stablefordPayout) {
                        ForEach(StablefordPayout.allCases, id: \.self) { Text($0.name).tag($0) }
                    }
                    .pickerStyle(.menu)
                }
                if round.stablefordPayout == .places {
                    AmountStepper(title: "\(lastPlace) pays 1st", cents: $round.firstPlaceCents)
                    if round.golfers.count == 4 {
                        AmountStepper(title: "3rd pays 2nd", cents: $round.secondPlaceCents)
                    }
                } else {
                    AmountStepper(title: "Pot, each golfer", cents: $round.stablefordPotCents)
                }
            }
        } footer: {
            if round.stableford != .off { Text(rules) }
        }
    }

    /// Teams need four golfers.
    private var modes: [StablefordMode] {
        round.golfers.count == 4 ? StablefordMode.allCases : [.off, .individual]
    }

    private var mode: Binding<StablefordMode> {
        Binding {
            modes.contains(round.stableford) ? round.stableford : .individual
        } set: {
            round.stableford = $0
        }
    }

    private var isTeams: Bool { round.stablefordSides?.count == 2 }

    private var lastPlace: String { round.golfers.count == 4 ? "4th" : "3rd" }

    private var rules: String {
        let total = Money.plain(round.stablefordPotCents * round.golfers.count)
        let who = if isTeams {
            "Partners' points are added together, and the winning team splits the \(total) pot."
        } else if round.stablefordPayout == .places {
            "Golfers tied on points share what their places pay."
        } else {
            "Most points wins the \(total) pot; a tie for the lead splits it."
        }
        return "Points by net score: double bogey or worse 0, bogey 1, par 2, birdie 3, eagle 4. \(who) "
            + "If everyone ties, no one pays."
    }
}

/// A dollar amount that goes up and down by $5.
private struct AmountStepper: View {
    let title: String
    @Binding var cents: Int

    var body: some View {
        Stepper(onIncrement: step(up: true), onDecrement: step(up: false)) {
            LabeledContent(title) {
                Text(Money.plain(cents)).monospacedDigit().foregroundStyle(.primary)
            }
        }
        .accessibilityValue(Money.plain(cents))
    }

    private func step(up: Bool) -> (() -> Void)? {
        let next = Money.stepPot(cents, up: up)
        return next == cents ? nil : { cents = next }
    }
}
