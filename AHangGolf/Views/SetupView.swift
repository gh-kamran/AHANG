import GolfScoring
import SwiftUI

/// The golfers, their strokes and teams, after the games are picked. With a round in
/// progress it edits that round, so coming back here never costs any scores.
struct SetupView: View {
    let store: RoundStore
    @Binding var path: [Screen]

    var body: some View {
        @Bindable var store = store
        GolferForm(round: $store.current, showsPhones: true) {} footer: {}
            // A new round gets a fresh form, scrolled to the top.
            .id(store.current.id)
            .screenFrame("Golfers")
            .navigationSubtitle(store.current.gamesName)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(store.round == nil ? "Start" : "Next", action: play)
                }
            }
    }

    private func play() {
        store.startRound()
        // Close the keyboard first, or iOS brings it back up on returning to this screen.
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        path.append(.hole)
    }
}
