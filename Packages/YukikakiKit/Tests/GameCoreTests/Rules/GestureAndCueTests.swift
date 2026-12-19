import GameCore
import Testing

@Suite("DragGesture")
struct DragGestureTests {
    private let feel = Tuning.Feel()

    @Test(arguments: [
        (9.9, 0.0, DragIntent.undecided), (10, 0, .swipe), (-10, 0, .swipe),
        (0, 9.9, .undecided), (0, 10, .trace), (0, -10, .trace),
        (12, 11, .swipe), (11, 12, .trace), (10, 10, .swipe),
    ])
    func `the larger movement decides once it reaches ten points`(
        horizontal: Double, vertical: Double, intent: DragIntent,
    ) {
        #expect(DragGesture.intent(
            horizontal: horizontal, vertical: vertical, canTrace: true, feel: feel,
        ) == intent)
    }

    @Test func `without tracing, a vertical drag stays open and can still become a swipe`() {
        #expect(DragGesture.intent(
            horizontal: 5, vertical: 80, canTrace: false, feel: feel,
        ) == .undecided)
        #expect(DragGesture.intent(
            horizontal: 100, vertical: 80, canTrace: false, feel: feel,
        ) == .swipe)
    }
}

@Suite("SoundCue")
struct SoundCueTests {
    private struct Entry {
        var event: GameEvent
        var sound: SoundCue
        var haptic: FeedbackCue

        init(_ event: GameEvent, _ sound: SoundCue, _ haptic: FeedbackCue) {
            self.event = event
            self.sound = sound
            self.haptic = haptic
        }
    }

    private let feel = Tuning.Feel()
    private let cleared = GameEvent.rowCleared(
        row: Row(id: 0, kind: .plain, mailCount: 1), index: 0, freeSpaceGainedKB: 1,
    )

    private func batch(_ rowCount: Int) -> GameEvent {
        .batchCleared(rowCount: rowCount, mailCount: rowCount, freeSpaceGainedKB: rowCount)
    }

    @Test func `each event has its sound and its haptic`() {
        let table: [Entry] = [
            Entry(cleared, .row, .light),
            Entry(batch(9), .batch(.small), .light),
            Entry(batch(10), .batch(.medium), .medium),
            Entry(batch(29), .batch(.medium), .medium),
            Entry(batch(30), .batch(.large), .medium),
            Entry(.purchased(item: .upgrade(.trace), level: 1, priceKB: 1), .purchase, .medium),
            Entry(.goldCollected(freeSpaceGainedKB: 60), .gold, .medium),
            Entry(.trashEmptied(bonusKB: 1), .trash, .medium),
            Entry(.milestoneReached(inboxIndex: 0, number: 0), .milestone, .medium),
            Entry(.inboxEmptied(index: 0), .inboxZero, .heavy),
            Entry(.gameCompleted, .completed, .heavy),
        ]
        for entry in table {
            #expect(SoundCue.cue(for: [entry.event], feel: feel) == entry.sound)
            #expect(FeedbackCue.cue(for: [entry.event], feel: feel) == entry.haptic)
        }
    }

    @Test func `the largest event wins, and an event with nothing cleared is silent`() {
        let all = [
            cleared, batch(40), .trashEmptied(bonusKB: 1), .inboxEmptied(index: 0),
            .inboxOpened(index: 1),
        ]

        #expect(SoundCue.cue(for: all, feel: feel) == .inboxZero)
        #expect(SoundCue.cue(for: [], feel: feel) == nil)
        #expect(SoundCue.cue(for: [.trashFilled, .inboxOpened(index: 1)], feel: feel) == nil)
    }

    @Test func `within a short window only a larger cue gets through`() {
        var throttle = CueThrottle()
        let arrivals: [(SoundCue, Int)] = [
            (.row, 0), (.row, 79), (.gold, 79), (.row, 100), (.row, 159),
        ]

        let admitted = arrivals.map { cue, milliseconds in
            throttle.admits(cue, at: .milliseconds(milliseconds), window: .milliseconds(80))
        }

        #expect(admitted == [true, false, true, false, true])
    }
}
