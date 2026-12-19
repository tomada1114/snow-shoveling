import GameCore

/// 画面に出す名前と説明。文は設計の表に合わせる。
extension Perk {
    var displayName: String {
        switch self {
        case .goldRain: "金の雨"
        case .heavyAttachments: "重い添付"
        case .spamJudo: "逆手に取る"
        case .longAfterglow: "長い余韻"
        case .chainLink: "鎖つなぎ"
        case .instantGauge: "即満タン"
        case .generousTrash: "太っ腹なゴミ箱"
        case .lookahead: "先読み"
        case .hardWorker: "働き者"
        case .bigCleaning: "大掃除"
        }
    }

    var displayEffect: String {
        switch self {
        case .goldRain: "金のメールが 3 倍出る"
        case .heavyAttachments: "添付つきの空き容量が 5 倍から 15 倍になる"
        case .spamJudo: "分かれたあとのスパムを消すと、空き容量が 2 倍"
        case .longAfterglow: "まとめ消しの直後 2 秒、次の消去にも同じ倍率がかかる"
        case .chainLink: "返信の束が、隣の束も巻き込む"
        case .instantGauge: "区切りのたびに、一掃ゲージが満タンになる"
        case .generousTrash: "ゴミ箱を空にすると、金のメールが 1 つ流れてくる"
        case .lookahead: "次に流れてくる 20 行の種類が、右端に小さく見える"
        case .hardWorker: "自動フィルタが 2 種類を同時に受け持つ"
        case .bigCleaning: "一掃の届く範囲が 2 倍になる"
        }
    }
}

extension ShopOffer {
    /// 買い物の一覧に出す名前。差出人は、届き始めた順に A、B、C と呼ぶ。
    func displayName(tuning: Tuning) -> String {
        switch item {
        case .upgrade(.swipeBlast):
            return "巻き込み"
        case .upgrade(.trace):
            return "なぞる"
        case .upgrade(.autoFeed):
            return "自動送り"
        case .upgrade(.trashCan):
            return "ゴミ箱"
        case .upgrade(.trashSize):
            return "ゴミ箱の大きさ"
        case let .unsubscribe(sender):
            let earlier = tuning.inboxes.prefix(sender.inboxIndex).reduce(0) { $0 + $1.senderCount }
            let letters = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
            return "差出人 \(letters[(earlier + sender.number) % letters.count])"
        }
    }

    /// 買うと変わること。買い切った物は、今の効き。
    func displayEffect(tuning: Tuning) -> String {
        let shownLevel = min(level + 1, maxLevel)
        let upgrades = tuning.upgrades
        switch item {
        case .upgrade(.swipeBlast):
            return "払った行の上下 \(upgrades.swipeBlastReach[shownLevel]) 行も一緒に飛ぶ"
        case .upgrade(.trace):
            return "縦になぞって選び、離すとまとめて消える"
        case .upgrade(.autoFeed):
            let speed = Int(upgrades.autoFeedRowsPerSecond[shownLevel])
            return "なぞる指を端で止めると、毎秒 \(speed) 行流れ続ける"
        case .upgrade(.trashCan):
            let share = Int(upgrades.trashBonusShare * 100)
            return "消した分が貯まり、空にすると \(share)% を上乗せ"
        case .upgrade(.trashSize):
            let capacity = tuning.economy.kilobytes(for: upgrades.trashCapacity[shownLevel])
            return "ゴミ箱に \(CountFormat.storage(kilobytes: capacity)) まで入る"
        case let .unsubscribe(sender):
            let count = Double(tuning.inboxes[sender.inboxIndex].senderCount)
            let share = Int((tuning.economy.newMailSharePerInbox / count * 100).rounded())
            return level == maxLevel ? "もう届かない" : "新着が \(share)% 減り、二度と届かない"
        }
    }
}
