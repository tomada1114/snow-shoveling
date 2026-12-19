import GameCore

/// 自動プレイヤーの買い物 1 つ。
public struct Purchase: Equatable, Sendable {
    /// 遊び始めてからの時間。
    public let time: Duration
    public let item: ShopItem
    /// 買ったあとの段。
    public let level: Int
    public let priceKB: Int
}

extension AutoPlayer {
    /// 一局の結果。`print` すると、設計の表と並べて読める形になる。
    public struct Report: Equatable, Sendable {
        /// 送った操作の数。買い物と特典は数えない。
        public var commandCount = 0
        /// 消した通数。
        public var mailsCleared = 0
        /// 終わったときの空き容量。
        public var freeSpaceKB = 0
        /// かかった時間（遊んだ時間）。
        public var playTime: Duration = .zero
        /// 買った物。買った順。
        public var purchases: [Purchase] = []
        /// 並んでいるのに 1 つも買えなかった、いちばん長い時間。
        public var longestWait: Duration = .zero
        /// 受信箱が空になった時刻。空にした順。
        public var inboxEmptiedAt: [Duration] = []
        /// 区切りに着いた時刻。
        public var milestonesAt: [Duration] = []
        /// 金のメールを払った数。
        public var goldCount = 0
        /// ゴミ箱を空にした数。
        public var trashCount = 0

        mutating func record(_ events: [GameEvent], at time: Duration) {
            for event in events {
                switch event {
                case .inboxEmptied: inboxEmptiedAt.append(time)
                case .milestoneReached: milestonesAt.append(time)
                case .goldCollected: goldCount += 1
                case .trashEmptied: trashCount += 1
                default: break
                }
            }
        }
    }
}

extension AutoPlayer.Report: CustomStringConvertible {
    public var description: String {
        var lines = purchases.map { purchase in
            "\(clock(purchase.time)) \(name(purchase.item)) \(purchase.level) "
                + "(\(CountFormat.storage(kilobytes: purchase.priceKB)))"
        }
        lines.append("milestones \(milestonesAt.map(clock).joined(separator: ", "))")
        lines.append("inboxes emptied \(inboxEmptiedAt.map(clock).joined(separator: ", "))")
        lines.append("longest wait \(clock(longestWait)), gold \(goldCount), trash \(trashCount)")
        lines.append("left over \(CountFormat.storage(kilobytes: freeSpaceKB))")
        return lines.joined(separator: "\n")
    }

    private func name(_ item: ShopItem) -> String {
        switch item {
        case let .upgrade(upgrade): upgrade.rawValue
        case let .unsubscribe(sender): "unsubscribe \(sender.inboxIndex + 1)-\(sender.number + 1)"
        }
    }

    private func clock(_ time: Duration) -> String {
        let seconds = Int(time.seconds)
        let rest = seconds % 60
        return "\(seconds / 60):\(rest < 10 ? "0" : "")\(rest)"
    }
}
