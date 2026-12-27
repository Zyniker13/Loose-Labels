import LabelsCore
import SwiftUI

/// The playing surface of the second half: a labeled shelf and slips to buy.
struct WriteBoard<Footer: View>: View {
    @Binding var game: WriteGame
    /// The lesson points at the slips to choose.
    var pointed: Set<Int> = []
    /// Slips the lesson lets the player choose, or nil for all of them.
    var allowed: Set<Int>?
    var message: String?
    @ViewBuilder let footer: Footer

    @State private var verdict: WriteGame.Verdict?
    @State private var showsCheapest = false
    @State private var bumps = 0
    @State private var refusals = 0
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        GeometryReader { space in
            if space.size.width > 700 && !typeSize.isAccessibilitySize {
                HStack(alignment: .top, spacing: 24) {
                    ScrollView {
                        VStack(spacing: 16) {
                            lesson
                            shelf(canHeight: Look.canHeight(in: space.size.height))
                            notes
                        }
                    }
                    ScrollView { picker }
                        .frame(maxWidth: 460)
                }
                .padding(20)
                .frame(maxWidth: 1160)
                .frame(maxWidth: .infinity)
            } else {
                ScrollViewReader { scroll in
                    ScrollView {
                        VStack(spacing: 14) {
                            lesson.id("top")
                            shelf(canHeight: 84)
                            notes
                            picker
                        }
                        .padding(.horizontal, 14)
                        .padding(.bottom, 16)
                    }
                    // Only a trial moves the page. Choosing slips must leave the list under the player's finger.
                    .onChange(of: game.progress.tests) { withAnimation { scroll.scrollTo("top", anchor: .top) } }
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { if !game.progress.finished { counter } }
        .background(Look.wall)
        .sensoryFeedback(.selection, trigger: bumps)
        .sensoryFeedback(.error, trigger: refusals)
        .sensoryFeedback(.success, trigger: game.progress.finished) { _, finished in finished }
    }

    // MARK: Pieces

    private func shelf(canHeight: CGFloat) -> some View {
        let real = Array(0..<Arrangements.size)
        let shown = example ?? real
        return ShelfView(
            shelf: game.puzzle.shelf, labels: shown, marked: Set(real.filter { shown[$0] != $0 }),
            canHeight: canHeight)
    }

    private var example: [Int]? {
        if case .vague(_, let example) = verdict { example } else { nil }
    }

    @ViewBuilder private var lesson: some View {
        VStack(spacing: 0) {
            if let message {
                Note { Text(message).fixedSize(horizontal: false, vertical: true) }
                    .accessibilityIdentifier("lesson")
            }
        }
    }

    @ViewBuilder private var notes: some View {
        switch verdict {
        case .vague(let others, _):
            Note {
                Label("Too vague", systemImage: "arrow.left.arrow.right.circle.fill")
                    .font(.headline)
                    .accessibilityIdentifier("vague")
                Text(
                    others == 1
                        ? "A stranger could label the shelf this way instead. That telegram fits both."
                        : "A stranger could label the shelf this way instead. That telegram fits \(others.formatted()) wrong arrangements in all."
                )
                .fixedSize(horizontal: false, vertical: true)
                Button("Show the real shelf") { verdict = nil }
                    .buttonStyle(WideButtonStyle(isProminent: false, isOnPaper: true))
            }
        case .clear(let over) where !game.progress.finished:
            Note {
                Label("Clear", systemImage: "checkmark.circle.fill")
                    .font(.headline)
                    .accessibilityIdentifier("clear")
                Text("A stranger would get every label right. That telegram is \(count(over, "word")) over the fewest possible.")
                    .fixedSize(horizontal: false, vertical: true)
            }
        default: EmptyView()
        }
        if !game.progress.finished && message == nil, let best = game.bestWords {
            Button("Stop at \(count(best, "word"))") {
                game.settle()
                verdict = nil
            }
            .buttonStyle(WideButtonStyle(isProminent: false))
        }
        if game.progress.finished {
            Note {
                Label(
                    game.words == game.puzzle.par ? "The fewest words possible" : "Sent",
                    systemImage: "checkmark.seal.fill"
                )
                .font(.headline)
                .accessibilityIdentifier("sent")
                Text(
                    game.words == game.puzzle.par
                        ? "\(count(game.words, "word")), and no clear telegram is shorter."
                        : "Your telegram took \(count(game.words, "word")). The shortest takes \(game.puzzle.par).")
                if game.words > game.puzzle.par {
                    Toggle("Show the shortest", isOn: $showsCheapest)
                }
            }
        }
        footer
    }

    private var picker: some View {
        TelegramPicker(
            puzzle: game.puzzle, choice: showsCheapest ? game.puzzle.bestChoice : game.progress.choice,
            isEnabled: !game.progress.finished, pointed: pointed
        ) { index in
            if let allowed, !allowed.contains(index) {
                refusals += 1
                return
            }
            // The last answer stays up while the player looks for slips that rule it out.
            game.toggle(index)
            bumps += 1
        }
    }

    private var counter: some View {
        // Beside each other, very large words and the button would each break into slivers.
        let layout =
            typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 16))
        return layout {
            VStack(alignment: .leading, spacing: 0) {
                Text(count(game.words, "word"))
                    .font(.title3.weight(.bold).monospacedDigit())
                    .accessibilityIdentifier("words")
                Text("Fewest possible: \(game.puzzle.par)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(Look.faintInk)
            }
            .foregroundStyle(Look.ink)
            if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
            Button("Try it on a stranger", action: test)
                .buttonStyle(WideButtonStyle())
                .frame(maxWidth: typeSize.isAccessibilitySize ? .infinity : 230)
                .disabled(game.progress.choice.isEmpty)
                .accessibilityIdentifier("test")
        }
        // The bar stays on screen, so it stops growing while the slips still have room above it.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Look.paper)
    }

    private func test() {
        let result = game.test()
        verdict = result
        switch result {
        case .vague(let others, _):
            refusals += 1
            AccessibilityNotification.Announcement("Too vague. It fits \(others) wrong arrangements").post()
        case .clear(let over): AccessibilityNotification.Announcement("Clear, \(over) words over the fewest").post()
        case .empty: break
        }
    }

    private func count(_ number: Int, _ noun: String) -> String { number == 1 ? "1 \(noun)" : "\(number) \(noun)s" }
}
