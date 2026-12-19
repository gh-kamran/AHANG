import GolfScoring
import SwiftUI

/// Compares strokes marked during the round with strokes entered at setup.
struct StrokeCheckView: View {
    @Binding var round: Round
    @Binding var path: [Screen]

    var body: some View {
        List {
            if !round.incompleteHoles.isEmpty {
                Section("Holes missing a score (not counted)") {
                    HoleGrid { hole in
                        let missing = !round.holes[hole].isComplete
                        Button { path.append(.fixHole(hole)) } label: {
                            HoleChip(hole: hole, isOn: missing)
                        }
                        .accessibilityLabel("Hole \(hole + 1)\(missing ? ", missing a score" : "")")
                    }
                }
            }
            ForEach(round.golfers.indices, id: \.self) { golfer in
                Section {
                    golferCheck(golfer)
                }
            }
            Section {} footer: {
                Text("Tap a hole number to mark or clear a stroke there.")
            }
        }
        .listSectionSpacing(.compact)
        .safeAreaInset(edge: .bottom) {
            Button("Final results") { path.append(.results) }
                .buttonStyle(ToggleButtonStyle(isOn: true))
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(Theme.page)
        }
        .screenFrame("Stroke check")
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    private func golferCheck(_ golfer: Int) -> some View {
        let marked = round.markedStrokeHoles(golfer)
        let matches = round.strokesMatch(golfer)
        let holes = marked.isEmpty
            ? "" : " on \(marked.map { "\($0 + 1)" }.joined(separator: ", "))"
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(round.name(golfer)).lineLimit(1)
                Spacer()
                Text("Setup \(round.golfers[golfer].strokes)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                let strokes = round.golfers[golfer].strokes
                PillStepper(
                    label: "setup strokes for \(round.name(golfer))",
                    decrement: strokes > 0 ? { round.golfers[golfer].strokes -= 1 } : nil,
                    increment: strokes < Round.holeCount ? { round.golfers[golfer].strokes += 1 } : nil
                )
            }
            Text("\(matches ? "Matches" : "Doesn't match"): marked \(marked.count)\(holes)")
                .font(.footnote)
                .foregroundStyle(matches ? Color.secondary : .red)
            HoleGrid { hole in
                let isMarked = round.holes[hole].strokes[golfer]
                Button { round.holes[hole].strokes[golfer].toggle() } label: {
                    HoleChip(hole: hole, isOn: isMarked)
                }
                .accessibilityLabel("Stroke for \(round.name(golfer)) on hole \(hole + 1)")
                .accessibilityAddTraits(isMarked ? .isSelected : [])
            }
        }
    }
}
