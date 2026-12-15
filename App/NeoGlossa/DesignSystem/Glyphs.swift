import SwiftUI
import NeoGlossaCore

// The boards draw their icons as stroked SVGs on a 24-unit grid (Feather
// style). SF Symbols with the same meaning paint 3 to 7pt larger than those
// SVGs, so the glyphs the boards use for chevrons, arrows, shuffle, cube,
// plus / minus, the check and cross, the copy squares, the magnifier and the
// mic are drawn from the boards' own path data instead. `IconImage` picks
// the drawn glyph when it knows the SF Symbol name and falls back to the
// symbol otherwise (gear, book and star already match their SVGs).

/// The glyph set lives in NeoGlossaCore so its path data can be tested.
typealias BoardGlyph = NeoGlossaCore.BoardGlyph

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

/// The SVG path reader (in NeoGlossaCore) as a SwiftUI `Path`. A command the
/// reader does not cover, or numbers it cannot read, would silently cut the
/// icon short; in DEBUG that fails loudly instead.
enum SVGPath {
    static func parse(_ data: String) -> Path {
        let result = SVGPathParser.parse(data)
        if let failure = result.failure {
            assertionFailure("SVGPath: \(failure) in \"\(data)\"")
        }
        return Path(result.path)
    }
}
