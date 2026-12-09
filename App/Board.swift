import GlyphScore
import SwiftUI

struct Board: UIViewRepresentable {
  let guide: [Stroke]
  @Binding var ink: [Stroke]
  let locked: Bool
  func makeUIView(context: Context) -> Paper { Paper() }
  func updateUIView(_ view: Paper, context: Context) {
    view.guide = guide
    view.ink = ink
    view.commit = { ink.append($0) }
    view.isUserInteractionEnabled = !locked
    view.setNeedsDisplay()
  }
}

final class Paper: UIView {
  var guide: [Stroke] = []
  var ink: [Stroke] = []
  var commit: ((Stroke) -> Void)?
  private var current: Stroke = []
  override init(frame: CGRect) {
    super.init(frame: frame)
    backgroundColor = UIColor(red: 1, green: 0.99, blue: 0.95, alpha: 1)
    isAccessibilityElement = true
    accessibilityLabel = "Tracing area"
    accessibilityIdentifier = "board"
    accessibilityTraits = .allowsDirectInteraction
  }
  required init?(coder: NSCoder) { fatalError("Use init(frame:)") }
  override func draw(_ rect: CGRect) {
    guard let context = UIGraphicsGetCurrentContext() else { return }
    context.scaleBy(x: bounds.width / 300, y: bounds.height / 300)
    context.setLineCap(.round)
    context.setLineJoin(.round)
    func paint(_ strokes: [Stroke], _ color: UIColor, _ width: CGFloat) {
      context.setStrokeColor(color.cgColor)
      context.setLineWidth(width)
      for stroke in strokes where stroke.count > 1 {
        context.addLines(between: stroke)
        context.strokePath()
      }
    }
    paint(guide, UIColor.systemTeal.withAlphaComponent(0.09), 20)
    context.setLineDash(phase: 0, lengths: [0.1, 9])
    paint(guide, UIColor(red: 0.14, green: 0.22, blue: 0.32, alpha: 1), 4)
    context.setLineDash(phase: 0, lengths: [])
    paint(ink + [current], UIColor(red: 0.02, green: 0.45, blue: 0.68, alpha: 0.85), 5)
  }
  private func capture(_ touches: Set<UITouch>, _ event: UIEvent?) {
    guard let touch = touches.first, bounds.width > 0, bounds.height > 0 else { return }
    for sample in event?.coalescedTouches(for: touch) ?? [touch] {
      let p = sample.location(in: self)
      let point = CGPoint(x: 300 * p.x / bounds.width, y: 300 * p.y / bounds.height)
      if current.last != point { current.append(point) }
    }
    setNeedsDisplay()
  }
  override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
    current = []
    capture(touches, event)
  }
  override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
    capture(touches, event)
  }
  override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
    capture(touches, event)
    if current.count > 1 { commit?(current) }
    current = []
  }
  override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
    current = []
    setNeedsDisplay()
  }
}
