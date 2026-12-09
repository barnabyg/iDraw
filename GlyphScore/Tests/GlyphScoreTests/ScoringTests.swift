import GlyphScore
import XCTest

final class ScoringTests: XCTestCase {
  let line: Stroke = [.zero, CGPoint(x: 100, y: 0)]
  func offset(_ y: Double) -> Stroke { [CGPoint(x: 0, y: y), CGPoint(x: 100, y: y)] }
  func score(_ ink: [Stroke]) -> TraceScore {
    TraceScore(guide: [line], drawing: ink, tolerance: 10)
  }
  func testGrading() {
    for (distance, expected) in [(0.0, 100.0), (5, 80), (10, 50), (11, 0)] {
      XCTAssertEqual(score([offset(distance)]).points, expected, accuracy: 0.00001)
    }
  }
  func testMissingStrokeAndNoBridge() {
    let result = TraceScore(guide: [line, offset(50)], drawing: [line], tolerance: 10)
    XCTAssertEqual(result.strokeCoverage, [1, 0])
    XCTAssertEqual(result.points, 50)
    let gap = score([[.zero, CGPoint(x: 20, y: 0)], [CGPoint(x: 80, y: 0), line[1]]])
    XCTAssertEqual(gap.coverage, 0.6, accuracy: 0.001)
    XCTAssertEqual(gap.accuracy, 1)
  }
  func testOrderDirectionSamplingAndRepeats() {
    let dense = (0...100).map { CGPoint(x: $0, y: 0) }
    let result = TraceScore(
      guide: [line, offset(50)], drawing: [offset(50), Array(dense.reversed()), line], tolerance: 10
    )
    XCTAssertEqual(result.points, 100, accuracy: 0.00001)
  }
  func testExtraInk() {
    let result = score([line, offset(20)])
    XCTAssertEqual(result.coverage, 1)
    XCTAssertEqual(result.points, 60, accuracy: 0.00001)
  }
  func testEmptyAndTaps() {
    XCTAssertEqual(score([]).points, 0)
    XCTAssertEqual(score([[.zero, .zero]]).points, 0)
    XCTAssertEqual(TraceScore(guide: [], drawing: [line], tolerance: 10).points, 0)
  }
}
