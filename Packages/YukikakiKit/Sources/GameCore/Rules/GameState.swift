/// 一局の状態のすべて。UI に依存しないルールはこのモジュールに置く。
///
/// 値型で、変えられるのは `apply(_:tuning:)` と `advance(by:)` だけ。乱数も中に持つので、
/// 同じ種と同じ操作列からは必ず同じ状態になる。10 億通を並べることはせず、
/// 残りの通数と、画面の近くにある行だけを持つ。
public struct GameState: Codable, Equatable, Sendable {
    /// 今の受信箱の番号（0 始まり）。
    public internal(set) var inboxIndex: Int
    /// 今の受信箱の残り未読。`rows` にある分も含み、新着は含まない。
    public internal(set) var inboxRemaining: Int
    /// 全体の残り未読。増えることはない。
    public internal(set) var totalRemaining: Int
    /// 空き容量（通貨）。
    public internal(set) var freeSpaceKB: Int
    /// 上から順に並んだ行。
    public internal(set) var rows: [Row]
    /// 遊んだ時間。`advance(by:)` で渡された分だけ進み、時計は読まない。
    public internal(set) var playTime: Duration
    /// 消した通数の累計。新着も含む。
    public internal(set) var clearedMailCount = 0
    /// 一番大きかったまとめ消しの通数。
    public internal(set) var largestBatchMailCount = 0
    /// ゴミ箱の中身。
    public internal(set) var trashKB = 0
    /// 持っている特典。受け取った順。
    public internal(set) var perks: [Perk] = []
    /// 選ぶのを待っている特典の候補。無ければ空。
    public internal(set) var perkOffer: [Perk] = []

    var levels: [Upgrade: Int] = [:]
    /// 配信停止した差出人。止めた順。
    var stoppedSenders: [Sender] = []
    var rateMeter = RateMeter()
    /// 次に流れてくる行のうち、金にすると決まっている数。
    var pendingGoldRows = 0
    var generator: SeededGenerator
    var nextRowID: Int

    /// 新しい一局を始める。
    public init(seed: UInt64, tuning: Tuning) {
        inboxIndex = 0
        inboxRemaining = tuning.inboxes.first?.mailCount ?? 0
        totalRemaining = tuning.totalMailCount
        freeSpaceKB = 0
        rows = []
        playTime = .zero
        generator = SeededGenerator(seed: seed)
        nextRowID = 0
        _ = refillRows(tuning: tuning)
    }

    /// 版 1 のセーブデータから続ける。版 1 に無かった物は、何も持っていない所から始める。
    init(_ old: SavedStateV1) {
        inboxIndex = old.inboxIndex
        inboxRemaining = old.inboxRemaining
        totalRemaining = old.totalRemaining
        freeSpaceKB = old.freeSpaceKB
        rows = old.rows.map { Row(id: $0.id, kind: $0.kind, mailCount: $0.mailCount) }
        playTime = old.playTime
        generator = old.generator
        nextRowID = old.nextRowID
    }

    /// 全部の受信箱が 0 件になったか。
    public var isCompleted: Bool {
        totalRemaining == 0
    }
}

// MARK: - 状態を変える 2 つの入口

extension GameState {
    /// 操作を 1 つ受ける。受け付けなかった操作（もう無い行、足りない買い物、終わったあとの
    /// 入力）は何も変えず、空の配列を返す。
    public mutating func apply(_ command: Command, tuning: Tuning) -> [GameEvent] {
        guard !isCompleted else { return [] }
        return switch command {
        case let .swipe(rowID): swipe(rowID, tuning: tuning)
        case let .trace(rowIDs, edgeHold): trace(rowIDs, edgeHold: edgeHold, tuning: tuning)
        case let .purchase(item): purchase(item, tuning: tuning)
        case .emptyTrash: emptyTrash(tuning: tuning)
        case let .choosePerk(perk): choosePerk(perk, tuning: tuning)
        }
    }

    /// 時間を進める。終わった一局と、0 以下の時間では何も変えない。
    public mutating func advance(by delta: Duration) -> [GameEvent] {
        guard !isCompleted, delta > .zero else { return [] }
        playTime += delta
        return []
    }
}

// MARK: - 稼ぎと手の速さ

extension GameState {
    /// 直近の稼ぎ（KB/秒）。ゴミ箱の上乗せは含み、金のメールの払い出しは含まない。
    public func earnedKBPerSecond(tuning: Tuning) -> Double {
        rateMeter.earnedKBPerSecond(at: playTime, window: tuning.economy.rateWindow)
    }

    /// 直近に手で消した速さ（行/秒）。
    public func handRowsPerSecond(tuning: Tuning) -> Double {
        rateMeter.handRowsPerSecond(at: playTime, window: tuning.economy.rateWindow)
    }
}
