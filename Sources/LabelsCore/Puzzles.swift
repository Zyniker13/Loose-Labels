import ColorBook

/// The first half of the day: labels to place, and slips that allow one arrangement only.
public struct ReadPuzzle: Equatable, Sendable {
    public let seed: UInt32
    public let shelf: Shelf
    public let slips: [Slip]

    /// The same seed makes the same puzzle on every device.
    public init(seed: UInt32) {
        var rng = PuzzleRandom(seed: seed, stream: .read)
        while true {
            let shelf = Shelf.random(using: &rng)
            if let slips = ReadPuzzle.slips(for: shelf, using: &rng) {
                self.init(seed: seed, shelf: shelf, slips: slips)
                return
            }
        }
    }

    init(seed: UInt32, shelf: Shelf, slips: [Slip]) {
        self.seed = seed
        self.shelf = shelf
        self.slips = slips
    }

    static let slipCounts = 5...7
    /// At least this many slips must send the player back to the paint.
    static let minimumColorSlips = 4

    /// Takes the slip that rules out the most each time, with a growing penalty for repeating
    /// a form, then drops any slip the others have made unnecessary.
    private static func slips(for shelf: Shelf, using rng: inout PuzzleRandom) -> [Slip]? {
        let candidates = rng.shuffled(shelf.trueSlips()).prefix(60)
        var live = ArrangementSet.all
        var liveCount = Arrangements.count
        var used: [(slip: Slip, set: ArrangementSet)] = []
        var uses = Array(repeating: 0, count: Slip.Form.allCases.count)
        while liveCount > 1 {
            var best: (index: Int, cost: Int, left: Int)?
            for (index, candidate) in candidates.enumerated() {
                let left = live.overlap(candidate.set)
                guard left < liveCount else { continue }
                let penalty = 10 + 6 * uses[candidate.slip.form.rawValue] + (candidate.slip.form.readsColor ? 0 : 12)
                let cost = (left + 1) * penalty
                if best == nil || cost < best!.cost { best = (index, cost, left) }
            }
            guard let best, used.count < 12 else { return nil }
            let choice = candidates[best.index]
            live.formIntersection(choice.set)
            liveCount = best.left
            used.append(choice)
            uses[choice.slip.form.rawValue] += 1
        }
        for index in used.indices.reversed() {
            var rest = ArrangementSet.all
            for (other, entry) in used.enumerated() where other != index { rest.formIntersection(entry.set) }
            if rest.count == 1 { used.remove(at: index) }
        }
        let slips = used.map(\.slip)
        guard slipCounts.contains(slips.count),
            slips.filter(\.form.readsColor).count >= minimumColorSlips
        else { return nil }
        return rng.shuffled(slips)
    }

    /// The slips an arrangement breaks. `labels[position]` is the label on each can.
    public func broken(by labels: [Int]) -> [Slip] {
        let position = Shelf.positions(of: labels)
        return slips.filter { !shelf.fits($0, position) }
    }
}

/// The second half: the labels are on, and the player picks which true slips to send.
public struct WritePuzzle: Equatable, Sendable {
    public static let slipCount = 14
    /// Shelves whose cheapest telegram is longer than this are thrown back.
    static let longestPar = 48

    public let seed: UInt32
    public let shelf: Shelf
    public let slips: [Slip]
    /// The price of each slip in words.
    public let words: [Int]
    /// The fewest words that leave one arrangement.
    public let par: Int
    /// One choice of slips that costs par.
    public let bestChoice: Choice

    /// `others[choice]` is how many wrong arrangements fit every slip in the choice.
    private let others: [Int32]

    public init(seed: UInt32) {
        var rng = PuzzleRandom(seed: seed, stream: .write)
        while true {
            let shelf = Shelf.random(using: &rng)
            guard let entries = WritePuzzle.offer(for: shelf, using: &rng) else { continue }
            let others = WritePuzzle.countOthers(entries.map(\.set))
            // The whole offer must be enough to settle the shelf.
            guard others.last == 0 else { continue }
            self.init(seed: seed, shelf: shelf, slips: entries.map(\.slip), others: others)
            if par <= WritePuzzle.longestPar { return }
        }
    }

    /// A puzzle with chosen slips, or nil if together they do not settle the shelf.
    init?(seed: UInt32, shelf: Shelf, slips: [Slip]) {
        let others = WritePuzzle.countOthers(slips.map(shelf.arrangements(fitting:)))
        guard others.last == 0 else { return nil }
        self.init(seed: seed, shelf: shelf, slips: slips, others: others)
    }

    private init(seed: UInt32, shelf: Shelf, slips: [Slip], others: [Int32]) {
        self.seed = seed
        self.shelf = shelf
        self.slips = slips
        self.others = others
        let words = slips.map(shelf.words)
        self.words = words
        var par = Int.max
        var best = Choice()
        for (bits, count) in others.enumerated() where count == 0 {
            let choice = Choice(bits: UInt16(bits))
            let price = choice.indices.reduce(0) { $0 + words[$1] }
            if price < par { (par, best) = (price, choice) }
        }
        self.par = par
        self.bestChoice = best
    }

    /// Fourteen slips, no more than three of a form.
    private static func offer(
        for shelf: Shelf, using rng: inout PuzzleRandom
    ) -> [(slip: Slip, set: ArrangementSet)]? {
        var uses = Array(repeating: 0, count: Slip.Form.allCases.count)
        var out: [(slip: Slip, set: ArrangementSet)] = []
        for entry in rng.shuffled(shelf.trueSlips()) where uses[entry.slip.form.rawValue] < 3 {
            uses[entry.slip.form.rawValue] += 1
            out.append(entry)
            if out.count == slipCount { return out }
        }
        return nil
    }

    /// Counts each arrangement under the exact set of slips it fits, then adds every set into
    /// its subsets, so all 16,384 choices are priced in one pass.
    private static func countOthers(_ sets: [ArrangementSet]) -> [Int32] {
        var counts = [Int32](repeating: 0, count: 1 << sets.count)
        // Arrangement 0 is the true one: label i at position i.
        var word = 0
        while word < ArrangementSet.wordCount {
            let bitsHere = min(64, Arrangements.count - word * 64)
            for bit in (word == 0 ? 1 : 0)..<bitsHere {
                var key = 0
                for index in sets.indices {
                    key |= Int(truncatingIfNeeded: sets[index].words[word] >> UInt64(bit) & 1) << index
                }
                counts[key] += 1
            }
            word += 1
        }
        for index in sets.indices {
            for key in counts.indices where key & (1 << index) == 0 { counts[key] += counts[key | (1 << index)] }
        }
        return counts
    }

    public func price(_ choice: Choice) -> Int { choice.indices.reduce(0) { $0 + words[$1] } }

    /// How many wrong arrangements a telegram allows. Zero means it can be sent.
    public func otherArrangements(_ choice: Choice) -> Int { Int(others[Int(choice.bits)]) }

    /// A wrong arrangement that a vague telegram allows, as the label on each can. It is the
    /// one with the fewest labels out of place, so the gap in the telegram is easy to see.
    public func counterexample(to choice: Choice) -> [Int]? {
        guard otherArrangements(choice) > 0 else { return nil }
        var live = ArrangementSet.all
        for index in choice.indices { live.formIntersection(shelf.arrangements(fitting: slips[index])) }
        var best: (positions: [Int], moved: Int)?
        live.forEach { index in
            guard index != 0 else { return true }
            let positions = Arrangements.positions(at: index)
            let moved = positions.enumerated().filter { $0.offset != $0.element }.count
            if best == nil || moved < best!.moved { best = (positions, moved) }
            // Two labels swapped is the least that can differ.
            return best!.moved > 2
        }
        return best.map { Shelf.labels(at: $0.positions) }
    }

    /// The puzzle a friend receives: this shelf with only the chosen slips.
    public func telegram(_ choice: Choice) -> ReadPuzzle? {
        guard otherArrangements(choice) == 0 else { return nil }
        return ReadPuzzle(seed: seed, shelf: shelf, slips: choice.indices.map { slips[$0] })
    }
}

/// Which of the fourteen slips are in a telegram.
public struct Choice: Hashable, Codable, Sendable {
    public private(set) var bits: UInt16

    public init(bits: UInt16 = 0) { self.bits = bits }

    public var indices: [Int] { (0..<WritePuzzle.slipCount).filter(contains) }
    public var isEmpty: Bool { bits == 0 }
    public func contains(_ index: Int) -> Bool { bits & (1 << UInt16(index)) != 0 }
    public mutating func toggle(_ index: Int) { bits ^= 1 << UInt16(index) }
}

extension Shelf {
    /// Turns "the label on each can" into "the can of each label", and back.
    public static func positions(of labels: [Int]) -> [Int] {
        var out = Array(repeating: 0, count: labels.count)
        for (position, label) in labels.enumerated() { out[label] = position }
        return out
    }

    public static func labels(at positions: [Int]) -> [Int] { Shelf.positions(of: positions) }
}
