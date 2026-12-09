import Foundation
import GlyphScore

enum Glyph: String, CaseIterable {
  case compass = "Compass"
  case gate = "Gate"
  case orbit = "Orbit"
  case rune = "Rune"

  // Original centrelines on a shared 300-unit square.
  var strokes: [Stroke] {
    func path(_ pairs: (Double, Double)...) -> Stroke { pairs.map { CGPoint(x: $0.0, y: $0.1) } }
    func ring(_ x: Double, _ y: Double, _ radius: Double) -> Stroke {
      (0...96).map { i in
        let angle = Double(i) * Double.pi / 48
        return CGPoint(x: x + radius * cos(angle), y: y + radius * sin(angle))
      }
    }
    switch self {
    case .compass:
      return [ring(150, 150, 96), path((54, 150), (246, 150)), path((150, 54), (150, 246))]
    case .gate:
      return [
        path((65, 242), (65, 65), (235, 65), (235, 242)),
        path((110, 242), (110, 120), (190, 120), (190, 242)),
      ]
    case .orbit: return [ring(122, 176, 75), ring(218, 70, 26), path((62, 236), (238, 60))]
    case .rune:
      return [
        path((120, 252), (120, 48), (211, 112), (120, 170)), path((120, 170), (212, 247)),
        path((55, 138), (84, 162), (55, 186)),
      ]
    }
  }
}
