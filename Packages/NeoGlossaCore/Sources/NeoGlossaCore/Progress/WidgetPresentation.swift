import Foundation

/// Everything a widget face draws, already resolved for one moment in time.
/// The timeline provider derives it from the stored snapshot and the entry
/// date; the harness passes explicit values.
public struct WidgetPresentation: Equatable, Sendable {
    public var streakDays: Int
    public var todayDone: Bool
    public var dueToday: Int
    public var dueTomorrow: Int
    /// Monday through Sunday of the current week.
    public var studiedWeekdays: [Bool]
    /// Index into `studiedWeekdays` of today (0 = Monday).
    public var todayIndex: Int
    /// Hours until local midnight, rounded up.
    public var hoursLeft: Int

    public init(
        streakDays: Int, todayDone: Bool, dueToday: Int, dueTomorrow: Int,
        studiedWeekdays: [Bool], todayIndex: Int, hoursLeft: Int
    ) {
        self.streakDays = streakDays
        self.todayDone = todayDone
        self.dueToday = dueToday
        self.dueTomorrow = dueTomorrow
        self.studiedWeekdays = studiedWeekdays
        self.todayIndex = todayIndex
        self.hoursLeft = hoursLeft
    }

    /// The stored snapshot as it reads at `date`. A snapshot written on an
    /// earlier day is stale: today is not studied yet, whatever was still due
    /// (today's remainder plus what was due tomorrow) is due now, and a new
    /// week starts with an empty strip. The streak survives one unstudied
    /// day only while the snapshot's own day was studied: the store counts a
    /// streak through today when it is done, through yesterday when it is not.
    public init(snapshot: WidgetSnapshot, date: Date, calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: date)
        let written = calendar.startOfDay(for: snapshot.generatedAt)
        // Whole days from the snapshot's day to `date`'s day. Negative when
        // the snapshot is dated in the future (the clock went backwards): that
        // is stale too, since nothing in it is known to hold for today. Today
        // is not done, the streak and the week strip are reset, and only the
        // due count is kept (an overdue card is still due).
        let daysOld = calendar.dateComponents([.day], from: written, to: today).day ?? 0
        let fresh = daysOld == 0
        let fromFuture = daysOld < 0
        let todayIndex = Self.weekdayIndex(of: today, calendar: calendar)
        let sameWeek = !fromFuture
            && Self.monday(of: snapshot.generatedAt, calendar: calendar) == Self.monday(of: date, calendar: calendar)
        let streakHolds = fresh || (snapshot.todayDone && daysOld == 1)
        self.init(
            streakDays: streakHolds ? snapshot.streakDays : 0,
            todayDone: fresh && snapshot.todayDone,
            dueToday: fresh || fromFuture ? snapshot.dueToday : snapshot.dueToday + snapshot.dueTomorrow,
            dueTomorrow: fresh || fromFuture ? snapshot.dueTomorrow : 0,
            studiedWeekdays: sameWeek ? snapshot.studiedWeekdays : Array(repeating: false, count: 7),
            todayIndex: todayIndex,
            hoursLeft: Self.hoursLeft(at: date, calendar: calendar)
        )
    }

    /// Hours until the next local midnight, rounded up and never below 1, so
    /// the last hour reads "1 h left" and a whole-hour entry (18:00) reads
    /// exactly what is left (6).
    public static func hoursLeft(at date: Date, calendar: Calendar = .current) -> Int {
        guard let midnight = midnight(after: date, calendar: calendar) else { return 1 }
        return max(1, Int((midnight.timeIntervalSince(date) / 3600).rounded(.up)))
    }

    public static func midnight(after date: Date, calendar: Calendar = .current) -> Date? {
        calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: date))
    }

    /// 0 = Monday ... 6 = Sunday.
    private static func weekdayIndex(of day: Date, calendar: Calendar) -> Int {
        (calendar.component(.weekday, from: day) + 5) % 7
    }

    private static func monday(of date: Date, calendar: Calendar) -> Date? {
        let day = calendar.startOfDay(for: date)
        return calendar.date(byAdding: .day, value: -weekdayIndex(of: day, calendar: calendar), to: day)
    }

    public var accessibilityLabel: String {
        if todayDone {
            return "Done for today. \(streakDays) day streak. Tomorrow: \(dueTomorrow) due."
        }
        let hours = hoursLeft == 1 ? "1 hour left" : "\(hoursLeft) hours left"
        let cards = dueToday == 1 ? "1 card due" : "\(dueToday) cards due"
        return "\(streakDays) day streak. Ends tonight, \(hours). \(cards)."
    }
}
