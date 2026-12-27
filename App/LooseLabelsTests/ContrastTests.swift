import LabelsCore
import SwiftUI
import Testing

@testable import LooseLabels

/// Text needs a contrast of 4.5 against what is behind it. The core's tests check the marks on the paint.
@MainActor
@Suite struct ContrastTests {
    @Test(arguments: [ColorScheme.light, .dark])
    func textShowsOnWhatIsBehindIt(_ scheme: ColorScheme) {
        for back in [Look.paper, Look.wall] {
            for text in [Look.ink, Look.faintInk, Look.warning] {
                #expect(contrast(text, back, scheme) >= 4.5, "\(text) on \(back)")
            }
        }
        // The dark button is ink with wall-colored words.
        #expect(contrast(Look.wall, Look.ink, scheme) >= 4.5)
    }

    private func contrast(_ one: Color, _ other: Color, _ scheme: ColorScheme) -> Double {
        var environment = EnvironmentValues()
        environment.colorScheme = scheme
        let (first, second) = (one.resolve(in: environment), other.resolve(in: environment))
        return Luminance.contrast(luminance(first), luminance(second))
    }

    private func luminance(_ color: Color.Resolved) -> Double {
        Luminance.of(red: Double(color.red), green: Double(color.green), blue: Double(color.blue))
    }
}
