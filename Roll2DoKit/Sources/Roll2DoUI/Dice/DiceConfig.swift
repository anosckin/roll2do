import SwiftUI

public struct DiceConfig: Sendable {
    public var color: Color
    /// Without the shading toward the bottom.
    public var isFlat: Bool
    public var size: CGFloat
    public var fontSize: CGFloat
    public var numberColor: Color

    public init(
        color: Color,
        isFlat: Bool = false,
        size: CGFloat,
        fontSize: CGFloat,
        numberColor: Color = .white
    ) {
        self.color = color
        self.isFlat = isFlat
        self.size = size
        self.fontSize = fontSize
        self.numberColor = numberColor
    }

    /// For a widget, where the size depends on the phone.
    public static func widget(size: CGFloat, color: Color = .appAccent) -> DiceConfig {
        DiceConfig(color: color, size: size, fontSize: size * 0.37)
    }

    public static let task = DiceConfig(
        color: .appAccent,
        size: 190,
        fontSize: 70
    )
    public static let freeRoll = DiceConfig(
        color: .appAccent,
        size: 160,
        fontSize: 50
    )

    public func with(color: Color) -> DiceConfig {
        DiceConfig(color: color, size: size, fontSize: fontSize)
    }

    /// The same die, smaller or bigger.
    public func with(size newSize: CGFloat) -> DiceConfig {
        var config = self
        config.size = newSize
        config.fontSize = fontSize * newSize / size
        return config
    }

    /// A white die, for on top of `color`.
    public func inverted(on color: Color) -> DiceConfig {
        DiceConfig(color: .white, isFlat: true, size: size, fontSize: fontSize, numberColor: color)
    }
}
