import LabelsCore
import SwiftUI

/// The nine cans. `labels[position]` is the label on each can, or nil for a bare one.
struct ShelfView: View {
    let shelf: Shelf
    let labels: [Int?]
    var fixed: Set<Int> = []
    var selectedPosition: Int?
    var selectedLabel: Int?
    /// Cans to ring, for a hint or an example.
    var marked: Set<Int> = []
    /// Short cans leave a phone room for the slips.
    var canHeight: CGFloat = 84
    /// Nil makes the shelf a picture rather than a control. A can that may not change is never
    /// disabled here, because the system fades disabled buttons and the paint must keep its color.
    var tap: ((Int) -> Void)?
    var drop: ((Int, Int) -> Bool)?

    @Environment(Store.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: 8) {
            ForEach(0..<3, id: \.self) { row in
                VStack(spacing: 0) {
                    HStack(spacing: 8) {
                        ForEach(row * 3..<row * 3 + 3, id: \.self, content: canButton)
                    }
                    Rectangle().fill(Look.shelf).frame(height: 5)
                }
            }
        }
        .frame(maxWidth: 560)
    }

    @ViewBuilder private func canButton(_ position: Int) -> some View {
        if let tap {
            Button {
                tap(position)
            } label: {
                can(position)
            }
            .buttonStyle(.plain)
            .dropDestination(for: String.self) { items, _ in
                guard let label = items.first.flatMap(LabelDrag.label) else { return false }
                return drop?(label, position) ?? false
            }
            .accessibilityLabel(spoken(position))
            .accessibilityAddTraits(isSelected(position) ? .isSelected : [])
            .accessibilityShowsLargeContentViewer { largeContent(position) }
            .accessibilityIdentifier("can-\(position)")
        } else {
            can(position)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(spoken(position))
                .accessibilityShowsLargeContentViewer { largeContent(position) }
                .accessibilityIdentifier("can-\(position)")
        }
    }

    /// Three cans must fit across a phone, so the text on them stops growing at some point. Holding a can then shows
    /// its label large in the middle of the screen, as the system does for tab bars.
    @ViewBuilder private func largeContent(_ position: Int) -> some View {
        if let label = labels[position] {
            Text("\(shelf.cans[label].label), \(shelf.cans[label].kind.rawValue)")
        } else {
            Text("No label")
        }
    }

    /// Larger text and the color numbers each need a taller can.
    private var height: CGFloat { canHeight + (typeSize > .large ? 18 : 0) + (typeSize > .large ? numbersHeight : 0) }

    /// Room under the label for the color numbers.
    private var numbersHeight: CGFloat { store.showsNumbers ? 13 : 0 }

    private func isSelected(_ position: Int) -> Bool {
        selectedPosition == position || (selectedLabel != nil && labels[position] == selectedLabel)
    }

    private func can(_ position: Int) -> some View {
        let can = shelf.cans[position]
        return VStack(spacing: 0) {
            UnevenRoundedRectangle(topLeadingRadius: 3, topTrailingRadius: 3)
                .fill(Look.metal)
                .frame(height: 7)
            ZStack {
                can.paint
                if let label = labels[position] {
                    LabelCard(
                        can: shelf.cans[label], stacked: true, isSelected: label == selectedLabel,
                        isFixed: fixed.contains(position)
                    )
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .padding(.bottom, numbersHeight)
                } else {
                    RoundedRectangle(cornerRadius: 3)
                        .strokeBorder(
                            can.markColor.opacity(selectedPosition == position ? 1 : 0.6),
                            style: StrokeStyle(lineWidth: selectedPosition == position ? 3 : 1.5, dash: [5, 4])
                        )
                        .padding(.horizontal, 12)
                        .frame(height: 34)
                        .padding(.bottom, numbersHeight)
                }
            }
            .overlay(alignment: .bottom) {
                if store.showsNumbers {
                    Text("L \(can.lightnessNumber)  B \(can.boldnessNumber)")
                        .font(.caption2.monospacedDigit().weight(.semibold))
                        .foregroundStyle(can.markColor)
                        .padding(.bottom, 3)
                }
            }
            .overlay(alignment: .topTrailing) {
                if marked.contains(position) {
                    Image(systemName: "arrow.left.arrow.right.circle.fill")
                        .foregroundStyle(Look.ink, Look.paper)
                        .padding(4)
                }
            }
            Look.metal.frame(height: 4)
        }
        .frame(maxWidth: .infinity, minHeight: height, maxHeight: height)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .contentShape(.rect)
        .overlay {
            if marked.contains(position) {
                RoundedRectangle(cornerRadius: 3).strokeBorder(Look.ink, lineWidth: 3)
            }
        }
    }

    private func spoken(_ position: Int) -> String {
        let row = ["Top", "Middle", "Bottom"][position / 3]
        let column = ["left", "center", "right"][position % 3]
        let label =
            labels[position].map { "labeled \(shelf.cans[$0].label), \(shelf.cans[$0].kind.rawValue)" } ?? "no label"
        let pinned = fixed.contains(position) ? ", fixed by a hint" : ""
        let differs = marked.contains(position) ? ", different from the real shelf" : ""
        return "\(row) \(column) can, \(shelf.cans[position].spokenColor), \(label)\(pinned)\(differs)"
    }
}

/// Labels travel as text while they are dragged.
enum LabelDrag {
    static func text(_ label: Int) -> String { "loose-label:\(label)" }

    static func label(_ text: String) -> Int? {
        guard text.hasPrefix("loose-label:"), let label = Int(text.dropFirst(12)), (0..<9).contains(label) else {
            return nil
        }
        return label
    }
}
