/// 一局の状態のすべて。UI に依存しないルールはこのモジュールに置く。
///
/// 値型で、変えられるのは `apply(_:tuning:)` と `advance(by:)` だけ。乱数も中に持つので、
/// 同じ種と同じ操作列からは必ず同じ状態になる。10 億通を並べることはせず、
/// 残りの通数と、画面の近くにある行だけを持つ。
public struct GameState: Codable, Equatable, Sendable {
    /// 今の受信箱の番号（0 始まり）。
    public private(set) var inboxIndex: Int
    /// 今の受信箱の残り未読。`rows` にある分も含む。
    public private(set) var inboxRemaining: Int
    /// 全体の残り未読。増えることはない。
    public private(set) var totalRemaining: Int
    /// 空き容量（通貨）。
    public private(set) var freeSpaceKB: Int
    /// 上から順に並んだ行。
    public private(set) var rows: [Row]
    /// 遊んだ時間。`advance(by:)` で渡された分だけ進み、時計は読まない。
    public private(set) var playTime: Duration

    private var generator: SeededGenerator
    private var nextRowID: Int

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

    /// 全部の受信箱が 0 件になったか。
    public var isCompleted: Bool {
        totalRemaining == 0
    }
}

// MARK: - 状態を変える 2 つの入口

extension GameState {
    /// 操作を 1 つ受ける。受け付けなかった操作（もう無い行、終わったあとの入力）は
    /// 何も変えず、空の配列を返す。
    public mutating func apply(_ command: Command, tuning: Tuning) -> [GameEvent] {
        switch command {
        case let .swipe(rowID):
            guard let index = rows.firstIndex(where: { $0.id == rowID }) else { return [] }
            var events = [clearRow(at: index, tuning: tuning)]
            events += settle(tuning: tuning)
            return events
        }
    }

    /// 時間を進める。終わった一局と、0 以下の時間では何も変えない。
    public mutating func advance(by delta: Duration) -> [GameEvent] {
        guard !isCompleted, delta > .zero else { return [] }
        playTime += delta
        return []
    }
}

// MARK: - 行の出し入れ

extension GameState {
    private mutating func clearRow(at index: Int, tuning: Tuning) -> GameEvent {
        let row = rows.remove(at: index)
        inboxRemaining -= row.mailCount
        totalRemaining -= row.mailCount
        let multiplier = row.kind == .attachment ? tuning.economy.attachmentMultiplier : 1
        let gained = row.mailCount * tuning.economy.kilobytesPerMail * multiplier
        freeSpaceKB += gained
        return .rowCleared(row: row, index: index, freeSpaceGainedKB: gained)
    }

    /// 行が消えたあとの後始末。空になった受信箱を閉じて次を開き、行を足す。
    private mutating func settle(tuning: Tuning) -> [GameEvent] {
        var events: [GameEvent] = []
        if inboxRemaining == 0 {
            events.append(.inboxEmptied(index: inboxIndex))
            if tuning.inboxes.indices.contains(inboxIndex + 1) {
                inboxIndex += 1
                inboxRemaining = tuning.inboxes[inboxIndex].mailCount
                events.append(.inboxOpened(index: inboxIndex))
            } else {
                events.append(.gameCompleted)
            }
        }
        events += refillRows(tuning: tuning)
        return events
    }

    /// 一覧に空きがあり、まだ並んでいない未読がある間、行を下に足す。
    private mutating func refillRows(tuning: Tuning) -> [GameEvent] {
        var events: [GameEvent] = []
        var queued = rows.reduce(0) { $0 + $1.mailCount }
        while rows.count < tuning.board.rowCapacity, queued < inboxRemaining {
            let isAttachment = Double.random(in: 0 ..< 1, using: &generator) < tuning.economy
                .attachmentShare
            let row = Row(id: nextRowID, kind: isAttachment ? .attachment : .plain, mailCount: 1)
            nextRowID += 1
            queued += row.mailCount
            rows.append(row)
            events.append(.rowAppeared(row: row, index: rows.count - 1))
        }
        return events
    }
}
