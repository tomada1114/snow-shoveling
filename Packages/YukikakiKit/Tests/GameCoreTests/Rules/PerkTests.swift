import GameCore
import Testing

@Suite("GameState — milestones and perks")
struct PerkTests {
    private struct Playthrough {
        var state: GameState
        var milestones: Int
        var offers: [(inbox: Int, perks: [Perk])]
    }

    /// 出発値と同じ区切りで、受信箱だけ小さい世界。
    private var tuning: Tuning {
        var world = Tuning.quiet
        world.inboxes = Tuning.starting.inboxes.map { inbox in
            Tuning.Inbox(mailCount: 12, milestones: inbox.milestones)
        }
        return world
    }

    /// 候補の先頭を選びながら最後まで遊び、区切りの数と、並んだ候補を返す。
    private func playThrough(seed: UInt64) -> Playthrough {
        var state = GameState(seed: seed, tuning: tuning)
        var milestones = 0
        var offers: [(inbox: Int, perks: [Perk])] = []
        while !state.isCompleted {
            let inbox = state.inboxIndex
            for case .milestoneReached in state.swipeTop(tuning: tuning) {
                milestones += 1
            }
            if let first = state.perkOffer.first {
                offers.append((inbox, state.perkOffer))
                _ = state.apply(.choosePerk(first), tuning: tuning)
            }
        }
        return Playthrough(state: state, milestones: milestones, offers: offers)
    }

    @Test(arguments: [1, 2, 3, 4, 5, 6, 7, 8])
    func `a whole game passes ten milestones and ends with all ten perks`(seed: UInt64) {
        let game = playThrough(seed: seed)

        #expect(game.milestones == 10)
        #expect(game.state.perks.count == 10)
        #expect(Set(game.state.perks) == Set(Perk.allCases))
        #expect(game.offers.map(\.perks.count) == [3, 3, 3, 3, 3, 3, 3, 3, 2])
    }

    @Test func `the seed changes the order`() {
        #expect(playThrough(seed: 1).state.perks != playThrough(seed: 2).state.perks)
    }

    @Test func `a perk for something not yet in the game is never offered`() {
        for seed in 1 ... 40 {
            for offer in playThrough(seed: UInt64(seed)).offers {
                #expect(offer.perks.allSatisfy { $0.firstInboxIndex <= offer.inbox })
            }
        }
        #expect(Perk.hardWorker.firstInboxIndex == 1)
        #expect(Perk.chainLink.firstInboxIndex == 2)
        #expect(Perk.instantGauge.firstInboxIndex == 2)
        #expect(Perk.bigCleaning.firstInboxIndex == 2)
        #expect(Perk.spamJudo.firstInboxIndex == 3)
    }

    @Test func `the offer waits while the player goes on, and the missed ones follow`() throws {
        var state = GameState(seed: 1, tuning: tuning)
        for _ in 0 ..< 5 {
            _ = state.swipeTop(tuning: tuning)
        }
        #expect(state.perkOffer.isEmpty)
        #expect(state.swipeTop(tuning: tuning).contains(
            .milestoneReached(inboxIndex: 0, number: 0),
        ))
        let offer = state.perkOffer
        #expect(offer.count == 3)

        // 選ばずに受信箱を空にする。1 回の操作で区切りと受信箱の終わりが重なる。
        for _ in 0 ..< 6 {
            _ = state.swipeTop(tuning: tuning)
        }
        #expect(state.inboxIndex == 1)
        #expect(state.perkOffer == offer)

        let outsider = try #require(Perk.allCases.first { !offer.contains($0) })
        let before = state
        #expect(state.apply(.choosePerk(outsider), tuning: tuning).isEmpty)
        #expect(state == before)

        #expect(state.apply(.choosePerk(offer[1]), tuning: tuning)
            == [.perkGranted(offer[1], isChosen: true)])
        #expect(state.perks == [offer[1]])
        #expect(state.perkOffer.count == 3)
        #expect(!state.perkOffer.contains(offer[1]))
        #expect(state.apply(.choosePerk(offer[1]), tuning: tuning).isEmpty)
    }

    @Test func `one batch can pass two milestones`() {
        var state = GameState(seed: 1, tuning: tuning)
        state.own(.trace, tuning: tuning)

        let events = state.apply(.trace(rowIDs: state.rows.map(\.id)), tuning: tuning)

        #expect(events.contains(.milestoneReached(inboxIndex: 0, number: 0)))
        #expect(events.contains(.milestoneReached(inboxIndex: 0, number: 1)))
        #expect(events.contains(.inboxEmptied(index: 0)))
    }

    @Test func `the last perk is handed over without a choice`() {
        var state = GameState(seed: 1, tuning: tuning)
        var granted: [GameEvent] = []
        while !state.isCompleted {
            for event in state.swipeTop(tuning: tuning) {
                if case .perkGranted = event {
                    granted.append(event)
                }
            }
            if let first = state.perkOffer.first {
                _ = state.apply(.choosePerk(first), tuning: tuning)
            }
        }

        #expect(granted.count == 1)
        #expect(granted.first == state.perks.last.map { .perkGranted($0, isChosen: false) })
    }
}

@Suite("GameState — what the first perks do")
struct PerkEffectTests {
    /// 最初の 1 通で区切りが来る世界。
    private var tuning: Tuning {
        var world = Tuning.quiet
        world.upgrades.perkOfferSize = 10
        world.inboxes = [Tuning.Inbox(mailCount: 100_000, milestones: [0.00001])]
        return world
    }

    private func owning(_ perk: Perk, tuning: Tuning) -> GameState {
        var state = GameState(seed: 1, tuning: tuning)
        _ = state.swipeTop(tuning: tuning)
        _ = state.apply(.choosePerk(perk), tuning: tuning)
        return state
    }

    @Test func `heavy attachments are worth fifteen times a plain mail`() throws {
        var state = owning(.heavyAttachments, tuning: tuning)
        let before = state.freeSpaceKB
        let attachment = try #require(state.rows.first { $0.kind == .attachment })

        _ = state.apply(.swipe(rowID: attachment.id), tuning: tuning)

        #expect(state.freeSpaceKB == before + 15)
    }

    @Test func `gold rain triples the gold`() {
        var world = tuning
        world.economy.goldShare = 0.1
        let dry = owning(.lookahead, tuning: world).upcomingRows(count: 3_000, tuning: world)
        let rain = owning(.goldRain, tuning: world).upcomingRows(count: 3_000, tuning: world)

        #expect((250 ... 350).contains(dry.count { $0.kind == .gold }))
        #expect((820 ... 980).contains(rain.count { $0.kind == .gold }))
    }

    /// ゴミ箱と金を交互に触るだけで、払い出しが膨らみ続けないこと。
    @Test func `gold paid out does not fill the trash that calls the next gold`() {
        var state = owning(.generousTrash, tuning: tuning)
        state.own(.trashCan, tuning: tuning)
        while state.trashKB < state.trashCapacityKB(tuning: tuning) {
            _ = state.swipeTop(tuning: tuning)
        }
        _ = state.apply(.emptyTrash, tuning: tuning)
        while let row = state.rows.first, row.kind != .gold {
            _ = state.apply(.swipe(rowID: row.id), tuning: tuning)
        }
        let before = state.trashKB

        let events = state.swipeTop(tuning: tuning)

        #expect(events.contains { event in
            if case let .goldCollected(payout) = event {
                return payout > 10
            }
            return false
        })
        #expect(state.trashKB == before + 1)
    }

    @Test func `a generous trash sends one gold mail each time it is emptied`() {
        var state = owning(.generousTrash, tuning: tuning)
        state.own(.trashCan, tuning: tuning)
        _ = state.swipeTop(tuning: tuning)
        _ = state.apply(.emptyTrash, tuning: tuning)

        let kinds = state.upcomingRows(count: 50, tuning: tuning).map(\.kind)

        #expect(kinds.first == .gold)
        #expect(kinds.count { $0 == .gold } == 1)
    }
}
