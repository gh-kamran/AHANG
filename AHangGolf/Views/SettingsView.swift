import GolfScoring
import SwiftUI

private struct SettingsView: View {
    @Binding var round: Round
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            GolferForm(round: $round, showsPhones: true) {} footer: {}
            .screenFrame("Settings")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

private struct RoundSettingsModifier: ViewModifier {
    @Binding var round: Round
    @State private var showing = false

    func body(content: Content) -> some View {
        content
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Settings", systemImage: "gearshape") { showing = true }
                }
            }
            .sheet(isPresented: $showing) { SettingsView(round: $round) }
    }
}

extension View {
    /// Adds the settings button used on every screen of a round.
    func roundSettings(_ round: Binding<Round>) -> some View {
        modifier(RoundSettingsModifier(round: round))
    }
}
