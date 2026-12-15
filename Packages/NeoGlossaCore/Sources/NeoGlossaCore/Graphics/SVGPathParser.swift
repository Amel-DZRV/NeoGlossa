import CoreGraphics
import Foundation

/// A small SVG path reader: M L H V A (circular arcs) Z, absolute and
/// relative. It covers exactly the commands the boards' icons use.
public enum SVGPathParser {
    /// What the reader made of a path string.
    public struct Result {
        /// Everything read before the end of the data or the first problem.
        public let path: CGPath
        /// Nil when the whole string was read. Otherwise the reason it stopped
        /// early: a command the reader does not cover, or numbers it cannot
        /// read, would silently cut the icon short.
        public let failure: String?

        public var isComplete: Bool { failure == nil }
    }

    public static func parse(_ data: String) -> Result {
        var reader = Reader(Array(data))
        let path = CGMutablePath()
        var current = CGPoint.zero
        var start = CGPoint.zero
        var command: Character = "M"

        func stop(_ reason: String) -> Result { Result(path: path, failure: reason) }

        while true {
            reader.skipSeparators()
            guard !reader.atEnd else { break }
            if let letter = reader.peekCommand() {
                command = letter
                reader.advance()
                if letter == "Z" || letter == "z" {
                    path.closeSubpath()
                    current = start
                    continue
                }
            }
            let relative = command.isLowercase
            let offset = relative ? current : .zero
            switch command {
            case "M", "m":
                guard let x = reader.number(), let y = reader.number() else { return stop("missing number for \(command)") }
                current = CGPoint(x: offset.x + x, y: offset.y + y)
                start = current
                path.move(to: current)
                // Further pairs after a moveto are linetos.
                command = relative ? "l" : "L"
            case "L", "l":
                guard let x = reader.number(), let y = reader.number() else { return stop("missing number for \(command)") }
                current = CGPoint(x: offset.x + x, y: offset.y + y)
                path.addLine(to: current)
            case "H", "h":
                guard let x = reader.number() else { return stop("missing number for \(command)") }
                current = CGPoint(x: offset.x + x, y: current.y)
                path.addLine(to: current)
            case "V", "v":
                guard let y = reader.number() else { return stop("missing number for \(command)") }
                current = CGPoint(x: current.x, y: offset.y + y)
                path.addLine(to: current)
            case "A", "a":
                guard let rx = reader.number(), reader.number() != nil, reader.number() != nil,
                      let large = reader.number(), let sweep = reader.number(),
                      let x = reader.number(), let y = reader.number()
                else { return stop("missing number for \(command)") }
                let end = CGPoint(x: offset.x + x, y: offset.y + y)
                addArc(to: path, from: current, to: end, radius: rx, large: large != 0, sweep: sweep != 0)
                current = end
            default:
                return stop("unsupported command \(command)")
            }
        }
        return Result(path: path, failure: nil)
    }

    /// A circular arc by the SVG endpoint parameters (spec F.6.5), as cubic
    /// segments of at most a quarter turn.
    private static func addArc(
        to path: CGMutablePath, from p1: CGPoint, to p2: CGPoint, radius: CGFloat, large: Bool, sweep: Bool
    ) {
        guard p1 != p2, radius > 0 else { path.addLine(to: p2); return }
        let hx = (p1.x - p2.x) / 2, hy = (p1.y - p2.y) / 2
        let d2 = hx * hx + hy * hy
        var r = radius
        if d2 > r * r { r = sqrt(d2) }
        let sign: CGFloat = large == sweep ? -1 : 1
        let coefficient = sign * sqrt(max(0, (r * r * r * r - r * r * d2) / (r * r * d2)))
        let cxp = coefficient * hy
        let cyp = -coefficient * hx
        let centre = CGPoint(x: cxp + (p1.x + p2.x) / 2, y: cyp + (p1.y + p2.y) / 2)
        let theta1 = atan2((hy - cyp) / r, (hx - cxp) / r)
        let theta2 = atan2((-hy - cyp) / r, (-hx - cxp) / r)
        var delta = theta2 - theta1
        if !sweep && delta > 0 { delta -= 2 * .pi }
        if sweep && delta < 0 { delta += 2 * .pi }

        let segments = max(1, Int((abs(delta) / (.pi / 2)).rounded(.up)))
        let step = delta / CGFloat(segments)
        let k = 4.0 / 3.0 * tan(step / 4)
        var angle = theta1
        for _ in 0..<segments {
            let next = angle + step
            let a = CGPoint(x: centre.x + r * cos(angle), y: centre.y + r * sin(angle))
            let b = CGPoint(x: centre.x + r * cos(next), y: centre.y + r * sin(next))
            path.addCurve(
                to: b,
                control1: CGPoint(x: a.x - k * r * sin(angle), y: a.y + k * r * cos(angle)),
                control2: CGPoint(x: b.x + k * r * sin(next), y: b.y - k * r * cos(next))
            )
            angle = next
        }
    }

    private struct Reader {
        let chars: [Character]
        var index = 0

        init(_ chars: [Character]) { self.chars = chars }

        var atEnd: Bool { index >= chars.count }

        mutating func advance() { index += 1 }

        mutating func skipSeparators() {
            while index < chars.count, chars[index] == " " || chars[index] == "," { index += 1 }
        }

        func peekCommand() -> Character? {
            guard index < chars.count, chars[index].isLetter else { return nil }
            return chars[index]
        }

        mutating func number() -> CGFloat? {
            skipSeparators()
            var text = ""
            var seenDot = false
            var i = index
            if i < chars.count, chars[i] == "-" || chars[i] == "+" { text.append(chars[i]); i += 1 }
            while i < chars.count {
                let c = chars[i]
                if c.isNumber { text.append(c) }
                else if c == ".", !seenDot { seenDot = true; text.append(c) }
                else { break }
                i += 1
            }
            guard let value = Double(text) else { return nil }
            index = i
            return CGFloat(value)
        }
    }
}
