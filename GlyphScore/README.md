# GlyphScore

A dependency-free Swift 6 library for scoring arbitrary line glyphs. Add this directory as a local Swift package and link the GlyphScore product. Run `swift test` here to test it independently.

```swift
import Foundation
import GlyphScore

let top: Stroke = [.zero, CGPoint(x: 100, y: 0)]
let bottom: Stroke = [CGPoint(x: 0, y: 50), CGPoint(x: 100, y: 50)]
let score = TraceScore(guide: [top, bottom], drawing: [top], tolerance: 10)
// accuracy = 1, coverage = 0.5, strokeCoverage = [1, 0], points = 50
```

Supply finite screen-sized coordinates in a shared coordinate system and a finite positive tolerance radius r. Each stroke is one continuous polyline. Explicitly repeat the start point to close a loop. Empty strokes and taps contribute no length. Empty drawings or guides score zero.

- Accuracy averages 1 / (1 + (d/r)²) along the drawn length, where d is distance to the nearest guide segment.
- Coverage measures the fraction of guide length within r of any drawn segment. Individual guide fractions are available in input order.
- Points equal 100 × accuracy × coverage. Round only for display.

Both measures use length-weighted midpoint samples with spacing at most r/8 for ordinary screen inputs, capped at 65,536 samples per segment. Coverage has a hard boundary and is approximate. Each sample searches the opposite segments. This implementation targets short traces. For very dense drawings, measure latency before using it on the UI thread.
