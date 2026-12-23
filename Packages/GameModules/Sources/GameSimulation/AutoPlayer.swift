import GameCore

/// 決まった手順で遊ぶ自動プレイヤー。人が遊ぶ前に、進む速さと経済の釣り合いを数字で見る。
///
/// 画面も指も使わず、ルールに `Command` を送って時間を進めるだけ。同じ種からは同じ結果になる。
public struct AutoPlayer: Sendable {
    /// 行の消し方。
    public enum Style: Equatable, Sendable {
        /// いちばん上の行を払うだけ。買い物も特典もゴミ箱も触らない。
        case swipeOnly
        /// 持っている操作を使い分ける人。金は払い、残りはなぞって、ゴミ箱はいっぱいで空にする。
        case allTools(Hands)
    }

    /// 人の手の速さ。どの操作も、消えた行数を `rowsPerSecond` で割った時間より速くは終わらない。
    public struct Hands: Equatable, Sendable {
        /// 続けて遊ぶときの、ならした速さ（行/秒）。設計の「手で足りるかの見積もり」の値。
        public var rowsPerSecond = 3.0
        /// 1 回の払いにかかる時間（秒）。狙って払い、行が詰まるのを見る。
        public var swipeSeconds = 1.0
        /// 1 回のなぞりにかかる時間（秒）。
        public var traceSeconds = 1.5
        /// 1 回のなぞりで選ぶ行数。画面に見えている行のうち、親指で届く分。
        public var traceRowCount = 8
        /// 自動送りを持っているとき、指を端で止める時間（秒）。
        public var edgeHoldSeconds = 1.0
        /// ゴミ箱を押すのにかかる時間（秒）。
        public var tapSeconds = 0.5

        public init() {}
    }

    /// 買い物の方針。
    public enum Shopping: Equatable, Sendable {
        case nothing
        /// 買える物を、安い順に買う。
        case cheapestFirst
        /// 並べた物を順に狙い、それまで貯める。並べた分を買い終えたら安い順に戻る。
        case saving(for: [ShopItem])
    }

    public var tuning: Tuning
    /// 1 秒に払う行数。`swipeOnly` だけが使う。
    public var swipesPerSecond: Double
    public var style: Style
    public var shopping: Shopping

    public init(
        tuning: Tuning = .starting, swipesPerSecond: Double = 3, style: Style = .swipeOnly,
        shopping: Shopping = .nothing,
    ) {
        self.tuning = tuning
        self.swipesPerSecond = swipesPerSecond
        self.style = style
        self.shopping = shopping
    }

    /// `inboxIndex` 番の受信箱が空になるまで遊ぶ。
    public func play(_ state: inout GameState, untilInboxIsEmpty inboxIndex: Int) -> Report {
        var report = Report()
        let startRemaining = state.totalRemaining
        let startTime = state.playTime
        var wait = Wait(since: startTime)
        while !state.isCompleted, state.inboxIndex <= inboxIndex, let move = nextMove(in: state) {
            _ = state.advance(by: .seconds(move.seconds))
            let events = state.apply(move.command, tuning: tuning)
            report.commandCount += 1
            report.record(events, at: state.playTime - startTime)
            choosePerks(in: &state)
            wait.look(at: state, tuning: tuning)
            shop(in: &state, startTime: startTime, report: &report)
            wait.look(at: state, tuning: tuning)
        }
        report.longestWait = wait.longest
        report.mailsCleared = startRemaining - state.totalRemaining
        report.freeSpaceKB = state.freeSpaceKB
        report.playTime = state.playTime - startTime
        return report
    }
}

// MARK: - 手順

extension AutoPlayer {
    private struct Move {
        var command: Command
        /// この操作を終えるまでの時間（秒）。
        var seconds: Double
    }

    private func nextMove(in state: GameState) -> Move? {
        guard let top = state.rows.first else { return nil }
        switch style {
        case .swipeOnly:
            return Move(command: .swipe(rowID: top.id), seconds: 1 / swipesPerSecond)
        case let .allTools(hands):
            let capacity = state.trashCapacityKB(tuning: tuning)
            if capacity > 0, state.trashKB == capacity {
                return Move(command: .emptyTrash, seconds: hands.tapSeconds)
            }
            let reachable = state.rows.prefix(hands.traceRowCount)
            if let gold = reachable.first(where: { $0.kind == .gold }) {
                return swipe(gold, in: state, hands: hands)
            }
            if state.level(of: .trace) > 0 {
                return trace(in: state, hands: hands)
            }
            // 巻き込みが上下とも届く行を払う。
            let reach = tuning.upgrades.swipeBlastReach[state.level(of: .swipeBlast)]
            return swipe(state.rows[min(reach, state.rows.count - 1)], in: state, hands: hands)
        }
    }

    private func swipe(_ row: Row, in state: GameState, hands: Hands) -> Move {
        let reach = tuning.upgrades.swipeBlastReach[state.level(of: .swipeBlast)]
        let rowCount = min(reach * 2 + 1, state.rows.count)
        return Move(
            command: .swipe(rowID: row.id),
            seconds: max(hands.swipeSeconds, Double(rowCount) / hands.rowsPerSecond),
        )
    }

    private func trace(in state: GameState, hands: Hands) -> Move {
        let rowIDs = state.rows.prefix(hands.traceRowCount).map(\.id)
        let hold: Duration = state.level(of: .autoFeed) > 0
            ? .seconds(hands.edgeHoldSeconds) : .zero
        let rowCount = rowIDs.count + state.autoFeedRowCount(for: hold, tuning: tuning)
        return Move(
            command: .trace(rowIDs: rowIDs, edgeHold: hold),
            seconds: max(
                hands.traceSeconds + hold.seconds, Double(rowCount) / hands.rowsPerSecond,
            ),
        )
    }

    /// 候補の先頭を選ぶ。候補の並びは種で決まるので、同じ種なら同じ物になる。
    private func choosePerks(in state: inout GameState) {
        guard style != .swipeOnly else { return }
        while let perk = state.perkOffer.first {
            _ = state.apply(.choosePerk(perk), tuning: tuning)
        }
    }

    private func shop(in state: inout GameState, startTime: Duration, report: inout Report) {
        while let offer = nextPurchase(in: state, bought: report.purchases.map(\.item)) {
            let events = state.apply(.purchase(offer.item), tuning: tuning)
            guard case let .purchased(item, level, priceKB)? = events.first else { return }
            report.purchases.append(Purchase(
                time: state.playTime - startTime, item: item, level: level, priceKB: priceKB,
            ))
        }
    }

    private func nextPurchase(in state: GameState, bought: [ShopItem]) -> ShopOffer? {
        let affordable = state.shopOffers(tuning: tuning).filter(\.isAffordable)
        let cheapest = affordable.min { ($0.priceKB ?? 0) < ($1.priceKB ?? 0) }
        switch shopping {
        case .nothing:
            return nil
        case .cheapestFirst:
            return cheapest
        case let .saving(plan):
            guard plan.indices.contains(bought.count) else { return cheapest }
            return affordable.first { $0.item == plan[bought.count] }
        }
    }
}

/// 買える物が無いまま過ぎた時間を測る。売り切れたあとは数えない。
private struct Wait {
    private(set) var longest: Duration = .zero
    private var since: Duration

    init(since start: Duration) {
        since = start
    }

    mutating func look(at state: GameState, tuning: Tuning) {
        let isWaiting = state.shopOffers(tuning: tuning).contains { $0.priceKB != nil }
        if isWaiting {
            longest = max(longest, state.playTime - since)
        }
        if !isWaiting || state.canAffordAnything(tuning: tuning) {
            since = state.playTime
        }
    }
}
