import GameCore
import SpriteKit

/// 上端の見出し。全体の残り未読（赤いバッジ）、今の受信箱の残り、空き容量を出す。
///
/// 遊んでいる間ずっと見える数字は SwiftUI ではなくここに置く。Mac の描画検査の画像に写るため。
final class HeaderNode: SKNode {
    private let background = SKSpriteNode(color: Theme.header.color, size: .zero)
    private let badge = SKSpriteNode(color: Theme.badge.color, size: .zero)
    private let totalLabel = SKLabelNode(fontNamed: Theme.boldFont)
    private let inboxLabel = SKLabelNode(fontNamed: Theme.mediumFont)
    private let freeSpaceLabel = SKLabelNode(fontNamed: Theme.mediumFont)

    override init() {
        super.init()
        background.anchorPoint = .zero
        totalLabel.fontSize = 24
        totalLabel.fontColor = Theme.badgeText.color
        totalLabel.verticalAlignmentMode = .center
        totalLabel.zPosition = 1
        for label in [inboxLabel, freeSpaceLabel] {
            label.fontSize = 15
            label.fontColor = Theme.secondaryText.color
            label.verticalAlignmentMode = .center
        }
        inboxLabel.horizontalAlignmentMode = .left
        freeSpaceLabel.horizontalAlignmentMode = .right
        for child in [background, badge, totalLabel, inboxLabel, freeSpaceLabel] {
            addChild(child)
        }
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    /// バッジの領域（親の座標）。描画検査が画面からはみ出していないかを見る。
    var badgeFrame: CGRect {
        badge.frame.offsetBy(dx: position.x, dy: position.y)
    }

    /// `frame` は親の座標での見出しの領域。背景はセーフエリアの上端まで伸ばす。
    func layout(frame: CGRect, sceneHeight: CGFloat) {
        position = frame.origin
        background.size = CGSize(width: frame.width, height: sceneHeight - frame.minY)
        totalLabel.position = CGPoint(x: frame.width / 2, y: frame.height - 34)
        inboxLabel.position = CGPoint(x: 16, y: 20)
        freeSpaceLabel.position = CGPoint(x: frame.width - 16, y: 20)
        fitBadge()
    }

    func show(_ state: GameState) {
        totalLabel.text = CountFormat.grouped(state.totalRemaining)
        inboxLabel.text = CountFormat.grouped(state.inboxRemaining)
        freeSpaceLabel.text = CountFormat.storage(kilobytes: state.freeSpaceKB)
        fitBadge()
    }

    private func fitBadge() {
        badge.size = CGSize(width: totalLabel.frame.width + 28, height: 36)
        badge.position = totalLabel.position
    }
}
