import GolfScoring
import MessageUI
import SwiftUI

struct ResultsView: View {
    let round: Round
    @State private var composing = false

    var body: some View {
        let board = Scoreboard(round)
        List {
            Section {
                TotalsTable(round: round, board: board)
            } header: {
                ResultHeader(title: "Totals", moneyTitle: round.game.rules.hasTeams ? "Money each" : "Money").textCase(nil)
            } footer: {
                if board.holesCounted < Round.holeCount {
                    Text("Only \(board.holesCounted) of \(Round.holeCount) holes are counted. The rest are missing a score.")
                }
            }
            if let stableford = board.stableford {
                Section {
                    StablefordTable(round: round, result: stableford)
                } header: {
                    ResultHeader(
                        title: round.stableford.name,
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
            Section {
                if MFMessageComposeViewController.canSendText() {
                    Button("Text results") { composing = true }
                } else {
                    ShareLink("Text results", item: ResultsMessage.text(for: round))
                }
            }
        }
        .listSectionSpacing(.compact)
        .screenFrame("Final results")
        .sheet(isPresented: $composing) {
            MessageComposer(
                recipients: ResultsMessage.recipients(for: round),
                message: ResultsMessage.text(for: round)
            )
            .ignoresSafeArea()
        }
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
