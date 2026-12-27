import LabelsCore
import SwiftUI

/// The walls are a plain mid gray in both appearances, because any tint would shift how the
/// paint looks.
enum Look {
    static let wall = Color("Wall")
    static let paper = Color("Paper")
    static let ink = Color("Ink")
    static let faintInk = Color("FaintInk")
    static let metal = Color("Metal")
    static let shelf = Color("ShelfMetal")
    static let warning = Color("Warning")

    /// Cans beside the slips grow with the window, up to a comfortable size.
    static func canHeight(in height: CGFloat) -> CGFloat { min(180, max(92, (height - 260) / 3)) }

    static let labelFont = Font.system(.callout, design: .serif, weight: .bold)
}

extension Can {
    var paint: Color {
        let srgb = color.srgb
        return Color(
            .sRGB, red: Double(srgb.red) / 255, green: Double(srgb.green) / 255, blue: Double(srgb.blue) / 255)
    }

    /// Black or white, whichever shows better on this paint. It goes by the paint as the screen shows it, because the
    /// measured lightness and the screen's color can disagree about which one that is.
    var markColor: Color { Luminance.isBlackClearer(on: color) ? .black : .white }

    var spokenColor: String {
        "\(color.point.spokenDescription), lightness \(lightnessNumber), boldness \(boldnessNumber)"
    }
}

/// The paper label: the name in bold, and what it is named after beside it.
struct LabelCard: View {
    let can: Can
    var stacked = false
    var isSelected = false
    var isFixed = false

    var body: some View {
        Group {
            if stacked {
                VStack(spacing: 0) { words }
            } else {
                // A long name takes a second line before it takes smaller letters.
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 5) { words }
                    VStack(spacing: 0) { words }
                }
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .padding(.horizontal, 8)
        .padding(.vertical, stacked ? 5 : 8)
        .frame(maxWidth: .infinity, minHeight: stacked ? 0 : 44)
        .background {
            // Only the paper casts a shadow. On the whole card, the words would cast one too and look smeared.
            RoundedRectangle(cornerRadius: 3)
                .fill(Look.paper)
                .shadow(color: .black.opacity(0.18), radius: 1, y: 1)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 3)
                .strokeBorder(Color.accentColor, lineWidth: isSelected ? 3 : 0)
        }
    }

    @ViewBuilder private var words: some View {
        Text(can.label)
            .font(Look.labelFont)
            .foregroundStyle(Look.ink)
            // Only a name that can break between words may take two lines. One long word shrinks instead.
            .lineLimit(can.label.contains { $0 == "-" || $0 == " " } ? 2 : 1)
            .multilineTextAlignment(.center)
        HStack(spacing: 3) {
            if isFixed { Image(systemName: "pin.fill").imageScale(.small) }
            Text(can.kind.rawValue)
        }
        .font(.caption)
        .foregroundStyle(Look.faintInk)
    }
}

/// A button that fills its row.
struct WideButtonStyle: ButtonStyle {
    var isProminent = true
    /// On a note, a plain button needs a fill that is not paper.
    var isOnPaper = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: 48)
            .foregroundStyle(isProminent ? AnyShapeStyle(Look.wall) : AnyShapeStyle(Look.ink))
            .background(
                isProminent ? AnyShapeStyle(Look.ink) : AnyShapeStyle(isOnPaper ? Look.wall : Look.paper),
                in: .rect(cornerRadius: 8)
            )
            .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.7)
            .contentShape(.rect)
    }
}

/// Text on a sheet of paper, for messages under the shelf.
struct Note<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) { content }
            .foregroundStyle(Look.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(Look.paper, in: .rect(cornerRadius: 6))
    }
}
