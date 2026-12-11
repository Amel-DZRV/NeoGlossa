import Foundation

/// The one setting: how many minutes a day the user wants to study.
///
/// Everything else the daily load depends on is derived from it, so there is
/// no separate "new words per day" control to drift out of step with it.
public enum StudySettings {

    public static let minutesRange: ClosedRange<Int> = 10...120
    public static let minutesStep = 5
    public static let defaultMinutes = 45

    /// 45 minutes is the calibration point: it affords 8 new words a day.
    private static let referenceMinutes = 45.0
    private static let referenceNewWords = 8.0

    /// Pull a raw value onto the allowed range and the 5-minute grid.
    public static func clamp(minutes: Int) -> Int {
        let bounded = min(max(minutes, minutesRange.lowerBound), minutesRange.upperBound)
        let snapped = (Double(bounded) / Double(minutesStep)).rounded() * Double(minutesStep)
        return min(max(Int(snapped), minutesRange.lowerBound), minutesRange.upperBound)
    }

    /// New words per day: `max(1, round(minutes x 8 / 45))`. 45 -> 8, 10 -> 2,
    /// 120 -> 21. Also the daily cap the throttle enforces.
    public static func newWordsPerDay(minutes: Int) -> Int {
        let clamped = Double(clamp(minutes: minutes))
        return max(1, Int((clamped * referenceNewWords / referenceMinutes).rounded()))
    }
}
