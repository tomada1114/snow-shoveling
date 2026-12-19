import GameCore

extension Tuning {
    /// 新着も金も区切りも無い、数えやすい世界。
    ///
    /// 値段は遊んで動かす値なので、最初の受信箱の稼ぎを 3 KB/秒、最初の強化を 15 KB に止めておく。
    static var quiet: Tuning {
        var tuning = Tuning.starting
        tuning.economy.expectedKilobytesPerSecond[0] = 3
        tuning.upgrades.swipeBlast[0].seconds = 5
        tuning.economy.goldShare = 0
        tuning.inboxes = tuning.inboxes.map { Inbox(mailCount: $0.mailCount) }
        return tuning
    }

    /// `quiet` で、受信箱の大きさだけを決めた世界。
    static func quiet(inboxes mailCounts: Int...) -> Tuning {
        var tuning = quiet
        tuning.inboxes = mailCounts.map { Inbox(mailCount: $0) }
        return tuning
    }

    /// 何でもただで買える同じ世界。強化を持った状態を、ふつうの買い物で作るために使う。
    var withFreeShop: Tuning {
        var tuning = self
        tuning.economy.expectedKilobytesPerSecond = [0]
        return tuning
    }
}

extension GameState {
    /// 値段だけを 0 にした世界で買い、強化を持たせる。
    mutating func own(_ upgrade: Upgrade, tuning: Tuning, level: Int = 1) {
        while self.level(of: upgrade) < level {
            if apply(.purchase(.upgrade(upgrade)), tuning: tuning.withFreeShop).isEmpty {
                return
            }
        }
    }

    /// いちばん上の行を払う。
    mutating func swipeTop(tuning: Tuning) -> [GameEvent] {
        rows.first.map { apply(.swipe(rowID: $0.id), tuning: tuning) } ?? []
    }
}

extension [GameEvent] {
    var clearedRows: [Row] {
        compactMap { event in
            if case let .rowCleared(row, _, _) = event {
                return row
            }
            return nil
        }
    }

    /// まとめの行数。まとめが無ければ `nil`。
    var batchRowCount: Int? {
        for case let .batchCleared(rowCount, _, _) in self {
            return rowCount
        }
        return nil
    }
}
