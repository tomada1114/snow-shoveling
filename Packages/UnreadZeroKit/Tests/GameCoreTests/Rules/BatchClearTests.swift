import GameCore
import Testing

@Suite("GameState — clearing a batch")
struct BatchClearTests {
    private let tuning = Tuning.quiet

    private func tracing(_ tuning: Tuning, autoFeed: Int = 0) -> GameState {
        var state = GameState(seed: 1, tuning: tuning)
        state.own(.trace, tuning: tuning)
        state.own(.autoFeed, tuning: tuning, level: autoFeed)
        return state
    }

    @Test func `tracing does nothing until it is bought`() {
        var state = GameState(seed: 1, tuning: tuning)
        let before = state

        #expect(state.apply(.trace(rowIDs: state.rows.map(\.id)), tuning: tuning).isEmpty)
        #expect(state == before)
    }

    @Test func `twelve traced rows leave as one batch, in the order they were passed`() {
        var state = tracing(tuning)
        let picked = Array(state.rows[1 ... 12].reversed())
        let worth = picked.reduce(0) { $0 + ($1.kind == .attachment ? 5 : 1) }

        let events = state.apply(.trace(rowIDs: picked.map(\.id)), tuning: tuning)

        #expect(events.clearedRows == picked)
        #expect(events.contains(
            .batchCleared(rowCount: 12, mailCount: 12, freeSpaceGainedKB: worth),
        ))
        #expect(FeedbackCue.cue(for: events, feel: tuning.feel) == .medium)
        #expect(state.inboxRemaining == 988)
        #expect(state.totalRemaining == 999_999_988)
        #expect(state.freeSpaceKB == worth)
        #expect(state.clearedMailCount == 12)
        #expect(state.largestBatchMailCount == 12)
        #expect(state.rows.count == tuning.board.rowCapacity)
    }

    @Test func `events carry the positions from before the batch`() {
        var state = tracing(tuning)
        let ids = [state.rows[2].id, state.rows[4].id, state.rows[3].id]

        let events = state.apply(.trace(rowIDs: ids), tuning: tuning)

        let positions = events.compactMap { event in
            if case let .rowCleared(_, index, _) = event {
                return index
            }
            return nil
        }
        #expect(positions == [2, 4, 3])
    }

    @Test func `missing and repeated rows are skipped, and repeating the command does nothing`() {
        var state = tracing(tuning)
        let ids = state.rows.prefix(3).map(\.id)

        let events = state.apply(.trace(rowIDs: ids + ids + [9_999]), tuning: tuning)
        #expect(events.batchRowCount == 3)
        let settled = state

        #expect(state.apply(.trace(rowIDs: ids), tuning: tuning).isEmpty)
        #expect(state.apply(.trace(rowIDs: []), tuning: tuning).isEmpty)
        #expect(state.apply(.trace(rowIDs: ids, edgeHold: .seconds(1)), tuning: tuning).isEmpty)
        #expect(state == settled)
    }

    @Test func `a single row is not a batch and sets no record`() {
        var state = tracing(tuning)

        let events = state.apply(.trace(rowIDs: [state.rows[0].id]), tuning: tuning)

        #expect(events.batchRowCount == nil)
        #expect(state.clearedMailCount == 1)
        #expect(state.largestBatchMailCount == 0)
    }

    @Test func `the record keeps the largest batch`() {
        var state = tracing(tuning)
        for count in [3, 8, 5] {
            let ids = state.rows.prefix(count).map(\.id)
            _ = state.apply(.trace(rowIDs: ids), tuning: tuning)
        }

        #expect(state.largestBatchMailCount == 8)
        #expect(state.clearedMailCount == 16)
    }

    @Test(arguments: [(0, 0), (1, 12), (2, 18), (3, 24), (5, 40)])
    func `holding the edge for two seconds feeds rows at the speed of the level`(
        level: Int, fed: Int,
    ) {
        let world = Tuning.quiet(inboxes: 1, 1, 1, 1_000)
        var state = GameState(seed: 1, tuning: world)
        for _ in 0 ..< 3 {
            _ = state.swipeTop(tuning: world)
        }
        state.own(.trace, tuning: world)
        state.own(.autoFeed, tuning: world, level: level)

        let events = state.apply(
            .trace(rowIDs: [state.rows[0].id, state.rows[1].id], edgeHold: .seconds(2)),
            tuning: world,
        )

        #expect(events.batchRowCount == 2 + fed)
        #expect(events.clearedRows.count == 2)
        #expect(state.inboxRemaining == 1_000 - 2 - fed)
    }

    @Test func `upcoming rows are the rows that then flow in, and reading them changes nothing`() {
        var world = Tuning.starting
        world.economy.goldShare = 0.2
        var state = tracing(world, autoFeed: 2)
        let before = state
        let upcoming = state.upcomingRows(count: 30, tuning: world)

        #expect(state == before)
        #expect(upcoming.count == 30)
        // 1 秒で 9 行ぶんが消えたあと、盤に足される行は 10 行目から続く。
        let events = state.apply(
            .trace(rowIDs: [state.rows[0].id], edgeHold: .seconds(1)), tuning: world,
        )
        #expect(events.batchRowCount == 10)
        #expect(state.rows.last == upcoming[9])
    }

    @Test func `a batch stops at the end of the inbox and the next one opens untouched`() {
        let world = Tuning.quiet(inboxes: 20, 50)
        var state = tracing(world, autoFeed: 2)

        let events = state.apply(
            .trace(rowIDs: state.rows.map(\.id), edgeHold: .seconds(60)), tuning: world,
        )

        #expect(events.batchRowCount == 20)
        #expect(events.count { $0 == .inboxEmptied(index: 0) } == 1)
        #expect(events.contains(.inboxOpened(index: 1)))
        #expect(state.inboxRemaining == 50)
        #expect(state.totalRemaining == 50)
        #expect(state.upcomingRows(count: 100, tuning: world).count == 36)
    }

    @Test func `a finished game ignores every command`() {
        let world = Tuning.quiet(inboxes: 5)
        var state = tracing(world)
        let ids = state.rows.map(\.id)
        let events = state.apply(.trace(rowIDs: ids), tuning: world)
        #expect(events.last == .gameCompleted)
        let finished = state

        let commands: [Command] = [
            .trace(rowIDs: ids), .swipe(rowID: ids[0]), .emptyTrash,
            .purchase(.upgrade(.swipeBlast)), .choosePerk(.goldRain),
        ]
        for command in commands {
            #expect(state.apply(command, tuning: world.withFreeShop).isEmpty)
        }
        #expect(state == finished)
    }
}

@Suite("GameState — swipe blast")
struct SwipeBlastTests {
    private let tuning = Tuning.quiet

    @Test(arguments: [(0, 1), (1, 3), (2, 5), (3, 7)])
    func `each level takes one more row above and below`(level: Int, cleared: Int) {
        var state = GameState(seed: 1, tuning: tuning)
        state.own(.swipeBlast, tuning: tuning, level: level)
        let expected = Set(state.rows[(6 - level) ... (6 + level)].map(\.id))

        let events = state.apply(.swipe(rowID: state.rows[6].id), tuning: tuning)

        #expect(Set(events.clearedRows.map(\.id)) == expected)
        #expect(events.clearedRows.count == cleared)
        #expect(state.inboxRemaining == 1_000 - cleared)
        #expect(FeedbackCue.cue(for: events, feel: tuning.feel) == .light)
    }

    @Test func `at either end only the rows that exist are taken`() {
        var state = GameState(seed: 1, tuning: tuning)
        state.own(.swipeBlast, tuning: tuning, level: 3)

        #expect(state.swipeTop(tuning: tuning).clearedRows.count == 4)
        let last = state.rows[tuning.board.rowCapacity - 1].id
        #expect(state.apply(.swipe(rowID: last), tuning: tuning).clearedRows.count == 4)
    }

    @Test func `the blast never clears more than the inbox holds`() {
        let world = Tuning.quiet(inboxes: 4, 10)
        var state = GameState(seed: 1, tuning: world)
        state.own(.swipeBlast, tuning: world, level: 3)

        let events = state.apply(.swipe(rowID: state.rows[2].id), tuning: world)

        #expect(events.clearedRows.count == 4)
        #expect(state.inboxIndex == 1)
        #expect(state.inboxRemaining == 10)
    }
}
