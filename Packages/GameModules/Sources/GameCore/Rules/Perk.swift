/// 区切りで選ぶ特典。1 種類につき 1 回だけで、最後は全部そろう。
///
/// 保存データに生の値（`= "..."` の文字列）が入るので、出荷後は変えない。
public enum Perk: String, Codable, CaseIterable, Sendable {
    /// 金の雨。金のメールが多く出る。
    case goldRain = "gold-rain"
    /// 重い添付。添付つきの空き容量の倍率が上がる。
    case heavyAttachments = "heavy-attachments"
    /// 逆手に取る。分かれたあとのスパムの空き容量が増える。
    case spamJudo = "spam-judo"
    /// 長い余韻。まとめ消しの直後、次の消去にも同じ倍率がかかる。
    case longAfterglow = "long-afterglow"
    /// 鎖つなぎ。返信の束が、隣の束も巻き込む。
    case chainLink = "chain-link"
    /// 即満タン。区切りのたびに一掃ゲージが満タンになる。
    case instantGauge = "instant-gauge"
    /// 太っ腹なゴミ箱。空にすると金のメールが 1 つ流れてくる。
    case generousTrash = "generous-trash"
    /// 先読み。次に流れてくる行の種類が見える。
    case lookahead
    /// 働き者。自動フィルタが 2 種類を受け持つ。
    case hardWorker = "hard-worker"
    /// 大掃除。一掃の届く範囲が広がる。
    case bigCleaning = "big-cleaning"

    /// 候補に並び始める受信箱の番号（0 始まり）。効く相手（種類や道具）が
    /// 出るより前には並べない。
    public var firstInboxIndex: Int {
        switch self {
        case .goldRain, .heavyAttachments, .longAfterglow, .generousTrash, .lookahead: 0
        case .hardWorker: 1
        case .chainLink, .instantGauge, .bigCleaning: 2
        case .spamJudo: 3
        }
    }
}
