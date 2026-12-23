import ColorBook

/// The paints a shelf is stocked from.
enum Paints {
    /// Paints from Ridgway's book, one for each label and no two alike, sorted into six hue
    /// families of sixty degrees and one of near-grays. Families too small to fill half a
    /// shelf are left out.
    static let families: [[Can]] = {
        var pool: [Can] = []
        for color in NameBook.ridgway1912.picturable {
            guard let can = Can(color) else { continue }
            let isNew = pool.allSatisfy {
                $0.label != can.label && $0.color.point.distance(to: color.point) >= Shelf.poolSpacing
            }
            if isNew { pool.append(can) }
        }
        var families = Array(repeating: [Can](), count: 7)
        for can in pool {
            // Families start at 340 degrees, so the reds are not split at zero.
            let family = can.boldness > grayBoldness ? (can.color.point.hue + 2_000) % ColorPoint.fullTurn / 6_000 : 6
            families[family].append(can)
        }
        return families.filter { $0.count >= 12 }
    }()

    private static let grayBoldness = 400
}
