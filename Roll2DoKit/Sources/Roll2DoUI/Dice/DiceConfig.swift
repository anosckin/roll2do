import SwiftUI

public struct DiceConfig: Sendable {
    public var colors: [Color]
    public var size: CGFloat
    public var fontSize: CGFloat

    public init(colors: [Color], size: CGFloat, fontSize: CGFloat) {
        self.colors = colors
        self.size = size
        self.fontSize = fontSize
    }

    /// For a widget, where the size depends on the phone.
    public static func widget(size: CGFloat, color: Color = .appAccent) -> DiceConfig {
        DiceConfig(colors: [color, color.opacity(0.7)], size: size, fontSize: size * 0.37)
    }

    public static let task = DiceConfig(
        colors: [Color.appAccent, Color.appAccent.opacity(0.7)],
        size: 190,
        fontSize: 70
    )
    public static let freeRoll = DiceConfig(
        colors: [Color.appAccent, Color.appAccent.opacity(0.7)],
        size: 160,
        fontSize: 50
    )

    public func with(colors: [Color]) -> DiceConfig {
        DiceConfig(colors: colors, size: size, fontSize: fontSize)
    }
}
