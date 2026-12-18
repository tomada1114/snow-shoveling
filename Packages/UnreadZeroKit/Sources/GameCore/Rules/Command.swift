/// 遊ぶ人の操作をルールの言葉にしたもの。
///
/// 指の座標や速さは入れない。どの行に何をしたかだけを持つので、テスト、自動プレイヤー、
/// 描画検査のどこからでも同じ一局を再生できる。
public enum Command: Equatable, Sendable {
    /// 行を横に払って消す。
    case swipe(rowID: Row.ID)
}
