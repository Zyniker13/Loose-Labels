/// The words on a slip. A telegram costs its word count, so the wording is part of the rules:
/// changing it changes every par.
extension Shelf {
    public func text(_ slip: Slip) -> String {
        func name(_ label: Int) -> String { cans[label].label }
        switch slip {
        case .lighter(let a, let b): return "\(name(a)) is lighter than \(name(b))"
        case .bolder(let a, let b): return "\(name(a)) is bolder than \(name(b))"
        case .justLeft(let a, let b): return "\(name(a)) is just left of \(name(b))"
        case .justAbove(let a, let b): return "\(name(a)) is just above \(name(b))"
        case .sameShelf(let a, let b): return "\(name(a)) and \(name(b)) share a shelf"
        case .apart(let a, let b): return "\(name(a)) and \(name(b)) share neither shelf nor column"
        case .amongDarkest(let a): return "\(name(a)) is one of the three darkest"
        case .amongLightest(let a): return "\(name(a)) is one of the three lightest"
        case .corner(let a): return "\(name(a)) is in a corner"
        case .kindOnOneShelf(let kind): return "Every \(kind.rawValue) label is on one shelf"
        case .kindSpread(let kind): return "No two \(kind.rawValue) labels share a shelf"
        case .darkestIs(let kind): return "The darkest can has \(kind.withArticle) label"
        case .lightestIs(let kind): return "The lightest can has \(kind.withArticle) label"
        }
    }

    /// The price of a slip in a telegram.
    public func words(_ slip: Slip) -> Int { text(slip).split(separator: " ").count }
}
