/// How one day went.
public struct DayRecord: Codable, Equatable, Sendable {
    public var checks: Int?
    public var hints: Int?
    public var words: Int?
    public var par: Int?

    public init() {}

    public var isComplete: Bool { checks != nil && words != nil }
    /// Solved at the first check without a hint.
    public var cleanRead: Bool { checks == 1 && hints == 0 }
    public var atPar: Bool { words != nil && words == par }

    /// The text a player shares. It gives nothing about the puzzle away.
    public func summary(day: Int) -> String {
        var lines = ["Loose Labels No. \(day)"]
        if let checks, let hints {
            var line = checks == 1 ? "Labeled at the first check" : "Labeled in \(checks) checks"
            if hints > 0 { line += ", with \(hints) \(hints == 1 ? "hint" : "hints")" }
            lines.append(line)
        }
        if let words, let par {
            lines.append(
                words == par
                    ? "Telegram: \(words) words, the fewest possible" : "Telegram: \(words) words (fewest: \(par))")
        }
        return lines.joined(separator: "\n")
    }
}

extension [Int: DayRecord] {
    /// Days in a row, up to today, with both halves done. A day still being played does not
    /// break the run.
    public func streak(today: Int) -> Int {
        var day = self[today]?.isComplete == true ? today : today - 1
        var length = 0
        while self[day]?.isComplete == true {
            length += 1
            day -= 1
        }
        return length
    }
}
