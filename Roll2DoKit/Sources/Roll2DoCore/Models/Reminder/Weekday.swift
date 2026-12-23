import Foundation

/// Raw values match `Calendar`, where Sunday is 1.
public enum Weekday: Int, CaseIterable, Identifiable, Sendable {
    case sunday = 1
    case monday
    case tuesday
    case wednesday
    case thursday
    case friday
    case saturday

    public var id: Int {
        rawValue
    }

    public var name: String {
        Calendar.current.weekdaySymbols[rawValue - 1]
    }

    public var shortName: String {
        Calendar.current.shortWeekdaySymbols[rawValue - 1]
    }

    public var initial: String {
        Calendar.current.veryShortWeekdaySymbols[rawValue - 1]
    }

    /// Starts on the day the user's calendar does.
    public static var inCalendarOrder: [Weekday] {
        let first = Calendar.current.firstWeekday
        return allCases.sorted { ($0.rawValue - first + 7) % 7 < ($1.rawValue - first + 7) % 7 }
    }
}
