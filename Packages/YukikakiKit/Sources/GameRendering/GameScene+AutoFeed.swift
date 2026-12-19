import GameCore
import SpriteKit

/// なぞる指を端で止めている間の、一覧の流れ。
///
/// 流れてくる行は、離したときに盤の外で消える行と同じ物。指の所から差し込まれ、
/// 下端なら選び終えた行が上へ、上端なら下へ押し流される。
struct AutoFeed {
    /// 流れ始めたときに指があった行。
    let anchor: Int
    /// 指を下端で止めているか。偽なら上端。
    let isAtBottom: Bool
    /// 端で止めていた時間。離したら `Command.trace` に渡す。
    var edgeHold: Duration = .zero
    /// 流れた量（行）。途中は小数になる。
    var offset: CGFloat = 0
    /// 選ばれた行の数。
    var count = 0
    /// これから流れてくる行。先の方まで読んである。
    var rows: [Row] = []
    /// 画面に出ている流れてきた行。鍵は `rows` の番号。
    var nodes: [Int: RowNode] = [:]

    var nodesInOrder: [RowNode] {
        nodes.sorted { $0.key < $1.key }.map(\.value)
    }

    /// 盤の `index` 番の行が、今見えている位置（行）。
    func position(of index: Int) -> CGFloat {
        if isAtBottom {
            return CGFloat(index) - (index <= anchor ? offset : 0)
        }
        return CGFloat(index) + (index >= anchor ? offset : 0)
    }

    /// 流れてきた `number` 番目の行の位置（行）。
    func position(ofFed number: Int) -> CGFloat {
        let distance = CGFloat(number) + 1 - offset
        return CGFloat(anchor) + (isAtBottom ? distance : -distance)
    }
}

extension GameScene {
    private enum ListEdge {
        case top
        case bottom
    }

    /// 指が端で止まっている時間を足し、その分だけ一覧を流す。
    func advanceAutoFeed(by delta: TimeInterval) {
        guard var current = drag, current.intent == .trace,
              store.state.level(of: .autoFeed) > 0
        else { return }
        guard let edge = listEdge(atHeight: current.location.y) else {
            current.hasLeftEdge = true
            if let feed = current.feed, feed.offset < 1 {
                // 1 行も流れないうちに端を離れた。半端なずれを残さない。
                feed.nodesInOrder.forEach(retire)
                current.feed = nil
                syncRows(animated: true)
            }
            drag = current
            return
        }
        guard current.hasLeftEdge else { return }
        if current.feed == nil {
            let index = layout.rowPosition(atHeight: current.location.y).rounded()
            current.feed = AutoFeed(anchor: Int(index), isAtBottom: edge == .bottom)
        }
        current.feed?.edgeHold += .seconds(delta)
        flow(&current)
        drag = current
        showSelectedCount()
    }

    /// 流れた量を時間から出し直し、行を動かす。
    private func flow(_ current: inout Drag) {
        guard var feed = current.feed else { return }
        let tuning = store.tuning
        let state = store.state
        let speed = tuning.upgrades.autoFeedRowsPerSecond[state.level(of: .autoFeed)]
        feed.count = state.autoFeedRowCount(for: feed.edgeHold, tuning: tuning)
        if feed.count + 1 > feed.rows.count {
            feed.rows = state.upcomingRows(count: feed.count + 32, tuning: tuning)
        }
        // 受信箱の残りを出しきったら、そこで止まる。
        feed.count = min(feed.count, feed.rows.count)
        feed.offset = min(speed * feed.edgeHold.seconds, CGFloat(feed.rows.count))
        for (index, row) in state.rows.enumerated() {
            if let node = rowNodes[row.id] {
                stopSettling(node)
                node.position = layout.rowCenter(at: feed.position(of: index))
            }
        }
        showFedRows(in: &feed)
        current.feed = feed
    }

    /// 画面に入っている、流れてきた行だけにノードを持たせる。
    private func showFedRows(in feed: inout AutoFeed) {
        let lastRow = layout.rowPosition(atHeight: layout.listBottom)
        for number in feed.rows.indices {
            let position = feed.position(ofFed: number)
            let hasEmerged = CGFloat(number) < feed.offset
            guard hasEmerged, position > -1, position < lastRow + 1 else {
                if let node = feed.nodes.removeValue(forKey: number) {
                    retire(node)
                }
                continue
            }
            let node = feed.nodes[number] ?? dequeueNode(for: feed.rows[number])
            feed.nodes[number] = node
            // まだ選んでいない隣の行の下から出てくる。
            node.zPosition = -1
            node.setLook(.selected)
            node.position = layout.rowCenter(at: position)
        }
    }

    private func listEdge(atHeight height: CGFloat) -> ListEdge? {
        let reach = store.tuning.feel.autoFeedEdgeRows * layout.rowHeight
        if height <= layout.listBottom + reach {
            return .bottom
        }
        return height >= layout.listTop - reach ? .top : nil
    }
}
