import XCTest
@testable import PhotoWagon

/// Images shared to PhotoWagon: the share extension's inbox, and files opened from other apps.
@MainActor
final class ShareInTests: XCTestCase {
    func testSharedImagesOpenOneAfterAnotherAndLeaveTheInbox() throws {
        let source = makeModel(width: 30, height: 20)
        let png = try XCTUnwrap(source.export("png"))
        let dir = try tempFolder()
        let file = dir.appendingPathComponent("in.png")
        try png.write(to: file)
        let inbox = dir.appendingPathComponent("Inbox")
        try SharedInbox.add(file, name: "IMG_1.png", to: inbox)
        let second = try SharedInbox.add(file, name: "IMG_1.png", to: inbox)
        XCTAssertEqual(second.lastPathComponent, "IMG_1 2.png", "a taken name gets a number")
        XCTAssertEqual(SharedInbox.waiting(in: inbox).map(\.lastPathComponent), ["IMG_1.png", "IMG_1 2.png"])

        let model = makeModel()
        model.openShared(in: inbox)
        wait("both opened") { SharedInbox.waiting(in: inbox).isEmpty && !model.busy }
        XCTAssertEqual(model.doc?.name, "IMG_1 2.png", "the last one is in front")
        XCTAssertEqual(model.doc?.width, 30)
    }

    func testAFileFromAnotherAppOpens() throws {
        let png = try XCTUnwrap(makeModel(width: 40, height: 10).export("png"))
        let file = try tempFolder().appendingPathComponent("from files.png")
        try png.write(to: file)
        let model = makeModel()
        model.openIncoming(file)
        wait("opened") { model.doc?.name == "from files.png" && !model.busy }
        model.openIncoming(URL(string: "photowagon://something-else")!)
        XCTAssertEqual(model.doc?.name, "from files.png", "other links do nothing")
    }
}
