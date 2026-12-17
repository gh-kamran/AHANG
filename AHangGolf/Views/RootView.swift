import GolfScoring
import SwiftUI

enum Screen: Hashable {
    case hole
    /// One hole opened from a later screen to correct it.
    case fixHole(Int)
    case standings
    case strokeCheck
    case results
}

struct RootView: View {
    let store: RoundStore
    @State private var path: [Screen] = []

    var body: some View {
        NavigationStack(path: $path) {
            SetupView(store: store, path: $path)
                .navigationDestination(for: Screen.self) { screen in
                    if let current = store.round {
                        // Falls back to the last round, so erasing it can't crash a closing screen.
                        let round = Binding {
                            store.round ?? current
                        } set: {
                            if store.round != nil { store.round = $0 }
                        }
                        destination(screen, round)
                            .roundSettings(round)
                    }
                }
        }
        .alert("Saved round", isPresented: hasProblem) {
            Button("OK") {}
        } message: {
            Text(store.problem ?? "")
        }
    }

    @ViewBuilder
    private func destination(_ screen: Screen, _ round: Binding<Round>) -> some View {
        switch screen {
        case .hole: HoleView(round: round, path: $path)
        case .fixHole(let hole): HoleView(round: round, path: $path, fixing: hole)
        case .standings: StandingsView(round: round.wrappedValue)
        case .strokeCheck: StrokeCheckView(round: round, path: $path)
        case .results: ResultsView(round: round.wrappedValue)
        }
    }

    private var hasProblem: Binding<Bool> {
        Binding { store.problem != nil } set: { if !$0 { store.problem = nil } }
    }
}
