import ColorBook
import Foundation

/// Contrast as the accessibility guidelines (WCAG) measure it, from 1 (none) to 21.
public enum Luminance {
    public static func of(red: Double, green: Double, blue: Double) -> Double {
        func linear(_ part: Double) -> Double { part <= 0.04045 ? part / 12.92 : pow((part + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    public static func of(_ color: NamedColor) -> Double {
        let srgb = color.srgb
        return of(red: Double(srgb.red) / 255, green: Double(srgb.green) / 255, blue: Double(srgb.blue) / 255)
    }

    public static func contrast(_ one: Double, _ other: Double) -> Double {
        (max(one, other) + 0.05) / (min(one, other) + 0.05)
    }

    /// Whether black shows better than white on this color.
    public static func isBlackClearer(on color: NamedColor) -> Bool {
        contrast(of(color), 0) > contrast(of(color), 1)
    }
}
