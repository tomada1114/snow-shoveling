/// 操作や時間の経過で起きたこと。描画・音・振動はこれを見て演出する。
///
/// 状態はイベントを返す前に更新が済んでいる。演出が終わるのを待つルールは無く、
/// イベントを全部捨てても状態は同じになる。
public enum GameEvent: Equatable, Sendable {
    /// 行が消えた。`index` は消える前の位置。
    case rowCleared(row: Row, index: Int, freeSpaceGainedKB: Int)
    /// 行が一覧に加わった。`index` は加わったあとの位置。
    case rowAppeared(row: Row, index: Int)
    /// 受信箱が 0 件になった。
    case inboxEmptied(index: Int)
    /// 次の受信箱に移った。
    case inboxOpened(index: Int)
    /// 最後の受信箱が 0 件になった。
    case gameCompleted
}
