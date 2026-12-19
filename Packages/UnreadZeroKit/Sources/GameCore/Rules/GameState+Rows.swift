// 行を作る所。種類も新着かどうかも、状態が持つ乱数だけで決まる。

extension GameState {
    /// 今の新着の割合。届いていて止めていない差出人の合計で、上限がある。
    public func newMailShare(tuning: Tuning) -> Double {
        let total = arrivedSenders(tuning: tuning)
            .filter { !hasStopped($0) }
            .reduce(0) { sum, sender in
                let count = Double(tuning.inboxes[sender.inboxIndex].senderCount)
                return sum + tuning.economy.newMailSharePerInbox / count
            }
        return min(total, tuning.economy.newMailShareLimit)
    }

    /// 届き始めた差出人。止めた差出人も含む。
    func arrivedSenders(tuning: Tuning) -> [Sender] {
        tuning.inboxes.prefix(inboxIndex + 1).enumerated().flatMap { index, inbox in
            (0 ..< inbox.senderCount).map { Sender(inboxIndex: index, number: $0) }
        }
    }

    /// 盤の外からこれから流れてくる行を、状態を変えずに `count` 行まで読む。
    ///
    /// 今すぐまとめて消したときに出てくる行と同じ物が、同じ順で返る。
    public func upcomingRows(count: Int, tuning: Tuning) -> [Row] {
        var copy = self
        var upcoming: [Row] = []
        while upcoming.count < count, let row = copy.takeOffBoardRow(tuning: tuning) {
            if !row.isNew {
                copy.inboxRemaining -= row.mailCount
            }
            upcoming.append(row)
        }
        return upcoming
    }

    /// 次に流れてくる行を、盤に載せずに 1 行取り出す。残りが全部盤にあるなら `nil`。
    mutating func takeOffBoardRow(tuning: Tuning) -> Row? {
        guard queuedMailCount < inboxRemaining else { return nil }
        return makeRow(canBeNew: true, tuning: tuning)
    }

    /// 一覧に空きがあり、まだ並んでいない未読がある間、行を下に足す。
    mutating func refillRows(tuning: Tuning) -> [GameEvent] {
        var events: [GameEvent] = []
        let capacity = tuning.board.rowCapacity
        while rows.count < capacity, queuedMailCount < inboxRemaining {
            // 盤が新着だけで埋まると残りを減らせない。最後の 1 行は必ず受信箱の行にする。
            let isLastChance = rows.count == capacity - 1 && rows.allSatisfy(\.isNew)
            let row = makeRow(canBeNew: !isLastChance, tuning: tuning)
            rows.append(row)
            events.append(.rowAppeared(row: row, index: rows.count - 1))
        }
        return events
    }

    /// 盤にある行のうち、受信箱の残りに数えられている通数。
    private var queuedMailCount: Int {
        rows.reduce(0) { $1.isNew ? $0 : $0 + $1.mailCount }
    }

    private mutating func makeRow(canBeNew: Bool, tuning: Tuning) -> Row {
        // 乱数はどの行でも 2 つ使う。種類が決まっている行でも、その後の列がずれない。
        let kindRoll = Double.random(in: 0 ..< 1, using: &generator)
        let newRoll = Double.random(in: 0 ..< 1, using: &generator)
        let kind: MailKind
        if pendingGoldRows > 0 {
            pendingGoldRows -= 1
            kind = .gold
        } else {
            kind = mailKind(for: kindRoll, economy: tuning.economy)
        }
        // 金は受信箱の行として数える。
        let isNew = canBeNew && kind != .gold && newRoll < newMailShare(tuning: tuning)
        let row = Row(id: nextRowID, kind: kind, mailCount: 1, isNew: isNew)
        nextRowID += 1
        return row
    }

    private func mailKind(for roll: Double, economy: Tuning.Economy) -> MailKind {
        let rain = perks.contains(.goldRain) ? economy.goldRainMultiplier : 1
        let goldShare = economy.goldShare * rain
        if roll < goldShare {
            return .gold
        }
        return roll < goldShare + economy.attachmentShare ? .attachment : .plain
    }
}
