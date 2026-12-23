import Foundation
import LabelsCore
import Observation
import os

/// Everything the game remembers, saved as one small file after every change.
@MainActor @Observable
final class Store {
    private(set) var saved: Saved
    /// A code that arrived by link and has not been opened yet.
    var incomingCode: String?

    private let file: URL?
    private let fixedDay: Int?
    private static let log = Logger(subsystem: "LooseLabels", category: "store")

    struct Saved: Codable, Equatable {
        var lessonDone = false
        var showsNumbers = false
        var records: [Int: DayRecord] = [:]
        var reads: [Slot: ReadGame.Progress] = [:]
        var writes: [Slot: WriteGame.Progress] = [:]
    }

    init(launch: LaunchOptions = LaunchOptions(), file: URL? = Store.defaultFile) {
        self.file = launch.fresh ? nil : file
        fixedDay = launch.day
        saved = self.file.map(Store.load) ?? Saved()
        if launch.skipLesson { saved.lessonDone = true }
    }

    nonisolated static var defaultFile: URL {
        URL.applicationSupportDirectory.appending(path: "progress.json")
    }

    private static func load(from file: URL) -> Saved {
        guard let data = try? Data(contentsOf: file) else { return Saved() }
        do {
            return try JSONDecoder().decode(Saved.self, from: data)
        } catch {
            // Keep the unreadable file beside the new one instead of writing over it.
            log.error("Saved progress could not be read: \(error)")
            let aside = file.deletingPathExtension().appendingPathExtension("unreadable.json")
            try? FileManager.default.removeItem(at: aside)
            try? FileManager.default.moveItem(at: file, to: aside)
            return Saved()
        }
    }

    private func change(_ edit: (inout Saved) -> Void) {
        edit(&saved)
        guard let file else { return }
        do {
            try FileManager.default.createDirectory(
                at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(saved).write(to: file, options: .atomic)
        } catch {
            Store.log.error("Progress could not be saved: \(error)")
        }
    }

    // MARK: Days

    /// Today's puzzle number, on the player's own calendar date.
    var today: Int {
        if let fixedDay { return fixedDay }
        let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: Date())
        // Day 1 stands in for any date before the first puzzle.
        return max(1, Daily.number(year: parts.year!, month: parts.month!, day: parts.day!))
    }

    var streak: Int { saved.records.streak(today: today) }
    func record(_ day: Int) -> DayRecord { saved.records[day] ?? DayRecord() }

    // MARK: Games

    func progress(read slot: Slot) -> ReadGame.Progress { saved.reads[slot] ?? ReadGame.Progress() }
    func progress(write slot: Slot) -> WriteGame.Progress { saved.writes[slot] ?? WriteGame.Progress() }

    func save(_ game: ReadGame, as slot: Slot) {
        change { saved in
            saved.reads[slot] = game.progress
            guard case .day(let day) = slot, game.progress.solved else { return }
            saved.records[day, default: DayRecord()].checks = game.progress.checks
            saved.records[day, default: DayRecord()].hints = game.progress.hints
        }
    }

    func save(_ game: WriteGame, as slot: Slot) {
        change { saved in
            saved.writes[slot] = game.progress
            guard case .day(let day) = slot, let words = game.bestWords, game.progress.finished else { return }
            saved.records[day, default: DayRecord()].words = words
            saved.records[day, default: DayRecord()].par = game.puzzle.par
        }
    }

    // MARK: Settings

    var lessonDone: Bool { saved.lessonDone }
    func finishLesson() { change { $0.lessonDone = true } }

    var showsNumbers: Bool {
        get { saved.showsNumbers }
        set { change { $0.showsNumbers = newValue } }
    }
}
