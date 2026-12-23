import GameCore
import SpriteKit

/// iOS アプリと macOS の GamePreview が共有するシーン。
///
/// ルールは持たない。`GameStore` に操作を送り、返ってきたイベントで演出し、行の並びは
/// 常に `store.state` に合わせ直す。演出を全部飛ばしても、画面は状態と同じ所に落ち着く。
public final class GameScene: SKScene {
    public static let defaultSize = CGSize(width: 390, height: 844)
    /// 1 フレームで進める時間の上限。中断から戻った直後に、遊んだ時間が飛ばないようにする。
    private static let longestFrame: TimeInterval = 0.1

    public let store: GameStore
    /// 振動を鳴らす所。App が端末の振動につなぐ。
    public var onFeedback: ((FeedbackCue) -> Void)?
    /// 音を鳴らす所。行の見た目が変わるのと同じフレームで呼ぶ。
    public var onSound: ((SoundCue) -> Void)?
    /// 「機能」が押された。App が買い物の画面を出す。
    public var onShopRequested: (() -> Void)?
    /// 区切りの演出が終わり、特典を見せてよくなった。渡すのは、選ばずにもらった特典。
    /// 選ぶ候補は `store.state.perkOffer` にある。
    public var onPerksReady: ((_ granted: Perk?) -> Void)?
    /// 揺れと光を弱める。数字は回さずに変え、ふくらみや明滅もしない。
    public var reducesMotion = false {
        didSet {
            if reducesMotion != oldValue {
                refreshBars(rolls: false)
            }
        }
    }

    public var safeArea = SafeArea() {
        didSet {
            if safeArea != oldValue {
                relayout()
            }
        }
    }

    /// 買い物や特典の画面を出している間は真。遊んだ時間も演出も止まる。
    public var isSuspended = false {
        didSet {
            guard isSuspended != oldValue else { return }
            isPaused = isSuspended
            // 止めていた間を、再開した最初のフレームで進めない。
            lastUpdate = nil
            pointerCancelled()
            if isSuspended {
                // 回っている途中の数字を、止めた画面に残さない。
                refreshBars(rolls: false)
            }
        }
    }

    let header = HeaderNode()
    let footer = FooterNode()
    let banner = BannerNode()
    let milestone = MilestoneNode()
    let emptyInbox = EmptyInboxNode()
    let hint = SwipeHintNode()
    let rowLayer = SKNode()
    var rowNodes: [Row.ID: RowNode] = [:]
    var exitingNodes: Set<RowNode> = []
    var spareNodes: [RowNode] = []
    var drag: Drag?
    var pressedButton: FooterNode.Button?
    /// 受信箱が空の画面を保つ残りの時間。0 なら保っていない。
    var emptyInboxRemaining = 0.0

    private var lastUpdate: TimeInterval?
    /// シーンが動いた時間。音と振動をまとめる窓を測る。
    private var clock = 0.0
    private var cueThrottle = CueThrottle()
    /// 特典を見せてよくなるまでの残りの時間。
    private var perkDelay = 0.0
    private var grantedPerk: Perk?
    /// App に伝え終えた候補。同じ候補を二度は伝えない。
    private var announcedOffer: [Perk] = []

    public init(size: CGSize, store: GameStore) {
        self.store = store
        super.init(size: size)
        backgroundColor = Theme.listBackground.color
        let layers: [(SKNode, CGFloat)] = [
            (rowLayer, 0), (emptyInbox, 4), (hint, 5), (banner, 8), (milestone, 7),
            (header, 10), (footer, 10),
        ]
        for (node, depth) in layers {
            node.zPosition = depth
            addChild(node)
        }
        relayout()
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    public var layout: BoardLayout {
        BoardLayout(size: size, safeArea: safeArea, rowHeight: store.tuning.board.rowHeight)
    }

    /// 画面に並べる行。受信箱が空の画面を保っている間は、次の受信箱の行をまだ見せない。
    var visibleRows: [Row] {
        emptyInboxRemaining > 0 ? [] : store.state.rows
    }

    override public func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        if oldSize.width != size.width {
            // 行の中身は幅に合わせて並べてある。出ている行を、新しい幅で作り直す。
            pointerCancelled()
            let rowSize = CGSize(width: size.width, height: layout.rowHeight)
            for row in store.state.rows {
                rowNodes[row.id]?.configure(row: row, size: rowSize)
            }
        }
        relayout()
    }

    override public func update(_ currentTime: TimeInterval) {
        guard !isSuspended else { return }
        let elapsed = lastUpdate.map { currentTime - $0 } ?? 0
        lastUpdate = currentTime
        let delta = min(max(elapsed, 0), Self.longestFrame)
        clock += delta
        present(store.advance(by: .seconds(delta)))
        header.advance(by: delta)
        banner.advance(by: delta)
        milestone.advance(by: delta)
        advanceAutoFeed(by: delta)
        if emptyInboxRemaining > 0 {
            emptyInboxRemaining -= delta
            if emptyInboxRemaining <= 0 {
                openNextInbox()
            }
        }
        perkDelay = max(perkDelay - delta, 0)
        announcePerks()
    }

    /// 操作を送って演出する。指の操作も、App の買い物や特典の画面もここを通る。
    public func send(_ command: Command) {
        present(store.send(command))
    }

    /// 始め直した一局に合わせ直す。前の一局の行や演出は残さない。
    public func reload() {
        pointerCancelled()
        for node in Array(rowNodes.values) + Array(exitingNodes) {
            retire(node)
        }
        rowNodes = [:]
        exitingNodes = []
        emptyInboxRemaining = 0
        perkDelay = 0
        grantedPerk = nil
        announcedOffer = []
        cueThrottle = CueThrottle()
        banner.hide()
        milestone.hide()
        relayout()
    }

    #if os(iOS)
        override public func touchesBegan(_ touches: Set<UITouch>, with _: UIEvent?) {
            if let touch = touches.first {
                pointerDown(at: touch.location(in: self))
            }
        }

        override public func touchesMoved(_ touches: Set<UITouch>, with _: UIEvent?) {
            if let touch = touches.first {
                pointerMoved(to: touch.location(in: self))
            }
        }

        override public func touchesEnded(_ touches: Set<UITouch>, with _: UIEvent?) {
            if let touch = touches.first {
                pointerUp(at: touch.location(in: self))
            }
        }

        override public func touchesCancelled(_: Set<UITouch>, with _: UIEvent?) {
            pointerCancelled()
        }
    #endif
}

// MARK: - 状態を画面に映す

extension GameScene {
    private func relayout() {
        let layout = layout
        header.layout(frame: layout.headerFrame, sceneHeight: size.height)
        footer.layout(layout)
        emptyInbox.layout(layout)
        banner.position = CGPoint(x: size.width / 2, y: layout.listTop - 28)
        milestone.position = CGPoint(x: size.width / 2, y: layout.listTop - 110)
        milestone.layout(width: size.width)
        hint.layout(center: layout.rowCenter(at: 0), width: size.width)
        refreshBars(rolls: false)
        syncRows(animated: false)
    }

    /// イベントを演出に変え、行の並びを状態に合わせ直す。
    func present(_ events: [GameEvent], exit: RowExit = RowExit()) {
        guard !events.isEmpty else { return }
        let feel = store.tuning.feel
        sendOffCleared(events, exit: exit)
        let emptiesInbox = events.contains { event in
            if case .inboxEmptied = event {
                return true
            }
            return false
        }
        if emptiesInbox {
            emptyInboxRemaining = feel.inboxZeroHold.seconds
            perkDelay = max(perkDelay, emptyInboxRemaining)
            milestone.hide()
        }
        for event in events {
            if case let .milestoneReached(inboxIndex, number) = event, emptyInboxRemaining <= 0 {
                showMilestone(inboxIndex: inboxIndex, number: number)
            }
            if case let .perkGranted(perk, false) = event {
                grantedPerk = perk
            }
        }
        syncRows(animated: true)
        refreshBars(rolls: !isSuspended)
        if let message = GainMessage.message(for: events, feel: feel) {
            banner.show(message, seconds: feel.gainDisplayDuration.seconds)
        }
        playCues(for: events)
    }

    /// 見出しとバーを状態に合わせる。`rolls` が偽なら数字を回さない。
    func refreshBars(rolls: Bool) {
        let state = store.state
        let tuning = store.tuning
        header.show(
            HeaderNode.Values(
                total: state.totalRemaining,
                inbox: emptyInboxRemaining > 0 ? 0 : state.inboxRemaining,
                freeSpaceKB: state.freeSpaceKB,
                newMailShare: state.newMailShare(tuning: tuning),
            ),
            rollSeconds: rolls && !reducesMotion ? tuning.feel.counterRollDuration.seconds : 0,
        )
        let capacity = state.trashCapacityKB(tuning: tuning)
        footer.show(
            isShopLit: state.canAffordAnything(tuning: tuning),
            trashShare: capacity > 0 ? Double(state.trashKB) / Double(capacity) : nil,
            reducesMotion: reducesMotion,
        )
        refreshHint()
    }

    /// まだ 1 通も消していない一局でだけ、指の影を出す。指が触れている間は隠す。
    func refreshHint() {
        let state = store.state
        let isUntouched = state.clearedMailCount == 0
            && state.totalRemaining == store.tuning.totalMailCount
        hint.isHidden = !isUntouched || drag != nil
    }

    private func showMilestone(inboxIndex: Int, number: Int) {
        let seconds = store.tuning.feel.milestoneDuration.seconds
        perkDelay = max(perkDelay, seconds)
        milestone.show(
            inboxNumber: inboxIndex + 1,
            share: store.tuning.inboxes[inboxIndex].milestones[number],
            seconds: seconds,
        )
    }

    /// 空の画面を終えて、次の受信箱の行を入れる。
    func openNextInbox() {
        emptyInboxRemaining = 0
        // 特典の画面はシーンを止める。行が詰まり終わる前に出して、途中の絵を残さない。
        perkDelay = store.tuning.feel.rowCollapseDuration.seconds * 2
        syncRows(animated: true)
        refreshBars(rolls: true)
    }

    private func playCues(for events: [GameEvent]) {
        let feel = store.tuning.feel
        guard let sound = SoundCue.cue(for: events, feel: feel) else { return }
        // 止まっている間は時計が進まない。買い物を続けても、1 回ずつ鳴らす。
        if isSuspended {
            cueThrottle = CueThrottle()
        }
        guard cueThrottle.admits(sound, at: .seconds(clock), window: feel.cueWindow) else { return }
        onSound?(sound)
        if let feedback = FeedbackCue.cue(for: events, feel: feel) {
            onFeedback?(feedback)
        }
    }

    /// 演出が終わり、指も離れていれば、特典を見せてよいと App に伝える。
    private func announcePerks() {
        let offer = store.state.perkOffer
        if offer.isEmpty {
            announcedOffer = []
        }
        guard perkDelay <= 0, drag == nil, offer != announcedOffer || grantedPerk != nil else {
            return
        }
        let granted = grantedPerk
        grantedPerk = nil
        announcedOffer = offer
        onPerksReady?(granted)
    }
}
