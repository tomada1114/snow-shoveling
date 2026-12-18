// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "OneMoreDigKit",
    // 製品は iOS。macOS は Mac 上でのテストと描画検査（GamePreview）のために入れている。
    platforms: [.iOS(.v27), .macOS(.v27)],
    products: [
        .library(name: "GameCore", targets: ["GameCore"]),
        .library(name: "GameRendering", targets: ["GameRendering"]),
    ],
    targets: [
        .target(name: "GameCore"),
        .target(name: "GameRendering", dependencies: ["GameCore"]),
        .executableTarget(name: "GamePreview", dependencies: ["GameRendering"]),
        .testTarget(name: "GameCoreTests", dependencies: ["GameCore"]),
    ],
    swiftLanguageModes: [.v6]
)
