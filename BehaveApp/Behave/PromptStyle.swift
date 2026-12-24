import Foundation

enum PromptPosition: String, CaseIterable, Identifiable {
    case topLeft, topCenter, topRight, bottomLeft, bottomCenter, bottomRight

    var id: Self { self }

    var name: String {
        switch self {
        case .topLeft: return "Top left"
        case .topCenter: return "Top center"
        case .topRight: return "Top right"
        case .bottomLeft: return "Bottom left"
        case .bottomCenter: return "Bottom center"
        case .bottomRight: return "Bottom right"
        }
    }

    /// The origin that places a window of `size` in this position inside `area`.
    func origin(for size: CGSize, in area: CGRect) -> CGPoint {
        let x: CGFloat
        switch self {
        case .topLeft, .bottomLeft: x = area.minX
        case .topCenter, .bottomCenter: x = area.midX - size.width / 2
        case .topRight, .bottomRight: x = area.maxX - size.width
        }

        let y: CGFloat
        switch self {
        case .topLeft, .topCenter, .topRight: y = area.maxY - size.height
        case .bottomLeft, .bottomCenter, .bottomRight: y = area.minY
        }
        return CGPoint(x: x.rounded(), y: y.rounded())
    }
}

/// Background colors for the prompt. Each one is dark enough for white text.
enum PromptColor: String, CaseIterable, Identifiable {
    case green, blue, purple, red, graphite

    var id: Self { self }

    var name: String { rawValue.capitalized }

    /// sRGB components from 0 to 1.
    var rgb: (red: Double, green: Double, blue: Double) {
        switch self {
        case .green: return (0.08, 0.47, 0.25)
        case .blue: return (0.10, 0.36, 0.75)
        case .purple: return (0.42, 0.27, 0.72)
        case .red: return (0.72, 0.18, 0.18)
        case .graphite: return (0.20, 0.22, 0.25)
        }
    }

    /// WCAG contrast ratio between white text and this color.
    var contrastWithWhite: Double {
        func linear(_ c: Double) -> Double {
            c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        let luminance = 0.2126 * linear(rgb.red) + 0.7152 * linear(rgb.green) + 0.0722 * linear(rgb.blue)
        return 1.05 / (luminance + 0.05)
    }
}
