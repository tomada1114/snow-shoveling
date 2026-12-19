import GameCore
import SpriteKit

/// 一覧に触れている指 1 本の、触れてから離すまで。
struct Drag {
    /// 触れた行。
    var rowID: Row.ID
    var start: CGPoint
    var location: CGPoint
    /// どの操作として読むか。一度決まったら、離すまで変えない。
    var intent = DragIntent.undecided
    /// なぞって選んだ行。選んだ順。
    var tracedRowIDs: [Row.ID] = []
    /// 端で止めている間に流れてくる行。流れていなければ `nil`。
    var feed: AutoFeed?
    /// 一覧の端の範囲を一度は出たか。端の行から始めたなぞりで、すぐ流れ出さないため。
    var hasLeftEdge = false

    var translation: CGFloat {
        location.x - start.x
    }
}

/// 指 1 本の動きを、シーンの座標で受ける。iOS のタッチも、GamePreview の操作列も
/// ここを通るので、Mac で再生した操作は実機と同じ道をたどる。
extension GameScene {
    /// 指が触れた。その下の行をつかみ、すぐ色を変える。
    public func pointerDown(at point: CGPoint) {
        guard drag == nil, pressedButton == nil, !isSuspended else { return }
        if emptyInboxRemaining > 0 {
            // 空の画面を早送りする。この触れでは、見えていない行をつかまない。
            openNextInbox()
            return
        }
        if let button = footerButton(at: point) {
            pressedButton = button
            footer.setPressed(true, button)
            return
        }
        guard let index = layout.rowIndex(at: point), store.state.rows.indices.contains(index)
        else { return }
        let row = store.state.rows[index]
        drag = Drag(rowID: row.id, start: point, location: point)
        rowNodes[row.id]?.setLook(.touched)
        refreshHint()
    }

    /// 指が動いた。払うと決まれば行が横に付いていき、なぞると決まれば通った行を選ぶ。
    public func pointerMoved(to point: CGPoint) {
        if let button = pressedButton {
            footer.setPressed(footerButton(at: point) == button, button)
            return
        }
        guard var current = drag else { return }
        let previousHeight = current.location.y
        current.location = point
        if current.intent == .undecided {
            current.intent = DragGesture.intent(
                horizontal: current.translation, vertical: point.y - current.start.y,
                canTrace: store.state.level(of: .trace) > 0, feel: store.tuning.feel,
            )
            if current.intent == .trace {
                // 決まる前に通った行も、ここでまとめて選ぶ。
                drag = current
                selectRows(from: current.start.y, to: point.y)
                return
            }
        }
        drag = current
        switch current.intent {
        case .undecided:
            break
        case .swipe:
            if let node = rowNodes[current.rowID] {
                stopSettling(node)
                node.position.x = size.width / 2 + current.translation
            }
        case .trace:
            selectRows(from: previousHeight, to: point.y)
        }
    }

    /// 指が離れた。払うかなぞるかの操作を送る。どちらにも足りなければ、行を戻す。
    public func pointerUp(at point: CGPoint) {
        if let button = pressedButton {
            release(button, at: point)
            return
        }
        pointerMoved(to: point)
        guard let finished = drag else { return }
        drag = nil
        switch finished.intent {
        case .undecided:
            letGo(of: finished)
        case .swipe:
            let commits = SwipeGesture.commits(
                translation: finished.translation, rowWidth: size.width, feel: store.tuning.feel,
            )
            if commits {
                let exit = RowExit(direction: finished.translation < 0 ? -1 : 1)
                present(store.send(.swipe(rowID: finished.rowID)), exit: exit)
            } else {
                letGo(of: finished)
            }
        case .trace:
            banner.hide()
            let exit = RowExit(holdsFirst: true, fedNodes: finished.feed?.nodesInOrder ?? [])
            let hold = finished.feed?.edgeHold ?? .zero
            present(
                store.send(.trace(rowIDs: finished.tracedRowIDs, edgeHold: hold)), exit: exit,
            )
        }
    }

    /// 電話の着信などで指が取り上げられた。何も消さず、行を戻す。
    public func pointerCancelled() {
        if let button = pressedButton {
            pressedButton = nil
            footer.setPressed(false, button)
        }
        guard let cancelled = drag else { return }
        drag = nil
        letGo(of: cancelled)
    }

    private func letGo(of released: Drag) {
        for id in [released.rowID] + released.tracedRowIDs {
            rowNodes[id]?.setLook(.rest)
        }
        for node in released.feed?.nodesInOrder ?? [] {
            retire(node)
        }
        if released.intent == .trace {
            banner.hide()
        }
        syncRows(animated: true)
        refreshHint()
    }

    private func footerButton(at point: CGPoint) -> FooterNode.Button? {
        if layout.shopButtonFrame.contains(point) {
            return .shop
        }
        return footer.trashShare != nil && layout.trashFrame.contains(point) ? .trash : nil
    }

    private func release(_ button: FooterNode.Button, at point: CGPoint) {
        pressedButton = nil
        footer.setPressed(false, button)
        guard footerButton(at: point) == button else { return }
        switch button {
        case .shop: onShopRequested?()
        case .trash: send(.emptyTrash)
        }
    }
}

// MARK: - なぞる

extension GameScene {
    /// 指が `startHeight` から `endHeight` まで動く間に通った行を、通った順に選ぶ。
    private func selectRows(from startHeight: CGFloat, to endHeight: CGFloat) {
        guard var current = drag else { return }
        let first = layout.rowPosition(atHeight: startHeight)
        let last = layout.rowPosition(atHeight: endHeight)
        let path = min(first, last) ... max(first, last)
        var touched = store.state.rows.enumerated().compactMap { index, row in
            let position = current.feed?.position(of: index) ?? CGFloat(index)
            let isTouched = position + 0.5 > path.lowerBound && position - 0.5 < path.upperBound
            return isTouched ? row.id : nil
        }
        if last < first {
            touched.reverse()
        }
        for id in touched where !current.tracedRowIDs.contains(id) {
            current.tracedRowIDs.append(id)
            rowNodes[id]?.setLook(.selected)
        }
        drag = current
        showSelectedCount()
    }

    /// 選んでいる行の数。自動送りで流れてきた行も入る。
    var selectedRowCount: Int {
        (drag?.tracedRowIDs.count ?? 0) + (drag?.feed?.count ?? 0)
    }

    func showSelectedCount() {
        let count = CountFormat.grouped(selectedRowCount)
        banner.show(GainMessage(title: "×\(count)"), seconds: nil)
    }
}
