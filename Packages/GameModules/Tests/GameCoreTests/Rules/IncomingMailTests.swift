import GameCore
import Testing

@Suite("GameState — new mail and senders")
struct NewMailTests {
    private func sender(_ inbox: Int, _ number: Int) -> ShopItem {
        .unsubscribe(Sender(inboxIndex: inbox, number: number))
    }

    private func world(_ inboxes: Tuning.Inbox...) -> Tuning {
        var tuning = Tuning.quiet
        tuning.inboxes = inboxes
        return tuning
    }

    @Test func `stopping the two senders takes new mail from forty percent to twenty to none`() {
        let tuning = Tuning.starting
        var state = GameState(seed: 1, tuning: tuning)
        #expect(state.newMailShare(tuning: tuning) == 0.4)

        _ = state.apply(.purchase(sender(0, 0)), tuning: tuning.withFreeShop)
        #expect(state.newMailShare(tuning: tuning) == 0.2)
        _ = state.apply(.purchase(sender(0, 1)), tuning: tuning.withFreeShop)
        #expect(state.newMailShare(tuning: tuning) == 0)

        #expect(state.hasStopped(Sender(inboxIndex: 0, number: 1)))
        #expect(state.apply(.purchase(sender(0, 1)), tuning: tuning.withFreeShop).isEmpty)
        let upcomingNew = state.upcomingRows(count: 300, tuning: tuning).filter(\.isNew)
        #expect(upcomingNew.isEmpty)
    }

    @Test func `senders left running follow into the next inbox, up to the limit`() {
        let tuning = world(
            .init(mailCount: 1, senderCount: 2),
            .init(mailCount: 50, senderCount: 2),
        )
        var state = GameState(seed: 1, tuning: tuning)
        while state.inboxIndex == 0 {
            _ = state.swipeTop(tuning: tuning)
        }
        #expect(state.newMailShare(tuning: tuning) == 0.7)

        for (item, share) in [(sender(0, 0), 0.6), (sender(0, 1), 0.4), (sender(1, 0), 0.2)] {
            _ = state.apply(.purchase(item), tuning: tuning.withFreeShop)
            #expect(abs(state.newMailShare(tuning: tuning) - share) < 0.0001)
        }
    }

    @Test func `about four rows in ten are new, and the seed decides which`() {
        let tuning = Tuning.starting
        let rows = GameState(seed: 1, tuning: tuning).upcomingRows(count: 900, tuning: tuning)
        let again = GameState(seed: 1, tuning: tuning).upcomingRows(count: 900, tuning: tuning)

        #expect(rows == again)
        #expect((320 ... 400).contains(rows.count { $0.isNew }))
    }

    @Test func `clearing new mail earns space and moves no count`() {
        let tuning = Tuning.starting
        var state = GameState(seed: 1, tuning: tuning)
        var earned = 0
        for _ in 0 ..< 200 {
            guard let row = state.rows.first(where: \.isNew) else { break }
            _ = state.apply(.swipe(rowID: row.id), tuning: tuning)
            #expect(state.freeSpaceKB > earned)
            earned = state.freeSpaceKB
        }

        #expect(earned > 0)
        #expect(state.inboxRemaining == 1_000)
        #expect(state.totalRemaining == 1_000_000_000)
        #expect(state.clearedMailCount > 0)
        // 新着だけを消し続けても、盤には必ず受信箱の行が残る。
        #expect(state.rows.contains { !$0.isNew })
    }

    @Test func `even when everything is new mail, the inbox can be emptied`() {
        var tuning = world(.init(mailCount: 30, senderCount: 1), .init(mailCount: 5))
        tuning.economy.newMailSharePerInbox = 1
        tuning.economy.newMailShareLimit = 1
        var state = GameState(seed: 1, tuning: tuning)
        var swipes = 0
        while state.inboxIndex == 0, swipes < 2_000 {
            _ = state.swipeTop(tuning: tuning)
            swipes += 1
        }

        #expect(state.inboxIndex == 1)
        // 盤に残っていた新着は片付き、次の受信箱の行だけが並ぶ。
        #expect(state.rows.count { !$0.isNew } == 5 || state.rows.count == 14)
    }

    @Test func `new mail left when the inbox empties is put away without pay`() {
        var tuning = world(.init(mailCount: 1, senderCount: 1), .init(mailCount: 3))
        tuning.economy.newMailSharePerInbox = 1
        tuning.economy.newMailShareLimit = 1
        tuning.economy.attachmentShare = 0
        var state = GameState(seed: 1, tuning: tuning)
        #expect(state.rows.count == 14)
        let old = Set(state.rows.map(\.id))
        let only = state.rows.first { !$0.isNew }

        _ = state.apply(.swipe(rowID: only?.id ?? -1), tuning: tuning)

        #expect(state.freeSpaceKB == 1)
        #expect(state.rows.allSatisfy { !old.contains($0.id) })
    }
}

@Suite("GameState — earning rate")
struct EarningRateTests {
    private var tuning: Tuning {
        var world = Tuning.quiet
        world.economy.attachmentShare = 0
        return world
    }

    private func steady(_ swipes: Int) -> GameState {
        var state = GameState(seed: 1, tuning: tuning)
        for _ in 0 ..< swipes {
            _ = state.advance(by: .milliseconds(500))
            _ = state.swipeTop(tuning: tuning)
        }
        return state
    }

    @Test func `two rows a second settle at two kilobytes and two rows a second`() {
        let state = steady(60)

        #expect(state.earnedKBPerSecond(tuning: tuning) == 2)
        #expect(state.handRowsPerSecond(tuning: tuning) == 2)
    }

    @Test func `both fall as time passes and reach zero after the window`() {
        var state = steady(60)
        _ = state.advance(by: .seconds(5))
        #expect(state.earnedKBPerSecond(tuning: tuning) == 1)
        let before = state
        _ = state.advance(by: .zero)
        _ = state.advance(by: .seconds(-3))
        #expect(state == before)

        _ = state.advance(by: .seconds(5))
        #expect(state.earnedKBPerSecond(tuning: tuning) == 0)
        #expect(state.handRowsPerSecond(tuning: tuning) == 0)
    }
}

@Suite("GameState — gold mail")
struct GoldMailTests {
    /// 1 行だけが金で、ほかはふつうの世界。
    private func gold(share: Double) -> Tuning {
        var tuning = Tuning.quiet
        tuning.economy.attachmentShare = 0
        tuning.economy.goldShare = share
        return tuning
    }

    /// 毎秒 2 行ずつ 10 秒消した一局。盤の行はすべて金で、稼ぎは毎秒 2 KB。
    private func warmedUp(_ tuning: Tuning) -> GameState {
        var state = GameState(seed: 1, tuning: tuning)
        for _ in 0 ..< 20 {
            _ = state.advance(by: .milliseconds(500))
            _ = state.swipeTop(tuning: tuning)
        }
        return state
    }

    @Test func `a swiped gold mail pays thirty seconds of earnings and still counts as a mail`() {
        let tuning = gold(share: 1)
        var state = warmedUp(tuning)
        // 金の払い出しは計測に入らない。入っていれば、稼ぎは 2 KB/秒を大きく超える。
        #expect(state.earnedKBPerSecond(tuning: tuning) == 2)
        let before = state

        let events = state.swipeTop(tuning: tuning)

        #expect(events.contains(.goldCollected(freeSpaceGainedKB: 60)))
        #expect(state.freeSpaceKB == before.freeSpaceKB + 60)
        #expect(state.totalRemaining == before.totalRemaining - 1)
    }

    @Test func `with no recent earnings it is worth one ordinary row`() {
        let tuning = gold(share: 1)
        var state = GameState(seed: 1, tuning: tuning)

        #expect(state.swipeTop(tuning: tuning).contains(.goldCollected(freeSpaceGainedKB: 1)))
        #expect(state.freeSpaceKB == 1)
    }

    @Test func `gold taken by a trace or a blast is an ordinary row`() {
        let tuning = gold(share: 1)
        var state = warmedUp(tuning)
        state.own(.trace, tuning: tuning)
        state.own(.swipeBlast, tuning: tuning)

        var traced = state
        let ids = traced.rows.prefix(4).map(\.id)
        _ = traced.apply(.trace(rowIDs: ids), tuning: tuning)
        #expect(traced.freeSpaceKB == state.freeSpaceKB + 4)

        var swiped = state
        _ = swiped.apply(.swipe(rowID: swiped.rows[5].id), tuning: tuning)
        #expect(swiped.freeSpaceKB == state.freeSpaceKB + 60 + 2)
    }

    @Test func `about one row in three hundred is gold, never new mail`() {
        var tuning = Tuning.starting
        tuning.inboxes = [Tuning.Inbox(mailCount: 100_000, senderCount: 2)]
        let rows = GameState(seed: 3, tuning: tuning).upcomingRows(count: 9_000, tuning: tuning)
        let golds = rows.filter { $0.kind == .gold }

        #expect((15 ... 50).contains(golds.count))
        let newGolds = golds.filter(\.isNew)
        #expect(newGolds.isEmpty)
    }
}
