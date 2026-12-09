# iDraw

An iPhone experiment in tracing multi-stroke symbols. The app, four original glyphs and standalone [GlyphScore](GlyphScore) Swift package use the [MIT licence](LICENSE). There are no third-party dependencies.

For reuse in another project, see [Using iDraw glyph tracing in a game](docs/game-integration.md).

## Try it

From the repository root on a Mac with full Xcode selected, its first-launch setup complete and an iOS 17 or newer simulator runtime installed, run

```sh
./scripts/simulator
```

This builds and opens the app in a dedicated iPhone simulator. Set `SIMULATOR_ID` to reuse a different device. For finger testing, open `iDraw.xcodeproj`, select the iDraw scheme and your connected iPhone, choose your signing team and run. Change the bundle identifier if required by your team.

1. Trace only the horizontal diameter of Compass and tap **Score**. Expect high accuracy and roughly one-quarter coverage.
2. Tap **Try again**. Add both diameters and the circle, lifting between strokes. A close trace should score much higher. Reverse the order or direction and compare.
3. Try Gate without drawing across the gap. Repeat with a connecting line. The extra ink should lower accuracy. Try missing the short side mark on Rune and compare coverage. Orbit tests curves of different sizes.

Undo removes the latest stroke. Switching glyphs or clearing discards the attempt. Nothing is saved or transmitted. The pale band shows the coverage tolerance. The centre earns the most accuracy credit.

## Scoring

The app uses a 300-unit square and a tolerance radius of 10 units. See [the package API](GlyphScore/README.md) and [research notes](docs/research/tracing-accuracy.md). Add custom centrelines in [Glyph.swift](App/Glyph.swift). No alphabet, font or recognition model is involved.

The score measures this trace against this guide. It has not been calibrated as a measure of drawing skill. Short omissions count less than long ones. Retracing, speed and stroke order have no separate penalties. Close intersections can earn incidental coverage. Standalone dot marks are outside this prototype.

## Verification

Run `./scripts/simulator verify` from the root. The prototype was tested locally with Xcode 27.2. GitHub CI uses Xcode 26.6, including its Swift compiler, formatter, analyser and XCTest. The command checks formatting, lint, compilation, analysis, package tests, simulator interaction, the dependency-free manifest, common secret patterns and release builds including an unsigned iPhone build. The secret check is limited to common key formats. There are no external packages to scan for advisories. Signing and distribution are outside this prototype.

The verification script filters the Xcode 26.6 and 27.2 variants of “Metadata extraction skipped, no AppIntents.framework dependency found” for the app and UI test bundle. This specific tool diagnostic is expected because neither declares Siri or Shortcuts intents. Revisit when adding intents or changing Xcode. Swift compiler warnings remain errors.
