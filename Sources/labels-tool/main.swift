import Foundation
import LabelsCore

// labels-tool audit [count] [first]   check that many puzzles of each half and print their spread
// labels-tool day <number>            print one day's puzzles
// labels-tool tutorial                 print the first-run lesson
// labels-tool code <code>             print the puzzle in a telegram code

func show(_ shelf: Shelf) {
    for row in 0..<3 {
        print(
            shelf.cans[row * 3..<row * 3 + 3].map { "\($0.label) (\($0.kind.rawValue), \($0.color.srgb.hex))" }.joined(
                separator: " | "))
    }
}

func spread(_ values: [Int]) -> String {
    let counts = Dictionary(grouping: values, by: { $0 }).mapValues(\.count)
    return counts.sorted { $0.key < $1.key }.map { "\($0.key): \($0.value)" }.joined(separator: ", ")
}

func audit(count: Int, first: Int) {
    var slips: [Int] = []
    var colorSlips: [Int] = []
    var pars: [Int] = []
    var sent: [Int] = []
    var ways: [Int] = []
    var slowestRead = 0.0
    var slowestWrite = 0.0
    var forms: [Slip.Form: Int] = [:]
    for number in first..<first + count {
        var start = Date()
        let read = ReadPuzzle(seed: Daily.readSeed(number))
        slowestRead = max(slowestRead, Date().timeIntervalSince(start))
        slips.append(read.slips.count)
        colorSlips.append(read.slips.filter(\.form.readsColor).count)
        for slip in read.slips { forms[slip.form, default: 0] += 1 }
        start = Date()
        let write = WritePuzzle(seed: Daily.writeSeed(number))
        slowestWrite = max(slowestWrite, Date().timeIntervalSince(start))
        pars.append(write.par)
        sent.append(write.bestChoice.indices.count)
        ways.append(
            (0..<(1 << WritePuzzle.slipCount)).filter {
                let choice = Choice(bits: UInt16($0))
                return write.otherArrangements(choice) == 0 && write.price(choice) == write.par
            }.count)
    }
    print("read: slips \(spread(slips)); about color \(spread(colorSlips)); slowest \(slowestRead) s")
    print(
        "forms:",
        forms.sorted { $0.key.rawValue < $1.key.rawValue }.map { "\($0.key) \($0.value)" }.joined(separator: ", "))
    print("write: par \(spread(pars)); slips \(spread(sent)); ways to par \(spread(ways)); slowest \(slowestWrite) s")
}

let arguments = Array(CommandLine.arguments.dropFirst())
switch arguments.first {
case "audit":
    audit(
        count: arguments.dropFirst().first.flatMap(Int.init) ?? 100,
        first: arguments.dropFirst(2).first.flatMap(Int.init) ?? 1)
case "day":
    let number = arguments.dropFirst().first.flatMap(Int.init) ?? 1
    let read = ReadPuzzle(seed: Daily.readSeed(number))
    show(read.shelf)
    for slip in read.slips { print("-", read.shelf.text(slip)) }
    let write = WritePuzzle(seed: Daily.writeSeed(number))
    print()
    show(write.shelf)
    for (index, slip) in write.slips.enumerated() {
        print(write.bestChoice.contains(index) ? "*" : "-", write.words[index], write.shelf.text(slip))
    }
    print("par \(write.par), code \(TelegramCode(seed: write.seed, choice: write.bestChoice).text)")
case "tutorial":
    show(Tutorial.shelf)
    for (index, slip) in Tutorial.write.slips.enumerated() {
        print(
            Tutorial.write.bestChoice.contains(index) ? "*" : "-", Tutorial.write.words[index],
            Tutorial.shelf.text(slip))
    }
    print("par \(Tutorial.write.par)")
case "code":
    let code = try TelegramCode(text: arguments.dropFirst().first ?? "")
    guard let puzzle = code.puzzle() else { fatalError("the slips do not settle the shelf") }
    show(puzzle.shelf)
    for slip in puzzle.slips { print("-", puzzle.shelf.text(slip)) }
default:
    print("usage: labels-tool audit [count] [first] | day <number> | tutorial | code <code>")
}
