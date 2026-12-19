import GameCore
import SpriteKit

/// 行の飛ばし方。どの操作で消えたかで変わる。
struct RowExit {
    /// 飛んでいく向き。右が 1、左が -1。
    var direction: CGFloat = 1
    /// 飛ぶ前に、選んだ行を光らせて止めるか。
    var holdsFirst = false
    /// 盤の外から流れてきて、一緒に飛ぶ行。
    var fedNodes: [RowNode] = []
}

/// 行のノードを、状態に合わせて並べ、飛ばし、使い回す。
extension GameScene {
    private enum ActionKey {
        static let settle = "settle"
    }

    /// 消えた行を、順に少しずつずらして飛ばす。
    func sendOffCleared(_ events: [GameEvent], exit: RowExit) {
        var nodes: [RowNode] = []
        for case let .rowCleared(row, _, _) in events {
            if let node = rowNodes.removeValue(forKey: row.id) {
                nodes.append(node)
            }
        }
        nodes += exit.fedNodes
        let feel = store.tuning.feel
        let hold = exit.holdsFirst ? feel.batchHoldBeforeExit.seconds : 0
        for (index, node) in nodes.enumerated() {
            let stagger = feel.exitStagger(at: index, of: nodes.count).seconds
            sendOff(node, direction: exit.direction, delay: hold + stagger)
        }
    }

    private func sendOff(_ node: RowNode, direction: CGFloat, delay: TimeInterval) {
        let duration = store.tuning.feel.rowExitDuration.seconds
        exitingNodes.insert(node)
        // 詰まってくる行より手前を飛ぶ。
        node.zPosition = 1
        node.removeAllActions()
        let exit = SKAction.group([
            .moveBy(x: direction * size.width, y: 0, duration: duration),
            .fadeOut(withDuration: duration),
        ])
        exit.timingMode = .easeIn
        node.run(.sequence([.wait(forDuration: delay), exit])) { [weak self, weak node] in
            guard let self, let node, exitingNodes.remove(node) != nil else { return }
            retire(node)
        }
    }

    /// 使い終えたノードを、次の行のためにしまう。
    func retire(_ node: RowNode) {
        node.removeAllActions()
        node.removeFromParent()
        spareNodes.append(node)
    }

    /// 行のノードを 1 つ出す。しまってある物があれば使い回す。
    func dequeueNode(for row: Row) -> RowNode {
        let node = spareNodes.popLast() ?? RowNode()
        node.configure(row: row, size: CGSize(width: size.width, height: layout.rowHeight))
        rowLayer.addChild(node)
        return node
    }

    /// 状態にある行を、あるべき場所に置く。新しい行は 1 行ぶん下から詰めてくる。
    func syncRows(animated: Bool) {
        let layout = layout
        let rows = visibleRows
        let current = Set(rows.map(\.id))
        for (id, node) in rowNodes where !current.contains(id) {
            // 飛ばさずに無くなった行（空になった受信箱に残った新着など）。演出なしで片付ける。
            retire(node)
            rowNodes[id] = nil
        }
        for (index, row) in rows.enumerated() {
            let target = layout.rowCenter(at: index)
            let node: RowNode
            if let existing = rowNodes[row.id] {
                node = existing
            } else {
                node = dequeueNode(for: row)
                node.position = animated ? layout.rowCenter(at: index + 1) : target
                rowNodes[row.id] = node
            }
            place(node, at: target, animated: animated)
        }
        if emptyInboxRemaining > 0 || store.state.isCompleted {
            emptyInbox.show(reducesMotion: reducesMotion)
        } else {
            emptyInbox.isHidden = true
        }
    }

    private func place(_ node: RowNode, at target: CGPoint, animated: Bool) {
        if animated {
            let move = SKAction.move(
                to: target, duration: store.tuning.feel.rowCollapseDuration.seconds,
            )
            move.timingMode = .easeOut
            node.run(move, withKey: ActionKey.settle)
        } else {
            stopSettling(node)
            node.position = target
        }
    }

    /// 詰まる動きを止める。指や自動送りが位置を決める間に使う。
    func stopSettling(_ node: RowNode) {
        node.removeAction(forKey: ActionKey.settle)
    }
}
