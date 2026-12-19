// 買い物とゴミ箱。上乗せがかかるのは空き容量だけで、残りの通数は動かない。

extension GameState {
    /// 強化の今の段。持っていなければ 0。
    public func level(of upgrade: Upgrade) -> Int {
        levels[upgrade] ?? 0
    }

    /// 配信停止した差出人か。
    public func hasStopped(_ sender: Sender) -> Bool {
        stoppedSenders.contains(sender)
    }

    /// 今並んでいる物。買い切った物と、次の段が先の受信箱で並ぶ物も残る。
    public func shopOffers(tuning: Tuning) -> [ShopOffer] {
        let upgrades = Upgrade.allCases.compactMap { upgradeOffer($0, tuning: tuning) }
        return upgrades + arrivedSenders(tuning: tuning).map { senderOffer($0, tuning: tuning) }
    }

    /// 今すぐ買える物が 1 つでもあるか。
    public func canAffordAnything(tuning: Tuning) -> Bool {
        !isCompleted && shopOffers(tuning: tuning).contains(where: \.isAffordable)
    }

    private func upgradeOffer(_ upgrade: Upgrade, tuning: Tuning) -> ShopOffer? {
        let prices = tuning.upgrades.prices(of: upgrade)
        let level = level(of: upgrade)
        let isUnlocked = upgrade.prerequisite.map { self.level(of: $0) > 0 } ?? true
        guard isUnlocked, let first = prices.first, inboxIndex >= first.inboxIndex else {
            return nil
        }
        let status: ShopOffer.Status = if !prices.indices.contains(level) {
            .soldOut
        } else if prices[level].inboxIndex > inboxIndex {
            .laterInbox
        } else {
            onSale(for: prices[level], tuning: tuning)
        }
        return ShopOffer(
            item: .upgrade(upgrade), level: level, maxLevel: prices.count, status: status,
        )
    }

    private func senderOffer(_ sender: Sender, tuning: Tuning) -> ShopOffer {
        let seconds = tuning.upgrades.unsubscribeSeconds[clamped: sender.inboxIndex]
        let span = EarningSpan(
            inboxIndex: sender.inboxIndex, seconds: seconds[clamped: sender.number],
        )
        let isStopped = hasStopped(sender)
        return ShopOffer(
            item: .unsubscribe(sender), level: isStopped ? 1 : 0, maxLevel: 1,
            status: isStopped ? .soldOut : onSale(for: span, tuning: tuning),
        )
    }

    private func onSale(for span: EarningSpan, tuning: Tuning) -> ShopOffer.Status {
        let price = tuning.economy.kilobytes(for: span)
        return .onSale(priceKB: price, isAffordable: freeSpaceKB >= price)
    }

    mutating func purchase(_ item: ShopItem, tuning: Tuning) -> [GameEvent] {
        guard let offer = shopOffers(tuning: tuning).first(where: { $0.item == item }),
              let price = offer.priceKB, offer.isAffordable
        else { return [] }
        freeSpaceKB -= price
        switch item {
        case let .upgrade(upgrade):
            levels[upgrade] = offer.level + 1
        case let .unsubscribe(sender):
            stoppedSenders.append(sender)
        }
        return [.purchased(item: item, level: offer.level + 1, priceKB: price)]
    }
}

// MARK: - ゴミ箱

extension GameState {
    /// ゴミ箱に入る量。持っていなければ 0。
    public func trashCapacityKB(tuning: Tuning) -> Int {
        guard level(of: .trashCan) > 0 else { return 0 }
        let span = tuning.upgrades.trashCapacity[clamped: level(of: .trashSize)]
        return tuning.economy.kilobytes(for: span)
    }

    /// 消して得た空き容量ぶんを貯める。あふれた分は貯まらないだけで、稼ぎは減らない。
    mutating func fillTrash(with gainedKB: Int, tuning: Tuning) -> [GameEvent] {
        let capacity = trashCapacityKB(tuning: tuning)
        guard trashKB < capacity else { return [] }
        trashKB = min(trashKB + gainedKB, capacity)
        return trashKB == capacity ? [.trashFilled] : []
    }

    mutating func emptyTrash(tuning: Tuning) -> [GameEvent] {
        guard trashKB > 0 else { return [] }
        let bonus = Int((Double(trashKB) * tuning.upgrades.trashBonusShare).rounded(.up))
        trashKB = 0
        freeSpaceKB += bonus
        rateMeter.record(
            earnedKB: bonus, handRows: 0, at: playTime, window: tuning.economy.rateWindow,
        )
        if perks.contains(.generousTrash) {
            pendingGoldRows += 1
        }
        return [.trashEmptied(bonusKB: bonus)]
    }
}
