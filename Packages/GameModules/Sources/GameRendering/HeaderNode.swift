import GameCore
import SpriteKit

/// 上端の見出し。全体の残り未読（赤いバッジ）、今の受信箱の残り、新着の割合、空き容量を出す。
///
/// 遊んでいる間ずっと見える数字は SwiftUI ではなくここに置く。Mac の描画検査の画像に写るため。
final class HeaderNode: SKNode {
    /// 見出しに出す数字。
    struct Values: Equatable {
        var total: Int
        var inbox: Int
        var freeSpaceKB: Int
        var newMailShare: Double
    }

    private let background = SKSpriteNode(color: Theme.header.color, size: .zero)
    private let badge = SKSpriteNode(color: Theme.badge.color, size: .zero)
    private let totalLabel = SKLabelNode(fontNamed: Theme.boldFont)
    private let inboxLabel = SKLabelNode(fontNamed: Theme.mediumFont)
    private let newMailLabel = SKLabelNode(fontNamed: Theme.japaneseFont)
    private let freeSpaceLabel = SKLabelNode(fontNamed: Theme.mediumFont)

    private var total = RollingNumber(0)
    private var inbox = RollingNumber(0)
    private var freeSpace = RollingNumber(0)

    override init() {
        super.init()
        background.anchorPoint = .zero
        totalLabel.fontSize = 24
        totalLabel.fontColor = Theme.badgeText.color
        totalLabel.zPosition = 1
        for label in [inboxLabel, newMailLabel, freeSpaceLabel] {
            label.fontSize = 15
            label.fontColor = Theme.secondaryText.color
        }
        newMailLabel.fontSize = 13
        inboxLabel.horizontalAlignmentMode = .left
        freeSpaceLabel.horizontalAlignmentMode = .right
        for label in [totalLabel, inboxLabel, newMailLabel, freeSpaceLabel] {
            label.verticalAlignmentMode = .center
        }
        for child in [background, badge, totalLabel, inboxLabel, newMailLabel, freeSpaceLabel] {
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

    /// 下の段の 3 つの数字の領域（親の座標）。左から順に返す。
    var counterFrames: [CGRect] {
        [inboxLabel, newMailLabel, freeSpaceLabel].map { label in
            label.frame.offsetBy(dx: position.x, dy: position.y)
        }
    }

    /// 今表示している文字。全体の残り、受信箱の残り、新着、空き容量の順。
    var texts: [String] {
        [totalLabel, inboxLabel, newMailLabel, freeSpaceLabel].map { $0.text ?? "" }
    }

    /// `frame` は親の座標での見出しの領域。背景はセーフエリアの上端まで伸ばす。
    func layout(frame: CGRect, sceneHeight: CGFloat) {
        position = frame.origin
        background.size = CGSize(width: frame.width, height: sceneHeight - frame.minY)
        totalLabel.position = CGPoint(x: frame.width / 2, y: frame.height - 34)
        inboxLabel.position = CGPoint(x: 16, y: 20)
        newMailLabel.position = CGPoint(x: frame.width / 2, y: 20)
        freeSpaceLabel.position = CGPoint(x: frame.width - 16, y: 20)
        fitBadge()
    }

    /// 数字を `values` に向ける。`rollSeconds` が 0 なら回さずにその場で合わせる。
    func show(_ values: Values, rollSeconds: Double) {
        if rollSeconds > 0 {
            total.roll(to: values.total, seconds: rollSeconds)
            inbox.roll(to: values.inbox, seconds: rollSeconds)
            freeSpace.roll(to: values.freeSpaceKB, seconds: rollSeconds)
        } else {
            total = RollingNumber(values.total)
            inbox = RollingNumber(values.inbox)
            freeSpace = RollingNumber(values.freeSpaceKB)
        }
        newMailLabel.text = "新着 \(Int((values.newMailShare * 100).rounded()))%"
        redraw()
    }

    /// 回っている数字を進める。
    func advance(by seconds: Double) {
        let before = [total.value, inbox.value, freeSpace.value]
        total.advance(by: seconds)
        inbox.advance(by: seconds)
        freeSpace.advance(by: seconds)
        if before != [total.value, inbox.value, freeSpace.value] {
            redraw()
        }
    }

    private func redraw() {
        totalLabel.text = CountFormat.grouped(total.value)
        inboxLabel.text = CountFormat.grouped(inbox.value)
        freeSpaceLabel.text = CountFormat.storage(kilobytes: freeSpace.value)
        fitBadge()
    }

    private func fitBadge() {
        badge.size = CGSize(width: totalLabel.frame.width + 28, height: 36)
        badge.position = totalLabel.position
    }
}
