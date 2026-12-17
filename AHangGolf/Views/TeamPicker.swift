import GolfScoring
import SwiftUI

/// A box for each team. Tapping two golfers, or dragging one onto another, swaps their
/// places, so it is always two against two.
struct TeamPicker: View {
    @Binding var round: Round
    /// The first golfer tapped, waiting for the second.
    @State private var selected: Int?
    @State private var drag: GolferDrag?
    /// Where each golfer is on the screen, to find who the dragged one is over.
    @State private var frames: [Int: CGRect] = [:]

    var body: some View {
        Section {
            HStack(spacing: 10) {
                ForEach(round.teams.indices, id: \.self, content: box)
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        } footer: {
            Text(hint)
        }
    }

    private var hint: String {
        guard let selected else { return "To change teams, tap two golfers, or hold one and drag it onto another." }
        return "Now tap who \(round.name(selected)) swaps with."
    }

    private func box(_ team: Int) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Team \(team + 1)")
                .font(.footnote)
                .foregroundStyle(.secondary)
            ForEach(round.teams[team], id: \.self) { golferTile($0, team) }
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 20))
        // Keeps a dragged golfer in front of the other box.
        .zIndex(drag.map { round.teams[team].contains($0.golfer) } == true ? 1 : 0)
    }

    private func golferTile(_ golfer: Int, _ team: Int) -> some View {
        let isDragged = drag?.golfer == golfer
        let isSelected = selected == golfer || isDragged
        let isTarget = drag.flatMap(target) == golfer
        // Not a Button: that also counts the end of a drag as a tap.
        return Text(round.name(golfer))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: 44)
            .foregroundStyle(isSelected ? Color(.systemBackground) : .primary)
            .background(isSelected ? Color.primary : Color(.tertiarySystemFill), in: .rect(cornerRadius: 10))
            .overlay {
                if isTarget { RoundedRectangle(cornerRadius: 10).strokeBorder(.primary, lineWidth: 2) }
            }
            .contentShape(.rect)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: {
                frames[golfer] = $0
            }
            .offset(isDragged ? drag?.translation ?? .zero : .zero)
            .zIndex(isDragged ? 1 : 0)
            .onTapGesture { tap(golfer) }
            .gesture(HoldAndDrag { phase, location in
                dragged(golfer, phase, to: location)
            })
            .accessibilityLabel("\(round.name(golfer)), team \(team + 1)")
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    private func dragged(_ golfer: Int, _ phase: UIGestureRecognizer.State, to location: CGPoint) {
        switch phase {
        case .began:
            selected = nil
            drag = GolferDrag(golfer: golfer, start: location, location: location)
        case .changed:
            drag?.location = location
        case .ended:
            if let drag, let other = target(drag) { swap(golfer, other) }
            drag = nil
        default:
            drag = nil
        }
    }

    /// The golfer whose place the dragged one is closest to, if they are on the other team.
    private func target(_ drag: GolferDrag) -> Int? {
        guard let home = frames[drag.golfer] else { return nil }
        // Measured from the dragged golfer's own place, because iOS reports the finger
        // and the frames from different origins inside a form.
        let x = home.midX + drag.translation.width
        let y = home.midY + drag.translation.height
        func distance(_ golfer: Int) -> CGFloat {
            frames[golfer].map { hypot($0.midX - x, $0.midY - y) } ?? .infinity
        }
        let team = round.teams.first { $0.contains(drag.golfer) } ?? []
        let closest = round.golfers.indices.min { distance($0) < distance($1) }
        return closest.flatMap { team.contains($0) ? nil : $0 }
    }

    private func tap(_ golfer: Int) {
        guard let first = selected else { return selected = golfer }
        if first == golfer {
            selected = nil
        } else if round.teams.contains(where: { $0.contains(first) && $0.contains(golfer) }) {
            // Partners have nothing to swap, so pick this one instead.
            selected = golfer
        } else {
            swap(first, golfer)
        }
    }

    private func swap(_ first: Int, _ second: Int) {
        selected = nil
        withAnimation { round.swapTeams(first, second) }
    }
}

private struct GolferDrag {
    let golfer: Int
    let start: CGPoint
    var location: CGPoint

    var translation: CGSize {
        CGSize(width: location.x - start.x, height: location.y - start.y)
    }
}

/// Follows the finger after a short hold. SwiftUI's own drag gesture would stop the form
/// from scrolling when a swipe starts on a golfer.
private struct HoldAndDrag: UIGestureRecognizerRepresentable {
    let action: (UIGestureRecognizer.State, CGPoint) -> Void

    func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
        let recognizer = UILongPressGestureRecognizer()
        recognizer.minimumPressDuration = 0.2
        return recognizer
    }

    func handleUIGestureRecognizerAction(_ recognizer: UILongPressGestureRecognizer, context: Context) {
        action(recognizer.state, context.converter.location(in: .global))
    }
}
