import Foundation
import LabelsCore
import Testing

@testable import LooseLabels

@MainActor
@Suite struct StoreTests {
    private let file = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString)/progress.json")

    @Test func progressComesBackAfterARestart() throws {
        let store = Store(file: file)
        store.finishLesson()
        store.showsNumbers = true
        let slots: [Slot] = [.day(3), .extra(9), .telegram(TelegramCode(seed: 4, choice: Choice(bits: 7)))]
        for slot in slots {
            var game = ReadGame(Tutorial.read)
            game.place(2, at: 5)
            store.save(game, as: slot)
        }
        let again = Store(file: file)
        #expect(again.saved == store.saved)
        #expect(again.lessonDone && again.showsNumbers)
        for slot in slots { #expect(again.progress(read: slot).labels[5] == 2) }
    }

    @Test func onlyAFinishedDayIsRecorded() {
        let store = Store(launch: LaunchOptions(["--fresh", "--day", "8"]))
        #expect(store.today == 8)
        var read = ReadGame(Tutorial.read)
        store.save(read, as: .day(8))
        #expect(store.record(8).checks == nil)
        for label in 0..<9 { read.place(label, at: label) }
        _ = read.check()
        store.save(read, as: .extra(1))
        #expect(store.saved.records.isEmpty)
        store.save(read, as: .day(8))
        #expect(store.record(8).checks == 1 && store.streak == 0)

        var write = WriteGame(Tutorial.write)
        for index in write.puzzle.bestChoice.indices { write.toggle(index) }
        store.save(write, as: .day(8))
        #expect(store.record(8).words == nil)
        _ = write.test()
        store.save(write, as: .day(8))
        #expect(store.record(8).atPar && store.streak == 1)
    }

    @Test func anUnreadableFileIsSetAside() throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: file)
        #expect(Store(file: file).saved == Store.Saved())
        let aside = file.deletingPathExtension().appendingPathExtension("unreadable.json")
        #expect(try Data(contentsOf: aside) == Data("not json".utf8))
    }

    /// The file version 0.1.0 wrote, and one missing everything a later version might add.
    @Test func olderFilesStillOpen() throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(#"{"lessonDone":true,"records":{"4":{"checks":1,"hints":0}}}"#.utf8).write(to: file)
        let store = Store(file: file)
        #expect(store.lessonDone && !store.showsNumbers && store.record(4).checks == 1)
    }

    @Test func anUnfinishedPracticeShelfComesBackAndOldOnesGo() {
        let store = Store(launch: LaunchOptions(["--fresh"]))
        var game = ReadGame(Tutorial.read)
        game.place(1, at: 1)
        store.save(game, as: .day(2))
        store.save(game, as: .extra(5))
        store.save(game, as: .extra(6))
        #expect(store.saved.reads.count == 2 && store.shelfToRead() == 6)
        for label in 0..<9 { game.place(label, at: label) }
        _ = game.check()
        store.save(game, as: .extra(6))
        _ = store.shelfToRead()
        #expect(Array(store.saved.reads.keys) == [.day(2)])

        var write = WriteGame(Tutorial.write)
        write.toggle(0)
        store.save(write, as: .extra(7))
        #expect(store.shelfToWrite() == 7)
        _ = store.newShelfToWrite()
        #expect(store.saved.writes.isEmpty)
    }

    @Test func draggedTextIsReadStrictly() {
        #expect(LabelDrag.label(LabelDrag.text(7)) == 7)
        for text in ["7", "loose-label:9", "loose-label:", "loose-label:-1"] { #expect(LabelDrag.label(text) == nil) }
    }
}
