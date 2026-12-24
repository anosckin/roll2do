import SwiftUI

public extension Color {
    /// The app's red. `Color.accentColor` ignores it inside a widget, where it's
    /// always blue, so this reads the color from the app's own assets.
    static let appAccent = Color("AccentColor", bundle: .main)

    /// The color as text, for `.animation(_:value:)`. A widget doesn't notice when
    /// a `Color` there changes, so the new one would show up with no animation.
    internal var animationValue: String {
        "\(self)"
    }
}
