import GolfScoring
import SwiftUI

private struct SettingsView: View {
    @Binding var round: Round
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            GolferForm(round: $round, showsPhones: true) {
                Section {
                    NavigationLink {
                        GameSettingsPage(round: $round, second: false)
                    } label: {
                        LabeledContent("Game 1", value: "\(round.game.shortName), \(Money.plain(round.centsPerPoint))")
                    }
                    NavigationLink {
                        GameSettingsPage(round: $round, second: true)
                    } label: {
                        LabeledContent("Game 2", value: round.stablefordSides == nil ? "None" : round.stableford.name)
                    }
                }
            } footer: {}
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
            .navigationSubtitle(round.gamesName)
            .sheet(isPresented: $showing) { SettingsView(round: $round) }
    }
}

extension View {
    /// Adds the settings button used on every screen of a round.
    func roundSettings(_ round: Binding<Round>) -> some View {
        modifier(RoundSettingsModifier(round: round))
    }
}
