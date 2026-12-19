import Foundation
import GameCore
import GameRendering

/// 何も保存しない置き場。検査は毎回、渡された同じ一局から始める。
struct NoSaveStore: SaveStoring {
    var initial: Data?

    func load() -> Data? {
        initial
    }

    func save(_: Data) {}

    func erase() {}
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
        tuning: Tuning = .starting, owning upgrades: [Upgrade] = [],
    ) throws {
        self.name = name
        self.outputDirectory = outputDirectory
        let state = GameState(seed: seed, tuning: tuning, owning: upgrades)
        store = try GameStore(
            saves: NoSaveStore(initial: SaveCodec.encode(state)), seed: seed, tuning: tuning,
        )
        // アプリと同じく、既定の大きさで作ってから端末の大きさに変える。
        scene = GameScene(size: GameScene.defaultSize, store: store)
        scene.size = size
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

    /// 指で触れ、`steps` フレームかけて動かす。離しはしない。
    func drag(from start: CGPoint, to end: CGPoint, steps: Int = 6) {
        scene.pointerDown(at: start)
        for step in 1 ... steps {
            let progress = CGFloat(step) / CGFloat(steps)
            scene.pointerMoved(to: CGPoint(
                x: start.x + (end.x - start.x) * progress,
                y: start.y + (end.y - start.y) * progress,
            ))
            advance()
        }
    }

    /// 盤の `index` 番の行を右に払って離す。
    func swipeRow(at index: Int) {
        let start = scene.layout.rowCenter(at: index)
        let end = CGPoint(x: start.x + 130, y: start.y)
        drag(from: start, to: end, steps: 3)
        scene.pointerUp(at: end)
    }

    /// その点を押して離す。
    func tap(_ point: CGPoint) {
        scene.pointerDown(at: point)
        advance()
        scene.pointerUp(at: point)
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

extension GameState {
    /// 値段だけを 0 にした世界で強化を買ってから始める一局。同じ強化を並べれば段が上がる。
    init(seed: UInt64, tuning: Tuning, owning upgrades: [Upgrade]) {
        self.init(seed: seed, tuning: tuning)
        var free = tuning
        free.economy.expectedKilobytesPerSecond = [0]
        for upgrade in upgrades {
            _ = apply(.purchase(.upgrade(upgrade)), tuning: free)
        }
    }
}

extension Tuning {
    /// 新着も金も添付つきも流れてこない世界。数を手で数えられる。
    static func plain(inboxes: [Inbox] = starting.inboxes) -> Tuning {
        var tuning = Tuning.starting
        tuning.economy.newMailSharePerInbox = 0
        tuning.economy.goldShare = 0
        tuning.economy.attachmentShare = 0
        tuning.inboxes = inboxes
        return tuning
    }
}
