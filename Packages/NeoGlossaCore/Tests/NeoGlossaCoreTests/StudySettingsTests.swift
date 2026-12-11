import Testing
@testable import NeoGlossaCore

@Suite("Daily minutes and the derived new-word count")
struct StudySettingsTests {

    @Test("New words per day at the calibration points")
    func formula() {
        #expect(StudySettings.newWordsPerDay(minutes: 45) == 8)
        #expect(StudySettings.newWordsPerDay(minutes: 10) == 2)
        #expect(StudySettings.newWordsPerDay(minutes: 120) == 21)
    }

    @Test("The result is never below one, even for out-of-range minutes")
    func floorAtOne() {
        #expect(StudySettings.newWordsPerDay(minutes: 0) == 2)    // clamped to 10 first
        #expect(StudySettings.newWordsPerDay(minutes: -50) == 2)
        #expect(StudySettings.newWordsPerDay(minutes: 1000) == 21)
    }

    @Test("Minutes clamp to 10...120 and snap to steps of 5")
    func clamping() {
        #expect(StudySettings.clamp(minutes: 3) == 10)
        #expect(StudySettings.clamp(minutes: 500) == 120)
        #expect(StudySettings.clamp(minutes: 47) == 45)
        #expect(StudySettings.clamp(minutes: 48) == 50)
        #expect(StudySettings.clamp(minutes: 45) == 45)
        #expect(StudySettings.defaultMinutes == 45)
    }
}
