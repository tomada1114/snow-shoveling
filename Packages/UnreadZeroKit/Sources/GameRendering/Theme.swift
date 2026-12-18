import GameCore
import SpriteKit

/// 色と書体。見た目の値はここにだけ置き、ノードは名前で引く。
public enum Theme {
    /// 0〜1 の sRGB。描画検査が画素と比べられるよう、`SKColor` にする前の値を持つ。
    public struct RGB: Equatable, Sendable {
        public var red: Double
        public var green: Double
        public var blue: Double

        /// 赤・緑・青の順。
        public init(_ red: Double, _ green: Double, _ blue: Double) {
            self.red = red
            self.green = green
            self.blue = blue
        }

        var color: SKColor {
            // SKColor は macOS では NSColor、iOS では UIColor。sRGB の作り方が違う。
            #if os(macOS)
                SKColor(srgbRed: red, green: green, blue: blue, alpha: 1)
            #else
                SKColor(red: red, green: green, blue: blue, alpha: 1)
            #endif
        }
    }

    /// 行の後ろに見える地。行と行の間の線にもなる。
    public static let listBackground = RGB(0.87, 0.88, 0.90)
    /// 上端の見出しの地。
    public static let header = RGB(0.97, 0.97, 0.98)
    /// 行の地。
    public static let row = RGB(1, 1, 1)
    /// 指が触れている行。
    public static let rowHighlighted = RGB(0.90, 0.94, 1)
    /// 文字の代わりに置く棒。
    public static let textBar = RGB(0.80, 0.81, 0.84)
    /// 全体の残り未読を載せる赤いバッジ。
    public static let badge = RGB(0.92, 0.22, 0.21)
    /// バッジの上の数字。
    public static let badgeText = RGB(1, 1, 1)
    /// 受信箱の残りと空き容量の数字。
    public static let secondaryText = RGB(0.36, 0.38, 0.43)

    /// いちばん目立たせる数字の書体。
    public static let boldFont = "HelveticaNeue-Bold"
    /// それ以外の数字の書体。
    public static let mediumFont = "HelveticaNeue-Medium"

    /// メールの種類の色。色の見え方が違う人にも分かるよう、形（`RowNode`）とも組にする。
    public static func icon(for kind: MailKind) -> RGB {
        switch kind {
        case .plain: RGB(0.62, 0.64, 0.68)
        case .attachment: RGB(0.16, 0.47, 0.96)
        }
    }
}
