// 区切りと特典。運で変わるのは順番だけで、最後は全部そろう。

extension GameState {
    /// これまでに越えた区切りの数。受信箱の残りから数えるので、別に覚えておく物は無い。
    func passedMilestoneCount(tuning: Tuning) -> Int {
        guard tuning.inboxes.indices.contains(inboxIndex) else { return 0 }
        let inbox = tuning.inboxes[inboxIndex]
        let cleared = inbox.mailCount - inboxRemaining
        let passed = inbox.milestones.count { share in
            cleared >= Int((Double(inbox.mailCount) * share).rounded(.up))
        }
        return milestoneCount(beforeInbox: inboxIndex, tuning: tuning) + passed
    }

    /// `index` 番より前の受信箱にある区切りの数。
    func milestoneCount(beforeInbox index: Int, tuning: Tuning) -> Int {
        tuning.inboxes.prefix(index).reduce(0) { $0 + $1.milestones.count }
    }

    /// 越えた区切りの数だけ特典を持てるように、候補を並べる。
    ///
    /// 候補が残っている間は次を並べない。並べられる物が 1 つだけなら、選ばせずに渡す。
    mutating func offerPerks(tuning: Tuning) -> [GameEvent] {
        var events: [GameEvent] = []
        while perkOffer.isEmpty, perks.count < passedMilestoneCount(tuning: tuning) {
            let candidates = Perk.allCases.filter { perk in
                !perks.contains(perk) && perk.firstInboxIndex <= inboxIndex
            }
            if candidates.count > 1 {
                let shuffled = candidates.shuffled(using: &generator)
                perkOffer = Array(shuffled.prefix(tuning.upgrades.perkOfferSize))
            } else if let last = candidates.first {
                perks.append(last)
                events.append(.perkGranted(last, isChosen: false))
            } else {
                break
            }
        }
        return events
    }

    mutating func choosePerk(_ perk: Perk, tuning: Tuning) -> [GameEvent] {
        guard perkOffer.contains(perk) else { return [] }
        perkOffer = []
        perks.append(perk)
        return [.perkGranted(perk, isChosen: true)] + offerPerks(tuning: tuning)
    }
}
