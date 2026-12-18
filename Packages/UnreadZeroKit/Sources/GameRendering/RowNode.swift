import GameCore
import SpriteKit

/// メール 1 行。文字は置かず、種類の色つきアイコンと灰色の棒で見せる。
///
/// 位置は行の中心。消えたら `GameScene` が回収して次の行に使い回す。
final class RowNode: SKNode {
    private let background = SKSpriteNode(color: Theme.row.color, size: .zero)
    private let icon = SKSpriteNode(color: .clear, size: CGSize(width: 28, height: 28))
    /// 添付つきの印。アイコンの右下に重ねる小さな札で、色に頼らず形でも見分けられる。
    private let attachmentTag = SKSpriteNode(
        color: Theme.row.color,
        size: CGSize(width: 10, height: 10),
    )
    private let titleBar = SKSpriteNode(color: Theme.textBar.color, size: .zero)
    private let bodyBar = SKSpriteNode(color: Theme.textBar.color, size: .zero)

    override init() {
        super.init()
        for child in [background, icon, attachmentTag, titleBar, bodyBar] {
            addChild(child)
        }
        titleBar.anchorPoint = CGPoint(x: 0, y: 0.5)
        bodyBar.anchorPoint = CGPoint(x: 0, y: 0.5)
        attachmentTag.zPosition = 1
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    /// 行の中身と大きさを入れ直す。使い回す前の見た目（位置、透明度、強調）も戻す。
    func configure(row: Row, size: CGSize) {
        removeAllActions()
        alpha = 1
        zPosition = 0
        setHighlighted(false)

        // 高さを 1pt 削り、下の地を行の間の線として見せる。
        background.size = CGSize(width: size.width, height: size.height - 1)
        let left = -size.width / 2
        icon.color = Theme.icon(for: row.kind).color
        icon.position = CGPoint(x: left + 30, y: 0)
        attachmentTag.isHidden = row.kind != .attachment
        attachmentTag.position = CGPoint(x: icon.position.x + 9, y: -9)

        let barLeft = left + 60
        titleBar.size = CGSize(width: size.width * 0.42, height: 9)
        titleBar.position = CGPoint(x: barLeft, y: 9)
        bodyBar.size = CGSize(width: size.width * 0.66, height: 7)
        bodyBar.position = CGPoint(x: barLeft, y: -10)
    }

    /// 指が触れた瞬間に色を変える。
    func setHighlighted(_ isHighlighted: Bool) {
        background.color = (isHighlighted ? Theme.rowHighlighted : Theme.row).color
    }
}
