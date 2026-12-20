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
            ResultsSections(summary: RoundSummary(round))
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
        .popup(
            "End this round?",
            isPresented: $confirmingEnd,
            message: "These results are kept under Past rounds on the first screen. The golfers, strokes and scores are erased, ready for a new round."
        ) {
            Button("Cancel") { confirmingEnd = false }
                .buttonStyle(ToggleButtonStyle(isOn: false))
            Button("End round") {
                confirmingEnd = false
                end()
            }
            .buttonStyle(ToggleButtonStyle(isOn: false, offText: Theme.loss))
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
        .background(Theme.card)
    }

    /// "Al, Dee" for the golfers with no score on the hole.
    private func missingNames(_ hole: Int) -> String {
        round.golfers.indices
            .filter { round.holes[hole].scores[$0] == nil }
            .map(round.name)
            .joined(separator: ", ")
    }
}

/// Apple's Messages sheet. Also used for past rounds. The user reviews the text and sends it themselves.
struct MessageComposer: UIViewControllerRepresentable {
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
