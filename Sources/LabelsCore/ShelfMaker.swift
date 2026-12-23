import ColorBook

/// The random stream behind one puzzle.
struct PuzzleRandom {
    enum Stream: UInt64 {
        case read = 1
        case write = 2
    }

    private var rng: SeededRNG

    init(seed: UInt32, stream: Stream) {
        rng = SeededRNG(seed: stream.rawValue << 32 | UInt64(seed))
    }

    mutating func shuffled<T>(_ items: [T]) -> [T] { rng.shuffled(items) }
}

extension Shelf {
    /// Colors on one shelf are at least this far apart, in ColorBook's ten-thousandths.
    static let spacing = 600
    /// Two paints in the store room closer than this count as one.
    static let poolSpacing = 300

    /// Nine cans from two hue families, five of one and four of the other, with at least three
    /// kinds of name.
    static func random(using rng: inout PuzzleRandom) -> Shelf {
        let families = Paints.families
        while true {
            let chosen = rng.shuffled(families).prefix(2)
            var picked: [Can] = []
            for (family, wanted) in zip(chosen, [5, 4]) {
                var taken = 0
                for can in rng.shuffled(family) where taken < wanted {
                    guard picked.allSatisfy({ $0.color.point.distance(to: can.color.point) >= spacing }) else {
                        continue
                    }
                    picked.append(can)
                    taken += 1
                }
            }
            guard picked.count == 9, Set(picked.map(\.kind)).count >= 3 else { continue }
            return Shelf(cans: rng.shuffled(picked))
        }
    }
}
