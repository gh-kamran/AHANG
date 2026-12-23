import GolfScoring
import SwiftUI

struct HoleView: View {
    @Binding var round: Round
    @Binding var path: [Screen]
    private let fixing: Bool
    /// The hole on screen when fixing; otherwise the round's current hole is used.
    @State private var fixedHole: Int
    /// Shown after the par of a hole is changed, since that resets its scores.
    @State private var parChanged = false
    /// Asked before a press or re-press goes on, since it lasts to the end of the nine.
    @State private var confirmingPress = false
    @State private var confirmingRepress = false

    init(round: Binding<Round>, path: Binding<[Screen]>, fixing hole: Int? = nil) {
        _round = round
        _path = path
        fixing = hole != nil
        _fixedHole = State(initialValue: hole ?? 0)
    }

    private var hole: Int { fixing ? fixedHole : round.currentHole }
    private var isLastHole: Bool { hole == Round.holeCount - 1 }

    var body: some View {
        let points = round.game.rules.points(hole: hole, in: round)
        ScrollView {
            VStack(spacing: 10) {
                HolePicker(round: round, selected: hole, select: show)
                parRow
                VStack(spacing: 0) {
                    // Partners are listed together.
                    let order = round.sides.flatMap(\.self)
                    ForEach(order, id: \.self) { golfer in
                        if golfer != order.first { Divider() }
                        ScoreRow(
                            name: round.name(golfer),
                            points: points?[golfer],
                            net: round.holes[hole].netScore(golfer),
                            par: round.holes[hole].par,
                            maxScore: round.holes[hole].maxScore,
                            score: score(golfer),
                            isDefault: round.holes[hole].scores[golfer] == nil || round.holes[hole].followsPar[golfer],
                            stroke: $round.holes[hole].strokes[golfer]
                        )
                    }
                }
                // Scores wait for the par, so the par shown in grey is always the right one.
                .disabled(!parChosen)
                .opacity(parChosen ? 1 : 0.35)
                if round.game.rules.hasTeams {
                    TeamPoints(round: round, hole: hole, proximity: $round.holes[hole].proximity)
                }
                multiplierControls
            }
            .padding(.horizontal)
            .padding(.top, Theme.topGap)
            .padding(.bottom, 8)
        }
        .safeAreaInset(edge: .bottom) { bottomBar }
        .screenFrame("Hole \(hole + 1)", background: Theme.card)
        .popup(
            "Par changed",
            isPresented: $parChanged,
            message: "You have to re-enter the score because you changed the par for this hole.",
            warning: true
        ) {
            Button("OK") { parChanged = false }
                .buttonStyle(ToggleButtonStyle(isOn: true))
        }
        .popup("Are you sure?", isPresented: $confirmingPress, message: pressMessage("A press")) {
            Button("Cancel") { confirmingPress = false }
                .buttonStyle(ToggleButtonStyle(isOn: false))
            Button("Press") {
                confirmingPress = false
                round.pressNine(from: hole)
            }
            .buttonStyle(ToggleButtonStyle(isOn: true))
        }
        .popup("Are you sure?", isPresented: $confirmingRepress, message: pressMessage("A re-press")) {
            Button("Cancel") { confirmingRepress = false }
                .buttonStyle(ToggleButtonStyle(isOn: false))
            Button("Re-press") {
                confirmingRepress = false
                round.repressNine(from: hole)
            }
            .buttonStyle(ToggleButtonStyle(isOn: true))
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    private func pressMessage(_ kind: String) -> String {
        let last = Round.lastHoleOfNine(hole)
        let holes = hole == last ? "on hole \(hole + 1)" : "from hole \(hole + 1) through hole \(last + 1)"
        return "\(kind) doubles the points \(holes). You can only turn it off on hole \(hole + 1)."
    }

    /// Shows the score after the maximum for the par is applied.
    private func score(_ golfer: Int) -> Binding<Int?> {
        Binding { round.holes[hole].score(golfer) } set: { round.holes[hole].scores[golfer] = $0 }
    }

    private var parChosen: Bool { round.holes[hole].parChosen }

    /// One button for each par. Nothing is picked on a new hole.
    private var parRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text("Par").frame(width: 44, alignment: .leading)
                ForEach(HoleEntry.parRange, id: \.self) { par in
                    let isOn = parChosen && round.holes[hole].par == par
                    Button("\(par)") { choosePar(par) }
                        .buttonStyle(ToggleButtonStyle(isOn: isOn))
                        .accessibilityLabel("Par \(par)")
                        .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
            if !parChosen {
                Text("Choose the par to enter scores.")
                    .font(.footnote)
                    .foregroundStyle(.red)
            }
        }
    }

    /// Changing a par that was already chosen resets the hole's scores, so say so.
    private func choosePar(_ par: Int) {
        let isChange = parChosen && round.holes[hole].par != par
        round.holes[hole].choosePar(par)
        if isChange { parChanged = true }
    }

    /// Four switches; each doubles the points while it is on. A press or re-press stays on to
    /// the end of the nine, and turns off only on the hole where it was made. Re-press waits for
    /// a press, re-roll for a roll.
    private var multiplierControls: some View {
        let rules = round.game.rules
        let reasons = rules.multiplierReasons(hole: hole, in: round)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                MultiplierSwitch(title: "Press", isOn: Binding(
                    get: { round.pressHole(for: hole) != nil },
                    set: { if $0 { confirmingPress = true } else { round.undoPress(on: hole) } }
                ))
                MultiplierSwitch(title: "Re-press", isOn: Binding(
                    get: { round.repressHole(for: hole) != nil },
                    set: { if $0 { confirmingRepress = true } else { round.undoRepress(on: hole) } }
                ))
                    .disabled(round.pressHole(for: hole) == nil)
                MultiplierSwitch(title: "Roll", isOn: $round.holes[hole].roll)
                MultiplierSwitch(title: "Re-roll", isOn: $round.holes[hole].reroll)
                    .disabled(!round.holes[hole].roll)
            }
            Text("Multiplier \(rules.multiplier(hole: hole, in: round))x"
                + (reasons.isEmpty ? "" : ": " + reasons.joined(separator: ", ")))
                .monospacedDigit()
                .font(.footnote)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .frame(minHeight: 28, alignment: .topLeading)
        }
    }

    private var bottomBar: some View {
        VStack(spacing: 8) {
            if !fixing, !isLastHole, round.incompleteHoles.isEmpty {
                Button("Finish round") { path.append(.strokeCheck) }
                    .font(.subheadline)
            }
            HStack(spacing: 8) {
                Button("Standings") {
                    round.holes[hole].fillMissingWithPar()
                    path.append(.standings)
                }
                .buttonStyle(ToggleButtonStyle(isOn: false))
                Button(fixing ? "Save" : isLastHole ? "Save and finish" : "Save and next", action: save)
                    .buttonStyle(ToggleButtonStyle(isOn: true))
                    .disabled(!parChosen)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(Theme.card)
    }

    /// Leaving a hole with its par chosen keeps the par for golfers left alone.
    private func show(_ hole: Int) {
        round.holes[self.hole].fillMissingWithPar()
        if fixing { fixedHole = hole } else { round.currentHole = hole }
    }

    /// Entries are already stored as they are made. Golfers left alone get the par they were
    /// shown, then the screen moves on. Needs the par chosen.
    private func save() {
        round.holes[hole].fillMissingWithPar()
        if fixing {
            path.removeLast()
        } else if isLastHole {
            path.append(.strokeCheck)
        } else {
            round.currentHole += 1
        }
    }
}

private struct MultiplierSwitch: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        Button(title) { isOn.toggle() }
            .buttonStyle(ToggleButtonStyle(isOn: isOn))
            .accessibilityValue(isOn ? "On" : "Off")
            .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

private struct HolePicker: View {
    let round: Round
    let selected: Int
    let select: (Int) -> Void

    var body: some View {
        HoleGrid { hole in
            let isSelected = hole == selected
            let isComplete = round.holes[hole].isComplete
            Button { select(hole) } label: {
                HoleChip(hole: hole, isOn: isSelected, isDimmed: !isComplete)
            }
            .accessibilityLabel("Hole \(hole + 1)\(isComplete ? ", scored" : "")")
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        }
    }
}

/// Proximity in one row, partners side by side, and what each team won on the hole.
private struct TeamPoints: View {
    let round: Round
    let hole: Int
    @Binding var proximity: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Proximity").font(.footnote).foregroundStyle(.secondary)
            HStack(spacing: 6) {
                ForEach(round.sides.flatMap(\.self), id: \.self, content: golferButton)
            }
            if let awards = TeamScotchGame().awards(hole: hole, in: round) {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(round.sides.indices, id: \.self) { side in
                        Text("\(round.name(side: round.sides[side])): \(summary(awards[side]))")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Tapping the chosen golfer again clears it.
    private func golferButton(_ golfer: Int) -> some View {
        let isOn = proximity == golfer
        return Button(round.name(golfer)) { proximity = isOn ? nil : golfer }
            .buttonStyle(ToggleButtonStyle(isOn: isOn))
            .accessibilityLabel("Proximity for \(round.name(golfer))")
            .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func summary(_ awards: [TeamScotchGame.Award]) -> String {
        if TeamScotchGame.isUmbrella(awards) { return "umbrella" }
        return awards.isEmpty ? "nothing" : awards.map(\.rawValue).joined(separator: ", ")
    }
}

private struct ScoreRow: View {
    let name: String
    let points: Int?
    let net: Int?
    let par: Int
    let maxScore: Int
    @Binding var score: Int?
    /// No score entered yet: the par is shown in grey, and saving the hole keeps it.
    let isDefault: Bool
    @Binding var stroke: Bool

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 1) {
                Text(name).lineLimit(1)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button("Stroke") { stroke.toggle() }
                .buttonStyle(ToggleButtonStyle(isOn: stroke, fillsWidth: false))
                .accessibilityLabel("Stroke for \(name)")
                .accessibilityAddTraits(stroke ? .isSelected : [])

            HStack(spacing: 2) {
                stepButton("minus", "Lower score for \(name)", by: -1)
                Menu {
                    Picker("Score", selection: shownScore) {
                        Text("No score").tag(Int?.none)
                        ForEach(1...maxScore, id: \.self) { Text("\($0)").tag(Int?.some($0)) }
                    }
                } label: {
                    Text("\(score ?? par)")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(isDefault ? .secondary : Theme.ink)
                        .monospacedDigit()
                        .frame(width: 36, height: 36)
                        .contentShape(.rect)
                }
                .tint(.primary)
                .accessibilityLabel("Score for \(name)")
                .accessibilityValue(score.map(String.init) ?? "par \(par), not saved yet")
                stepButton("plus", "Raise score for \(name)", by: 1)
            }
            .padding(4)
            .background(Theme.pill, in: .capsule)
        }
        .padding(.vertical, 4)
    }

    /// The menu starts on the par shown.
    private var shownScore: Binding<Int?> {
        Binding { score ?? par } set: { score = $0 }
    }

    private var detail: String {
        guard let net else { return "Par unless changed" }
        let netText = stroke ? "Net \(net)" : nil
        let pointsText = points.map(pointsText)
        let parts = [netText, pointsText].compactMap { $0 }
        return parts.isEmpty ? "Waiting for others" : parts.joined(separator: ", ")
    }

    /// Starts from the par shown when nothing has been entered.
    private func stepButton(_ icon: String, _ label: String, by change: Int) -> some View {
        Button {
            score = min(max((score ?? par) + change, 1), maxScore)
        } label: {
            Image(systemName: icon)
                .font(.subheadline.weight(.bold))
                .frame(width: 36, height: 36)
                .background(Theme.card, in: .circle)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .foregroundStyle(Theme.ink)
        .accessibilityLabel(label)
    }
}
