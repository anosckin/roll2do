import SwiftUI

public extension Color {
    /// The app's red. `Color.accentColor` ignores it inside a widget, where it's
    /// always blue, so this reads the color from the app's own assets.
    static let appAccent = Color("AccentColor", bundle: .main)
}
