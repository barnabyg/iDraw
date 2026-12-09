# Using iDraw glyph tracing in a game

The iDraw prototype ran on an iPhone 13 and the player reported that finger tracing worked well. To reproduce that feel, start with the existing **GlyphScore** package, a square drawing area and a tolerance of **10 units on a 300-unit board**. Keep game rules such as rewards, time limits and required marks outside the scorer.

The game already knows which glyph it displayed. It can compare the player's path directly with that guide. This works for invented symbols, needs no training data and runs entirely on device.

## Find the implementation

Use the [iDraw repository](https://github.com/barnabyg/iDraw). Resolve the paths below from its root. The reusable Swift package lives in the GlyphScore subdirectory. The appendix includes a standalone copy.

| When you need to… | Read |
| --- | --- |
| Reuse the scoring engine | [GlyphScore/Sources/GlyphScore/GlyphScore.swift](../GlyphScore/Sources/GlyphScore/GlyphScore.swift) contains the entire calculation in TraceScore, Segment and measure. |
| Link the package | [GlyphScore/Package.swift](../GlyphScore/Package.swift) defines the Swift 6 library. Keep the [MIT notice](../GlyphScore/LICENSE) with copies. |
| Author a symbol | [App/Glyph.swift](../App/Glyph.swift) defines Compass, Gate, Orbit and Rune as arrays of paths. |
| Draw the guide and collect touches | [App/Board.swift](../App/Board.swift) contains the SwiftUI bridge Board and UIKit view Paper. |
| Handle completion, undo and retry | [App/iDraw.swift](../App/iDraw.swift) shows how Practice owns the attempt and calls the scorer. |
| Check numerical behaviour | [GlyphScore/Tests/GlyphScoreTests/ScoringTests.swift](../GlyphScore/Tests/GlyphScoreTests/ScoringTests.swift) contains deterministic examples. |
| Test the player interaction | [UITests/PracticeTests.swift](../UITests/PracticeTests.swift) draws two strokes, undoes one, scores, retries and changes glyph. |

## Connect the game

1. **Bring in the library.** For a Swift game, add the local GlyphScore package in Xcode and link its GlyphScore product to the game target. For a portable build, copy the manifest, Sources, Tests and LICENSE into the game repository or pin a published revision when available. Avoid a committed dependency on this Mac's absolute path. For another engine, port the calculation below and run the same numerical cases.
2. **Define the guide.** A Stroke is an array of CGPoint values. A glyph is an array of strokes. Draw each intended centreline separately. Repeat the first point to close a loop. Compass uses a ring approximated by 96 segments and two diameters. A filled font outline would trace the edges of the ink. Author a centreline if the player should follow a single line.
3. **Use one coordinate system.** iDraw uses a top-left origin with y increasing downwards. For a square of side S at screen position (left, top), convert each touch to (300 × (x − left) / S, 300 × (y − top) / S). In a transformed scene, invert the full drawing transform, including camera movement and any y flip. Check the corners and centre. Preserve the player's offset, scale and rotation relative to the displayed guide.
4. **Render from the same paths.** The prototype draws a translucent 20-unit-wide band, a 4-unit dotted centreline with round caps and dash lengths [0.1, 9], and 5-unit player ink. Score the full underlying paths, including gaps between dots. Changing the artwork alone should leave the score unchanged.
5. **Preserve finger lifts.** Begin a fresh stroke on contact. Append actual coalesced samples when available, otherwise use the delivered touch. Skip consecutive duplicates, include the final sample, discard cancelled strokes and commit each completed stroke separately. Never join the end of one stroke to the start of the next. Keep predicted or cosmetically smoothed points out of scoring.
6. **Finish explicitly.** A lift ends one stroke. The prototype's Score button ends the attempt and locks the board until retry. In a game, use the equivalent completion event. Keep full precision for game decisions and round only the displayed result.

```swift
import Foundation
import GlyphScore

let top: Stroke = [.zero, CGPoint(x: 100, y: 0)]
let bottom: Stroke = [CGPoint(x: 0, y: 50), CGPoint(x: 100, y: 50)]
let result = TraceScore(guide: [top, bottom], drawing: [top], tolerance: 10)
// accuracy = 1, coverage = 0.5, strokeCoverage = [1, 0], points = 50
```

## How the score works

**Accuracy** asks how closely the drawn ink follows any guide segment. At each sample, find the nearest guide distance d. With tolerance r, award `1 / (1 + (d/r)²)`. Average by drawn length. A sample on the line earns 1, halfway to the band edge earns 0.8 and at the edge earns 0.5.

**Coverage** reverses the search. Sample each guide and count the fraction of its length within r of any drawn segment, including the boundary. The overall fraction weights long guides more heavily. The separate `strokeCoverage` array follows guide order and can identify a missed mark.

**Score** is `100 × accuracy × coverage`. A short accurate fragment loses coverage. A complete trace with a long stray line loses accuracy. No stroke matching, direction check or timing penalty is involved.

For a faithful port, discard zero-length segments. For each segment of length L, divide it into `ceil(8 × L / r)` equal intervals, clamped to 1…65,536. Sample their midpoints and weight each by L divided by the interval count. Find the nearest point on each opposing segment by projecting onto the line and clamping the projection to the segment endpoints. Take the minimum squared distance. This handles long straight segments and reduces sensitivity to touch frequency. Use finite screen-sized coordinates and a finite positive r. Empty paths and isolated taps contribute no length.

## Verify before setting game difficulty

Run `swift test --package-path GlyphScore` from the iDraw root for the reference cases. With Xcode and an iOS simulator installed, `./scripts/simulator` launches the prototype and `./scripts/simulator verify` runs its checks. Repeat the cases through the game's actual input and rendering code.

| Test at r = 10 | Expected result |
| --- | --- |
| Trace the complete guide exactly, reversing direction and stroke order | 100 |
| Trace only one of two equal lines 50 units apart | 50 |
| Shift a complete straight trace sideways by 5, 10 or 11 units | 80, 50 or 0 respectively. Coverage drops abruptly beyond the band. |
| Trace one line exactly and add an equally long parallel stroke 20 units away | 60 |
| Lift across a gap, pause or change sampling density | No imaginary bridge or time bonus. Allow small numerical sampling differences. |

On a real phone, try an incomplete Compass, a Gate with an unwanted connecting line and a Rune missing its short side mark. Compare results at the actual game board size. Record both components while tuning. Increasing r makes both measures more forgiving. Update the displayed band width to 2r if changing it.

**Game decisions still open.** A missing short mark can leave a high total. If that mark changes the spell or symbol, check its individual coverage before accepting the attempt. Nearby paths can share credit at crossings. Repeated perfect strokes earn no penalty. Required order, isolated dots, a smooth coverage boundary and anti-scribble rules would each need additional logic. No universal pass threshold was established. The prototype scores once on submission and stores no history. Profile before scoring every frame because each sample searches all opposing segments.

## Portable Swift package

If the checkout is unavailable, recreate the four files below under a directory named GlyphScore. These are the prototype sources from 9 December 2026. Run `swift test` in that directory, then link the package to the game.

### Package.swift

```swift
// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "GlyphScore",
  products: [.library(name: "GlyphScore", targets: ["GlyphScore"])],
  targets: [
    .target(name: "GlyphScore"), .testTarget(name: "GlyphScoreTests", dependencies: ["GlyphScore"]),
  ]
)
```

### Sources/GlyphScore/GlyphScore.swift

```swift
import Foundation

/// One continuous stroke in the same coordinate system as the guide.
public typealias Stroke = [CGPoint]

public struct TraceScore: Sendable {
  /// Length-weighted proximity, from zero to one.
  public let accuracy: Double
  /// Fraction of the guide within tolerance of the drawing.
  public let coverage: Double
  /// Coverage in input order. Zero-length strokes have zero coverage.
  public let strokeCoverage: [Double]
  public var points: Double { 100 * accuracy * coverage }

  /// Scores finite, screen-sized polylines. Tolerance uses the input coordinates' units.
  /// Direction, stroke order and timing are ignored. Isolated taps carry no length.
  public init(guide: [Stroke], drawing: [Stroke], tolerance: Double) {
    precondition(tolerance.isFinite && tolerance > 0)
    let targets = guide.map(segments)
    let ink = drawing.flatMap(segments)
    let all = targets.flatMap { $0 }
    let radiusSquared = tolerance * tolerance
    let proximity = measure(ink, against: all, spacing: tolerance / 8) {
      1 / (1 + $0 / radiusSquared)
    }
    accuracy = proximity.mean
    let parts = targets.map { path in
      measure(path, against: ink, spacing: tolerance / 8) { $0 <= radiusSquared ? 1 : 0 }
    }
    strokeCoverage = parts.map(\.mean)
    coverage = parts.reduce(Measurement()) { $0 + $1 }.mean
  }
}

private struct Measurement {
  var total = 0.0
  var length = 0.0
  var mean: Double { length > 0 ? total / length : 0 }
  static func + (a: Self, b: Self) -> Self {
    Self(total: a.total + b.total, length: a.length + b.length)
  }
}

private struct Segment {
  let start: CGPoint
  let dx: Double
  let dy: Double
  let squared: Double
  func point(_ t: Double) -> CGPoint { CGPoint(x: start.x + t * dx, y: start.y + t * dy) }
  func distanceSquared(_ p: CGPoint) -> Double {
    let t = ((p.x - start.x) * dx + (p.y - start.y) * dy) / squared
    let nearest = point(min(1, max(0, t)))
    let x = p.x - nearest.x
    let y = p.y - nearest.y
    return x * x + y * y
  }
}

private func segments(_ stroke: Stroke) -> [Segment] {
  zip(stroke, stroke.dropFirst()).compactMap { a, b in
    let dx = b.x - a.x
    let dy = b.y - a.y
    let squared = dx * dx + dy * dy
    guard squared > 0 && squared.isFinite else { return nil }
    return Segment(start: a, dx: dx, dy: dy, squared: squared)
  }
}

// Midpoint integration weights short segments by their actual length, even at corners.
private func measure(
  _ source: [Segment], against other: [Segment], spacing: Double, credit: (Double) -> Double
) -> Measurement {
  guard !other.isEmpty else { return Measurement() }
  var result = Measurement()
  for segment in source {
    let length = segment.squared.squareRoot()
    let count = Int(min(65536, max(1, ceil(length / spacing))))
    var sum = 0.0
    for index in 0..<count {
      let p = segment.point((Double(index) + 0.5) / Double(count))
      var best = Double.infinity
      for candidate in other { best = min(best, candidate.distanceSquared(p)) }
      sum += credit(best)
    }
    result.total += length * (sum / Double(count))
    result.length += length
  }
  return result
}
```

### Tests/GlyphScoreTests/ScoringTests.swift

```swift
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
```

### LICENSE

```text
MIT License

Copyright (c) 2026 iDraw contributors

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```
