# Scoring finger tracing on iPhone

Research note · 9 December 2026

**Recommendation.** Build a small, independently reusable Swift scorer for arbitrary glyphs and use original stroke templates. MIT would be a suitable project licence, subject to the owner's choice. Keep UIKit in the iPhone interface so the scoring logic only needs coordinates. I found no verified permissively licensed package that directly scores arbitrary multi-stroke glyphs against their displayed position and reports both deviation and omissions. This is a documentation review. No package or device was tested.

## Permissive licence check

Require permissive open-source terms for reusable code and check glyph assets independently. The following distinctions matter before adopting a dependency.

- **Best native component.** [BezierKit's MIT licence](https://github.com/hfutrell/BezierKit/blob/master/LICENSE) permits reuse with its notice. It can measure proximity to custom curves without knowing what a symbol means. It is optional for a first version using line segments.
- **Comparison implementation.** [Curve Matcher is MIT](https://github.com/chanind/curve-matcher/blob/master/LICENSE). Its raw distance function could compare individual strokes in JavaScript. Matching multiple strokes and defining the grade remain application work.
- **Multi-stroke precedents.** [Hanzi Writer](https://github.com/chanind/hanzi-writer) has MIT code, a [custom data loader and mistake counts](https://hanziwriter.org/docs.html). Its [character data](https://github.com/chanind/hanzi-writer-data) has separate terms. [Kakitori](https://github.com/k1LoW/kakitori) also has MIT code and checks Japanese stroke endings, but its upstream data includes LGPL and other licences. Neither establishes a ready-made continuous score for arbitrary symbols. Exclude their datasets from the proposed build.
- **Excluded.** [HandDrawnFont](https://github.com/ocho-git/HandDrawnFont#license) can author glyphs but adds the Commons Clause. I could not verify permissive reuse terms for Handwriter or One Quick Try. Treat those as demonstrations only.

Before distribution, check the exact versions, transitive dependencies and each template's provenance. Retain required notices. No project licence has been applied.

## Representing a glyph

Assume a glyph can be an invented symbol with no Unicode character, a rune, an arrow or a complex character. Give each template an ID, a common drawing box, and separate centreline paths for its strokes. Allow explicit point marks for intentional dots. Use the same transform for every component so relative placement survives resizing. An outline from a filled font describes the boundary of the ink. For a single dotted line down its middle, author a centreline explicitly.

For example, ⊕ can be represented by a circle and two crossing lines. A user may lift between them. Accept any order and direction initially. Keep an optional prescribed sequence for exercises where stroke technique matters.

## What already exists

| Candidate | What it measures | Fit for iDraw |
| --- | --- | --- |
| [One Quick Try](https://onequicktry.com/shape-tracing-game) | Multiplies the share of the stroke inside a band by the share of the target covered. | Closest playable example. Three built-in shapes. A very small error and a larger error inside the band get equal credit. |
| [Handwriter](https://github.com/jacobpaine/handwriter) | Averages letter coverage and the proportion of ink inside the guide, using a canvas mask. | Useful web reference for visual feedback. Pixel overlap depends on brush width. |
| [Creagh et al., Draw a Shape study](https://www.andrewcreagh.com/assets/pdf/Creagh_2020_draw-a-shape.pdf#page=5) | Measures deviations from reference shapes, including maximum Hausdorff distance and aggregate error, using touchscreen coordinates. | Strong precedent for retaining raw error measurements. A single slip can dominate a maximum. The study does not validate the game score proposed below. |
| [Flutter tracing_game](https://pub.dev/packages/tracing_game) | Documents progress and completion callbacks returning indices. | Useful tracing UI. Those indices do not quantify distance from the guide. |
| [University of Washington $1 recognizer](https://depts.washington.edu/acelab/proj/dollar/dollar.pdf) and [Curve Matcher](https://github.com/chanind/curve-matcher) | Return numerical template similarity after alignment. Curve Matcher also exposes raw discrete Fréchet distance. | Alignment can reward a correctly shaped circle drawn in the wrong place. Raw Fréchet distance is worth comparing if stroke order matters, but requires a convention for the start and direction of a loop. |
| [BezierKit](https://github.com/hfutrell/BezierKit) | MIT-licensed Swift geometry including nearest points on curves. | Reuse if complex Bézier guides warrant it. We still define coverage and scoring. Straight segments suffice for an initial experiment. |

## What the iPhone provides

1. Keep each stroke’s continuous centreline in drawing-view coordinates. Draw it with a [CAShapeLayer dash pattern](https://developer.apple.com/documentation/quartzcore/cashapelayer/linedashpattern) and round caps. Score the underlying line, including spaces between dots.
2. Track one finger from contact to lift. Read [UITouch.location(in:)](https://developer.apple.com/documentation/uikit/uitouch/location%28in%3A%29-8rd36) in that same view. Use [coalesced touches](https://developer.apple.com/documentation/uikit/getting-high-fidelity-input-with-coalesced-touches) when available, falling back to the event touch. Avoid counting the last sample twice. Exclude predictions and display smoothing from scoring.
3. Lift ends one stroke. A Done button ends the glyph attempt, allowing incomplete submissions. Discard cancelled input and allow a retry. Hold the layout fixed and never connect separate touches across lifts.

These APIs supply the geometry needed for local scoring. A finger location is an estimate and the finger obscures the guide. The practical uncertainty is how much deviation people can reliably control on a phone. No image recognition, server or trained model is needed.

## Proposed first score

Assume the task is to follow the visible outline in either direction, starting anywhere. Keep the guide and trace in place. Approximate curves with short line segments. Sample both paths uniformly by distance along each path, much more finely than the tolerance. Measure to the nearest **segment** on the opposite path. This gives equal weight to equal lengths even when the finger slows down.

Choose a positive tolerance radius **r** in screen points. Start with simple, well-separated shapes. Compare two rules on the same saved attempts.

- **Coverage C** is the fraction of guide length within r of any trace segment. Count each part of the guide once.
- **Baseline** is 100 × C × the fraction of trace length within r of the guide, following the game above.
- **Graded alternative** gives each trace sample at distance d credit of 1 / (1 + (d/r)²). Average that credit to obtain P. Display **100 × C × P**, rounded only at the end. For line-only targets, return zero for an empty or zero-length attempt.

For multi-stroke glyphs, compute P over all drawn length and C over all target length. Also report coverage for each component. A tiny missing accent may change the glyph completely while barely affecting length-weighted coverage. Test an alternative that averages coverage equally across required components. For isolated dots, match each to a distinct tap within r and count it as a component. Report unmatched taps separately. Start with line-only glyphs until the weighting of dots and stray taps is tested.

The graded rule distinguishes small offsets inside the band. At distance r it gives half credit. Coverage still has a hard boundary, so a parallel line just outside r can score zero. If testers find that cliff surprising, compare continuous credit in both directions and recalibrate. Keep the components visible during testing.

| Idealised attempt | Baseline | Graded |
| --- | ---: | ---: |
| Entire guide followed exactly | 100 | 100 |
| Exact trace with 50% measured coverage | 50 | 50 |
| Full straight line parallel to guide at r/2 | 100 | 80 |
| Full straight line parallel to guide at r | 100 | 50 |
| No guide within reach | 0 | 0 |

Coverage includes a small neighbourhood around stroke endpoints, so stopping halfway can cover slightly more than half. Retracing a perfect loop twice still earns 100. Nearby branches can receive unintended credit at crossings. If following a specific route matters, add ordered matching or checkpoints and test those cases separately.

## Smallest useful experiment

- Check synthetic traces against the table. Reverse the stroke, change sample density, pause, cut corners, skip a section, scribble and repeat a loop. Check that changing dot spacing or ink thickness leaves the score unchanged.
- On a real iPhone, collect repeated finger traces of a line, circle, ⊕, a disconnected two-part symbol and an invented glyph with a short accent at a fixed size. Include deliberate offsets, omitted accents, reordered strokes and an unwanted line joining disconnected parts. Save the guide, raw points, timestamps, view size, tolerance and scoring version locally for replay.
- Compare several tolerances on those same traces. Keep mean and 95th-percentile distance in points, coverage and duration alongside the score. Have people independently rank pairs of traces without seeing the scores. Prefer the simplest rule that agrees with their rankings and gives similar scores on repeated comparable attempts. Check that choice on fresh attempts.
- Keep speed separate. Compare like shapes, sizes and devices initially. A score of 80 is an index under the chosen rule. Evidence across tasks, devices and repeated sessions would be needed to interpret it as general drawing skill.
