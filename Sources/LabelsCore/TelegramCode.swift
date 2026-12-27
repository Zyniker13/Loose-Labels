/// A telegram as a short code: which shelf, and which slips. The friend's device rebuilds the
/// puzzle from it, so nothing passes through a server and no one can type a message into it.
public struct TelegramCode: Hashable, Codable, Sendable {
    /// Raised whenever a change to the generator, the book, or the wording would make an old
    /// seed produce a different puzzle.
    public static let edition: UInt8 = 1

    public let seed: UInt32
    public let choice: Choice

    public init(seed: UInt32, choice: Choice) {
        self.seed = seed
        self.choice = choice
    }

    public enum Problem: Error, Equatable, Sendable {
        /// Not a code, or one with a typing mistake.
        case unreadable
        /// A code from a version of the game with other puzzles.
        case otherEdition
    }

    /// Letters and digits that are hard to confuse when read aloud or copied by hand.
    private static let alphabet = Array("0123456789ABCDEFGHJKMNPQRSTVWXYZ")

    /// Sixty bits as twelve characters: edition 4, seed 32, slips 14, check 10.
    public var text: String {
        let body = UInt64(TelegramCode.edition) << 46 | UInt64(seed) << 14 | UInt64(choice.bits)
        let all = body << 10 | TelegramCode.check(body)
        var out = ""
        for index in 0..<12 {
            if index > 0 && index % 4 == 0 { out.append("-") }
            out.append(TelegramCode.alphabet[Int(all >> UInt64(55 - 5 * index) & 31)])
        }
        return out
    }

    public init(text: String) throws(Problem) {
        var all: UInt64 = 0
        var length = 0
        for character in text.uppercased() where character.isLetter || character.isNumber {
            let read: Character =
                switch character {
                case "O": "0"
                case "I", "L": "1"
                default: character
                }
            guard length < 12, let value = TelegramCode.alphabet.firstIndex(of: read) else { throw .unreadable }
            all = all << 5 | UInt64(value)
            length += 1
        }
        let body = all >> 10
        guard length == 12, all & 1023 == TelegramCode.check(body) else { throw .unreadable }
        guard UInt8(body >> 46) == TelegramCode.edition else { throw .otherEdition }
        self.init(seed: UInt32(truncatingIfNeeded: body >> 14), choice: Choice(bits: UInt16(body & 0x3FFF)))
    }

    /// Finds the code in a whole message, so a friend's telegram can be pasted as it came.
    public init(message: String) throws(Problem) {
        var problem = Problem.unreadable
        for word in message.split(whereSeparator: { $0.isWhitespace || $0 == "/" }) {
            do throws(Problem) {
                self = try TelegramCode(text: String(word))
                return
            } catch .otherEdition {
                problem = .otherEdition
            } catch {}
        }
        // A code read aloud may be typed in parts, with spaces between them.
        do throws(Problem) {
            self = try TelegramCode(text: message)
        } catch .otherEdition {
            throw .otherEdition
        } catch {
            throw problem
        }
    }

    private static func check(_ body: UInt64) -> UInt64 {
        var hash: UInt64 = 0xCBF2_9CE4_8422_2325
        for shift in stride(from: UInt64(0), to: 56, by: 8) {
            hash = (hash ^ (body >> shift & 255)) &* 0x100_0000_01B3
        }
        return (hash ^ hash >> 32 ^ hash >> 16) & 1023
    }

    /// The puzzle in the code, or nil if its slips do not settle the shelf.
    public func puzzle() -> ReadPuzzle? { WritePuzzle(seed: seed).telegram(choice) }
}
