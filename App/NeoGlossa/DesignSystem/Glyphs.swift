import SwiftUI

// The boards draw their icons as stroked SVGs on a 24-unit grid (Feather
// style). SF Symbols with the same meaning paint 3 to 7pt larger than those
// SVGs, so the glyphs the boards use for chevrons, arrows, shuffle, cube,
// plus / minus, the check and cross, the copy squares, the magnifier and the
// mic are drawn from the boards' own path data instead. `IconImage` picks
// the drawn glyph when it knows the SF Symbol name and falls back to the
// symbol otherwise (gear, book and star already match their SVGs).

/// An icon drawn from the board's SVG path data.
enum BoardGlyph: CaseIterable, Sendable {
    case chevronLeft, chevronRight, arrowRight, arrowUpRight
    case check, cross, plus, minus
    case shuffle, cube, activity, copy
    case magnifier, mic

    /// The glyph that stands in for an SF Symbol name, if one is drawn.
    init?(symbol: String) {
        switch symbol {
        case "chevron.left": self = .chevronLeft
        case "chevron.right": self = .chevronRight
        case "arrow.right": self = .arrowRight
        case "arrow.up.right": self = .arrowUpRight
        case "checkmark": self = .check
        case "xmark": self = .cross
        case "plus": self = .plus
        case "minus": self = .minus
        case "shuffle": self = .shuffle
        case "cube": self = .cube
        case "waveform.path.ecg": self = .activity
        case "square.on.square": self = .copy
        case "magnifyingglass": self = .magnifier
        case "mic": self = .mic
        default: return nil
        }
    }

    /// Whether `symbol` is drawn from path data rather than as an SF Symbol.
    static func isDrawn(_ symbol: String) -> Bool { BoardGlyph(symbol: symbol) != nil }

    /// The stroke, in 24-unit grid units, the boards use most for this glyph.
    var defaultStroke: CGFloat {
        switch self {
        case .chevronLeft, .copy, .magnifier, .mic: 2.2
        case .chevronRight, .plus, .minus: 2.4
        case .check, .cross: 2.8
        case .arrowRight, .arrowUpRight, .shuffle, .cube, .activity: 2
        }
    }

    /// SVG path data on the 24-unit grid.
    var data: String {
        switch self {
        case .chevronLeft: "M15 18l-6-6 6-6"
        case .chevronRight: "M9 18l6-6-6-6"
        case .arrowRight: "M5 12h14M12 5l7 7-7 7"
        case .arrowUpRight: "M7 17L17 7M7 7h10v10"
        case .check: "M20 6L9 17l-5-5"
        case .cross: "M18 6L6 18M6 6l12 12"
        case .plus: "M12 5v14M5 12h14"
        case .minus: "M5 12h14"
        case .shuffle: "M16 3h5v5M4 20L21 3M21 16v5h-5M15 15l6 6M4 4l5 5"
        case .cube:
            "M21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16z"
            + "M3.27 6.96L12 12.01l8.73-5.05M12 22.08V12"
        case .activity: "M22 12h-4l-3 9L9 3l-3 9H2"
        case .copy:
            "M11 9h9a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2h-9a2 2 0 0 1-2-2v-9a2 2 0 0 1 2-2z"
            + "M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1"
        case .magnifier: "M3 11a8 8 0 1 0 16 0a8 8 0 1 0-16 0M21 21l-4.35-4.35"
        case .mic:
            "M12 1a3 3 0 0 0-3 3v8a3 3 0 0 0 6 0V4a3 3 0 0 0-3-3z"
            + "M19 10v2a7 7 0 0 1-14 0v-2M12 19v4M8 23h8"
        }
    }
}

/// A board glyph scaled from its 24-unit grid to the rect it is drawn in,
/// centred when the rect is not square.
struct BoardGlyphShape: Shape {
    /// SVG path data on the 24-unit grid.
    let data: String
    /// The glyph the data came from, when it did: its parsed path is cached.
    private let glyph: BoardGlyph?

    init(_ glyph: BoardGlyph) {
        data = glyph.data
        self.glyph = glyph
    }

    init(data: String) {
        self.data = data
        glyph = nil
    }

    /// Every glyph parsed once, on first use: `path(in:)` runs on every
    /// layout.
    private static let parsed: [BoardGlyph: Path] = Dictionary(
        uniqueKeysWithValues: BoardGlyph.allCases.map { ($0, SVGPath.parse($0.data)) }
    )

    func path(in rect: CGRect) -> Path {
        let unit = glyph.flatMap { Self.parsed[$0] } ?? SVGPath.parse(data)
        let scale = min(rect.width, rect.height) / 24
        let origin = CGPoint(
            x: rect.minX + (rect.width - 24 * scale) / 2,
            y: rect.minY + (rect.height - 24 * scale) / 2
        )
        return unit.applying(
            CGAffineTransform(translationX: origin.x, y: origin.y).scaledBy(x: scale, y: scale)
        )
    }
}

/// The stroke the boards use: round caps and joins, no fill.
extension BoardGlyphShape {
    /// `stroke` is in grid units; the line is scaled with the glyph.
    func boardStroke(_ stroke: CGFloat, side: CGFloat) -> some View {
        self.stroke(style: StrokeStyle(lineWidth: stroke * side / 24, lineCap: .round, lineJoin: .round))
    }
}

/// A small SVG path reader: M L H V A (circular arcs) Z, absolute and
/// relative. It covers exactly the commands the boards' icons use.
enum SVGPath {
    /// A command the reader does not cover, or numbers it cannot read, would
    /// silently cut the icon short; in DEBUG that fails loudly instead.
    private static func reject(_ data: String, _ reason: String) {
        assertionFailure("SVGPath: \(reason) in \"\(data)\"")
    }

    static func parse(_ data: String) -> Path {
        var reader = Reader(Array(data))
        var path = Path()
        var current = CGPoint.zero
        var start = CGPoint.zero
        var command: Character = "M"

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
                guard let x = reader.number(), let y = reader.number() else { reject(data, "missing number for \(command)"); return path }
                current = CGPoint(x: offset.x + x, y: offset.y + y)
                start = current
                path.move(to: current)
                // Further pairs after a moveto are linetos.
                command = relative ? "l" : "L"
            case "L", "l":
                guard let x = reader.number(), let y = reader.number() else { reject(data, "missing number for \(command)"); return path }
                current = CGPoint(x: offset.x + x, y: offset.y + y)
                path.addLine(to: current)
            case "H", "h":
                guard let x = reader.number() else { reject(data, "missing number for \(command)"); return path }
                current = CGPoint(x: offset.x + x, y: current.y)
                path.addLine(to: current)
            case "V", "v":
                guard let y = reader.number() else { reject(data, "missing number for \(command)"); return path }
                current = CGPoint(x: current.x, y: offset.y + y)
                path.addLine(to: current)
            case "A", "a":
                guard let rx = reader.number(), reader.number() != nil, reader.number() != nil,
                      let large = reader.number(), let sweep = reader.number(),
                      let x = reader.number(), let y = reader.number()
                else { reject(data, "missing number for \(command)"); return path }
                let end = CGPoint(x: offset.x + x, y: offset.y + y)
                addArc(to: &path, from: current, to: end, radius: rx, large: large != 0, sweep: sweep != 0)
                current = end
            default:
                reject(data, "unsupported command \(command)")
                return path
            }
        }
        return path
    }

    /// A circular arc by the SVG endpoint parameters (spec F.6.5), as cubic
    /// segments of at most a quarter turn.
    private static func addArc(
        to path: inout Path, from p1: CGPoint, to p2: CGPoint, radius: CGFloat, large: Bool, sweep: Bool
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
