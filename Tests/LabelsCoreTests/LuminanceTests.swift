import ColorBook
import Testing

@testable import LabelsCore

@Suite struct LuminanceTests {
    /// The color numbers are small text straight on the paint, so they need a contrast of 4.5.
    @Test func blackOrWhiteShowsOnEveryPaint() {
        for color in NameBook.ridgway1912.entries {
            let mark: Double = Luminance.isBlackClearer(on: color) ? 0 : 1
            #expect(Luminance.contrast(Luminance.of(color), mark) >= 4.5, "\(color.name)")
        }
    }

    @Test func blackOnWhiteIsTwentyOne() {
        #expect(abs(Luminance.contrast(Luminance.of(red: 1, green: 1, blue: 1), 0) - 21) < 0.001)
    }
}
