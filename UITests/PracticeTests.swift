import XCTest

final class PracticeTests: XCTestCase {
  @MainActor func testTraceScoreAndRetry() {
    let app = XCUIApplication()
    app.launch()
    let board = app.descendants(matching: .any)["board"]
    XCTAssertTrue(board.waitForExistence(timeout: 10))
    func draw(_ start: CGVector, _ end: CGVector) {
      board.coordinate(withNormalizedOffset: start).press(
        forDuration: 0.1, thenDragTo: board.coordinate(withNormalizedOffset: end))
    }
    draw(CGVector(dx: 0.18, dy: 0.5), CGVector(dx: 0.82, dy: 0.5))
    draw(CGVector(dx: 0.5, dy: 0.18), CGVector(dx: 0.5, dy: 0.82))
    XCTAssertTrue(app.staticTexts["2 strokes drawn · 3 guide paths"].exists)
    app.buttons["Undo"].tap()
    app.buttons["Score"].tap()
    XCTAssertTrue(app.buttons["Try again"].waitForExistence(timeout: 3))
    let score = app.descendants(matching: .any)["metric-Score"]
    XCTAssertTrue(score.waitForExistence(timeout: 3))
    let points = Int(score.value as? String ?? "") ?? -1
    // One diameter covers about a quarter of the full compass.
    XCTAssertTrue((15...40).contains(points), "Unexpected score \(points)")
    for name in ["Accuracy", "Coverage"] {
      XCTAssertTrue(app.descendants(matching: .any)["metric-\(name)"].exists)
    }
    app.buttons["Try again"].tap()
    XCTAssertFalse(app.buttons["Score"].isEnabled)
    app.buttons["Gate"].tap()
    XCTAssertTrue(app.staticTexts["0 strokes drawn · 2 guide paths"].exists)
  }
}
