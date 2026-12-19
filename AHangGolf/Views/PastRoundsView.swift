import GolfScoring
import MessageUI
import SwiftUI

/// Who pays whom first, as the summary, then each game's details: the part of Final results
/// that is kept after a round.
struct ResultsSections: View {
    let summary: RoundSummary

    var body: some View {
        Section {
            if summary.payments.isEmpty {
                Text("All even").font(.headline)
            }
            ForEach(summary.payments, id: \.self) { payment in
                HStack(spacing: 8) {
                    Text(payment.from).fontWeight(.semibold).lineLimit(1).minimumScaleFactor(0.7)
                    Image(systemName: "arrow.right")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(.secondary)
                    Text(payment.to).fontWeight(.semibold).lineLimit(1).minimumScaleFactor(0.7)
                    Spacer(minLength: 8)
                    Text(Money.plain(payment.cents))
                        .font(.headline)
                        .monospacedDigit()
                        .foregroundStyle(Theme.onLime)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Theme.lime, in: .capsule)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(payment.from) pays \(payment.to) \(Money.plain(payment.cents))")
            }
        } header: {
            Text("Who pays whom").font(.headline).foregroundStyle(Theme.ink).textCase(nil)
        } footer: {
            if summary.secondGame != nil { Text("Both games together. Details below.") }
        }
        Section {
            lines(summary.totals)
        } header: {
            ResultHeader(title: "Game 1: \(summary.game)", moneyTitle: summary.moneyIsEach ? "Money each" : "Money")
                .textCase(nil)
        }
        if let secondGame = summary.secondGame {
            Section {
                lines(summary.secondGameTotals)
            } header: {
                ResultHeader(
                    title: "Game 2: \(secondGame)",
                    moneyTitle: summary.secondGameMoneyIsEach ? "Money each" : "Money"
                )
                .textCase(nil)
            }
        }
        // The same totals as bar charts, last.
        Section {
            chart("Game 1: \(summary.game)", each: summary.moneyIsEach, summary.totals)
            if let secondGame = summary.secondGame {
                chart("Game 2: \(secondGame)", each: summary.secondGameMoneyIsEach, summary.secondGameTotals)
            }
        } header: {
            Text("Charts").font(.headline).foregroundStyle(Theme.ink).textCase(nil)
        }
    }

    private func chart(_ title: String, each: Bool, _ lines: [RoundSummary.Line]) -> some View {
        GameChart(title: title, each: each, rows: lines.map { .init(name: $0.name, points: $0.points, cents: $0.cents) })
            .font(.subheadline)
            .fixedSize(horizontal: false, vertical: true)
            .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }

    private func lines(_ lines: [RoundSummary.Line]) -> some View {
        ForEach(lines, id: \.self) { line in
            ResultRow(title: line.name, points: "\(line.points)", money: Money.signed(line.cents))
        }
    }
}

/// Every ended round, newest first. Swipe left on one to delete it.
struct PastRoundsView: View {
    let store: RoundStore

    var body: some View {
        List {
            Section {
                ForEach(store.history) { summary in
                    NavigationLink(value: Screen.pastRound(summary.id)) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(summary.date.formatted(date: .abbreviated, time: .omitted))
                            Group {
                                Text([summary.game, summary.secondGame].compactMap(\.self).joined(separator: " + "))
                                if let best = summary.totals.first {
                                    Text("\(best.name) \(Money.signed(best.cents))")
                                }
                            }
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        }
                    }
                }
                .onDelete(perform: store.deletePastRounds)
            } footer: {
                if !store.history.isEmpty { Text("Swipe left on a round to delete it.") }
            }
        }
        .listSectionSpacing(.compact)
        .screenFrame("Past rounds")
        .overlay {
            if store.history.isEmpty {
                ContentUnavailableView("No past rounds", systemImage: "list.bullet",
                    description: Text("Rounds appear here when you tap End game on Final results."))
            }
        }
    }
}

/// One past round's Final results, with a button to text them again.
struct PastRoundView: View {
    let summary: RoundSummary
    @State private var composing = false

    var body: some View {
        List {
            if summary.holesCounted < Round.holeCount {
                Section {} footer: {
                    Text("\(summary.holesCounted) of \(Round.holeCount) holes were counted.")
                }
            }
            ResultsSections(summary: summary)
        }
        .listSectionSpacing(.compact)
        .safeAreaInset(edge: .bottom) {
            Group {
                if MFMessageComposeViewController.canSendText() {
                    Button("Text results") { composing = true }
                } else {
                    ShareLink(item: summary.message) { Text("Text results") }
                }
            }
            .buttonStyle(ToggleButtonStyle(isOn: true))
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(Theme.card)
        }
        .screenFrame(summary.date.formatted(date: .abbreviated, time: .omitted))
        .sheet(isPresented: $composing) {
            MessageComposer(recipients: [], message: summary.message)
                .ignoresSafeArea()
        }
    }
}
