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
