/// A game of the first half in progress.
public struct ReadGame: Equatable, Sendable {
    public let puzzle: ReadPuzzle
    public private(set) var progress: Progress

    /// Everything that has to be saved. The puzzle itself comes back from its seed.
    public struct Progress: Codable, Equatable, Sendable {
        /// The label on each can, if any.
        public fileprivate(set) var labels: [Int?] = Array(repeating: nil, count: Arrangements.size)
        /// Cans filled by a hint, which can no longer change.
        public fileprivate(set) var fixed: Set<Int> = []
        public fileprivate(set) var checks = 0
        public fileprivate(set) var solved = false

        public init() {}
        public var hints: Int { fixed.count }

        /// Whether the saved labels make sense, so a damaged save starts afresh.
        var isSound: Bool {
            let placed = labels.compactMap(\.self)
            return labels.count == Arrangements.size && Set(placed).count == placed.count
                && placed.allSatisfy((0..<Arrangements.size).contains)
                && fixed.allSatisfy { (0..<Arrangements.size).contains($0) && labels[$0] == $0 }
                && (!solved || placed == Array(0..<Arrangements.size))
        }
    }

    public enum Verdict: Equatable, Sendable {
        case unfinished
        case solved
        /// Some slips do not hold. There is always at least one.
        case wrong(broken: [Slip])
    }

    public init(_ puzzle: ReadPuzzle, progress: Progress = Progress()) {
        self.puzzle = puzzle
        self.progress = progress.isSound ? progress : Progress()
    }

    public var isFull: Bool { !progress.labels.contains(nil) }
    public var hasPlaced: Bool { progress.labels.contains { $0 != nil } }

    public func position(of label: Int) -> Int? { progress.labels.firstIndex(of: label) }

    public func canMove(_ position: Int) -> Bool { !progress.solved && !progress.fixed.contains(position) }

    /// Puts a label on a can. A label already there changes places with the one arriving, or
    /// goes back to the tray if the new one came from the tray.
    @discardableResult
    public mutating func place(_ label: Int, at position: Int) -> Bool {
        guard canMove(position) else { return false }
        let from = self.position(of: label)
        if let from, !canMove(from) { return false }
        guard from != position else { return false }
        if let from { progress.labels[from] = progress.labels[position] }
        progress.labels[position] = label
        return true
    }

    /// Takes a label off a can and back to the tray.
    @discardableResult
    public mutating func lift(from position: Int) -> Bool {
        guard canMove(position), progress.labels[position] != nil else { return false }
        progress.labels[position] = nil
        return true
    }

    public mutating func clear() {
        for position in progress.labels.indices { lift(from: position) }
    }

    /// Reads the slips against the shelf. Only a full shelf counts as a check.
    public mutating func check() -> Verdict {
        if progress.solved { return .solved }
        guard isFull else { return .unfinished }
        progress.checks += 1
        let labels = progress.labels.compactMap(\.self)
        if labels == Array(0..<Arrangements.size) {
            progress.solved = true
            return .solved
        }
        return .wrong(broken: puzzle.broken(by: labels))
    }

    /// Puts one right label on for good: over a wrong one if there is one, else on an empty can.
    @discardableResult
    public mutating func hint() -> Int? {
        guard !progress.solved else { return nil }
        let labels = progress.labels
        let wrong = labels.indices.first { labels[$0] != nil && labels[$0] != $0 }
        guard let position = wrong ?? labels.indices.first(where: { labels[$0] == nil }) else { return nil }
        place(position, at: position)
        progress.fixed.insert(position)
        return position
    }
}
