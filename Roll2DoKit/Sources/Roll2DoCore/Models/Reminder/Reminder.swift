import Foundation

/// A time to be reminded to roll, on the days it applies to. A task can have
/// several, so each day can have its own times. The time is wall clock time, so
/// 9:00 stays 9:00 when the user travels.
public struct Reminder: Identifiable, Hashable, Sendable {
    public let id: UUID
    public var hour: Int
    public var minute: Int
    public var weekdays: Set<Weekday>

    public init(
        id: UUID = UUID(),
        hour: Int,
        minute: Int = 0,
        weekdays: Set<Weekday> = Set(Weekday.allCases)
    ) {
        self.id = id
        self.hour = hour
        self.minute = minute
        self.weekdays = weekdays
    }

    /// Date pickers work with a `Date`, but only its hour and minute mean anything here.
    public var time: Date {
        get {
            Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: .now) ?? .now
        }
        set {
            let parts = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            hour = parts.hour ?? hour
            minute = parts.minute ?? minute
        }
    }

    public var minutesAfterMidnight: Int {
        hour * 60 + minute
    }

    public var summary: String {
        "\(daysDescription) at \(time.formatted(date: .omitted, time: .shortened))"
    }

    /// When it last went off, up to and including `date`.
    public func lastTime(upTo date: Date) -> Date? {
        // The search leaves out the date it starts from.
        times { Calendar.current.nextDate(after: date + 1, matching: $0, matchingPolicy: .nextTime, direction: .backward) }.max()
    }

    /// Every time it goes off after `start`, up to and including `end`.
    public func times(after start: Date, upTo end: Date) -> [Date] {
        var found: [Date] = []
        var latest = start
        while let next = times({ Calendar.current.nextDate(after: latest, matching: $0, matchingPolicy: .nextTime) }).min(),
              next <= end
        {
            found.append(next)
            latest = next
        }
        return found
    }

    /// One date per day it applies to, or just one when that's every day.
    private func times(_ find: (DateComponents) -> Date?) -> [Date] {
        let time = DateComponents(hour: hour, minute: minute, second: 0)
        if weekdays.count == Weekday.allCases.count { return [find(time)].compactMap(\.self) }
        return weekdays.compactMap { day in
            var moment = time
            moment.weekday = day.rawValue
            return find(moment)
        }
    }

    private var daysDescription: String {
        if weekdays.count == Weekday.allCases.count { return "Every day" }
        if weekdays == [.saturday, .sunday] { return "Weekends" }
        if weekdays == [.monday, .tuesday, .wednesday, .thursday, .friday] { return "Weekdays" }
        return Weekday.inCalendarOrder.filter(weekdays.contains).map(\.shortName).joined(separator: ", ")
    }
}
