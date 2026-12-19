import SwiftUI
import UIKit

/// The app's colors: a navy header, lime green for what is chosen or the main action, and
/// pale blue for controls, on a light blue-grey page. Each has a dark-mode version.
enum Theme {
    /// Space between the navy header and the first box, the same as on list pages like Golfers.
    static let topGap: CGFloat = 35
    static let navy = Color(hex: 0x1D2B39)
    static let lime = Color(hex: 0x8CC63F)
    /// Text on lime, which stays dark in both modes.
    static let onLime = Color(hex: 0x1D2B39)
    /// Main text: navy, or white in dark mode.
    static let ink = Color(light: 0x1D2B39, dark: 0xF2F6F9)
    /// Pale blue behind buttons and steppers that aren't chosen.
    static let pill = Color(light: 0xD6E4EE, dark: 0x2C3E4F)
    /// The page behind the boxes.
    static let page = Color(light: 0xEAF0F5, dark: 0x0F1820)
    /// Money won and lost, as text: a deeper green than lime so it reads on white.
    static let win = Color(light: 0x3E7D1E, dark: 0x8CC63F)
    static let loss = Color(light: 0xD64545, dark: 0xF07070)
    /// Boxes and bars.
    static let card = Color(light: 0xFFFFFF, dark: 0x1B2733)
}

extension Color {
    init(hex: UInt32) {
        self.init(uiColor: UIColor(hex: hex))
    }

    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

private extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}
