// swift-tools-version: 6.4
import PackageDescription

let strictSettings: [SwiftSetting] = [
    .swiftLanguageMode(.v6),
    .treatAllWarnings(as: .error),
]

let package = Package(
    name: "UnreadZeroKit",
    // 製品は iOS。macOS は Mac 上でのテストと描画検査（GamePreview）のために入れている。
    platforms: [.iOS(.v27), .macOS(.v27)],
    products: [
        .library(name: "GameCore", targets: ["GameCore"]),
        .library(name: "GameRendering", targets: ["GameRendering"]),
    ],
    targets: [
        // ルール。UI・描画・OS の枠組みを import しない（lint とテストで強制）。
        .target(name: "GameCore", swiftSettings: strictSettings),
        // iOS と macOS で共有する SpriteKit のシーン。
        .target(name: "GameRendering", dependencies: ["GameCore"], swiftSettings: strictSettings),
        // 決まった手順で遊ぶ自動プレイヤー。バランスの検査に使い、製品には入れない。
        .target(name: "GameSimulation", dependencies: ["GameCore"], swiftSettings: strictSettings),
        // 共有シーンを Simulator なしで描画し、操作列を再生して検査する macOS の CLI。
        .executableTarget(
            name: "GamePreview",
            dependencies: ["GameCore", "GameRendering"],
            swiftSettings: strictSettings,
        ),
        .testTarget(
            name: "GameCoreTests",
            dependencies: ["GameCore"],
            swiftSettings: strictSettings,
        ),
        .testTarget(
            name: "GameRenderingTests",
            dependencies: ["GameCore", "GameRendering"],
            swiftSettings: strictSettings,
        ),
        .testTarget(
            name: "GameSimulationTests",
            dependencies: ["GameCore", "GameSimulation"],
            swiftSettings: strictSettings,
        ),
    ],
)
