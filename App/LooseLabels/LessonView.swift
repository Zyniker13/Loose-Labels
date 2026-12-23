import LabelsCore
import SwiftUI

/// The first-run lesson. It plays both halves on one small, easy shelf, and there is no way
/// past it but through it.
struct LessonView: View {
    let done: () -> Void
    @State private var part = Part.welcome
    @State private var read = ReadGame(Tutorial.read)
    @State private var write = WriteGame(Tutorial.write)

    enum Part { case welcome, read, write }

    var body: some View {
        Group {
            switch part {
            case .welcome: welcome
            case .read: ReadBoard(game: $read, guide: step, message: readMessage) { readEnding }
            case .write:
                WriteBoard(game: $write, pointed: pointed, allowed: allowed, message: writeMessage) { writeEnding }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Look.wall)
        .navigationTitle("How to Play")
    }

    private var welcome: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("Loose Labels")
                    .font(.system(.largeTitle, design: .serif, weight: .bold))
                    .foregroundStyle(Look.ink)
                ShelfView(shelf: Tutorial.shelf, labels: Array(repeating: nil, count: 9))
                    .frame(maxWidth: 420)
                Text("The labels have fallen off the paint cans. A few slips of paper say what went where.")
                    .font(.title3)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Look.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Learn on an easy shelf") { part = .read }
                    .buttonStyle(WideButtonStyle())
                    .accessibilityIdentifier("begin")
            }
            .frame(maxWidth: 520)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: Reading

    /// The first guided label that is not on its can yet.
    private var step: Tutorial.Step? { Tutorial.steps.first { read.position(of: $0.label) != $0.label } }

    private var readMessage: String? {
        if read.progress.solved { return nil }
        return step?.text ?? Tutorial.finishText
    }

    @ViewBuilder private var readEnding: some View {
        if read.progress.solved {
            Note {
                Label("Every label is home.", systemImage: "checkmark.seal.fill").font(.headline)
                Text("That is the first half of every day. In the second half, you write the slips.")
                    .fixedSize(horizontal: false, vertical: true)
                Button("Write a telegram") { part = .write }
                    .buttonStyle(WideButtonStyle())
                    .accessibilityIdentifier("lesson-write")
            }
        }
    }

    // MARK: Writing

    private var best: Set<Int> { Set(write.puzzle.bestChoice.indices) }
    private var chosen: Set<Int> { Set(write.progress.choice.indices) }
    private var first: Int { write.puzzle.bestChoice.indices[0] }

    /// First one slip, to see a telegram fail, and then the rest of the shortest one.
    private var allowed: Set<Int> { write.progress.tests == 0 ? [first] : best }
    private var pointed: Set<Int> { allowed.subtracting(chosen) }

    private var writeMessage: String? {
        if write.progress.finished { return nil }
        if write.progress.tests == 0 {
            return chosen.isEmpty
                ? "Now you know every label, and a stranger does not. Send them true slips. You pay by the word: "
                    + "the number beside each slip. Choose the marked slip."
                : "Is one slip enough? Tap Try It on a Stranger."
        }
        return pointed.isEmpty
            ? "Now try it again."
            : "One slip leaves too many ways to label the shelf. Choose the other marked slips. "
                + "In a real puzzle you find the cheapest set yourself."
    }

    @ViewBuilder private var writeEnding: some View {
        if write.progress.finished {
            Note {
                Text("That is the whole game: a new shelf to read and a new one to write, every day.")
                    .fixedSize(horizontal: false, vertical: true)
                Button("Start playing", action: done)
                    .buttonStyle(WideButtonStyle())
                    .accessibilityIdentifier("lesson-done")
            }
        }
    }
}
