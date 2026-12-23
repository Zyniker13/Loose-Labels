/// A game of the second half in progress.
public struct WriteGame: Equatable, Sendable {
    public let puzzle: WritePuzzle
    public private(set) var progress: Progress

    public struct Progress: Codable, Equatable, Sendable {
        public fileprivate(set) var choice = Choice()
        /// The cheapest telegram so far that settles the shelf.
        public fileprivate(set) var best: Choice?
        public fileprivate(set) var tests = 0
        public fileprivate(set) var finished = false

        public init() {}
    }

    public enum Verdict: Equatable, Sendable {
        case empty
        /// The telegram fits other arrangements too. `example` is the label on each can.
        case vague(others: Int, example: [Int])
        /// The telegram settles the shelf at this many words over par.
        case clear(overPar: Int)
    }

    public init(_ puzzle: WritePuzzle, progress: Progress = Progress()) {
        self.puzzle = puzzle
        self.progress = progress
        if let best = progress.best, puzzle.otherArrangements(best) != 0 { self.progress = Progress() }
    }

    public var words: Int { puzzle.price(progress.choice) }
    public var bestWords: Int? { progress.best.map(puzzle.price) }

    public mutating func toggle(_ slip: Int) {
        guard !progress.finished else { return }
        progress.choice.toggle(slip)
    }

    /// Tries the telegram on a stranger. Matching par ends the puzzle.
    public mutating func test() -> Verdict {
        let choice = progress.choice
        guard !choice.isEmpty else { return .empty }
        if !progress.finished { progress.tests += 1 }
        if let example = puzzle.counterexample(to: choice) {
            return .vague(others: puzzle.otherArrangements(choice), example: example)
        }
        if bestWords.map({ words < $0 }) ?? true { progress.best = choice }
        if words == puzzle.par { progress.finished = true }
        return .clear(overPar: words - puzzle.par)
    }

    /// Stops at the best telegram so far, and lets the player see the cheapest one.
    public mutating func settle() {
        guard let best = progress.best else { return }
        progress.choice = best
        progress.finished = true
    }
}
