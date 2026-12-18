import Foundation
import GameCore
import GameRendering

/// 何も保存しない置き場。検査は毎回同じ新しい一局から始める。
struct NoSaveStore: SaveStoring {
    func load() -> Data? {
        nil
    }

    func save(_: Data) {}
}

/// 1 本のシナリオが使う舞台。乱数の種、画面の大きさ、時刻を固定し、本番と同じ
/// `GameStore` と `GameScene` を 1/60 秒ずつ進める。
@MainActor
final class Stage {
    /// 最初のフレームの時刻。0 から始めると、`SKRenderer` が最初の更新を基準に取れない。
    private static let startTime: TimeInterval = 10

    let store: GameStore
    let scene: GameScene
    private let renderer: OffscreenRenderer
    private let name: String
    private let outputDirectory: URL
    private(set) var frameIndex = 0

    init(
        name: String, outputDirectory: URL, size: CGSize = GameScene.defaultSize,
        safeArea: SafeArea = SafeArea(top: 59, bottom: 34), seed: UInt64 = 1,
    ) throws {
        self.name = name
        self.outputDirectory = outputDirectory
        store = GameStore(saves: NoSaveStore(), seed: seed)
        scene = GameScene(size: size, store: store)
        scene.safeArea = safeArea
        renderer = try OffscreenRenderer(scene: scene)
        renderer.update(atTime: Self.startTime)
    }

    /// シーンを指定のフレーム数だけ進める。
    func advance(frames: Int = 1) {
        for _ in 0 ..< frames {
            frameIndex += 1
            renderer.update(atTime: Self.startTime + Double(frameIndex) / 60)
        }
    }

    /// 今の画面を描いて返す。ファイルには書かない。
    func render() throws -> Frame {
        try renderer.render()
    }

    /// 今の画面を描き、`<シナリオ名>-<フレーム番号>-<ラベル>.png` に保存して返す。
    @discardableResult
    func capture(_ label: String) throws -> Frame {
        let frame = try renderer.render()
        let fileName = "\(name)-\(String(format: "%03d", frameIndex))-\(label).png"
        try frame.writePNG(to: outputDirectory.appendingPathComponent(fileName))
        return frame
    }

    /// 条件が成り立たなければ、フレーム番号つきで失敗させる。
    func expect(_ condition: Bool, _ message: @autoclosure () -> String) throws {
        if !condition {
            throw PreviewError("\(name) frame \(frameIndex): \(message())")
        }
    }

    func expect(_ frame: Frame, at point: CGPoint, is expected: Theme.RGB, _ what: String) throws {
        let actual = frame.color(at: point)
        let tolerance = 0.03
        let matches = abs(actual.red - expected.red) <= tolerance
            && abs(actual.green - expected.green) <= tolerance
            && abs(actual.blue - expected.blue) <= tolerance
        try expect(matches, "\(what): pixel at \(point) is \(actual), expected \(expected)")
    }
}
