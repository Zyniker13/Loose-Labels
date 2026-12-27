import ColorBook
import Testing

@testable import LabelsCore

/// A fixed shelf, the one drawn in the proposal, so the engine's tests do not move with the book.
private func can(_ name: String, _ label: String, _ kind: Kind, _ hex: String, _ lightness: Int, _ boldness: Int) -> Can
{
    let point = ColorPoint(lightness: lightness, a: boldness, b: 0, chroma: boldness, hue: 0)
    return Can(NamedColor(id: label, name: name, root: label, kind: kind, srgb: SRGB(hex: hex)!, point: point))!
}

let sample = Shelf(cans: [
    can("Violet Carmine", "Violet", .plant, "#552431", 3200, 740),
    can("Sulphur Yellow", "Sulphur", .mineral, "#e7dea5", 8940, 760),
    can("Mummy Brown", "Mummy", .thing, "#5a3f2c", 3920, 480),
    can("Army Brown", "Army", .person, "#7e6054", 5130, 430),
    can("Etruscan Red", "Etruscan", .place, "#b3675c", 5980, 1030),
    can("Coral Pink", "Coral", .animal, "#d79187", 7280, 880),
    can("Chartreuse Yellow", "Chartreuse", .food, "#c0b98e", 7800, 600),
    can("Honey Yellow", "Honey", .food, "#bc925d", 6900, 880),
    can("Ox-blood Red", "Ox-blood", .animal, "#80222a", 3950, 1240),
])

@Suite struct ArrangementTests {
    @Test func numbersAndPositionsAgree() {
        #expect(Arrangements.positions(at: 0) == Array(0..<9))
        #expect(Arrangements.positions(at: Arrangements.count - 1) == Array((0..<9).reversed()))
        for index in stride(from: 0, to: Arrangements.count, by: 7919) {
            #expect(Arrangements.index(of: Arrangements.positions(at: index)) == index)
        }
    }

    @Test func everyLabelIsInEveryPositionEquallyOften() {
        #expect(ArrangementSet.all.count == Arrangements.count)
        for label in 0..<9 {
            for position in 0..<9 { #expect(Arrangements.at[label][position].count == 40_320) }
        }
    }

    @Test func bitsMatchPositions() {
        for index in stride(from: 5, to: Arrangements.count, by: 10_007) {
            let positions = Arrangements.positions(at: index)
            for label in 0..<9 {
                for position in 0..<9 {
                    #expect(Arrangements.at[label][position].contains(index) == (positions[label] == position))
                }
            }
        }
    }
}

@Suite struct SlipTests {
    @Test func setsAgreeWithTheRulesReadOneAtATime() {
        let shelves = [sample, ReadPuzzle(seed: 1).shelf, ReadPuzzle(seed: 2).shelf]
        for shelf in shelves {
            for (slip, set) in shelf.trueSlips() {
                for index in stride(from: 0, to: Arrangements.count, by: 3001) {
                    #expect(
                        set.contains(index) == shelf.fits(slip, Arrangements.positions(at: index)),
                        "\(shelf.text(slip)) at \(index)")
                }
            }
        }
    }

    @Test func everySlipIsTrueOfItsShelf() {
        for (slip, set) in sample.trueSlips() {
            #expect(sample.fits(slip, Array(0..<9)), "\(sample.text(slip))")
            #expect(set.contains(0))
        }
    }

    @Test func closeColorsAreNeverCompared() {
        // Mummy (3,920) and Ox-blood (3,950) look equally light.
        let slips = sample.trueSlips().map(\.slip)
        #expect(!slips.contains(.lighter(2, 8)) && !slips.contains(.lighter(8, 2)))
        #expect(slips.contains(.lighter(5, 3)))
    }

    @Test func aNearTieRulesNothingOut() {
        // Coral and Army on Chartreuse's and Coral's cans: 7,800 against 7,280 is plainly lighter.
        var position = Array(0..<9)
        position.swapAt(3, 8)  // Army now on the Ox-blood can, 3,950
        position[5] = 2  // Coral on the Mummy can, 3,920: a tie, so not plainly false
        #expect(sample.fits(.lighter(5, 3), position))
    }

    @Test func wordingAndPrice() {
        #expect(sample.text(.justLeft(3, 4)) == "Army is just left of Etruscan")
        #expect(sample.text(.lightestIs(.animal)) == "The lightest can has an animal label")
        #expect(sample.words(.apart(0, 5)) == 8)
        #expect(sample.words(.lighter(5, 3)) == 5)
    }

    @Test func theProposalPuzzleHasOneAnswer() {
        let slips: [Slip] = [
            .justLeft(3, 4), .justAbove(5, 8), .lightestIs(.mineral), .lighter(5, 3), .justLeft(6, 7), .apart(0, 5),
        ]
        var live = ArrangementSet.all
        for slip in slips { live.formIntersection(sample.arrangements(fitting: slip)) }
        #expect(live.count == 1 && live.contains(0))
    }
}

@Suite struct PuzzleTests {
    @Test(arguments: 1...12) func readPuzzlesHaveOneAnswerAndNoSpareSlip(day: Int) {
        let puzzle = ReadPuzzle(seed: Daily.readSeed(day))
        let sets = puzzle.slips.map(puzzle.shelf.arrangements(fitting:))
        func left(without skipped: Int?) -> Int {
            var live = ArrangementSet.all
            for (index, set) in sets.enumerated() where index != skipped { live.formIntersection(set) }
            return live.count
        }
        #expect(left(without: nil) == 1)
        for index in sets.indices { #expect(left(without: index) > 1) }
        #expect(ReadPuzzle.slipCounts.contains(puzzle.slips.count))
        #expect(puzzle.slips.filter(\.form.readsColor).count >= ReadPuzzle.minimumColorSlips)
        #expect(Set(puzzle.shelf.cans.map(\.label)).count == 9)
        #expect(puzzle.broken(by: Array(0..<9)).isEmpty)
    }

    @Test(arguments: 1...6) func parIsTheCheapestClearTelegram(day: Int) {
        let puzzle = WritePuzzle(seed: Daily.writeSeed(day))
        #expect(puzzle.slips.count == 14 && Set(puzzle.slips).count == 14)
        #expect(puzzle.otherArrangements(puzzle.bestChoice) == 0)
        #expect(puzzle.price(puzzle.bestChoice) == puzzle.par)
        #expect(puzzle.par <= WritePuzzle.longestPar)
        // The counts in the table match counting the arrangements themselves.
        for bits in [UInt16(0), 0b101, 0b11_0000_0000_0110, 0x3FFF, puzzle.bestChoice.bits] {
            let choice = Choice(bits: bits)
            var live = ArrangementSet.all
            for index in choice.indices {
                live.formIntersection(puzzle.shelf.arrangements(fitting: puzzle.slips[index]))
            }
            #expect(puzzle.otherArrangements(choice) == live.count - 1)
        }
        // Dropping any slip from the cheapest telegram leaves it vague.
        for index in puzzle.bestChoice.indices {
            var shorter = puzzle.bestChoice
            shorter.toggle(index)
            #expect(puzzle.otherArrangements(shorter) > 0)
        }
    }

    @Test func aVagueTelegramShowsAnotherArrangementThatFits() throws {
        let puzzle = WritePuzzle(seed: 9)
        var choice = puzzle.bestChoice
        choice.toggle(choice.indices[0])
        let labels = try #require(puzzle.counterexample(to: choice))
        #expect(labels != Array(0..<9) && labels.sorted() == Array(0..<9))
        let positions = Shelf.positions(of: labels)
        for index in choice.indices { #expect(puzzle.shelf.fits(puzzle.slips[index], positions)) }
        #expect(puzzle.counterexample(to: puzzle.bestChoice) == nil)
        #expect(puzzle.telegram(choice) == nil)
    }
}

@Suite struct TelegramCodeTests {
    @Test func roundTripAndPuzzle() throws {
        let write = WritePuzzle(seed: 0xDEAD_BEEF)
        let text = TelegramCode(seed: write.seed, choice: write.bestChoice).text
        #expect(text.count == 14)
        let code = try TelegramCode(text: text)
        #expect(code.puzzle() == write.telegram(write.bestChoice))
        #expect(code.puzzle()?.slips.count == write.bestChoice.indices.count)
        #expect(try TelegramCode(text: " " + text.lowercased().replacing("-", with: " ")) == code)
    }

    @Test func aWholeMessageCanBePasted() throws {
        let code = TelegramCode(seed: 12345, choice: Choice(bits: 77))
        let message = "A telegram for you in Loose Labels, 36 words: \(code.text)\nlooselabels://telegram/\(code.text)"
        #expect(try TelegramCode(message: message) == code)
        #expect(try TelegramCode(message: "looselabels://telegram/\(code.text)") == code)
        #expect(try TelegramCode(message: code.text.replacing("-", with: " ")) == code)
        for bad in ["", "A telegram for you", "Do you want to come over for dinner tonight?"] {
            #expect(throws: TelegramCode.Problem.unreadable) { try TelegramCode(message: bad) }
        }
    }

    @Test func aTypingMistakeIsCaught() {
        let text = TelegramCode(seed: 12345, choice: Choice(bits: 77)).text
        var caught = 0
        var tried = 0
        for index in text.indices where text[index] != "-" {
            for other in "0123456789ABCDEFGHJKMNPQRSTVWXYZ" where other != text[index] {
                var wrong = text
                wrong.replaceSubrange(index...index, with: String(other))
                tried += 1
                if (try? TelegramCode(text: wrong)) == nil { caught += 1 }
            }
        }
        #expect(caught * 1000 >= tried * 990)
        for bad in ["", "ABC", text + "0", "🎨🎨🎨🎨", "UUUU-UUUU-UUUU"] {
            #expect(throws: TelegramCode.Problem.unreadable) { try TelegramCode(text: bad) }
        }
    }

    @Test func aVagueCodeIsRefused() {
        #expect(TelegramCode(seed: 5, choice: Choice(bits: 1)).puzzle() == nil)
    }
}

@Suite struct DailyTests {
    /// Every device must build the same puzzle from the same seed, and an old telegram code must
    /// keep its meaning. If this fails, either undo the change or raise `TelegramCode.edition`.
    @Test func dayOneNeverChanges() {
        let read = ReadPuzzle(seed: Daily.readSeed(1))
        #expect(
            read.shelf.cans.map(\.label) == [
                "Celandine", "Carob", "Medici", "Zinc", "Xanthine", "Plum", "Chaetura", "Primuline", "Orient",
            ])
        #expect(
            read.slips.map(read.shelf.text) == [
                "Xanthine is just above Primuline", "Celandine is just left of Carob",
                "Carob is one of the three darkest", "Chaetura is just left of Primuline",
                "Orient is lighter than Medici", "Zinc is bolder than Orient", "The darkest can has a food label",
            ])
        let write = WritePuzzle(seed: Daily.writeSeed(1))
        #expect(TelegramCode(seed: write.seed, choice: write.bestChoice).text == "24HY-F82X-AK5F")
        #expect(write.par == 46)
    }

    @Test func dayNumbers() {
        #expect(Daily.number(year: 2027, month: 1, day: 1) == 1)
        #expect(Daily.number(year: 2026, month: 12, day: 31) == 0)
        #expect(Daily.number(year: 2028, month: 3, day: 1) == 426)
        #expect(Daily.number(year: 2032, month: 1, day: 1) == 1827)
    }

    @Test func seedsDoNotRepeat() {
        let days = 1...4000
        #expect(Set(days.map(Daily.readSeed) + days.map(Daily.writeSeed)).count == 8000)
    }
}
