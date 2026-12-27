import LabelsCore
import SwiftUI

/// The playing surface of the first half: cans, loose labels, and slips.
struct ReadBoard<Footer: View>: View {
    @Binding var game: ReadGame
    /// The lesson allows one move at a time.
    var guide: Tutorial.Step?
    var message: String?
    @ViewBuilder let footer: Footer

    @State private var selection: Selection?
    @State private var crossed: Set<Slip> = []
    @State private var broken: Set<Slip> = []
    @State private var verdict: ReadGame.Verdict?
    @State private var bumps = 0
    @State private var refusals = 0
    @Environment(\.dynamicTypeSize) private var typeSize

    enum Selection: Equatable {
        case label(Int)
        case can(Int)
    }

    var body: some View {
        GeometryReader { space in
            let isWide = space.size.width > 700 && !typeSize.isAccessibilitySize
            if isWide {
                HStack(alignment: .top, spacing: 24) {
                    ScrollView {
                        VStack(spacing: 16) {
                            notesAbove
                            shelf(canHeight: Look.canHeight(in: space.size.height))
                            notes
                        }
                    }
                    ScrollView {
                        if space.size.width > 1000 {
                            HStack(alignment: .top, spacing: 24) {
                                tray(columns: 1).frame(width: 190)
                                VStack(spacing: 16) {
                                    slips
                                    controls
                                }
                            }
                        } else {
                            VStack(spacing: 16) {
                                tray(columns: 2)
                                slips
                                controls
                            }
                        }
                    }
                    .frame(maxWidth: space.size.width > 1000 ? 560 : 340)
                }
                .padding(20)
                .frame(maxWidth: 1240)
                .frame(maxWidth: .infinity)
            } else {
                ScrollView {
                    VStack(spacing: 14) {
                        notesAbove
                        shelf(canHeight: 84)
                        if !game.progress.solved { tray(columns: typeSize.isAccessibilitySize ? 1 : 3) }
                        notes
                        slips
                        controls
                    }
                    .padding(.horizontal, 14)
                    .padding(.bottom, 24)
                }
            }
        }
        .background(Look.wall)
        .sensoryFeedback(.impact(weight: .light), trigger: bumps)
        .sensoryFeedback(.error, trigger: refusals)
        .sensoryFeedback(.success, trigger: game.progress.solved) { _, solved in solved }
    }

    // MARK: Pieces

    private func shelf(canHeight: CGFloat) -> some View {
        let tap: ((Int) -> Void)? = game.progress.solved ? nil : { tapCan($0) }
        return ShelfView(
            shelf: game.puzzle.shelf, labels: game.progress.labels, fixed: game.progress.fixed,
            selectedPosition: selectedCan, selectedLabel: selectedLabel,
            canHeight: canHeight, tap: tap,
            drop: { label, position in place(label, at: position) })
    }

    @ViewBuilder private func tray(columns: Int) -> some View {
        let waiting = game.puzzle.shelf.labelsInAlphabeticalOrder.filter { game.position(of: $0) == nil }
        if waiting.isEmpty {
            if !game.progress.solved && guide == nil {
                Button("Check", action: check)
                    .buttonStyle(WideButtonStyle())
                    .accessibilityIdentifier("check")
            }
        } else {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: columns), spacing: 8) {
                ForEach(waiting, id: \.self) { label in
                    let can = game.puzzle.shelf.cans[label]
                    Button {
                        tapLabel(label)
                    } label: {
                        LabelCard(can: can, stacked: columns == 3, isSelected: selectedLabel == label)
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .draggable(LabelDrag.text(label)) { LabelCard(can: can).frame(width: 150) }
                    .accessibilityLabel("\(can.label), \(can.kind.rawValue)")
                    .accessibilityAddTraits(selectedLabel == label ? .isSelected : [])
                    .accessibilityHint("Then choose a can")
                    .accessibilityIdentifier("label-\(can.label)")
                }
            }
        }
    }

    private var slips: some View {
        SlipList(
            shelf: game.puzzle.shelf, slips: game.puzzle.slips, broken: broken,
            pointed: Set((guide?.slips ?? []).map { game.puzzle.slips[$0] }), crossed: $crossed)
    }

    /// The lesson's words come first, so they are never below the fold.
    @ViewBuilder private var notesAbove: some View {
        if let message {
            Note { Text(message).fixedSize(horizontal: false, vertical: true) }
                .accessibilityIdentifier("lesson")
        }
    }

    @ViewBuilder private var notes: some View {
        if case .wrong(let slips) = verdict {
            Note {
                Label(
                    slips.count == 1 ? "One slip is not true yet." : "\(slips.count) slips are not true yet.",
                    systemImage: "xmark.circle.fill"
                )
                .font(.headline)
                Text("They are marked in the list.")
            }
            .accessibilityIdentifier("wrong")
        }
        footer
    }

    @ViewBuilder private var controls: some View {
        if !game.progress.solved && guide == nil && message == nil {
            HStack(spacing: 10) {
                Button("Hint", systemImage: "lightbulb", action: hint)
                    .accessibilityHint("Puts one right label on for good")
                Button("Clear", systemImage: "arrow.uturn.backward") {
                    game.clear()
                    changed()
                }
                .disabled(!game.hasPlaced)
            }
            .buttonStyle(WideButtonStyle(isProminent: false))
        }
    }

    // MARK: Moves

    private var selectedLabel: Int? {
        if case .label(let label) = selection { label } else { nil }
    }

    private var selectedCan: Int? {
        if case .can(let position) = selection { position } else { nil }
    }

    private func tapLabel(_ label: Int) {
        if let selectedCan {
            place(label, at: selectedCan)
        } else {
            selection = selectedLabel == label ? nil : .label(label)
            bumps += 1
        }
    }

    private func tapCan(_ position: Int) {
        guard game.canMove(position) else {
            refusals += 1
            return
        }
        if let label = selectedLabel {
            if game.position(of: label) == position {
                // A second tap on a placed label takes it off.
                if guide == nil, game.lift(from: position) { changed() }
            } else {
                place(label, at: position)
            }
        } else if let label = game.progress.labels[position] {
            selection = .label(label)
            bumps += 1
        } else {
            selection = selectedCan == position ? nil : .can(position)
            bumps += 1
        }
    }

    @discardableResult
    private func place(_ label: Int, at position: Int) -> Bool {
        if let guide, guide.label != label || position != label {
            selection = nil
            refusals += 1
            return false
        }
        guard game.place(label, at: position) else { return false }
        changed()
        return true
    }

    private func hint() {
        guard game.hint() != nil else { return }
        changed()
        // The ninth label can arrive by hint, and then there is nothing left to decide.
        if game.isFull && game.progress.hints == Arrangements.size { check() }
    }

    private func changed() {
        selection = nil
        verdict = nil
        broken = []
        bumps += 1
    }

    private func check() {
        selection = nil
        let result = game.check()
        verdict = result
        if case .wrong(let slips) = result {
            broken = Set(slips)
            refusals += 1
            AccessibilityNotification.Announcement("\(slips.count) slips are not true yet").post()
        } else {
            broken = []
            AccessibilityNotification.Announcement("Every label is home").post()
        }
    }
}
