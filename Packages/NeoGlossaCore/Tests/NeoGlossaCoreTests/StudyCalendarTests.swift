import Foundation
import Testing
@testable import NeoGlossaCore

@Suite("Streak counts every calendar day")
struct StudyCalendarTests {

    let calendar = Calendar(identifier: .gregorian)

    private func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: monday)!
    }

    @Test("A streak spans a weekend when the weekend was studied")
    func spansWeekend() {
        // Fri, Sat, Sun, Mon of the week after.
        let studied = [day(4), day(5), day(6), day(7)]
        #expect(StudyCalendar.streak(studiedDays: studied, now: day(7), calendar: calendar) == 4)
    }

    @Test("A skipped weekend breaks the streak")
    func skippedWeekendBreaks() {
        let studied = [day(3), day(4), day(7)]  // Thu, Fri, next Mon
        #expect(StudyCalendar.streak(studiedDays: studied, now: day(7), calendar: calendar) == 1)
    }

    @Test("Today not yet studied does not break a streak ending yesterday")
    func todayPending() {
        let studied = [day(4), day(5)]  // Fri, Sat
        #expect(StudyCalendar.streak(studiedDays: studied, now: day(6), calendar: calendar) == 2)
    }

    @Test("A gap of a full day resets it to zero")
    func gapResets() {
        #expect(StudyCalendar.streak(studiedDays: [day(0)], now: day(2), calendar: calendar) == 0)
        #expect(StudyCalendar.streak(studiedDays: [Date](), now: day(2), calendar: calendar) == 0)
    }

    @Test("Several answers on one day count once")
    func duplicatesCountOnce() {
        let studied = [day(0), day(0).addingTimeInterval(3600), day(1)]
        #expect(StudyCalendar.streak(studiedDays: studied, now: day(1), calendar: calendar) == 2)
    }
}
