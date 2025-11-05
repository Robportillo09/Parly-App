import SwiftUI

public extension Color {
    /// Create a Color from a 0xRRGGBB integer and optional alpha (0.0 - 1.0)
    static func hex(_ rgb: Int, alpha: Double = 1.0) -> Color {
        let r = Double((rgb >> 16) & 0xFF) / 255.0
        let g = Double((rgb >> 8) & 0xFF) / 255.0
        let b = Double(rgb & 0xFF) / 255.0
        return Color(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}
