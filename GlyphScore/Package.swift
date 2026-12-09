// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "GlyphScore",
  products: [.library(name: "GlyphScore", targets: ["GlyphScore"])],
  targets: [
    .target(name: "GlyphScore"), .testTarget(name: "GlyphScoreTests", dependencies: ["GlyphScore"]),
  ]
)
