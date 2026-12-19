// 行を消す道。どの操作で消えた行も、すべて `clear` を通る。

extension GameState {
    /// 1 回の操作で消えた物の合計。
    private struct Batch {
        var rowCount = 0
        var mailCount = 0
        /// 空き容量に入った量。
        var gainedKB = 0
        /// 稼ぎの計測とゴミ箱に入れる量。金の払い出しは、ふつうの 1 行ぶんとして数える。
        /// そうしないと、ゴミ箱と金が互いを呼んで膨らみ続ける。
        var measuredKB = 0
    }

    mutating func swipe(_ rowID: Row.ID, tuning: Tuning) -> [GameEvent] {
        guard let index = rows.firstIndex(where: { $0.id == rowID }) else { return [] }
        let reach = tuning.upgrades.swipeBlastReach[clamped: level(of: .swipeBlast)]
        let blast = max(index - reach, 0) ... min(index + reach, rows.count - 1)
        // 払った行を先頭にして、受信箱の最後の 1 通でも払った行が必ず消えるようにする。
        let targets = [rowID] + rows[blast].map(\.id).filter { $0 != rowID }
        return clear(targets, tuning: tuning, swipedRowID: rowID)
    }

    mutating func trace(
        _ rowIDs: [Row.ID], edgeHold: Duration, tuning: Tuning,
    ) -> [GameEvent] {
        guard level(of: .trace) > 0, rows.contains(where: { rowIDs.contains($0.id) }) else {
            return []
        }
        let fedRows = autoFeedRowCount(for: edgeHold, tuning: tuning)
        return clear(rowIDs, tuning: tuning, offBoardRows: fedRows)
    }

    /// 指を端で `edgeHold` だけ止めていたとき、自動送りで流れてくる行数。
    public func autoFeedRowCount(for edgeHold: Duration, tuning: Tuning) -> Int {
        guard edgeHold > .zero else { return 0 }
        let speed = tuning.upgrades.autoFeedRowsPerSecond[clamped: level(of: .autoFeed)]
        // フレームの時間を足し合わせた誤差で、ちょうどの時間から 1 行減るのを防ぐ。
        return Int(speed * edgeHold.seconds + 1e-6)
    }

    /// 盤の行と、盤の外の `offBoardRows` 行を 1 つのまとめとして消す。
    ///
    /// 受信箱が空になった所で止まる。もう無い行と重なった番号は飛ばす。`isByHand` は
    /// 遊ぶ人の操作かどうかで、手の速さの計測に入るのは真のときだけ。
    private mutating func clear(
        _ rowIDs: [Row.ID], tuning: Tuning, offBoardRows: Int = 0,
        swipedRowID: Row.ID? = nil, isByHand: Bool = true,
    ) -> [GameEvent] {
        let positions = Dictionary(uniqueKeysWithValues: rows.enumerated().map { ($1.id, $0) })
        let passedBefore = passedMilestoneCount(tuning: tuning)
        var events: [GameEvent] = []
        var batch = Batch()
        for id in rowIDs where inboxRemaining > 0 {
            guard let index = rows.firstIndex(where: { $0.id == id }) else { continue }
            let row = rows.remove(at: index)
            let payout = id == swipedRowID ? goldPayout(for: row, tuning: tuning) : nil
            let gained = take(row, payout: payout, into: &batch, tuning: tuning)
            events.append(
                .rowCleared(row: row, index: positions[id] ?? index, freeSpaceGainedKB: gained),
            )
            if let payout {
                events.append(.goldCollected(freeSpaceGainedKB: payout))
            }
        }
        for _ in 0 ..< offBoardRows {
            guard let row = takeOffBoardRow(tuning: tuning) else { break }
            _ = take(row, payout: nil, into: &batch, tuning: tuning)
        }
        guard batch.rowCount > 0 else { return [] }
        events += finish(batch, isByHand: isByHand, tuning: tuning)
        events += settle(passedBefore: passedBefore, tuning: tuning)
        return events
    }

    /// 1 行ぶん残りを減らしてまとめに足し、入る空き容量を返す。
    private mutating func take(
        _ row: Row, payout: Int?, into batch: inout Batch, tuning: Tuning,
    ) -> Int {
        if !row.isNew {
            inboxRemaining -= row.mailCount
            totalRemaining -= row.mailCount
        }
        let worth = worthKB(of: row, tuning: tuning)
        let gained = payout ?? worth
        batch.rowCount += 1
        batch.mailCount += row.mailCount
        batch.gainedKB += gained
        batch.measuredKB += worth
        return gained
    }

    /// まとめの合計を、空き容量・記録・計測・ゴミ箱に入れる。
    private mutating func finish(
        _ batch: Batch, isByHand: Bool, tuning: Tuning,
    ) -> [GameEvent] {
        var events: [GameEvent] = []
        freeSpaceKB += batch.gainedKB
        clearedMailCount += batch.mailCount
        rateMeter.record(
            earnedKB: batch.measuredKB, handRows: isByHand ? batch.rowCount : 0,
            at: playTime, window: tuning.economy.rateWindow,
        )
        if batch.rowCount > 1 {
            largestBatchMailCount = max(largestBatchMailCount, batch.mailCount)
            events.append(.batchCleared(
                rowCount: batch.rowCount, mailCount: batch.mailCount,
                freeSpaceGainedKB: batch.gainedKB,
            ))
        }
        return events + fillTrash(with: batch.measuredKB, tuning: tuning)
    }

    private func worthKB(of row: Row, tuning: Tuning) -> Int {
        let economy = tuning.economy
        let multiplier = switch row.kind {
        case .plain, .gold: 1
        case .attachment:
            perks.contains(.heavyAttachments)
                ? economy.heavyAttachmentMultiplier : economy.attachmentMultiplier
        }
        return row.mailCount * economy.kilobytesPerMail * multiplier
    }

    /// 金のメールを払ったときに入る量。ふつうの 1 行ぶんは下回らない。金でなければ `nil`。
    private func goldPayout(for row: Row, tuning: Tuning) -> Int? {
        guard row.kind == .gold else { return nil }
        let seconds = tuning.economy.goldPayoutDuration.seconds
        let payout = Int((earnedKBPerSecond(tuning: tuning) * seconds).rounded())
        return max(payout, worthKB(of: row, tuning: tuning))
    }

    /// 行が消えたあとの後始末。区切りを数え、空になった受信箱を閉じて次を開き、行を足す。
    private mutating func settle(passedBefore: Int, tuning: Tuning) -> [GameEvent] {
        var events: [GameEvent] = []
        let earlier = milestoneCount(beforeInbox: inboxIndex, tuning: tuning)
        for passed in passedBefore ..< passedMilestoneCount(tuning: tuning) {
            events.append(.milestoneReached(inboxIndex: inboxIndex, number: passed - earlier))
        }
        events += offerPerks(tuning: tuning)
        if inboxRemaining == 0 {
            // 盤に残った新着は、空き容量なしで片付ける。
            rows.removeAll()
            events.append(.inboxEmptied(index: inboxIndex))
            if tuning.inboxes.indices.contains(inboxIndex + 1) {
                inboxIndex += 1
                inboxRemaining = tuning.inboxes[inboxIndex].mailCount
                events.append(.inboxOpened(index: inboxIndex))
            } else {
                events.append(.gameCompleted)
            }
        }
        return events + refillRows(tuning: tuning)
    }
}

extension Array {
    /// 範囲の外は端の値で読む。段ごとの表を、段の数で引くためのもの。空の配列では使わない。
    subscript(clamped index: Int) -> Element {
        self[Swift.min(Swift.max(index, 0), count - 1)]
    }
}
