import LabelsCore
import SwiftUI

/// The slips of the first half. Tapping one crosses it off, as a reader would with a pencil.
struct SlipList: View {
    let shelf: Shelf
    let slips: [Slip]
    var broken: Set<Slip> = []
    /// Slips the lesson is talking about.
    var pointed: Set<Slip> = []
    @Binding var crossed: Set<Slip>

    var body: some View {
        VStack(spacing: 0) {
            ForEach(slips, id: \.self) { slip in
                if slip != slips.first { Divider().overlay(Look.faintInk.opacity(0.4)) }
                Button {
                    toggle(slip)
                } label: {
                    row(slip)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(spoken(slip))
                .accessibilityHint(crossed.contains(slip) ? "Uncrosses it" : "Crosses it off")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 4)
        .background(Look.paper, in: .rect(cornerRadius: 6))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("slips")
    }

    private func toggle(_ slip: Slip) {
        if crossed.remove(slip) == nil { crossed.insert(slip) }
    }

    private func row(_ slip: Slip) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            if broken.contains(slip) {
                Image(systemName: "xmark.circle.fill").foregroundStyle(Look.warning)
            } else if pointed.contains(slip) {
                Image(systemName: "arrowtriangle.right.fill").foregroundStyle(Color.accentColor)
            }
            Text(shelf.text(slip) + ".")
                .fontWeight(broken.contains(slip) || pointed.contains(slip) ? .semibold : .regular)
                .strikethrough(crossed.contains(slip))
                .foregroundStyle(crossed.contains(slip) ? Look.faintInk : Look.ink)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.vertical, 10)
        .frame(minHeight: 44)
        .contentShape(.rect)
    }

    private func spoken(_ slip: Slip) -> String {
        var text = shelf.text(slip)
        if broken.contains(slip) { text += ". Not true of your shelf" }
        if crossed.contains(slip) { text += ". Crossed off" }
        return text
    }
}

/// The fourteen slips of the second half, each with its price.
struct TelegramPicker: View {
    let puzzle: WritePuzzle
    let choice: Choice
    var isEnabled = true
    var pointed: Set<Int> = []
    let toggle: (Int) -> Void

    var body: some View {
        VStack(spacing: 0) {
            ForEach(puzzle.slips.indices, id: \.self) { index in
                if index > 0 { Divider().overlay(Look.faintInk.opacity(0.4)) }
                Button {
                    toggle(index)
                } label: {
                    row(index)
                }
                .buttonStyle(.plain)
                .disabled(!isEnabled)
                .accessibilityLabel("\(puzzle.shelf.text(puzzle.slips[index])), \(puzzle.words[index]) words")
                .accessibilityAddTraits(choice.contains(index) ? .isSelected : [])
                .accessibilityIdentifier("slip-\(index)")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 4)
        .background(Look.paper, in: .rect(cornerRadius: 6))
    }

    private func row(_ index: Int) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: choice.contains(index) ? "checkmark.square.fill" : "square")
                .foregroundStyle(choice.contains(index) || pointed.contains(index) ? Color.accentColor : Look.faintInk)
            Text(puzzle.shelf.text(puzzle.slips[index]))
                .fontWeight(choice.contains(index) || pointed.contains(index) ? .semibold : .regular)
                .foregroundStyle(Look.ink)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Text("\(puzzle.words[index])")
                .monospacedDigit()
                .foregroundStyle(Look.faintInk)
        }
        .padding(.vertical, 10)
        .frame(minHeight: 44)
        .contentShape(.rect)
    }
}
