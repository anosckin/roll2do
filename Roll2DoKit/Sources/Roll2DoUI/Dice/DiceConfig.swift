import SwiftUI

public struct DiceConfig: Sendable {
    public var colors: [Color]
    public var size: CGFloat
    public var fontSize: CGFloat

    public static let task = DiceConfig(
        colors: [Color.accentColor, Color.accentColor.opacity(0.7)],
        size: 190,
        fontSize: 70
    )
    public static let freeRoll = DiceConfig(
        colors: [Color.accentColor, Color.accentColor.opacity(0.7)],
        size: 160,
        fontSize: 50
    )

    public func with(colors: [Color]) -> DiceConfig {
        DiceConfig(colors: colors, size: size, fontSize: fontSize)
    }
}
