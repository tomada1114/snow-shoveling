import GameCore
import Testing

@Suite("Tuning — starting values")
struct TuningTests {
    @Test func `the five inboxes add up to exactly one billion, smallest first`() {
        let counts = Tuning.starting.inboxes.map(\.mailCount)

        #expect(counts.count == 5)
        #expect(counts.reduce(0, +) == 1_000_000_000)
        #expect(counts == counts.sorted())
    }

    @Test func `a row is tall enough for a thumb and the list holds more than a screen`() {
        let board = Tuning.starting.board

        #expect(board.rowHeight >= 56)
        #expect(board.rowCapacity > 11)
    }

    @Test func `durations convert to seconds`() {
        #expect(Duration.milliseconds(120).seconds == 0.12)
        #expect(Duration.seconds(2).seconds == 2)
    }

    @Test func `rows of a batch leave one after another, all within the limit`() {
        let feel = Tuning.Feel()

        #expect(feel.exitStagger(at: 0, of: 1) == .zero)
        #expect(feel.exitStagger(at: 0, of: 10) == .zero)
        #expect(feel.exitStagger(at: 9, of: 10) == .milliseconds(108))
        #expect(feel.exitStagger(at: 99, of: 100) <= .milliseconds(250))
        #expect(feel.exitStagger(at: 99, of: 100) > .milliseconds(249))
    }
}
