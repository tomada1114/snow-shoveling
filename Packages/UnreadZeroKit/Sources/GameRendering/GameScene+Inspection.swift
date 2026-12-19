import GameCore
import SpriteKit

/// 描画検査のための読み取り。ゲームの動きには使わない。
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

    /// なぞって選ばれている行。選んだ順。
    public var selectedRowIDs: [Row.ID] {
        drag?.tracedRowIDs ?? []
    }

    /// 自動送りで流れてきて選ばれた行の数。
    public var fedRowCount: Int {
        drag?.feed?.count ?? 0
    }

    /// 得た物や選んだ数を知らせる札の文字。出ていなければ `nil`。
    public var bannerText: String? {
        banner.text
    }

    /// 札の領域。
    public var bannerFrame: CGRect {
        banner.bodyFrame
    }

    /// 赤いバッジの領域。
    public var badgeFrame: CGRect {
        header.badgeFrame
    }

    /// 見出しの下の段の数字の領域。左から順。
    public var counterFrames: [CGRect] {
        header.counterFrames
    }

    /// 見出しに今出ている文字。全体の残り、受信箱の残り、新着、空き容量の順。
    public var headerTexts: [String] {
        header.texts
    }

    /// 「機能」が光っているか。
    public var isShopLit: Bool {
        footer.isShopLit
    }

    /// 表示しているゴミ箱の割合。出ていなければ `nil`。
    public var trashShare: Double? {
        footer.trashShare
    }

    /// 受信箱が空の画面を出しているか。
    public var isShowingEmptyInbox: Bool {
        !emptyInbox.isHidden
    }

    /// 区切りの帯を出しているか。
    public var isShowingMilestone: Bool {
        !milestone.isHidden
    }

    /// 最初の指の影を出しているか。
    public var isShowingSwipeHint: Bool {
        !hint.isHidden
    }

    /// 盤の `index` 番の行の、新着の印が描かれる点。
    public func newMarkPoint(at index: Int) -> CGPoint {
        point(RowNode.newMarkProbe(width: size.width), inRow: index)
    }

    /// 盤の `index` 番の行の、アイコンの中心。
    public func iconPoint(at index: Int) -> CGPoint {
        point(RowNode.iconCenter(width: size.width), inRow: index)
    }

    private func point(_ offset: CGPoint, inRow index: Int) -> CGPoint {
        let center = layout.rowCenter(at: index)
        return CGPoint(x: center.x + offset.x, y: center.y + offset.y)
    }
}
