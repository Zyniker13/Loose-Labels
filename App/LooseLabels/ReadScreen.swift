import LabelsCore
import SwiftUI

/// The first half of a day, or a friend's telegram.
struct ReadScreen: View {
    let slot: Slot
    @Binding var path: [Route]
    @Environment(Store.self) private var store
    @State private var game: ReadGame?
    @State private var isUnreadable = false

    var body: some View {
        Group {
            if game != nil {
                ReadBoard(
                    game: Binding(
                        get: { game! },
                        set: {
                            game = $0
                            store.save($0, as: slot)
                        })
                ) { ending }
            } else if isUnreadable {
                ContentUnavailableView(
                    "This telegram is too vague", systemImage: "envelope.badge.shield.half.filled",
                    description: Text("Its slips fit more than one arrangement. Ask your friend to send it again."))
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
            if case .extra = slot, game?.progress.solved == false {
                Button("New shelf", systemImage: "arrow.clockwise") {
                    path = path.dropLast() + [.read(.extra(store.newShelfToRead()))]
                }
                .accessibilityIdentifier("new-shelf")
            }
        }
        .task(id: slot) { await load() }
    }

    private var title: String {
        switch slot {
        case .day(let day): "No. \(day): Read"
        case .extra: "Practice"
        case .telegram: "Telegram"
        }
    }

    private func load() async {
        guard game == nil else { return }
        let slot = slot
        let puzzle = await Task.detached(priority: .userInitiated) { () -> ReadPuzzle? in
            switch slot {
            case .day(let day): ReadPuzzle(seed: Daily.readSeed(day))
            case .extra(let seed): ReadPuzzle(seed: seed)
            case .telegram(let code): code.puzzle()
            }
        }.value
        if let puzzle {
            game = ReadGame(puzzle, progress: store.progress(read: slot))
        } else {
            isUnreadable = true
        }
    }

    @ViewBuilder private var ending: some View {
        if let game, game.progress.solved {
            Note {
                Label("Every label is home.", systemImage: "checkmark.seal.fill")
                    .font(.headline)
                    .accessibilityIdentifier("solved")
                Text(game.puzzle.shelf.cans.map(\.color.name).joined(separator: ", ") + ".")
                    .font(.system(.body, design: .serif))
                    .fixedSize(horizontal: false, vertical: true)
                Text("The names in full, from Robert Ridgway’s color dictionary of 1912.")
                    .font(.footnote)
                    .foregroundStyle(Look.faintInk)
                switch slot {
                case .day(let day):
                    if store.record(day).words == nil {
                        Button("Now write one") { path = path.dropLast() + [.write(slot)] }
                            .buttonStyle(WideButtonStyle())
                            .accessibilityIdentifier("go-write")
                    } else {
                        ShareLink("Share your day", item: store.record(day).summary(day: day))
                            .buttonStyle(WideButtonStyle())
                    }
                case .extra, .telegram:
                    Button("Write one back") { path = path.dropLast() + [.write(.extra(store.shelfToWrite()))] }
                        .buttonStyle(WideButtonStyle())
                }
            }
        }
    }
}
