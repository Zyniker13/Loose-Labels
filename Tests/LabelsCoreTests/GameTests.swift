import Foundation
import Testing

@testable import LabelsCore

@Suite struct ReadGameTests {
    let puzzle = ReadPuzzle(seed: 3)

    @Test func placingSwappingAndLifting() {
        var game = ReadGame(puzzle)
        let placedFirst = game.place(4, at: 0)
        #expect(placedFirst)
        let placedSecond = game.place(5, at: 1)
        #expect(placedSecond)
        // Can to can: they trade places.
        let swapped = game.place(4, at: 1)
        #expect(swapped)
        #expect(game.progress.labels[0] == 5 && game.progress.labels[1] == 4)
        // Tray to a full can: the old label goes back to the tray.
        let replaced = game.place(7, at: 1)
        #expect(replaced)
        #expect(game.position(of: 4) == nil && game.position(of: 7) == 1)
        let placedTwice = game.place(7, at: 1)
        #expect(!placedTwice)
        let lifted = game.lift(from: 1)
        let liftedTwice = game.lift(from: 1)
        #expect(lifted && !liftedTwice)
        game.clear()
        #expect(!game.hasPlaced)
    }

    @Test func onlyAFullShelfIsChecked() {
        var game = ReadGame(puzzle)
        let verdict = game.check()
        #expect(verdict == .unfinished)
        #expect(game.progress.checks == 0)
    }

    @Test func aWrongShelfNamesTheBrokenSlips() {
        var game = ReadGame(puzzle)
        for position in 0..<9 { game.place((position + 1) % 9, at: position) }
        guard case .wrong(let broken) = game.check() else {
            Issue.record("should be wrong")
            return
        }
        #expect(!broken.isEmpty && broken.allSatisfy(puzzle.slips.contains))
        for position in 0..<9 { game.place(position, at: position) }
        let verdict = game.check()
        #expect(verdict == .solved)
        #expect(game.progress.checks == 2)
        let liftedAfterSolving = game.lift(from: 0)
        #expect(!liftedAfterSolving)
        let verdictAgain = game.check()
        #expect(verdictAgain == .solved && game.progress.checks == 2)
    }

    @Test func everySwapOfTwoLabelsBreaksASlip() {
        for a in 0..<9 {
            for b in 0..<a {
                var labels = Array(0..<9)
                labels.swapAt(a, b)
                #expect(!puzzle.broken(by: labels).isEmpty)
            }
        }
    }

    @Test func hintsFixALabelAndAlwaysFinish() {
        var game = ReadGame(puzzle)
        game.place(1, at: 0)
        let hinted = game.hint()
        #expect(hinted == 0)
        #expect(game.progress.labels[0] == 0 && !game.canMove(0))
        let movedFixed = game.place(0, at: 5)
        let coveredFixed = game.place(3, at: 0)
        let liftedFixed = game.lift(from: 0)
        #expect(!movedFixed && !coveredFixed && !liftedFixed)
        for _ in 0..<8 { game.hint() }
        let hintedWhenFull = game.hint()
        #expect(hintedWhenFull == nil)
        let verdict = game.check()
        #expect(verdict == .solved && game.progress.hints == 9)
    }

    @Test func progressSurvivesSavingAndDamageStartsAfresh() throws {
        var game = ReadGame(puzzle)
        game.place(2, at: 6)
        game.hint()
        let data = try JSONEncoder().encode(game.progress)
        #expect(ReadGame(puzzle, progress: try JSONDecoder().decode(ReadGame.Progress.self, from: data)) == game)
        let bad = Data(
            #"{"labels":[1,1,null,null,null,null,null,null,null],"fixed":[],"checks":0,"solved":false}"#.utf8)
        #expect(!ReadGame(puzzle, progress: try JSONDecoder().decode(ReadGame.Progress.self, from: bad)).hasPlaced)
    }
}

@Suite struct WriteGameTests {
    let puzzle = WritePuzzle(seed: 4)

    @Test func emptyVagueClearAndPar() {
        var game = WriteGame(puzzle)
        let verdict = game.test()
        #expect(verdict == .empty && game.progress.tests == 0)
        game.toggle(puzzle.bestChoice.indices[0])
        guard case .vague(let others, _) = game.test() else {
            Issue.record("one slip is never enough")
            return
        }
        #expect(others > 0)
        for index in 0..<14 where !game.progress.choice.contains(index) { game.toggle(index) }
        let clear = game.test()
        #expect(clear == .clear(overPar: puzzle.words.reduce(0, +) - puzzle.par))
        #expect(!game.progress.finished && game.progress.best == Choice(bits: 0x3FFF))
        for index in 0..<14 where !puzzle.bestChoice.contains(index) { game.toggle(index) }
        let verdictAtPar = game.test()
        #expect(verdictAtPar == .clear(overPar: 0))
        #expect(game.progress.finished && game.bestWords == puzzle.par)
        game.toggle(0)
        #expect(game.words == puzzle.par, "a finished telegram does not change")
    }

    @Test func settlingKeepsTheBest() {
        var game = WriteGame(puzzle)
        game.settle()
        #expect(!game.progress.finished)
        for index in 0..<14 { game.toggle(index) }
        _ = game.test()
        game.toggle(0)
        game.settle()
        #expect(game.progress.finished && game.progress.choice == Choice(bits: 0x3FFF))
    }
}

@Suite struct RecordTests {
    @Test func summaries() {
        var record = DayRecord()
        record.checks = 1
        record.hints = 0
        record.words = 36
        record.par = 34
        #expect(
            record.summary(day: 12)
                == "Loose Labels No. 12\nLabeled at the first check\nTelegram: 36 words (fewest: 34)")
        #expect(record.cleanRead && !record.atPar && record.isComplete)
    }

    @Test func streaks() {
        var done = DayRecord()
        done.checks = 2
        done.words = 40
        let records = [1: done, 3: done, 4: done, 5: done]
        #expect(records.streak(today: 5) == 3)
        #expect(records.streak(today: 6) == 3)
        #expect(records.streak(today: 7) == 0)
        #expect([Int: DayRecord]().streak(today: 1) == 0)
    }
}

@Suite struct TutorialTests {
    /// Each guided move must follow from the slips it points at and the labels already placed,
    /// because the lesson tells the player that it does.
    @Test func everyStepIsForced() {
        let shelf = Tutorial.shelf
        var live = ArrangementSet.all
        for step in Tutorial.steps {
            for index in step.slips { live.formIntersection(shelf.arrangements(fitting: Tutorial.read.slips[index])) }
            #expect(live.overlap(Arrangements.at[step.label][step.label]) == live.count, "\(step.text)")
            live.formIntersection(Arrangements.at[step.label][step.label])
        }
    }

    @Test func theLessonHasOneAnswerAndTrueSlips() {
        let shelf = Tutorial.shelf
        let offered = Set(shelf.trueSlips().map(\.slip))
        for slip in Tutorial.write.slips { #expect(offered.contains(slip), "\(shelf.text(slip))") }
        var live = ArrangementSet.all
        for slip in Tutorial.read.slips { live.formIntersection(shelf.arrangements(fitting: slip)) }
        #expect(live.count == 1)
        #expect(Tutorial.write.par < Tutorial.write.words.reduce(0, +))
    }

    @Test func theLessonsFirstTelegramIsVague() {
        let first = Tutorial.write.bestChoice.indices[0]
        #expect(Tutorial.write.otherArrangements(Choice(bits: 1 << UInt16(first))) > 0)
    }
}
