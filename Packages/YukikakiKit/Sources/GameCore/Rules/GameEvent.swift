/// 操作や時間の経過で起きたこと。描画・音・振動はこれを見て演出する。
///
/// 状態はイベントを返す前に更新が済んでいる。演出が終わるのを待つルールは無く、
/// イベントを全部捨てても状態は同じになる。
public enum GameEvent: Equatable, Sendable {
    /// 盤にあった行が消えた。`index` はその操作の前の位置。
    case rowCleared(row: Row, index: Int, freeSpaceGainedKB: Int)
    /// 1 回の操作で 2 行以上が消えた。盤の外で消えた行も数に入る。1 行だけのときは出ない。
    case batchCleared(rowCount: Int, mailCount: Int, freeSpaceGainedKB: Int)
    /// 金のメールを払って、稼ぎの数十秒ぶんを受け取った。
    case goldCollected(freeSpaceGainedKB: Int)
    /// 行が一覧に加わった。`index` は加わったあとの位置。
    case rowAppeared(row: Row, index: Int)
    /// ゴミ箱がいっぱいになった。
    case trashFilled
    /// ゴミ箱を空にして、上乗せを受け取った。
    case trashEmptied(bonusKB: Int)
    /// 買い物をした。`level` は買ったあとの段。
    case purchased(item: ShopItem, level: Int, priceKB: Int)
    /// 受信箱の区切りを越えた。`number` はその受信箱の中で何番目か（0 始まり）。
    case milestoneReached(inboxIndex: Int, number: Int)
    /// 特典を受け取った。`isChosen` が偽なら、最後の 1 つなので選ばずにもらった。
    case perkGranted(Perk, isChosen: Bool)
    /// 受信箱が 0 件になった。
    case inboxEmptied(index: Int)
    /// 次の受信箱に移った。
    case inboxOpened(index: Int)
    /// 最後の受信箱が 0 件になった。
    case gameCompleted
}
