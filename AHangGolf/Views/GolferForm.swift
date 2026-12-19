import GolfScoring
import SwiftUI

/// Form for golfers and teams, shared by the Golfers page and settings.
/// `header` and `footer` add rows above and below it. With `showsPhones`, each golfer gets
/// a box with a phone number field under the name.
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
            Text("Strokes \(golfer.wrappedValue.strokes)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .monospacedDigit()
            let strokes = golfer.wrappedValue.strokes
            PillStepper(
                label: "strokes for golfer \(index + 1)",
                decrement: strokes > 0 ? { golfer.wrappedValue.strokes -= 1 } : nil,
                increment: strokes < Round.holeCount ? { golfer.wrappedValue.strokes += 1 } : nil
            )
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
