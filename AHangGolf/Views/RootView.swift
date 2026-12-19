import GolfScoring
import SwiftUI

enum Screen: Hashable {
    case game2
    case golfers
    case hole
    /// One hole opened from a later screen to correct it.
    case fixHole(Int)
    case standings
    case strokeCheck
    case results
    case pastRounds
    case pastRound(UUID)
}

struct RootView: View {
    let store: RoundStore
    @State private var path: [Screen] = []
    @State private var showingLogo = true

    var body: some View {
        NavigationStack(path: $path) {
            GamesView(store: store, path: $path)
                .navigationDestination(for: Screen.self) { screen in
                    if case .game2 = screen {
                        Game2View(store: store, path: $path)
                    } else if case .golfers = screen {
                        SetupView(store: store, path: $path)
                    } else if case .pastRounds = screen {
                        PastRoundsView(store: store)
                    } else if case .pastRound(let id) = screen {
                        if let summary = store.history.first(where: { $0.id == id }) {
                            PastRoundView(summary: summary)
                        }
                    } else if let current = store.round {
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
        .overlay {
            if showingLogo { OpeningLogo().transition(.opacity) }
        }
        .task {
            try? await Task.sleep(for: .seconds(3))
            withAnimation { showingLogo = false }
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
        case .game2, .golfers, .pastRounds, .pastRound:
            EmptyView()
        case .results:
            ResultsView(round: round.wrappedValue) { hole in
                path.append(.fixHole(hole))
            } end: {
                path = []
                store.endRound()
            }
        }
    }

    private var hasProblem: Binding<Bool> {
        Binding { store.problem != nil } set: { if !$0 { store.problem = nil } }
    }
}

/// Covers the first screen when the app starts.
private struct OpeningLogo: View {
    var body: some View {
        Image(.logo)
            .accessibilityLabel("A-HANG Golf Games")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemBackground))
            .ignoresSafeArea()
            .accessibilityAddTraits(.isModal)
    }
}
