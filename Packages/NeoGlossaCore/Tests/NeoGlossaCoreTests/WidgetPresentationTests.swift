import Foundation
import Testing
@testable import NeoGlossaCore

@Suite("Widget presentation: stale snapshots, hours left, week strip")
struct WidgetPresentationTests {

    private static func calendar(_ zone: String) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "en_US")
        calendar.timeZone = TimeZone(identifier: zone)!
        return calendar
    }

    private let berlin = WidgetPresentationTests.calendar("Europe/Berlin")

    private func date(
        _ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0, _ second: Int = 0,
        calendar: Calendar? = nil
    ) -> Date {
        (calendar ?? berlin).date(from: DateComponents(
            year: year, month: month, day: day, hour: hour, minute: minute, second: second
        ))!
    }

    /// Wednesday 2026-12-09, so Monday is the 7th and today's index is 2.
    private func snapshot(
        written: Date, streak: Int = 5, done: Bool, today: Int = 4, tomorrow: Int = 7,
        week: [Bool] = [true, true, false, false, false, false, false]
    ) -> WidgetSnapshot {
        WidgetSnapshot(
            streakDays: streak, todayDone: done, dueToday: today, dueTomorrow: tomorrow,
            studiedWeekdays: week, generatedAt: written
        )
    }

    private func presentation(_ snapshot: WidgetSnapshot, at date: Date) -> WidgetPresentation {
        WidgetPresentation(snapshot: snapshot, date: date, calendar: berlin)
    }

    // MARK: Staleness

    @Test("A snapshot written today is shown as it is")
    func fresh() {
        let written = date(2026, 12, 9, 8, 0)
        let shown = presentation(snapshot(written: written, done: true), at: date(2026, 12, 9, 9, 41))
        #expect(shown.streakDays == 5)
        #expect(shown.todayDone)
        #expect(shown.dueToday == 4)
        #expect(shown.dueTomorrow == 7)
        #expect(shown.studiedWeekdays == [true, true, false, false, false, false, false])
        #expect(shown.todayIndex == 2)
    }

    @Test("Written late yesterday and done: the streak survives, today is not done, due merges")
    func oneDayOldDone() {
        let written = date(2026, 12, 8, 23, 50)
        let shown = presentation(snapshot(written: written, done: true), at: date(2026, 12, 9, 0, 10))
        #expect(shown.streakDays == 5)
        #expect(!shown.todayDone)
        #expect(shown.dueToday == 11)
        #expect(shown.dueTomorrow == 0)
        // Same Monday-to-Sunday week, so the strip is kept.
        #expect(shown.studiedWeekdays == [true, true, false, false, false, false, false])
    }

    @Test("Written yesterday and not done: the streak is gone")
    func oneDayOldNotDone() {
        let written = date(2026, 12, 8, 12, 0)
        let shown = presentation(snapshot(written: written, done: false), at: date(2026, 12, 9, 9, 41))
        #expect(shown.streakDays == 0)
        #expect(!shown.todayDone)
        #expect(shown.dueToday == 11)
        #expect(shown.dueTomorrow == 0)
    }

    @Test("Two or more days old: no streak even if that day was done, due merges")
    func twoDaysOld() {
        let written = date(2026, 12, 7, 12, 0)
        let shown = presentation(snapshot(written: written, done: true), at: date(2026, 12, 9, 9, 41))
        #expect(shown.streakDays == 0)
        #expect(!shown.todayDone)
        #expect(shown.dueToday == 11)
        #expect(shown.dueTomorrow == 0)
        let longAgo = presentation(snapshot(written: date(2026, 11, 1, 12, 0), done: true), at: date(2026, 12, 9, 9, 41))
        #expect(longAgo.streakDays == 0)
        #expect(longAgo.dueToday == 11)
    }

    @Test("A snapshot dated in the future is stale: nothing done, no streak, empty week, due kept")
    func futureDated() {
        let written = date(2026, 12, 11, 12, 0)
        let shown = presentation(snapshot(written: written, done: true), at: date(2026, 12, 9, 9, 41))
        #expect(shown.streakDays == 0)
        #expect(!shown.todayDone)
        #expect(shown.dueToday == 4)
        #expect(shown.dueTomorrow == 7)
        #expect(shown.studiedWeekdays == Array(repeating: false, count: 7))
        #expect(shown.todayIndex == 2)
    }

    @Test("A snapshot from an earlier week starts a new week with an empty strip")
    func weekReset() {
        // Sunday 6 Dec, studied; shown on Monday 7 Dec.
        let sunday = snapshot(
            written: date(2026, 12, 6, 20, 0), done: true,
            week: [true, true, true, true, true, true, true]
        )
        let monday = presentation(sunday, at: date(2026, 12, 7, 7, 0))
        #expect(monday.studiedWeekdays == Array(repeating: false, count: 7))
        #expect(monday.todayIndex == 0)
        #expect(monday.streakDays == 5)
        // Friday to Sunday of the same week keeps the strip.
        let friday = snapshot(
            written: date(2026, 12, 4, 20, 0), done: true,
            week: [true, true, true, true, true, false, false]
        )
        let sundayView = presentation(friday, at: date(2026, 12, 6, 7, 0))
        #expect(sundayView.studiedWeekdays == [true, true, true, true, true, false, false])
        #expect(sundayView.todayIndex == 6)
    }

    @Test("Today's index runs Monday = 0 to Sunday = 6")
    func todayIndex() {
        let written = date(2026, 12, 7, 8, 0)
        let expected = [(7, 0), (8, 1), (9, 2), (10, 3), (11, 4), (12, 5), (13, 6)]
        for (day, index) in expected {
            let shown = presentation(snapshot(written: written, done: true), at: date(2026, 12, day, 12, 0))
            #expect(shown.todayIndex == index)
        }
    }

    @Test("The day count is whole calendar days, not 24-hour spans, across a DST change")
    func daysOldAcrossDST() {
        // Written 23:30 on the 28th, shown 00:30 on the 29th (the 23-hour day):
        // one day old, so a done snapshot keeps its streak.
        let spring = presentation(
            snapshot(written: date(2026, 3, 28, 23, 30), done: true), at: date(2026, 3, 29, 0, 30)
        )
        #expect(spring.streakDays == 5)
        #expect(!spring.todayDone)
        // Written 12:00 on 24 Oct, shown 12:00 on 26 Oct, across the 25-hour day: two days.
        let autumn = presentation(
            snapshot(written: date(2026, 10, 24, 12, 0), done: true), at: date(2026, 10, 26, 12, 0)
        )
        #expect(autumn.streakDays == 0)
        // Written the evening of the 25th (the 25-hour day), shown the 26th: one day.
        let after = presentation(
            snapshot(written: date(2026, 10, 25, 23, 0), done: true), at: date(2026, 10, 26, 0, 5)
        )
        #expect(after.streakDays == 5)
    }

    // MARK: Hours left

    @Test("09:41 has 14 h 19 min left, which rounds up to 15")
    func hoursLeftMidMorning() {
        #expect(WidgetPresentation.hoursLeft(at: date(2026, 12, 9, 9, 41), calendar: berlin) == 15)
    }

    @Test("A whole hour reads exactly what is left")
    func hoursLeftWholeHour() {
        #expect(WidgetPresentation.hoursLeft(at: date(2026, 12, 9, 18, 0), calendar: berlin) == 6)
        #expect(WidgetPresentation.hoursLeft(at: date(2026, 12, 9, 23, 0), calendar: berlin) == 1)
        #expect(WidgetPresentation.hoursLeft(at: date(2026, 12, 9, 0, 0), calendar: berlin) == 24)
    }

    @Test("The last hour and the last minute read 1, never 0")
    func hoursLeftLastHour() {
        #expect(WidgetPresentation.hoursLeft(at: date(2026, 12, 9, 23, 1), calendar: berlin) == 1)
        #expect(WidgetPresentation.hoursLeft(at: date(2026, 12, 9, 23, 59), calendar: berlin) == 1)
        #expect(WidgetPresentation.hoursLeft(at: date(2026, 12, 9, 23, 59, 59), calendar: berlin) == 1)
    }

    @Test("The 23-hour spring day counts 23 hours at its start and what is left after the jump")
    func hoursLeftSpringForward() {
        #expect(WidgetPresentation.hoursLeft(at: date(2026, 3, 29, 0, 0), calendar: berlin) == 23)
        // 01:00 CET, an hour before the clocks jump: 22 real hours remain.
        #expect(WidgetPresentation.hoursLeft(at: date(2026, 3, 29, 1, 0), calendar: berlin) == 22)
        // 12:00 CEST: 12 hours to midnight.
        #expect(WidgetPresentation.hoursLeft(at: date(2026, 3, 29, 12, 0), calendar: berlin) == 12)
    }

    @Test("The 25-hour autumn day counts 25 hours at its start")
    func hoursLeftFallBack() {
        #expect(WidgetPresentation.hoursLeft(at: date(2026, 10, 25, 0, 0), calendar: berlin) == 25)
        #expect(WidgetPresentation.hoursLeft(at: date(2026, 10, 25, 12, 0), calendar: berlin) == 12)
    }

    @Test("Midnight after a date is the start of the next local day")
    func midnightAfter() {
        #expect(
            WidgetPresentation.midnight(after: date(2026, 12, 9, 9, 41), calendar: berlin)
                == date(2026, 12, 10)
        )
        #expect(
            WidgetPresentation.midnight(after: date(2026, 3, 29, 12, 0), calendar: berlin)
                == date(2026, 3, 30)
        )
    }

    @Test("The presentation carries the hours left for its own date")
    func presentationHoursLeft() {
        let written = date(2026, 12, 9, 8, 0)
        let shown = presentation(snapshot(written: written, done: false), at: date(2026, 12, 9, 9, 41))
        #expect(shown.hoursLeft == 15)
    }

    // MARK: Accessibility

    @Test("The label reads done, or the streak, hours and cards left")
    func accessibility() {
        let done = WidgetPresentation(
            streakDays: 3, todayDone: true, dueToday: 0, dueTomorrow: 9,
            studiedWeekdays: [], todayIndex: 0, hoursLeft: 4
        )
        #expect(done.accessibilityLabel == "Done for today. 3 day streak. Tomorrow: 9 due.")
        let open = WidgetPresentation(
            streakDays: 3, todayDone: false, dueToday: 1, dueTomorrow: 0,
            studiedWeekdays: [], todayIndex: 0, hoursLeft: 1
        )
        #expect(open.accessibilityLabel == "3 day streak. Ends tonight, 1 hour left. 1 card due.")
        var many = open
        many.hoursLeft = 6
        many.dueToday = 12
        #expect(many.accessibilityLabel == "3 day streak. Ends tonight, 6 hours left. 12 cards due.")
    }
}
