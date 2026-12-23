import ColorBook

/// What a color name is named after, printed small on every label.
public typealias Kind = NameKind

extension NameKind {
    /// "a plant", "an animal".
    var withArticle: String { (self == .animal ? "an " : "a ") + rawValue }
}

/// One can of paint with its real label.
public struct Can: Equatable, Sendable {
    public let color: NamedColor
    /// The kind of thing the name comes from.
    public let kind: Kind

    /// Nil for a color whose name does not point to anything.
    public init?(_ color: NamedColor) {
        guard let kind = color.kind else { return nil }
        self.color = color
        self.kind = kind
    }

    /// What the label says: the name without its color word, such as "Mummy".
    public var label: String { color.root }
    /// From 0 (black) to 10,000 (white).
    public var lightness: Int { color.point.lightness }
    /// From 0 (gray) to about 3,000.
    public var boldness: Int { color.point.chroma }

    /// Lightness and boldness as the game prints them, from 0 to 100, so the comparisons in the
    /// slips can be read as numbers by anyone who cannot see them in the paint.
    public var lightnessNumber: Int { (lightness + 50) / 100 }
    public var boldnessNumber: Int { min(100, (boldness + 15) / 30) }
}

/// Nine cans in a three-by-three block. `cans[i]` is the can at position `i`, and label `i`
/// is the label that truly belongs on it.
public struct Shelf: Equatable, Sendable {
    public let cans: [Can]

    public init(cans: [Can]) {
        precondition(cans.count == Arrangements.size, "a shelf holds nine cans")
        self.cans = cans
    }

    /// Labels in the order the tray shows them, which must not give the answer away.
    public var labelsInAlphabeticalOrder: [Int] {
        cans.indices.sorted { cans[$0].label < cans[$1].label }
    }

    static func row(_ position: Int) -> Int { position / 3 }
    static func column(_ position: Int) -> Int { position % 3 }

    /// Positions from darkest to lightest.
    var byLightness: [Int] {
        cans.indices.sorted { (cans[$0].lightness, $0) < (cans[$1].lightness, $1) }
    }
}
