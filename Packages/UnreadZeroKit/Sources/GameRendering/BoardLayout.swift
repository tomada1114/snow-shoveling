import CoreGraphics

/// 画面の大きさから、見出しと行の置き場所を決める。ノードを持たない計算だけの型。
///
/// 座標はシーンと同じで、原点は左下。行は上から順に 0 番、1 番と並ぶ。
public struct BoardLayout: Equatable, Sendable {
    /// 上端の見出し（残り未読と空き容量）の高さ。
    public static let headerHeight: CGFloat = 96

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

    /// 一覧の上端の y。
    public var listTop: CGFloat {
        headerFrame.minY
    }

    public func rowCenter(at index: Int) -> CGPoint {
        CGPoint(x: size.width / 2, y: listTop - rowHeight * (CGFloat(index) + 0.5))
    }

    /// その点にある行の番号。見出しの上や画面の外なら `nil`。
    public func rowIndex(at point: CGPoint) -> Int? {
        guard point.y < listTop, point.y >= 0, rowHeight > 0 else { return nil }
        return Int((listTop - point.y) / rowHeight)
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
