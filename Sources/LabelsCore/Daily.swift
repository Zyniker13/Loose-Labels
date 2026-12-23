import ColorBook

/// The puzzle of the day. Day 1 is 1 January 2027; everyone on the same date gets the same two
/// halves. Dates come from the caller, so nothing here reads a clock.
public enum Daily {
    /// Days since 1 January 2027, plus one, for a date in the Gregorian calendar.
    public static func number(year: Int, month: Int, day: Int) -> Int {
        dayCount(year, month, day) - dayCount(2027, 1, 1) + 1
    }

    /// Howard Hinnant's days-from-civil count.
    private static func dayCount(_ year: Int, _ month: Int, _ day: Int) -> Int {
        let y = month <= 2 ? year - 1 : year
        let era = (y >= 0 ? y : y - 399) / 400
        let yearOfEra = y - era * 400
        let dayOfYear = (153 * (month + (month > 2 ? -3 : 9)) + 2) / 5 + day - 1
        return era * 146_097 + yearOfEra * 365 + yearOfEra / 4 - yearOfEra / 100 + dayOfYear
    }

    public static func readSeed(_ number: Int) -> UInt32 { seed(number, salt: 0x5245_4144) }
    public static func writeSeed(_ number: Int) -> UInt32 { seed(number, salt: 0x5752_4954) }

    private static func seed(_ number: Int, salt: UInt64) -> UInt32 {
        UInt32(truncatingIfNeeded: SplitMix64.derive(from: UInt64(bitPattern: Int64(number)) ^ salt << 32) >> 32)
    }
}
