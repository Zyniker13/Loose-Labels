/// A true statement about a shelf. Labels are named by their number, which is also the
/// position each one truly belongs at.
public enum Slip: Hashable, Sendable {
    case lighter(Int, Int)
    case bolder(Int, Int)
    case justLeft(Int, Int)
    case justAbove(Int, Int)
    case sameShelf(Int, Int)
    case apart(Int, Int)
    case amongDarkest(Int)
    case amongLightest(Int)
    case corner(Int)
    case kindOnOneShelf(Kind)
    case kindSpread(Kind)
    case darkestIs(Kind)
    case lightestIs(Kind)

    /// The sort of statement, used to keep a set of slips varied.
    public enum Form: Int, CaseIterable, Sendable {
        case lighter, bolder, justLeft, justAbove, sameShelf, apart, amongDarkest, amongLightest
        case corner, kindOnOneShelf, kindSpread, darkestIs, lightestIs

        /// Whether the slip asks the player to look at the paint.
        public var readsColor: Bool {
            switch self {
            case .lighter, .bolder, .amongDarkest, .amongLightest, .darkestIs, .lightestIs: true
            default: false
            }
        }
    }

    public var form: Form {
        switch self {
        case .lighter: .lighter
        case .bolder: .bolder
        case .justLeft: .justLeft
        case .justAbove: .justAbove
        case .sameShelf: .sameShelf
        case .apart: .apart
        case .amongDarkest: .amongDarkest
        case .amongLightest: .amongLightest
        case .corner: .corner
        case .kindOnOneShelf: .kindOnOneShelf
        case .kindSpread: .kindSpread
        case .darkestIs: .darkestIs
        case .lightestIs: .lightestIs
        }
    }

    /// The labels the slip names, for highlighting.
    public var labels: [Int] {
        switch self {
        case .lighter(let a, let b), .bolder(let a, let b), .justLeft(let a, let b), .justAbove(let a, let b),
            .sameShelf(let a, let b), .apart(let a, let b):
            [a, b]
        case .amongDarkest(let a), .amongLightest(let a), .corner(let a): [a]
        default: []
        }
    }
}

/// How different two colors must be before a slip compares them, and how close they may be
/// before the comparison is treated as too close to call.
///
/// A slip is written only where the difference is plain (`write`). It rules an arrangement
/// out only where it is plainly false (`doubt`), so a player never loses to a near tie. Every
/// puzzle has one answer under that generous reading, and the true arrangement also fits the
/// strict one, so a strict player reaches the same answer.
enum Eye {
    static let writeLighter = 600
    static let writeBolder = 500
    static let writeGroup = 500
    static let doubtLighter = 500
    static let doubtBolder = 350
}

extension Shelf {
    /// Whether an arrangement (the position of each label) fits a slip.
    public func fits(_ slip: Slip, _ position: [Int]) -> Bool {
        switch slip {
        case .lighter(let a, let b):
            return cans[position[a]].lightness > cans[position[b]].lightness - Eye.doubtLighter
        case .bolder(let a, let b):
            return cans[position[a]].boldness > cans[position[b]].boldness - Eye.doubtBolder
        case .justLeft(let a, let b):
            return Shelf.row(position[a]) == Shelf.row(position[b]) && position[b] - position[a] == 1
        case .justAbove(let a, let b):
            return position[b] - position[a] == 3
        case .sameShelf(let a, let b):
            return Shelf.row(position[a]) == Shelf.row(position[b])
        case .apart(let a, let b):
            return Shelf.row(position[a]) != Shelf.row(position[b])
                && Shelf.column(position[a]) != Shelf.column(position[b])
        case .amongDarkest(let a): return byLightness.prefix(3).contains(position[a])
        case .amongLightest(let a): return byLightness.suffix(3).contains(position[a])
        case .corner(let a): return [0, 2, 6, 8].contains(position[a])
        case .kindOnOneShelf(let kind):
            return Set(labels(of: kind).map { Shelf.row(position[$0]) }).count == 1
        case .kindSpread(let kind):
            let labels = labels(of: kind)
            return Set(labels.map { Shelf.row(position[$0]) }).count == labels.count
        case .darkestIs(let kind): return labels(of: kind).contains { position[$0] == byLightness[0] }
        case .lightestIs(let kind): return labels(of: kind).contains { position[$0] == byLightness[8] }
        }
    }

    func labels(of kind: Kind) -> [Int] { cans.indices.filter { cans[$0].kind == kind } }

    /// Every arrangement that fits a slip. Always agrees with `fits`; the tests compare them.
    func arrangements(fitting slip: Slip) -> ArrangementSet {
        switch slip {
        case .lighter(let a, let b), .bolder(let a, let b), .justLeft(let a, let b), .justAbove(let a, let b),
            .sameShelf(let a, let b), .apart(let a, let b):
            return pairs(a, b) { p, q in
                var position = Array(repeating: 0, count: Arrangements.size)
                position[a] = p
                position[b] = q
                return self.fits(slip, position)
            }
        case .amongDarkest(let a): return union(byLightness.prefix(3).map { Arrangements.at[a][$0] })
        case .amongLightest(let a): return union(byLightness.suffix(3).map { Arrangements.at[a][$0] })
        case .corner(let a): return union([0, 2, 6, 8].map { Arrangements.at[a][$0] })
        case .kindOnOneShelf(let kind):
            let labels = labels(of: kind)
            return union((0..<3).map { row in onRows(labels, Array(repeating: row, count: labels.count)) })
        case .kindSpread(let kind):
            return union(Shelf.distinctRows(labels(of: kind).count).map { onRows(labels(of: kind), $0) })
        case .darkestIs(let kind): return union(labels(of: kind).map { Arrangements.at[$0][byLightness[0]] })
        case .lightestIs(let kind): return union(labels(of: kind).map { Arrangements.at[$0][byLightness[8]] })
        }
    }

    private func pairs(_ a: Int, _ b: Int, where allowed: (Int, Int) -> Bool) -> ArrangementSet {
        var out = ArrangementSet.none
        for p in 0..<Arrangements.size {
            let partners = (0..<Arrangements.size).filter { $0 != p && allowed(p, $0) }
            guard !partners.isEmpty else { continue }
            out.formUnion(Arrangements.at[a][p].intersection(union(partners.map { Arrangements.at[b][$0] })))
        }
        return out
    }

    private func union(_ sets: [ArrangementSet]) -> ArrangementSet {
        var out = ArrangementSet.none
        for set in sets { out.formUnion(set) }
        return out
    }

    private func onRows(_ labels: [Int], _ rows: [Int]) -> ArrangementSet {
        var out = ArrangementSet.all
        for (label, row) in zip(labels, rows) {
            out.formIntersection(union((0..<3).map { Arrangements.at[label][row * 3 + $0] }))
        }
        return out
    }

    /// Every way to give `count` labels different shelves.
    private static func distinctRows(_ count: Int) -> [[Int]] {
        guard count > 0 else { return [[]] }
        return distinctRows(count - 1).flatMap { rows in
            (0..<3).filter { !rows.contains($0) }.map { rows + [$0] }
        }
    }

    /// Every slip that is true of this shelf, plain to the eye, and worth reading, in a fixed
    /// order. Slips that rule out almost nothing or almost everything are left out.
    func trueSlips() -> [(slip: Slip, set: ArrangementSet)] {
        var slips: [Slip] = []
        let order = byLightness
        let light = order.map { cans[$0].lightness }
        for a in cans.indices {
            for b in cans.indices where a != b {
                if cans[a].lightness - cans[b].lightness > Eye.writeLighter { slips.append(.lighter(a, b)) }
                if cans[a].boldness - cans[b].boldness > Eye.writeBolder { slips.append(.bolder(a, b)) }
                let sameRow = Shelf.row(a) == Shelf.row(b)
                if sameRow && b - a == 1 { slips.append(.justLeft(a, b)) }
                if b - a == 3 { slips.append(.justAbove(a, b)) }
                if a < b && sameRow { slips.append(.sameShelf(a, b)) }
                if a < b && !sameRow && Shelf.column(a) != Shelf.column(b) { slips.append(.apart(a, b)) }
            }
        }
        for a in cans.indices {
            if order.prefix(3).contains(a) && light[3] - light[2] > Eye.writeGroup { slips.append(.amongDarkest(a)) }
            if order.suffix(3).contains(a) && light[6] - light[5] > Eye.writeGroup { slips.append(.amongLightest(a)) }
            if [0, 2, 6, 8].contains(a) { slips.append(.corner(a)) }
        }
        for kind in Kind.allCases {
            let labels = labels(of: kind)
            let rows = Set(labels.map(Shelf.row))
            if labels.count >= 2 && rows.count == 1 { slips.append(.kindOnOneShelf(kind)) }
            if labels.count >= 2 && rows.count == labels.count { slips.append(.kindSpread(kind)) }
            if labels.count < 5 {
                if labels.contains(order[0]) && light[1] - light[0] > Eye.writeGroup { slips.append(.darkestIs(kind)) }
                if labels.contains(order[8]) && light[8] - light[7] > Eye.writeGroup { slips.append(.lightestIs(kind)) }
            }
        }
        return slips.compactMap { slip in
            let set = arrangements(fitting: slip)
            let count = set.count
            let keep = count * 100 > Arrangements.count * 3 && count * 100 < Arrangements.count * 75
            return keep ? (slip, set) : nil
        }
    }
}
