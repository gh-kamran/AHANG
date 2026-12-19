import GolfScoring
import SwiftUI

/// The first screen. With no round it sets one up; with a round in progress it edits that
/// round, so going back here never costs any scores.
struct SetupView: View {
    let store: RoundStore
    @Binding var path: [Screen]

    /// Entries for the next round, before it starts.
    @State private var draft = Round()
    @State private var confirmingNewRound = false

    /// Not `Binding($store.round)`, which crashes when the round is erased while on screen.
    private var round: Binding<Round> {
        Binding {
            store.round ?? draft
        } set: {
            if store.round == nil { draft = $0 } else { store.round = $0 }
        }
    }

    var body: some View {
        GolferForm(round: round) {
            Section {
                Picker("Game", selection: game) {
                    ForEach(GameKind.allCases, id: \.self) { Text($0.rules.name).tag($0) }
                }
                .pickerStyle(.menu)
                if let current = store.round {
                    LabeledContent("Round in progress", value: "Hole \(current.currentHole + 1)")
                }
            } footer: {
                if !footnote.isEmpty { Text(footnote) }
            }
        } footer: {
            if !store.history.isEmpty {
                Section {
                    NavigationLink(value: Screen.pastRounds) {
                        LabeledContent("Past rounds", value: "\(store.history.count)")
                    }
                }
            }
            if store.round != nil {
                Section {
                    Button("Start a new round", role: .destructive) { confirmingNewRound = true }
                }
            }
        }
        // A new round gets a fresh form, scrolled to the top.
        .id(round.wrappedValue.id)
        .screenFrame("A-HANG Golf Games")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(store.round == nil ? "Start" : "Continue", action: play)
            }
        }
        // Ending the round from the results screen also starts the next one blank.
        .onChange(of: store.round == nil) { _, ended in
            if ended { draft = Round() }
        }
        .alert("Start a new round?", isPresented: $confirmingNewRound) {
            Button("Erase everything", role: .destructive, action: startOver)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This erases the golfers, phones, strokes, point value and every score.")
        }
    }

    private var footnote: String {
        let out = round.wrappedValue.sittingOutNames.joined(separator: " and ")
        return [
            store.round == nil ? nil : "Changes here apply to this round. Scores are kept.",
            out.isEmpty ? nil : "\(out) is sitting out and comes back in a 4-golfer game.",
        ].compactMap(\.self).joined(separator: " ")
    }

    private var game: Binding<GameKind> {
        Binding {
            round.wrappedValue.game
        } set: { newGame in
            closeKeyboard()
            round.wrappedValue.changeGame(to: newGame)
        }
    }

    private func play() {
        if store.round == nil {
            draft.date = Date()
            store.round = draft
        }
        // Close the keyboard first, or iOS brings it back up on returning to this screen.
        closeKeyboard()
        path = [.hole]
    }

    private func startOver() {
        closeKeyboard()
        draft = Round()
        store.round = nil
    }

    private func closeKeyboard() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}
