import GameCore
import Testing

@Suite("GameState — buying upgrades")
struct ShopTests {
    private let tuning = Tuning.quiet
    private let blast = ShopItem.upgrade(.swipeBlast)

    /// ちょうど `kilobytes` を貯めた一局。添付つきを無くし、1 行 1 KB にする。
    private func saved(_ kilobytes: Int, tuning: Tuning) -> GameState {
        var state = GameState(seed: 1, tuning: tuning)
        for _ in 0 ..< kilobytes {
            _ = state.swipeTop(tuning: tuning)
        }
        return state
    }

    private var plainOnly: Tuning {
        var world = tuning
        world.economy.attachmentShare = 0
        return world
    }

    private func offer(_ item: ShopItem, in state: GameState, tuning: Tuning) -> ShopOffer? {
        state.shopOffers(tuning: tuning).first { $0.item == item }
    }

    @Test func `an upgrade is affordable exactly at its price`() {
        let short = saved(14, tuning: plainOnly)
        let enough = saved(15, tuning: plainOnly)

        #expect(offer(blast, in: short, tuning: plainOnly)?.status
            == .onSale(priceKB: 15, isAffordable: false))
        #expect(!short.canAffordAnything(tuning: plainOnly))
        #expect(offer(blast, in: enough, tuning: plainOnly)?.isAffordable == true)
        #expect(enough.canAffordAnything(tuning: plainOnly))
    }

    @Test func `buying takes exactly the price and raises the level, never the mail count`() {
        var state = saved(20, tuning: plainOnly)
        let remaining = state.totalRemaining

        let events = state.apply(.purchase(blast), tuning: plainOnly)

        #expect(events == [.purchased(item: blast, level: 1, priceKB: 15)])
        #expect(state.freeSpaceKB == 5)
        #expect(state.level(of: .swipeBlast) == 1)
        #expect(state.totalRemaining == remaining)
    }

    @Test func `a purchase that is too dear, locked or not yet offered changes nothing`() {
        var state = saved(14, tuning: plainOnly)
        let before = state
        let stranger = ShopItem.unsubscribe(Sender(inboxIndex: 0, number: 0))

        #expect(state.apply(.purchase(blast), tuning: plainOnly).isEmpty)
        for item in [.upgrade(.autoFeed), .upgrade(.trashSize), stranger] {
            #expect(offer(item, in: state, tuning: plainOnly) == nil)
            #expect(state.apply(.purchase(item), tuning: plainOnly.withFreeShop).isEmpty)
        }
        #expect(state == before)
    }

    @Test func `the last level sells out`() {
        var state = GameState(seed: 1, tuning: tuning)
        state.own(.swipeBlast, tuning: tuning, level: 3)
        let before = state

        #expect(offer(blast, in: state, tuning: tuning)?.status == .soldOut)
        #expect(state.apply(.purchase(blast), tuning: tuning.withFreeShop).isEmpty)
        #expect(state == before)
    }

    @Test func `a level of a later inbox waits until that inbox`() {
        let world = Tuning.quiet(inboxes: 1, 100)
        var state = GameState(seed: 1, tuning: world)
        state.own(.trace, tuning: world)
        state.own(.autoFeed, tuning: world, level: 3)

        #expect(state.level(of: .autoFeed) == 2)
        #expect(offer(.upgrade(.autoFeed), in: state, tuning: world)?.status == .laterInbox)

        _ = state.swipeTop(tuning: world)
        #expect(offer(.upgrade(.autoFeed), in: state, tuning: world)?.priceKB == 50 * 110)
        state.own(.autoFeed, tuning: world, level: 3)
        #expect(state.level(of: .autoFeed) == 3)
    }

    @Test func `the first inbox offers ten purchases`() {
        let world = Tuning.starting
        var state = GameState(seed: 1, tuning: world)
        var bought = 0
        while let item = state.shopOffers(tuning: world.withFreeShop).first(where: \.isAffordable) {
            _ = state.apply(.purchase(item.item), tuning: world.withFreeShop)
            bought += 1
        }

        #expect(bought == 10)
    }
}

@Suite("GameState — the trash")
struct TrashTests {
    private var tuning: Tuning {
        var world = Tuning.quiet
        world.economy.attachmentShare = 0
        // 段 0 で 9 KB、段 1 で 18 KB 入る。
        world.upgrades.trashCapacity = [
            EarningSpan(inboxIndex: 0, seconds: 3), EarningSpan(inboxIndex: 0, seconds: 6),
        ]
        return world
    }

    @Test func `nothing collects before the trash is bought`() {
        var state = GameState(seed: 1, tuning: tuning)
        _ = state.swipeTop(tuning: tuning)
        let before = state

        #expect(state.trashKB == 0)
        #expect(state.trashCapacityKB(tuning: tuning) == 0)
        #expect(state.apply(.emptyTrash, tuning: tuning).isEmpty)
        #expect(state == before)
    }

    @Test func `it fills with what was earned, says so once, and clearing still pays in full`() {
        var state = GameState(seed: 1, tuning: tuning)
        state.own(.trashCan, tuning: tuning)
        var filled: [Int] = []
        for count in 1 ... 12 where state.swipeTop(tuning: tuning).contains(.trashFilled) {
            filled.append(count)
        }

        #expect(filled == [9])
        #expect(state.trashKB == 9)
        #expect(state.freeSpaceKB == 12)
    }

    @Test func `emptying adds half of it to free space only, once`() {
        var state = GameState(seed: 1, tuning: tuning)
        state.own(.trashCan, tuning: tuning)
        for _ in 0 ..< 12 {
            _ = state.swipeTop(tuning: tuning)
        }
        let remaining = state.totalRemaining

        #expect(state.apply(.emptyTrash, tuning: tuning) == [.trashEmptied(bonusKB: 5)])
        #expect(state.freeSpaceKB == 17)
        #expect(state.trashKB == 0)
        #expect(state.totalRemaining == remaining)
        #expect(state.apply(.emptyTrash, tuning: tuning).isEmpty)
        #expect(state.freeSpaceKB == 17)
    }

    @Test func `a bigger trash holds more and pays more when full`() {
        var state = GameState(seed: 1, tuning: tuning)
        state.own(.trashCan, tuning: tuning)
        state.own(.trashSize, tuning: tuning)
        for _ in 0 ..< 20 {
            _ = state.swipeTop(tuning: tuning)
        }

        #expect(state.trashKB == 18)
        #expect(state.apply(.emptyTrash, tuning: tuning) == [.trashEmptied(bonusKB: 9)])
    }
}
