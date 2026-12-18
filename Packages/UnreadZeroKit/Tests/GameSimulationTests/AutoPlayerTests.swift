import GameCore
import GameSimulation
import Testing

@Suite("AutoPlayer")
struct AutoPlayerTests {
    @Test func `swiping three rows a second empties the first inbox in a thousand swipes`() {
        var state = GameState(seed: 1, tuning: .starting)

        let report = AutoPlayer().play(&state, untilInboxIsEmpty: 0)

        #expect(report.commandCount == 1_000)
        #expect(report.mailsCleared == 1_000)
        #expect(state.inboxIndex == 1)
        #expect(state.totalRemaining == 999_999_000)
        // 毎秒 3 行で 1,000 行。設計の目安（8 分）より短いのは、新着がまだ無いため。
        #expect(report.playTime > .seconds(333))
        #expect(report.playTime < .seconds(334))
        // 添付つきが混ざる分だけ、通数より多く貯まる。
        #expect(report.freeSpaceKB > 1_000)
        #expect(report.freeSpaceKB < 5_000)
    }

    @Test func `the same seed gives the same report`() {
        var first = GameState(seed: 42, tuning: .starting)
        var second = GameState(seed: 42, tuning: .starting)

        let reports = [
            AutoPlayer().play(&first, untilInboxIsEmpty: 0),
            AutoPlayer().play(&second, untilInboxIsEmpty: 0),
        ]

        #expect(reports[0] == reports[1])
        #expect(first == second)
    }
}
