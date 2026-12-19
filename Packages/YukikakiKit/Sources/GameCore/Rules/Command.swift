/// 遊ぶ人の操作をルールの言葉にしたもの。
///
/// 指の座標や速さは入れない。どの行に何をしたかだけを持つので、テスト、自動プレイヤー、
/// 描画検査のどこからでも同じ一局を再生できる。
public enum Command: Equatable, Sendable {
    /// 行を横に払って消す。巻き込みを持っていれば、上下の行も一緒に消える。
    case swipe(rowID: Row.ID)
    /// なぞって選んだ行を、渡された順にまとめて消す。`edgeHold` は指を端で止めていた時間で、
    /// 自動送りの速さぶん、これから流れてくる行も同じまとめで消える。
    case trace(rowIDs: [Row.ID], edgeHold: Duration = .zero)
    /// 買い物を 1 つする。
    case purchase(ShopItem)
    /// ゴミ箱を空にする。
    case emptyTrash
    /// 並んでいる候補から特典を 1 つ選ぶ。
    case choosePerk(Perk)
}
