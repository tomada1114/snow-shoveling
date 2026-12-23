import GameCore
import Testing

@Suite("SwipeGesture and FeedbackCue")
struct SwipeGestureTests {
    private let feel = Tuning.Feel()

    @Test(arguments: [(97.4, false), (97.5, true), (-97.5, true), (0, false), (390, true)])
    func `a row commits at a quarter of its width, in either direction`(
        translation: Double,
        commits: Bool,
    ) {
        #expect(SwipeGesture
            .commits(translation: translation, rowWidth: 390, feel: feel) == commits)
    }

    @Test func `a row with no width never commits`() {
        #expect(!SwipeGesture.commits(translation: 100, rowWidth: 0, feel: feel))
    }

    @Test func `one cleared row is a light tap, ten are medium, an emptied inbox is heavy`() {
        let row = Row(id: 0, kind: .plain, mailCount: 1)
        let cleared = GameEvent.rowCleared(row: row, index: 0, freeSpaceGainedKB: 1)
        let nine = GameEvent.batchCleared(rowCount: 9, mailCount: 9, freeSpaceGainedKB: 9)
        let ten = GameEvent.batchCleared(rowCount: 10, mailCount: 10, freeSpaceGainedKB: 10)

        #expect(FeedbackCue.cue(for: [], feel: feel) == nil)
        #expect(FeedbackCue.cue(for: [.rowAppeared(row: row, index: 0)], feel: feel) == nil)
        #expect(FeedbackCue.cue(for: [cleared], feel: feel) == .light)
        // 行の数はまとめの数で見る。盤の外で消えた行には `rowCleared` が無い。
        #expect(FeedbackCue.cue(for: [cleared, cleared, nine], feel: feel) == .light)
        #expect(FeedbackCue.cue(for: [cleared, cleared, ten], feel: feel) == .medium)
        #expect(FeedbackCue.cue(for: [cleared, .inboxEmptied(index: 0)], feel: feel) == .heavy)
    }
}
