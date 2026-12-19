import GolfScoring
import MessageUI
import SwiftUI

struct ResultsView: View {
    let round: Round
    /// Opens a hole to put in its missing scores.
    let fix: (Int) -> Void
    /// Clears the round and goes back to the first screen.
    let end: () -> Void
    @State private var composing = false
    @State private var confirmingEnd = false

    var body: some View {
        let board = Scoreboard(round)
        List {
            if !round.incompleteHoles.isEmpty {
                Section {
                    ForEach(round.incompleteHoles, id: \.self) { hole in
                        Button { fix(hole) } label: {
                            LabeledContent("Hole \(hole + 1)", value: missingNames(hole))
                                .foregroundStyle(.red)
                        }
                        .tint(.red)
                        .accessibilityHint("Opens the hole to enter the missing scores.")
                    }
                } header: {
                    Text("Missing scores").foregroundStyle(.red)
                } footer: {
                    Text("These holes aren't counted until every score is in. Tap one to fix it.")
                }
            }
            Section {
                TotalsTable(round: round, board: board)
            } header: {
                ResultHeader(
                    title: "Game 1: \(round.game.rules.name)",
                    moneyTitle: round.game.rules.hasTeams ? "Money each" : "Money"
                ).textCase(nil)
            }
            if let stableford = board.stableford {
                Section {
                    StablefordTable(round: round, result: stableford)
                } header: {
                    ResultHeader(
                        title: "Game 2: \(round.stableford.name)",
                        moneyTitle: stableford.sides.count == 2 ? "Money each" : "Money"
                    ).textCase(nil)
                }
            }
            Section {
                if board.payments.isEmpty {
                    Text("All even")
                }
                ForEach(board.payments, id: \.self) { payment in
                    LabeledContent(
                        "\(round.name(payment.from)) pays \(round.name(payment.to))",
                        value: Money.plain(payment.cents)
                    )
                    .monospacedDigit()
                }
            } header: {
                Text("Who pays whom")
            } footer: {
                if board.stableford != nil { Text("Both games together.") }
            }
        }
        .listSectionSpacing(.compact)
        .safeAreaInset(edge: .bottom) { bottomBar }
        .screenFrame("Final results")
        .sheet(isPresented: $composing) {
            MessageComposer(
                recipients: ResultsMessage.recipients(for: round),
                message: ResultsMessage.text(for: round)
            )
            .ignoresSafeArea()
        }
        .alert("End this round?", isPresented: $confirmingEnd) {
            Button("End round", role: .destructive, action: end)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This erases the golfers, strokes and every score, ready for a new round. Text the results first if you want to keep them.")
        }
    }

    private var bottomBar: some View {
        HStack(spacing: 8) {
            Button("End game") { confirmingEnd = true }
                .buttonStyle(ToggleButtonStyle(isOn: false))
            if MFMessageComposeViewController.canSendText() {
                Button("Text results") { composing = true }
                    .buttonStyle(ToggleButtonStyle(isOn: true))
            } else {
                ShareLink(item: ResultsMessage.text(for: round)) { Text("Text results") }
                    .buttonStyle(ToggleButtonStyle(isOn: true))
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        // White, like the hole screen, so the grey End game button stands out.
        .background(Color(.systemBackground))
    }

    /// "Al, Dee" for the golfers with no score on the hole.
    private func missingNames(_ hole: Int) -> String {
        round.golfers.indices
            .filter { round.holes[hole].scores[$0] == nil }
            .map(round.name)
            .joined(separator: ", ")
    }
}

/// Apple's Messages sheet. The user reviews the text and sends it themselves.
private struct MessageComposer: UIViewControllerRepresentable {
    let recipients: [String]
    let message: String
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> MFMessageComposeViewController {
        let controller = MFMessageComposeViewController()
        controller.recipients = recipients
        controller.body = message
        controller.messageComposeDelegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: MFMessageComposeViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator { dismiss() }
    }

    final class Coordinator: NSObject, MFMessageComposeViewControllerDelegate {
        private let finish: () -> Void

        init(finish: @escaping () -> Void) {
            self.finish = finish
        }

        func messageComposeViewController(
            _ controller: MFMessageComposeViewController,
            didFinishWith result: MessageComposeResult
        ) {
            finish()
        }
    }
}
