import GlyphScore
import SwiftUI

@main struct IDrawApp: App {
  var body: some Scene { WindowGroup { Practice() } }
}

struct Practice: View {
  @State private var glyph = Glyph.compass
  @State private var ink: [Stroke] = []
  @State private var result: TraceScore?
  private func reset() {
    ink = []
    result = nil
  }
  var body: some View {
    GeometryReader { space in
      let side = min(space.size.width - 36, max(218, space.size.height - 320))
      VStack(spacing: 14) {
        HStack {
          Text("iDraw").font(.largeTitle.bold())
          Spacer()
          Text("GLYPH PRACTICE").font(.caption.bold()).tracking(1.4).foregroundStyle(.secondary)
        }
        Picker("Glyph", selection: $glyph) {
          ForEach(Glyph.allCases, id: \.self) { Text($0.rawValue).tag($0) }
        }.pickerStyle(.segmented).onChange(of: glyph) { reset() }
        Text("Follow the dots in any order. Lift between strokes.").font(.subheadline)
        Board(guide: glyph.strokes, ink: $ink, locked: result != nil)
          .id(glyph).frame(width: side, height: side).clipShape(RoundedRectangle(cornerRadius: 22))
          .overlay(RoundedRectangle(cornerRadius: 22).stroke(.secondary.opacity(0.3)))
        if let result {
          HStack {
            metric("Score", String(Int(result.points.rounded())))
            Spacer()
            metric("Accuracy", result.accuracy.formatted(.percent.precision(.fractionLength(0))))
            Spacer()
            metric("Coverage", result.coverage.formatted(.percent.precision(.fractionLength(0))))
          }
        } else {
          Text("\(ink.count) strokes drawn · \(glyph.strokes.count) guide paths").foregroundStyle(
            .secondary
          ).frame(minHeight: 54)
        }
        HStack {
          Button(result == nil ? "Clear" : "Try again", action: reset).buttonStyle(.bordered)
          Spacer()
          if result == nil {
            Button("Undo") { _ = ink.popLast() }.disabled(ink.isEmpty)
            Button("Score") {
              result = TraceScore(guide: glyph.strokes, drawing: ink, tolerance: 10)
            }
            .buttonStyle(.borderedProminent).disabled(ink.isEmpty)
          } else {
            Button("Next glyph") {
              let choices = Glyph.allCases
              glyph = choices[((choices.firstIndex(of: glyph) ?? 0) + 1) % choices.count]
            }.buttonStyle(.borderedProminent)
          }
        }.controlSize(.large)
      }.padding(18).frame(maxWidth: .infinity)
    }
  }
  private func metric(_ label: String, _ value: String) -> some View {
    VStack {
      Text(value).font(.title.bold().monospacedDigit())
      Text(label).font(.caption)
    }
    .accessibilityElement(children: .ignore).accessibilityLabel(label).accessibilityValue(value)
    .accessibilityIdentifier("metric-\(label)")
  }
}
