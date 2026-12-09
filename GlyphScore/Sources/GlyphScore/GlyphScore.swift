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
