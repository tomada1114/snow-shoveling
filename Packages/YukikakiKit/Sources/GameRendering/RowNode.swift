import GameCore
import SpriteKit

/// メール 1 行。文字は置かず、種類の色つきアイコンと灰色の棒で見せる。
///
/// 位置は行の中心。消えたら `GameScene` が回収して次の行に使い回す。
final class RowNode: SKNode {
    /// 指との関わり。行の地の色で見せる。
    enum Look {
        case rest
        /// 指が触れている。
        case touched
        /// なぞって選ばれている。
        case selected

        var color: Theme.RGB {
            switch self {
            case .rest: Theme.row
            case .touched: Theme.rowTouched
            case .selected: Theme.rowSelected
            }
        }
    }

    private let background = SKSpriteNode(color: Theme.row.color, size: .zero)
    private let icon = SKSpriteNode(color: .clear, size: .zero)
    /// 添付つきの印。アイコンの右下に重ねる小さな札で、色に頼らず形でも見分けられる。
    private let attachmentTag = SKSpriteNode(
        color: Theme.row.color,
        size: CGSize(width: 10, height: 10),
    )
    /// 金のメールの明るい芯。ひし形と組で、色に頼らず見分けられる。
    private let goldCore = SKSpriteNode(
        color: Theme.goldCore.color,
        size: CGSize(width: 9, height: 9),
    )
    private let titleBar = SKSpriteNode(color: Theme.textBar.color, size: .zero)
    private let bodyBar = SKSpriteNode(color: Theme.textBar.color, size: .zero)
    /// 新着の印。行の右に置く、薄い中抜きの四角。
    private let newMark = SKSpriteNode(
        color: Theme.newMark.color, size: CGSize(width: newMarkSide, height: newMarkSide),
    )
    private let newMarkHole = SKSpriteNode(
        color: Theme.row.color, size: CGSize(width: newMarkSide - 8, height: newMarkSide - 8),
    )

    private static let newMarkSide: CGFloat = 20

    override init() {
        super.init()
        for child in [
            background, icon, attachmentTag, goldCore, titleBar, bodyBar, newMark, newMarkHole,
        ] {
            addChild(child)
        }
        titleBar.anchorPoint = CGPoint(x: 0, y: 0.5)
        bodyBar.anchorPoint = CGPoint(x: 0, y: 0.5)
        background.zPosition = -0.1
        for mark in [attachmentTag, goldCore, newMarkHole] {
            mark.zPosition = 0.1
        }
        goldCore.zRotation = .pi / 4
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    /// 行の幅が `width` のときの、新着の印の枠の上の点（行の中心から）。描画検査が画素を見る所。
    static func newMarkProbe(width: CGFloat) -> CGPoint {
        CGPoint(x: newMarkCenter(width: width).x - newMarkSide / 2 + 2, y: 0)
    }

    /// 行の幅が `width` のときの、アイコンの中心（行の中心から）。
    static func iconCenter(width: CGFloat) -> CGPoint {
        CGPoint(x: -width / 2 + 30, y: 0)
    }

    private static func newMarkCenter(width: CGFloat) -> CGPoint {
        CGPoint(x: width / 2 - 26, y: 0)
    }

    /// 行の中身と大きさを入れ直す。使い回す前の見た目（位置、透明度、強調、印）も戻す。
    func configure(row: Row, size: CGSize) {
        removeAllActions()
        alpha = 1
        zPosition = 0
        setLook(.rest)

        // 高さを 1pt 削り、下の地を行の間の線として見せる。
        background.size = CGSize(width: size.width, height: size.height - 1)
        let isGold = row.kind == .gold
        let iconSide: CGFloat = isGold ? 22 : 28
        icon.color = Theme.icon(for: row.kind).color
        icon.size = CGSize(width: iconSide, height: iconSide)
        icon.zRotation = isGold ? .pi / 4 : 0
        icon.position = Self.iconCenter(width: size.width)
        goldCore.isHidden = !isGold
        goldCore.position = icon.position
        attachmentTag.isHidden = row.kind != .attachment
        attachmentTag.position = CGPoint(x: icon.position.x + 9, y: -9)

        let barLeft = -size.width / 2 + 60
        titleBar.size = CGSize(width: size.width * 0.42, height: 9)
        titleBar.position = CGPoint(x: barLeft, y: 9)
        bodyBar.size = CGSize(width: size.width * 0.62, height: 7)
        bodyBar.position = CGPoint(x: barLeft, y: -10)
        for mark in [newMark, newMarkHole] {
            mark.isHidden = !row.isNew
            mark.position = Self.newMarkCenter(width: size.width)
        }
    }

    /// 指が触れた瞬間、選ばれた瞬間に色を変える。
    func setLook(_ look: Look) {
        background.color = look.color.color
        newMarkHole.color = look.color.color
    }
}
