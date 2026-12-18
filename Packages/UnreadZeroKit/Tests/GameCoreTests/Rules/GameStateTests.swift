import GameCore
import Testing

@Suite("GameState — swiping rows")
struct GameStateSwipeTests {
    private let tuning = Tuning.starting

    @Test func `a new game shows a full list and the whole billion`() {
        let state = GameState(seed: 1, tuning: tuning)

        #expect(state.totalRemaining == 1_000_000_000)
        #expect(state.inboxIndex == 0)
        #expect(state.inboxRemaining == 1_000)
        #expect(state.rows.count == tuning.board.rowCapacity)
        #expect(state.freeSpaceKB == 0)
        #expect(!state.isCompleted)
    }

    @Test func `the same seed deals the same rows`() {
        let first = GameState(seed: 7, tuning: tuning)
        let again = GameState(seed: 7, tuning: tuning)
        let other = GameState(seed: 8, tuning: tuning)

        #expect(first == again)
        #expect(first.rows != other.rows)
    }

    @Test func `a swiped row leaves the inbox and a new row closes the gap`() throws {
        var state = GameState(seed: 1, tuning: tuning)
        let target = state.rows[3]

        let events = state.apply(.swipe(rowID: target.id), tuning: tuning)

        #expect(state.inboxRemaining == 999)
        #expect(state.totalRemaining == 999_999_999)
        #expect(!state.rows.contains(target))
        #expect(state.rows.count == tuning.board.rowCapacity)
        let added = try #require(state.rows.last)
        #expect(events.count == 2)
        #expect(events.last == .rowAppeared(row: added, index: tuning.board.rowCapacity - 1))
        guard case let .rowCleared(row, index, _) = events.first else {
            Issue.record("the first event is not rowCleared")
            return
        }
        #expect(row == target)
        #expect(index == 3)
    }

    @Test func `an attachment frees five times the space of a plain mail`() throws {
        var state = GameState(seed: 1, tuning: tuning)
        let plain = try #require(state.rows.first { $0.kind == .plain })
        let attachment = try #require(state.rows.first { $0.kind == .attachment })

        _ = state.apply(.swipe(rowID: plain.id), tuning: tuning)
        #expect(state.freeSpaceKB == 1)
        _ = state.apply(.swipe(rowID: attachment.id), tuning: tuning)
        #expect(state.freeSpaceKB == 6)
    }

    @Test func `swiping a row that is already gone changes nothing`() {
        var state = GameState(seed: 1, tuning: tuning)
        let target = state.rows[0]
        _ = state.apply(.swipe(rowID: target.id), tuning: tuning)
        let settled = state

        let events = state.apply(.swipe(rowID: target.id), tuning: tuning)

        #expect(events.isEmpty)
        #expect(state == settled)
    }

    @Test func `the rows never stand for more mail than the inbox holds`() {
        var small = tuning
        small.inboxes = [Tuning.Inbox(mailCount: 3)]

        let state = GameState(seed: 1, tuning: small)

        #expect(state.rows.count == 3)
    }
}

@Suite("GameState — emptying inboxes")
struct GameStateInboxTests {
    private var tuning: Tuning {
        var small = Tuning.starting
        small.inboxes = [Tuning.Inbox(mailCount: 2), Tuning.Inbox(mailCount: 3)]
        return small
    }

    @Test func `the last mail of an inbox opens the next one`() {
        var state = GameState(seed: 1, tuning: tuning)
        _ = state.apply(.swipe(rowID: state.rows[0].id), tuning: tuning)

        let events = state.apply(.swipe(rowID: state.rows[0].id), tuning: tuning)

        #expect(events.contains(.inboxEmptied(index: 0)))
        #expect(events.contains(.inboxOpened(index: 1)))
        #expect(state.inboxIndex == 1)
        #expect(state.inboxRemaining == 3)
        #expect(state.totalRemaining == 3)
        #expect(state.rows.count == 3)
    }

    @Test func `the last mail of the last inbox completes the game, and later input does nothing`() {
        var state = GameState(seed: 1, tuning: tuning)
        var events: [GameEvent] = []
        while let row = state.rows.first {
            events = state.apply(.swipe(rowID: row.id), tuning: tuning)
        }

        #expect(events.last == .gameCompleted)
        #expect(state.isCompleted)
        #expect(state.totalRemaining == 0)
        let finished = state
        #expect(state.apply(.swipe(rowID: 0), tuning: tuning).isEmpty)
        #expect(state.advance(by: .seconds(1)).isEmpty)
        #expect(state == finished)
    }

    @Test func `the total never goes up`() {
        var state = GameState(seed: 3, tuning: tuning)
        var previous = state.totalRemaining
        while let row = state.rows.last {
            _ = state.apply(.swipe(rowID: row.id), tuning: tuning)
            #expect(state.totalRemaining < previous)
            previous = state.totalRemaining
        }
    }
}

@Suite("GameState — time")
struct GameStateTimeTests {
    @Test func `play time advances only by what is passed in`() {
        var state = GameState(seed: 1, tuning: .starting)

        _ = state.advance(by: .milliseconds(16))
        _ = state.advance(by: .milliseconds(16))
        _ = state.advance(by: .zero)
        _ = state.advance(by: .seconds(-1))

        #expect(state.playTime == .milliseconds(32))
    }
}
