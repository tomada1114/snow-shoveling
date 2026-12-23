import GameCore
import GameSimulation
import Testing

/// 受信箱 1 の長さと買い物の間隔。帯は `docs/product/game-design.md` の数字から取る。
@Suite("First inbox — length and purchases")
struct FirstInboxTests {
    /// 設計の「手で足りるかの見積もり」の速さ（毎秒 約 3 行）で、買いながら遊ぶ。
    private func play(seed: UInt64, shopping: AutoPlayer.Shopping) -> AutoPlayer.Report {
        var state = GameState(seed: seed, tuning: .starting)
        return AutoPlayer(style: .allTools(AutoPlayer.Hands()), shopping: shopping)
            .play(&state, untilInboxIsEmpty: 0)
    }

    @Test(arguments: 1 ... 20)
    func `it takes about the eight minutes of the design`(seed: UInt64) {
        let report = play(seed: seed, shopping: .cheapestFirst)

        #expect(report.playTime > .seconds(6 * 60), "\(report)")
        #expect(report.playTime < .seconds(10 * 60), "\(report)")
    }

    @Test(arguments: 1 ... 20)
    func `all ten purchases fit before it is empty`(seed: UInt64) {
        let report = play(seed: seed, shopping: .cheapestFirst)

        #expect(report.purchases.count == 10, "\(report)")
        #expect(Set(report.purchases.map(\.item)).count == 7)
    }

    /// 設計の平均の間隔は約 50 秒。その 2 倍を超えて、買う物の無い時間を作らない。
    @Test(arguments: 1 ... 20)
    func `nothing to buy never lasts twice the average gap`(seed: UInt64) {
        let report = play(seed: seed, shopping: .cheapestFirst)

        #expect(report.longestWait < .seconds(100), "\(report)")
    }

    /// 早く買い切ると、残りは空き容量が余るだけになる。設計では最後の買い物が終わり際に来る。
    /// 金のメール 1 通で 30 秒ぶん早まるので、運のよい局のために 3 分まで許す。
    @Test(arguments: 1 ... 20)
    func `the last purchase comes near the end`(seed: UInt64) throws {
        let report = play(seed: seed, shopping: .cheapestFirst)
        let last = try #require(report.purchases.last)

        #expect(report.playTime - last.time < .seconds(180), "\(report)")
    }

    /// 設計の「最初の3分」。最初の強化は 0:30、なぞるは 1:00、配信停止は 3:00 が目安。
    /// 自動プレイヤーは迷わず買うので、早いほうには広く取る。
    @Test(arguments: 1 ... 20)
    func `the first three minutes follow the design`(seed: UInt64) throws {
        let report = play(seed: seed, shopping: .cheapestFirst)
        let stop = ShopItem.unsubscribe(Sender(inboxIndex: 0, number: 0))
        let first = try #require(report.purchases.first)
        let trace = try #require(report.purchases.first { $0.item == .upgrade(.trace) })
        let firstStop = try #require(report.purchases.first { $0.item == stop })

        #expect(first.item == .upgrade(.swipeBlast))
        #expect(first.time < .seconds(45), "\(report)")
        #expect(trace.time < .seconds(90), "\(report)")
        #expect(firstStop.time > .seconds(90), "\(report)")
        #expect(firstStop.time < .seconds(300), "\(report)")
    }

    @Test func `saving for the trash can buys it first and still buys everything`() {
        let report = play(seed: 1, shopping: .saving(for: [.upgrade(.trashCan)]))

        #expect(report.purchases.first?.item == .upgrade(.trashCan))
        #expect(report.purchases.count == 10, "\(report)")
    }

    @Test func `the same seed gives the same report`() {
        let first = play(seed: 7, shopping: .cheapestFirst)
        let second = play(seed: 7, shopping: .cheapestFirst)

        #expect(first == second)
    }
}
