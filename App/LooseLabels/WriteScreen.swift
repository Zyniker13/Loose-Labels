import LabelsCore
import SwiftUI

/// The second half of a day, or a shelf made for a friend.
struct WriteScreen: View {
    let slot: Slot
    @Binding var path: [Route]
    @Environment(Store.self) private var store
    @State private var game: WriteGame?

    var body: some View {
        Group {
            if game != nil {
                WriteBoard(
                    game: Binding(
                        get: { game! },
                        set: {
                            game = $0
                            store.save($0, as: slot)
                        })
                ) { ending }
            } else {
                ProgressView("Stocking the shelf").controlSize(.large)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Look.wall)
        .navigationTitle(title)
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            if case .extra = slot, game?.progress.finished == false {
                Button("New shelf", systemImage: "arrow.clockwise") {
                    path = path.dropLast() + [.write(.extra(store.newShelfToWrite()))]
                }
                .accessibilityIdentifier("new-shelf")
            }
        }
        .task(id: slot) { await load() }
    }

    private var title: String {
        if case .day(let day) = slot { "No. \(day): Write" } else { "Write to a Friend" }
    }

    private func load() async {
        guard game == nil else { return }
        let seed: UInt32 =
            switch slot {
            case .day(let day): Daily.writeSeed(day)
            case .extra(let seed): seed
            case .telegram(let code): code.seed
            }
        let puzzle = await Task.detached(priority: .userInitiated) { WritePuzzle(seed: seed) }.value
        game = WriteGame(puzzle, progress: store.progress(write: slot))
    }

    @ViewBuilder private var ending: some View {
        if let game, game.progress.finished, let best = game.progress.best {
            let code = TelegramCode(seed: game.puzzle.seed, choice: best)
            Note {
                Text("Send it to a friend").font(.headline)
                Text(code.text)
                    .font(.title3.monospaced().weight(.semibold))
                    .textSelection(.enabled)
                    .accessibilityIdentifier("code")
                Text(
                    slot.isDaily
                        ? "They get this shelf with its labels off and your slips. If they have already written today’s telegram, they have seen the answer."
                        : "They get this shelf with its labels off and your slips."
                )
                .font(.footnote)
                .foregroundStyle(Look.faintInk)
                .fixedSize(horizontal: false, vertical: true)
                ShareLink(
                    "Send the telegram",
                    item:
                        "A telegram for you in Loose Labels, \(game.words) words: \(code.text)\nlooselabels://telegram/\(code.text)"
                )
                .buttonStyle(WideButtonStyle())
                if case .day(let day) = slot {
                    if store.record(day).checks == nil {
                        Button("Read today’s slips") { path = path.dropLast() + [.read(slot)] }
                            .buttonStyle(WideButtonStyle(isProminent: false, isOnPaper: true))
                    } else {
                        ShareLink("Share your day", item: store.record(day).summary(day: day))
                            .buttonStyle(WideButtonStyle(isProminent: false, isOnPaper: true))
                    }
                }
            }
        }
    }
}

extension Slot {
    var isDaily: Bool { if case .day = self { true } else { false } }
    var isExtra: Bool { if case .extra = self { true } else { false } }
}
