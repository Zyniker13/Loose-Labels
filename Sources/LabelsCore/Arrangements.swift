/// Every way to put nine labels on nine cans, held as sets of bits so a slip can be
/// tested against all 362,880 of them at once.
///
/// An arrangement gives each label a position. Positions run left to right, then top to
/// bottom: 0, 1, 2 are the top shelf and 0, 3, 6 are the left column.
public enum Arrangements {
    public static let size = 9
    public static let count = 362_880

    /// `at[label][position]` is the set of arrangements with that label at that position.
    static let at: [[ArrangementSet]] = {
        var words = [[[UInt64]]](
            repeating: Array(repeating: Array(repeating: 0, count: ArrangementSet.wordCount), count: size),
            count: size)
        for label in 0..<size {
            for position in 0..<size {
                words[label][position].withUnsafeMutableBufferPointer { fill($0, label: label, position: position) }
            }
        }
        return words.map { $0.map(ArrangementSet.init(words:)) }
    }()

    /// Arrangements are numbered in dictionary order, so the ones that share a prefix sit
    /// together. Walking the prefixes sets whole blocks without listing each arrangement.
    private static func fill(_ out: UnsafeMutableBufferPointer<UInt64>, label: Int, position: Int) {
        func walk(depth: Int, used: Int, start: Int, block: Int) {
            let step = block / (size - depth)
            var next = start
            for candidate in 0..<size where used & (1 << candidate) == 0 {
                if depth == label {
                    if candidate == position { setBits(out, from: next, count: step) }
                } else if candidate != position {
                    walk(depth: depth + 1, used: used | (1 << candidate), start: next, block: step)
                }
                next += step
            }
        }
        walk(depth: 0, used: 0, start: 0, block: count)
    }

    private static func setBits(_ out: UnsafeMutableBufferPointer<UInt64>, from start: Int, count: Int) {
        var index = start
        let end = start + count
        while index < end {
            let bit = index & 63
            let run = min(64 - bit, end - index)
            let mask = run == 64 ? UInt64.max : ((UInt64(1) << UInt64(run)) - 1) << UInt64(bit)
            out[index >> 6] |= mask
            index += run
        }
    }

    /// The position of each label in arrangement number `index`.
    public static func positions(at index: Int) -> [Int] {
        precondition((0..<count).contains(index), "arrangement out of range")
        var left = Array(0..<size)
        var rest = index
        var block = count
        var out: [Int] = []
        for depth in 0..<size {
            block /= size - depth
            out.append(left.remove(at: rest / block))
            rest %= block
        }
        return out
    }

    /// The number of the arrangement that puts each label at the given position.
    public static func index(of positions: [Int]) -> Int {
        precondition(positions.sorted() == Array(0..<size), "not an arrangement")
        var left = Array(0..<size)
        var block = count
        var index = 0
        for depth in 0..<size {
            block /= size - depth
            let place = left.firstIndex(of: positions[depth])!
            left.remove(at: place)
            index += place * block
        }
        return index
    }
}

/// A set of arrangements, one bit each.
public struct ArrangementSet: Equatable, Sendable {
    static let wordCount = (Arrangements.count + 63) / 64

    var words: [UInt64]

    init(words: [UInt64]) { self.words = words }

    static let none = ArrangementSet(words: Array(repeating: 0, count: wordCount))

    static let all: ArrangementSet = {
        var words = Array(repeating: UInt64.max, count: wordCount)
        let spare = wordCount * 64 - Arrangements.count
        words[wordCount - 1] >>= UInt64(spare)
        return ArrangementSet(words: words)
    }()

    public var count: Int {
        words.withUnsafeBufferPointer { buffer in
            var total = 0
            for word in buffer { total += word.nonzeroBitCount }
            return total
        }
    }

    public func contains(_ index: Int) -> Bool { words[index >> 6] >> UInt64(index & 63) & 1 == 1 }

    mutating func formUnion(_ other: ArrangementSet) {
        words.withUnsafeMutableBufferPointer { mine in
            other.words.withUnsafeBufferPointer { theirs in
                for i in 0..<mine.count { mine[i] |= theirs[i] }
            }
        }
    }

    mutating func formIntersection(_ other: ArrangementSet) {
        words.withUnsafeMutableBufferPointer { mine in
            other.words.withUnsafeBufferPointer { theirs in
                for i in 0..<mine.count { mine[i] &= theirs[i] }
            }
        }
    }

    func intersection(_ other: ArrangementSet) -> ArrangementSet {
        var out = self
        out.formIntersection(other)
        return out
    }

    /// The size of the intersection, without building it.
    func overlap(_ other: ArrangementSet) -> Int {
        words.withUnsafeBufferPointer { mine in
            other.words.withUnsafeBufferPointer { theirs in
                var total = 0
                for i in 0..<mine.count { total += (mine[i] & theirs[i]).nonzeroBitCount }
                return total
            }
        }
    }

    /// Calls `body` with the number of each member, in order, until it returns false.
    func forEach(_ body: (Int) -> Bool) {
        for (i, word) in words.enumerated() {
            var rest = word
            while rest != 0 {
                if !body(i * 64 + rest.trailingZeroBitCount) { return }
                rest &= rest - 1
            }
        }
    }
}
