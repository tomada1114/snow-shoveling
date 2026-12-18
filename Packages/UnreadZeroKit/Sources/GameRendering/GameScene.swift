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
    public var safeArea = SafeArea() {
        didSet {
            if safeArea != oldValue {
                relayout()
            }
        }
    }

    private let header = HeaderNode()
    private let rowLayer = SKNode()
    private var rowNodes: [Row.ID: RowNode] = [:]
    private var exitingNodes: Set<RowNode> = []
    private var spareNodes: [RowNode] = []
    private var drag: Drag?
    private var lastUpdate: TimeInterval?

    private struct Drag {
        var rowID: Row.ID
        var start: CGPoint
        var translation: CGFloat = 0
    }

    public init(size: CGSize, store: GameStore) {
        self.store = store
        super.init(size: size)
        backgroundColor = Theme.listBackground.color
        header.zPosition = 10
        addChild(rowLayer)
        addChild(header)
        relayout()
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    public var layout: BoardLayout {
        BoardLayout(size: size, safeArea: safeArea, rowHeight: store.tuning.board.rowHeight)
    }

    override public func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        relayout()
    }

    override public func update(_ currentTime: TimeInterval) {
        let elapsed = lastUpdate.map { currentTime - $0 } ?? 0
        lastUpdate = currentTime
        let delta = min(max(elapsed, 0), Self.longestFrame)
        present(store.advance(by: .seconds(delta)))
    }
}

// MARK: - 指の入力

/// 指 1 本の動きを、シーンの座標で受ける。iOS のタッチも、GamePreview の操作列も
/// ここを通るので、Mac で再生した操作は実機と同じ道をたどる。
extension GameScene {
    /// 指が触れた。その下の行をつかみ、すぐ色を変える。
    public func pointerDown(at point: CGPoint) {
        guard drag == nil, let index = layout.rowIndex(at: point),
              store.state.rows.indices.contains(index)
        else { return }
        let row = store.state.rows[index]
        drag = Drag(rowID: row.id, start: point)
        rowNodes[row.id]?.setHighlighted(true)
    }

    /// 指が動いた。つかんだ行が横に付いていく。
    public func pointerMoved(to point: CGPoint) {
        guard var current = drag, let node = rowNodes[current.rowID] else { return }
        current.translation = point.x - current.start.x
        drag = current
        node.removeAction(forKey: ActionKey.settle)
        node.position.x = size.width / 2 + current.translation
    }

    /// 指が離れた。十分に払われていれば行を消し、足りなければ戻す。
    public func pointerUp(at point: CGPoint) {
        pointerMoved(to: point)
        guard let finished = drag else { return }
        drag = nil
        let commits = SwipeGesture.commits(
            translation: finished.translation, rowWidth: size.width, feel: store.tuning.feel,
        )
        if commits {
            let direction: CGFloat = finished.translation < 0 ? -1 : 1
            present(store.send(.swipe(rowID: finished.rowID)), exitDirection: direction)
        } else {
            rowNodes[finished.rowID]?.setHighlighted(false)
            syncRows(animated: true)
        }
    }

    /// 電話の着信などで指が取り上げられた。払ったことにせず、行を戻す。
    public func pointerCancelled() {
        guard let cancelled = drag else { return }
        drag = nil
        rowNodes[cancelled.rowID]?.setHighlighted(false)
        syncRows(animated: true)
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

// MARK: - 検査のための読み取り

extension GameScene {
    /// 画面にある行（飛んでいく途中の行は除く）の番号を、上から順に返す。
    public var displayedRowIDs: [Row.ID] {
        store.state.rows.map(\.id).filter { rowNodes[$0] != nil }
    }

    /// 飛んでいく途中の行の数。演出が終われば 0 に戻る。
    public var exitingRowCount: Int {
        exitingNodes.count
    }

    /// その行のノードの今の位置。画面に無ければ `nil`。
    public func rowPosition(for id: Row.ID) -> CGPoint? {
        rowNodes[id]?.position
    }

    /// 赤いバッジの領域。
    public var badgeFrame: CGRect {
        header.badgeFrame
    }
}

// MARK: - 状態を画面に映す

extension GameScene {
    private enum ActionKey {
        static let settle = "settle"
    }

    private func relayout() {
        header.layout(frame: layout.headerFrame, sceneHeight: size.height)
        header.show(store.state)
        syncRows(animated: false)
    }

    /// イベントを演出に変え、行の並びを状態に合わせ直す。
    private func present(_ events: [GameEvent], exitDirection: CGFloat = 1) {
        guard !events.isEmpty else { return }
        for case let .rowCleared(row, _, _) in events {
            if let node = rowNodes.removeValue(forKey: row.id) {
                sendOff(node, direction: exitDirection)
            }
        }
        syncRows(animated: true)
        header.show(store.state)
        if let cue = FeedbackCue.cue(for: events, feel: store.tuning.feel) {
            onFeedback?(cue)
        }
    }

    private func sendOff(_ node: RowNode, direction: CGFloat) {
        let duration = store.tuning.feel.rowExitDuration.seconds
        exitingNodes.insert(node)
        node.zPosition = -1
        node.removeAllActions()
        let exit = SKAction.group([
            .moveBy(x: direction * size.width, y: 0, duration: duration),
            .fadeOut(withDuration: duration),
        ])
        exit.timingMode = .easeIn
        node.run(exit) { [weak self, weak node] in
            guard let self, let node else { return }
            node.removeFromParent()
            exitingNodes.remove(node)
            spareNodes.append(node)
        }
    }

    /// 状態にある行を、あるべき場所に置く。新しい行は 1 行ぶん下から詰めてくる。
    private func syncRows(animated: Bool) {
        let layout = layout
        let rowSize = CGSize(width: size.width, height: layout.rowHeight)
        let duration = store.tuning.feel.rowCollapseDuration.seconds
        let rows = store.state.rows
        let current = Set(rows.map(\.id))
        for (id, node) in rowNodes where !current.contains(id) {
            // イベントを通らずに無くなった行（読み込み直しなど）。演出なしで片付ける。
            node.removeFromParent()
            spareNodes.append(node)
            rowNodes[id] = nil
        }
        for (index, row) in rows.enumerated() {
            let target = layout.rowCenter(at: index)
            let node: RowNode
            if let existing = rowNodes[row.id] {
                node = existing
            } else {
                node = spareNodes.popLast() ?? RowNode()
                node.configure(row: row, size: rowSize)
                node
                    .position = animated ? CGPoint(x: target.x, y: target.y - layout.rowHeight) :
                    target
                rowNodes[row.id] = node
                rowLayer.addChild(node)
            }
            if drag?.rowID == row.id {
                // 指に付いている行は、縦の位置だけ合わせる。
                node.position.y = target.y
            } else if animated {
                let move = SKAction.move(to: target, duration: duration)
                move.timingMode = .easeOut
                node.run(move, withKey: ActionKey.settle)
            } else {
                node.removeAction(forKey: ActionKey.settle)
                node.position = target
            }
        }
    }
}
