import Foundation

/// How a grade button writes the next interval.
public enum IntervalText {
    /// An FSRS interval in days as the grade button shows it: "4 D", "2 M"
    /// (months), "1 Y". Under a day it is hours or minutes, "6 H" and
    /// "10 MIN", so "M" only ever means months.
    public static func text(days: Double) -> String {
        if days < 1 {
            let hours = days * 24
            if hours >= 1 { return "\(Int(hours.rounded())) H" }
            let minutes = max(1, Int((hours * 60).rounded()))
            return minutes >= 60 ? "1 H" : "\(minutes) MIN"
        }
        if days < 30 { return "\(max(1, Int(days.rounded()))) D" }
        if days < 365 { return "\(Int((days / 30).rounded())) M" }
        return "\(Int((days / 365).rounded())) Y"
    }
}
