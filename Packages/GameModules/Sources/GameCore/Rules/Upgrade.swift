/// 空き容量で買う強化。
///
/// 保存データに生の値（`= "..."` の文字列）が入るので、出荷後は変えない。
public enum Upgrade: String, Codable, CodingKeyRepresentable, CaseIterable, Sendable {
    /// 巻き込み。払った行の上下も飛ぶ。
    case swipeBlast = "swipe-blast"
    /// なぞる（解放）。
    case trace
    /// 自動送り。なぞる指を端で止めると一覧が流れ続ける。
    case autoFeed = "auto-feed"
    /// ゴミ箱（解放）。
    case trashCan = "trash-can"
    /// ゴミ箱の大きさ。
    case trashSize = "trash-size"

    /// これを持っていないと並ばない強化。
    public var prerequisite: Upgrade? {
        switch self {
        case .swipeBlast, .trace, .trashCan: nil
        case .autoFeed: .trace
        case .trashSize: .trashCan
        }
    }
}

/// 新着を送ってくる差出人。受信箱ごとに `Tuning.Inbox.senderCount` 件いる。
public struct Sender: Codable, Hashable, Sendable {
    /// 届き始める受信箱の番号（0 始まり）。
    public let inboxIndex: Int
    /// その受信箱の中での番号（0 始まり）。
    public let number: Int

    public init(inboxIndex: Int, number: Int) {
        self.inboxIndex = inboxIndex
        self.number = number
    }
}

/// 「機能」で買える物。
public enum ShopItem: Hashable, Sendable {
    case upgrade(Upgrade)
    /// 差出人の配信停止。1 件につき 1 回で、新着が永久に減る。
    case unsubscribe(Sender)
}

/// 買い物の一覧の 1 つ。画面と自動プレイヤーは、これを見るだけで判断しない。
public struct ShopOffer: Identifiable, Equatable, Sendable {
    public enum Status: Equatable, Sendable {
        /// 次の段が並んでいる。
        case onSale(priceKB: Int, isAffordable: Bool)
        /// 次の段は、先の受信箱に進むと並ぶ。
        case laterInbox
        /// 最後の段まで買った。
        case soldOut
    }

    public let item: ShopItem
    /// 今の段。
    public let level: Int
    public let maxLevel: Int
    public let status: Status

    public var id: ShopItem {
        item
    }

    /// 次の段の値段。並んでいなければ `nil`。
    public var priceKB: Int? {
        if case let .onSale(priceKB, _) = status {
            return priceKB
        }
        return nil
    }

    /// 今すぐ買えるか。
    public var isAffordable: Bool {
        if case let .onSale(_, isAffordable) = status {
            return isAffordable
        }
        return false
    }
}
