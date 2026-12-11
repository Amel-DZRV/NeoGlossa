import Foundation

/// Day arithmetic for the streak and the home calendar.
///
/// Every calendar day counts, weekends included: a day is "studied" when at
/// least one card was answered on it, and the streak is the run of studied
/// days ending today. Pure, so the rules are tested without SwiftData.
public enum StudyCalendar {

    /// Consecutive studied days ending today, or ending yesterday when today
    /// has not been studied yet (an unfinished day is not a break).
    public static func streak(
        studiedDays: some Collection<Date>, now: Date, calendar: Calendar = .current
    ) -> Int {
        let days = Set(studiedDays.map { calendar.startOfDay(for: $0) })
        guard !days.isEmpty else { return 0 }

        var cursor = calendar.startOfDay(for: now)
        if !days.contains(cursor) {
            cursor = calendar.date(byAdding: .day, value: -1, to: cursor) ?? cursor
        }
        var count = 0
        while days.contains(cursor) {
            count += 1
            cursor = calendar.date(byAdding: .day, value: -1, to: cursor) ?? cursor
        }
        return count
    }
}

/// The current month as the Home calendar draws it.
public struct MonthSummary: Sendable, Equatable {
    /// "December" in the calendar's locale.
    public let name: String
    public let year: Int
    public let dayCount: Int
    /// Day-of-month numbers (1...dayCount) with at least one answered card.
    public let studiedDays: Set<Int>
    /// Today's day-of-month number.
    public let today: Int
    public let todayStudied: Bool
}

extension StudyCalendar {

    public static func month(
        studiedDays: some Collection<Date>, now: Date, calendar: Calendar = .current
    ) -> MonthSummary {
        let parts = calendar.dateComponents([.year, .month, .day], from: now)
        let year = parts.year ?? 1970
        let month = parts.month ?? 1
        let today = parts.day ?? 1
        let dayCount = calendar.range(of: .day, in: .month, for: now)?.count ?? 30

        var studied = Set<Int>()
        for date in studiedDays {
            let other = calendar.dateComponents([.year, .month, .day], from: date)
            if other.year == year, other.month == month, let day = other.day { studied.insert(day) }
        }
        return MonthSummary(
            name: calendar.monthSymbols[month - 1],
            year: year, dayCount: dayCount, studiedDays: studied,
            today: today, todayStudied: studied.contains(today)
        )
    }

    /// Whether each day of the current week, Monday first, was studied.
    /// Monday-first whatever the locale, because the widget draws M T W T F S S.
    public static func studiedWeekdays(
        studiedDays: some Collection<Date>, now: Date, calendar: Calendar = .current
    ) -> [Bool] {
        let days = Set(studiedDays.map { calendar.startOfDay(for: $0) })
        let today = calendar.startOfDay(for: now)
        let sinceMonday = (calendar.component(.weekday, from: today) + 5) % 7  // Sunday = 1
        guard let monday = calendar.date(byAdding: .day, value: -sinceMonday, to: today) else {
            return Array(repeating: false, count: 7)
        }
        return (0..<7).map { offset in
            calendar.date(byAdding: .day, value: offset, to: monday).map(days.contains) ?? false
        }
    }
}
