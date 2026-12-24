import SwiftUI

public struct DiceConfig: Sendable {
    public var color: Color
    public var size: CGFloat
    public var fontSize: CGFloat
    /// A flat white die with a green number, for on top of the green.
    public private(set) var isInverted = false

    public init(color: Color, size: CGFloat, fontSize: CGFloat) {
        self.color = color
        self.size = size
        self.fontSize = fontSize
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

    /// The same die for a natural 20, when everything behind it is green.
    public func inverted() -> DiceConfig {
        var config = with(color: .white)
        config.isInverted = true
        return config
    }
}
