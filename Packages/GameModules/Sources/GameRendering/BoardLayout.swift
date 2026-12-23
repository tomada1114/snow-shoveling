import CoreGraphics

/// 画面の大きさから、見出し・行・下端のバーの置き場所を決める。ノードを持たない計算だけの型。
///
/// 座標はシーンと同じで、原点は左下。行は上から順に 0 番、1 番と並ぶ。
public struct BoardLayout: Equatable, Sendable {
    /// 上端の見出し（残り未読と空き容量）の高さ。
    public static let headerHeight: CGFloat = 96
    /// 下端のバー（「機能」とゴミ箱）の高さ。
    public static let footerHeight: CGFloat = 72
    /// バーの中のボタンの大きさ。高さは指で狙える下限の 56pt。
    private static let footerButtonSize = CGSize(width: 120, height: 56)
    private static let sideMargin: CGFloat = 12

    public var size: CGSize
    public var safeArea: SafeArea
    public var rowHeight: CGFloat

    public init(size: CGSize, safeArea: SafeArea, rowHeight: CGFloat) {
        self.size = size
        self.safeArea = safeArea
        self.rowHeight = rowHeight
    }

    /// 見出しの領域。セーフエリアの下から始まる。
    public var headerFrame: CGRect {
        CGRect(
            x: 0, y: size.height - safeArea.top - Self.headerHeight,
            width: size.width, height: Self.headerHeight,
        )
    }

    /// 下端のバーの領域。セーフエリアの上に載る。
    public var footerFrame: CGRect {
        CGRect(x: 0, y: safeArea.bottom, width: size.width, height: Self.footerHeight)
    }

    /// 「機能」ボタンの当たり。バーの左端。
    public var shopButtonFrame: CGRect {
        footerButtonFrame(left: Self.sideMargin)
    }

    /// ゴミ箱の当たり。バーの右端。真ん中は一掃ゲージのために空けておく。
    public var trashFrame: CGRect {
        footerButtonFrame(left: size.width - Self.sideMargin - Self.footerButtonSize.width)
    }

    /// 一覧の上端の y。
    public var listTop: CGFloat {
        headerFrame.minY
    }

    /// 一覧の下端の y。
    public var listBottom: CGFloat {
        footerFrame.maxY
    }

    /// 行の中心。`index` は小数でもよく、流れている途中の位置になる。
    public func rowCenter(at index: CGFloat) -> CGPoint {
        CGPoint(x: size.width / 2, y: listTop - rowHeight * (index + 0.5))
    }

    /// 行の中心。
    public func rowCenter(at index: Int) -> CGPoint {
        rowCenter(at: CGFloat(index))
    }

    /// その点にある行の番号。見出しやバーの上、画面の外なら `nil`。
    public func rowIndex(at point: CGPoint) -> Int? {
        guard point.y < listTop, point.y >= listBottom, rowHeight > 0 else { return nil }
        return Int((listTop - point.y) / rowHeight)
    }

    /// その高さが、行の中心を整数とする目盛りでどこにあるか。一覧の外は端に寄せる。
    public func rowPosition(atHeight height: CGFloat) -> CGFloat {
        let inside = min(max(height, listBottom + 1), listTop - 1)
        return (listTop - inside) / rowHeight - 0.5
    }

    private func footerButtonFrame(left: CGFloat) -> CGRect {
        CGRect(
            origin: CGPoint(x: left, y: footerFrame.midY - Self.footerButtonSize.height / 2),
            size: Self.footerButtonSize,
        )
    }
}

/// ノッチとホームバーが占める高さ。App が SwiftUI から読んで渡す。
public struct SafeArea: Equatable, Sendable {
    public var top: CGFloat
    public var bottom: CGFloat

    public init(top: CGFloat = 0, bottom: CGFloat = 0) {
        self.top = top
        self.bottom = bottom
    }
}
