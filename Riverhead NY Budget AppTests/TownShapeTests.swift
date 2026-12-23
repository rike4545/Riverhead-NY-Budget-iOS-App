import CoreGraphics
import Foundation
import Testing
@testable import Riverhead_NY_Budget_App

/// The map of the Town drawn behind headings, from the website's shape files.
struct TownShapeTests {
    @Test func aPathOfMovesAndLinesBecomesRings() {
        let rings = TownShape.rings(in: "M1 2L3 4L5 6ZM10 20L30 40Z")
        #expect(rings == [
            [CGPoint(x: 1, y: 2), CGPoint(x: 3, y: 4), CGPoint(x: 5, y: 6)],
            [CGPoint(x: 10, y: 20), CGPoint(x: 30, y: 40)]
        ])
        #expect(TownShape.rings(in: "").isEmpty)
    }

    @Test func theShapeKeepsTheMapsProportions() {
        let shape = TownShape(TownShape.File(width: 1_000, height: 500, path: "M0 0L1000 0L1000 500Z"))
        #expect(shape.aspectRatio == 2)
        // Drawn into a square, the map is as wide as the square and no taller than it should be.
        let box = shape.path(in: CGRect(x: 0, y: 0, width: 200, height: 200)).boundingRect
        #expect(box.width == 200)
        #expect(box.height == 100)
    }

    /// A missing file costs a picture, not a crash.
    @Test func aMissingFileIsAnEmptyShape() {
        #expect(TownShape(named: "no-such-map").rings.isEmpty)
    }

    @Test func theBundledMapsAreThere() {
        #expect(!TownShape.outline.rings.isEmpty)
        #expect(!TownShape.farmland.rings.isEmpty)
        #expect(TownShape.outline.size == TownShape.farmland.size)
    }
}
