import XCTest
@testable import PhotoWagon

/// Work waiting for Commit (transform, crop, polygon) is applied before anything replaces it.
@MainActor
final class PendingWorkTests: XCTestCase {
    func testPlacingALayerAppliesTheOpenTransformFirst() throws {
        let model = makeModel(width: 100, height: 100)
        model.run("layer.new.layer", ["name": "first"])
        model.run("select.rect", ["x": 10, "y": 10, "width": 20, "height": 20])
        model.run("edit.fill", ["contents": "foreground"])
        model.run("select.deselect")
        model.beginTransform()
        model.transform?.dx = 30
        let png = try XCTUnwrap(makeModel(width: 10, height: 10).export("png"))
        model.place(data: png, name: "second.png")
        wait("placed") { !model.busy && model.layers.count == 3 }
        XCTAssertTrue(model.historyNames.contains("Transform") || model.historyNames.contains("Free Transform"), "\(model.historyNames)")
        XCTAssertLessThan(model.pixel(50, 20).first ?? 1, 0.5, "the first layer moved")
        let box = try XCTUnwrap(model.transform, "the new layer gets its own box")
        XCTAssertEqual(box.x1 - box.x0, 10)
    }

    func testSwitchingToolsAppliesACropAndAPolygon() {
        let model = makeModel(width: 100, height: 80)
        model.tool = .crop
        model.cropRect = (pt(0, 0), pt(50, 40))
        model.tool = .brush
        XCTAssertEqual(model.doc?.width, 50, "cropped")
        model.tool = .crop
        model.cropRect = (pt(0, 0), pt(50, 40))
        let steps = model.historyNames.count
        model.tool = .brush
        XCTAssertEqual(model.historyNames.count, steps, "an untouched frame crops nothing")

        model.tool = .polygonLasso
        model.quad = [pt(5, 5), pt(40, 5), pt(20, 30)]
        model.run("layer.new.layer")
        XCTAssertEqual(model.doc?.hasSelection, true, "the polygon was selected first")
        XCTAssertTrue(model.quad.isEmpty)
    }
}
