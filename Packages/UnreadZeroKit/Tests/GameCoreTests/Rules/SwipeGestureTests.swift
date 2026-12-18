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

        #expect(FeedbackCue.cue(for: [], feel: feel) == nil)
        #expect(FeedbackCue.cue(for: [.rowAppeared(row: row, index: 0)], feel: feel) == nil)
        #expect(FeedbackCue.cue(for: [cleared], feel: feel) == .light)
        #expect(FeedbackCue.cue(for: Array(repeating: cleared, count: 9), feel: feel) == .light)
        #expect(FeedbackCue.cue(for: Array(repeating: cleared, count: 10), feel: feel) == .medium)
        #expect(FeedbackCue.cue(for: [cleared, .inboxEmptied(index: 0)], feel: feel) == .heavy)
    }
}
