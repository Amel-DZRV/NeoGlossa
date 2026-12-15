import CoreGraphics
import Testing
@testable import NeoGlossaCore

@Suite("Board glyphs and the SVG path reader")
struct SVGPathParserTests {

    private func elementCount(_ path: CGPath) -> Int {
        var count = 0
        path.applyWithBlock { _ in count += 1 }
        return count
    }

    private func near(_ a: CGRect, _ b: CGRect, tolerance: CGFloat = 0.01) -> Bool {
        abs(a.minX - b.minX) < tolerance && abs(a.minY - b.minY) < tolerance
            && abs(a.maxX - b.maxX) < tolerance && abs(a.maxY - b.maxY) < tolerance
    }

    @Test("Every board glyph parses completely, is not empty and sits inside the 24-unit box")
    func everyGlyph() {
        let box = CGRect(x: 0, y: 0, width: 24, height: 24)
        #expect(!BoardGlyph.allCases.isEmpty)
        for glyph in BoardGlyph.allCases {
            let result = SVGPathParser.parse(glyph.data)
            #expect(result.isComplete, "\(glyph): \(result.failure ?? "")")
            #expect(!result.path.isEmpty, "\(glyph) is empty")
            #expect(elementCount(result.path) > 1, "\(glyph) has no segments")
            let bounds = result.path.boundingBoxOfPath
            // A straight line (minus) has no area, but it has length.
            #expect(!bounds.isNull && bounds.width + bounds.height > 0, "\(glyph) has no extent")
            #expect(box.insetBy(dx: -0.001, dy: -0.001).contains(bounds), "\(glyph) leaves the box: \(bounds)")
            // Control points too, so no curve is drawn from a wild handle.
            #expect(box.insetBy(dx: -1, dy: -1).contains(result.path.boundingBox), "\(glyph) control points: \(result.path.boundingBox)")
        }
    }

    @Test("Every SF Symbol name a glyph stands in for maps back to a glyph")
    func symbolNames() {
        let names = [
            "chevron.left", "chevron.right", "arrow.right", "arrow.up.right", "checkmark", "xmark",
            "plus", "minus", "shuffle", "cube", "waveform.path.ecg", "square.on.square",
            "magnifyingglass", "mic",
        ]
        let glyphs = names.compactMap(BoardGlyph.init(symbol:))
        #expect(glyphs.count == names.count)
        #expect(Set(glyphs).count == BoardGlyph.allCases.count)
        #expect(BoardGlyph.isDrawn("mic"))
        #expect(!BoardGlyph.isDrawn("gearshape"))
        #expect(BoardGlyph(symbol: "gearshape") == nil)
    }

    @Test("Lines: absolute, relative, H and V")
    func lines() {
        let result = SVGPathParser.parse("M2 3L10 3h4v5H1V2")
        #expect(result.isComplete)
        #expect(near(result.path.boundingBoxOfPath, CGRect(x: 1, y: 2, width: 13, height: 6)))
        #expect(result.path.currentPoint == CGPoint(x: 1, y: 2))
    }

    @Test("Extra pairs after a moveto are linetos, relative after a relative moveto")
    func impliedLineto() {
        let absolute = SVGPathParser.parse("M0 0 5 0 5 5")
        #expect(absolute.isComplete)
        #expect(near(absolute.path.boundingBoxOfPath, CGRect(x: 0, y: 0, width: 5, height: 5)))
        let relative = SVGPathParser.parse("m1 1 2 0 0 2")
        #expect(relative.isComplete)
        #expect(near(relative.path.boundingBoxOfPath, CGRect(x: 1, y: 1, width: 2, height: 2)))
    }

    @Test("Z closes the subpath and the next relative command starts from its start point")
    func close() {
        let result = SVGPathParser.parse("M2 2h4v4zh1")
        #expect(result.isComplete)
        #expect(result.path.currentPoint == CGPoint(x: 3, y: 2))
    }

    @Test("Commas, minus signs as separators and decimals")
    func numbers() {
        let result = SVGPathParser.parse("M1.5,2.5l-1-.5")
        #expect(result.isComplete)
        #expect(result.path.currentPoint == CGPoint(x: 0.5, y: 2))
    }

    @Test("Two half-circle arcs make the full circle")
    func circle() {
        let result = SVGPathParser.parse("M3 11a8 8 0 1 0 16 0a8 8 0 1 0-16 0")
        #expect(result.isComplete)
        #expect(near(result.path.boundingBoxOfPath, CGRect(x: 3, y: 3, width: 16, height: 16)))
        #expect(result.path.currentPoint.x == 3)
    }

    @Test("A quarter arc ends at its endpoint and turns the way the sweep flag says")
    func quarterArc() {
        let sweep = SVGPathParser.parse("M0 10A10 10 0 0 1 10 0")
        #expect(sweep.isComplete)
        let end = sweep.path.currentPoint
        #expect(abs(end.x - 10) < 0.0001 && abs(end.y) < 0.0001)
        // Sweep 1 turns clockwise (y down), round the centre (10, 10): the
        // middle of the arc is near (2.93, 2.93). Sweep 0 goes round (0, 0)
        // instead: near (7.07, 7.07).
        let outline = { (path: CGPath) in path.copy(strokingWithWidth: 0.6, lineCap: .butt, lineJoin: .miter, miterLimit: 10) }
        let middle = 10 - 10 / 2.0.squareRoot()
        #expect(outline(sweep.path).contains(CGPoint(x: middle, y: middle)))
        #expect(!outline(sweep.path).contains(CGPoint(x: 10 - middle, y: 10 - middle)))
        let counter = SVGPathParser.parse("M0 10A10 10 0 0 0 10 0")
        #expect(counter.isComplete)
        #expect(outline(counter.path).contains(CGPoint(x: 10 - middle, y: 10 - middle)))
        #expect(!outline(counter.path).contains(CGPoint(x: middle, y: middle)))
    }

    @Test("An unsupported command stops the reader and says so, keeping what came before")
    func unsupportedCommand() {
        let result = SVGPathParser.parse("M2 2L8 2C9 3 10 4 11 5L1 1")
        #expect(!result.isComplete)
        #expect(result.failure == "unsupported command C")
        #expect(result.path.currentPoint == CGPoint(x: 8, y: 2))
    }

    @Test("Missing numbers stop the reader and say so")
    func missingNumbers() {
        let line = SVGPathParser.parse("M2 2L8")
        #expect(!line.isComplete)
        #expect(line.failure == "missing number for L")
        let arc = SVGPathParser.parse("M0 0a5 5 0 1 0 3")
        #expect(arc.failure == "missing number for a")
        let garbage = SVGPathParser.parse("M2 2h x")
        #expect(garbage.failure == "missing number for h")
    }

    @Test("Empty data is an empty, complete path")
    func empty() {
        let result = SVGPathParser.parse("")
        #expect(result.isComplete)
        #expect(result.path.isEmpty)
    }
}
