import GolfScoring
import SwiftUI

/// Form for golfers, teams and point value, shared by setup and settings.
/// `header` and `footer` add rows above and below it.
struct GolferForm<Header: View, Footer: View>: View {
    @Binding var round: Round
    @ViewBuilder let header: Header
    @ViewBuilder let footer: Footer
    @FocusState private var focus: GolferField?

    var body: some View {
        ScrollViewReader { scroller in
            Form {
                header
                Section { PointValueRow(cents: $round.centsPerPoint) }
                if round.game.rules.hasTeams {
                    TeamPicker(round: $round)
                }
                ForEach(round.golfers.indices, id: \.self) { index in
                    Section { golferRows(index, golfer(index)) }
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

        TextField("Phone (optional)", text: golfer.phone)
            .keyboardType(.phonePad)
            .textContentType(.telephoneNumber)
            .focused($focus, equals: .phone(index))
            .id(GolferField.phone(index))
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
