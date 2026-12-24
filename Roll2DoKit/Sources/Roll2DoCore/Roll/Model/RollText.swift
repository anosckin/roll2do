import Foundation

/// What a DC means in words, the same in the app and in its widgets.
public enum RollText {
    public static let natural20 = "Natural 20!"

    public static func target(_ dc: Int) -> String {
        switch dc {
        case ...1: "You can't miss"
        case 20...: "Roll a 20"
        default: "Roll \(dc) or higher"
        }
    }

    /// After a miss against `dc`.
    public static func nextTarget(_ nextDC: Int, after dc: Int) -> String {
        if nextDC <= 1 {
            "Next time you can't miss."
        } else if nextDC < dc {
            "Next time you only need \(nextDC)."
        } else if nextDC >= 20 {
            "You still need a 20."
        } else {
            "You still need \(nextDC) or higher."
        }
    }

    /// The same in fewer words, for where there is only one short line.
    public static func shortNextTarget(_ nextDC: Int) -> String {
        nextDC <= 1 ? "Can't miss next time" : "Need \(nextDC) next time"
    }
}
