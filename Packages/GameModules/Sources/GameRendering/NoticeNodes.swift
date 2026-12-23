import GameCore
import SpriteKit

/// 得た物を知らせる札の文字。1 回の操作につき 1 つだけ選ぶ。
struct GainMessage: Equatable {
    var title: String
    /// 「+6.2 MB」。小さい獲得では出さない。
    var gain: String?

    /// 何を出すか。ゴミ箱、金のメール、まとめ消しの順に、珍しい物が勝つ。
    static func message(for events: [GameEvent], feel: Tuning.Feel) -> GainMessage? {
        var batch: GainMessage?
        var gold: GainMessage?
        for event in events {
            switch event {
            case let .trashEmptied(bonusKB):
                return GainMessage(title: "ゴミ箱を空にした", gain: gainText(bonusKB))
            case let .goldCollected(gainedKB):
                gold = GainMessage(title: "金のメール", gain: gainText(gainedKB))
            case let .batchCleared(rowCount, _, gainedKB):
                let isLarge = rowCount >= feel.hapticMediumBatchSize
                batch = GainMessage(
                    title: "まとめ消し ×\(CountFormat.grouped(rowCount))",
                    gain: isLarge ? gainText(gainedKB) : nil,
                )
            default:
                continue
            }
        }
        return gold ?? batch
    }

    private static func gainText(_ kilobytes: Int) -> String {
        "+" + CountFormat.storage(kilobytes: kilobytes)
    }
}

/// 一覧の上の方に浮かぶ札。なぞっている間は選んだ数、消したあとは得た物を出す。
final class BannerNode: SKNode {
    private static let height: CGFloat = 40

    private let body = SKShapeNode()
    private let titleLabel = SKLabelNode(fontNamed: Theme.japaneseFont)
    private let gainLabel = SKLabelNode(fontNamed: Theme.japaneseFont)
    private var remaining = 0.0

    override init() {
        super.init()
        body.fillColor = Theme.banner.color
        body.lineWidth = 0
        titleLabel.fontColor = Theme.bannerText.color
        gainLabel.fontColor = Theme.bannerGain.color
        for label in [titleLabel, gainLabel] {
            label.fontSize = 17
            label.verticalAlignmentMode = .center
            label.horizontalAlignmentMode = .left
            label.zPosition = 1
        }
        for child in [body, titleLabel, gainLabel] {
            addChild(child)
        }
        isHidden = true
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    /// 出している文字。出していなければ `nil`。
    var text: String? {
        guard !isHidden else { return nil }
        return [titleLabel.text, gainLabel.text].compactMap(\.self)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    /// 札の領域（親の座標）。
    var bodyFrame: CGRect {
        body.frame.offsetBy(dx: position.x, dy: position.y)
    }

    /// `seconds` 秒だけ出す。`nil` なら `hide()` まで出し続ける。
    func show(_ message: GainMessage, seconds: Double?) {
        titleLabel.text = message.title
        gainLabel.text = message.gain ?? ""
        let gap: CGFloat = message.gain == nil ? 0 : 10
        let contentWidth = titleLabel.frame.width + gap + gainLabel.frame.width
        titleLabel.position.x = -contentWidth / 2
        gainLabel.position.x = titleLabel.position.x + titleLabel.frame.width + gap
        let size = CGSize(width: contentWidth + 32, height: Self.height)
        body.path = CGPath(
            roundedRect: CGRect(
                origin: CGPoint(x: -size.width / 2, y: -size.height / 2), size: size,
            ),
            cornerWidth: Self.height / 2, cornerHeight: Self.height / 2, transform: nil,
        )
        remaining = seconds ?? .infinity
        alpha = 1
        isHidden = false
    }

    func hide() {
        isHidden = true
        remaining = 0
    }

    /// 時間を進める。最後の 0.2 秒で薄くなって消える。
    func advance(by seconds: Double) {
        guard !isHidden else { return }
        remaining -= seconds
        if remaining <= 0 {
            hide()
        } else {
            alpha = min(remaining / 0.2, 1)
        }
    }
}

/// 受信箱の区切りを越えたことを知らせる帯。片付いた割合まで棒が伸びる。
final class MilestoneNode: SKNode {
    private static let height: CGFloat = 76

    private let body = SKSpriteNode(color: Theme.banner.color, size: .zero)
    private let label = SKLabelNode(fontNamed: Theme.japaneseFont)
    private let track = SKSpriteNode(color: Theme.trashBody.color, size: .zero)
    private let bar = SKSpriteNode(color: Theme.bannerGain.color, size: .zero)
    private var share = 0.0
    private var elapsed = 0.0
    private var duration = 0.0

    override init() {
        super.init()
        label.fontSize = 20
        label.fontColor = Theme.bannerText.color
        label.verticalAlignmentMode = .center
        label.position.y = 12
        for strip in [track, bar] {
            strip.anchorPoint = CGPoint(x: 0, y: 0.5)
            strip.position.y = -18
        }
        for (depth, child) in [body, label, track, bar].enumerated() {
            child.zPosition = CGFloat(depth) / 10
            addChild(child)
        }
        isHidden = true
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    func layout(width: CGFloat) {
        body.size = CGSize(width: width, height: Self.height)
        track.size = CGSize(width: width - 64, height: 8)
        track.position.x = -track.size.width / 2
        bar.position.x = track.position.x
        redraw()
    }

    func show(inboxNumber: Int, share: Double, seconds: Double) {
        label.text = "受信箱 \(inboxNumber) の \(Int((share * 100).rounded()))% が片付いた"
        self.share = share
        elapsed = 0
        duration = seconds
        isHidden = false
        redraw()
    }

    func hide() {
        isHidden = true
    }

    func advance(by seconds: Double) {
        guard !isHidden else { return }
        elapsed += seconds
        if elapsed >= duration {
            hide()
        } else {
            redraw()
        }
    }

    /// 棒は前半で伸びきり、帯は出入りの 0.15 秒だけ薄い。点滅はしない。
    private func redraw() {
        guard duration > 0 else { return }
        let growth = min(elapsed / (duration / 2), 1)
        bar.size = CGSize(width: track.size.width * share * growth, height: track.size.height)
        alpha = min(elapsed / 0.15, (duration - elapsed) / 0.15, 1)
    }
}

/// 受信箱が空になったときの画面。一覧の場所を白く空け、「0」だけを大きく置く。
final class EmptyInboxNode: SKNode {
    private let body = SKSpriteNode(color: Theme.emptyInbox.color, size: .zero)
    private let zeroLabel = SKLabelNode(fontNamed: Theme.boldFont)
    private let caption = SKLabelNode(fontNamed: Theme.japaneseFont)

    override init() {
        super.init()
        zeroLabel.text = "0"
        zeroLabel.fontSize = 120
        zeroLabel.fontColor = Theme.buttonLit.color
        zeroLabel.verticalAlignmentMode = .center
        zeroLabel.position.y = 30
        caption.text = "受信箱が空になった"
        caption.fontSize = 20
        caption.fontColor = Theme.secondaryText.color
        caption.verticalAlignmentMode = .center
        caption.position.y = -60
        for (depth, child) in [body, zeroLabel, caption].enumerated() {
            child.zPosition = CGFloat(depth) / 10
            addChild(child)
        }
        isHidden = true
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    func layout(_ layout: BoardLayout) {
        body.size = CGSize(
            width: layout.size.width, height: layout.listTop - layout.listBottom,
        )
        position = CGPoint(x: layout.size.width / 2, y: (layout.listTop + layout.listBottom) / 2)
    }

    /// 出し始めに「0」がふくらんで落ち着く。弱めるときは、その場に置くだけ。
    func show(reducesMotion: Bool) {
        guard isHidden else { return }
        isHidden = false
        zeroLabel.removeAllActions()
        zeroLabel.setScale(1)
        if !reducesMotion {
            zeroLabel.setScale(0.6)
            let pop = SKAction.sequence([
                .scale(to: 1.12, duration: 0.18), .scale(to: 1, duration: 0.12),
            ])
            pop.timingMode = .easeOut
            zeroLabel.run(pop)
        }
    }
}

/// 最初の指の影。1 行目の上を横に行き来して、払う向きだけを伝える。文字は置かない。
final class SwipeHintNode: SKNode {
    static let radius: CGFloat = 22

    private let finger = SKShapeNode(circleOfRadius: radius)

    override init() {
        super.init()
        finger.fillColor = Theme.fingerHint.color
        finger.lineWidth = 0
        finger.alpha = 0.35
        addChild(finger)
        isHidden = true
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    /// `center` は 1 行目の中心。幅の半分を、ゆっくり往復する。
    func layout(center: CGPoint, width: CGFloat) {
        position = center
        finger.removeAllActions()
        finger.position.x = -width / 4
        let across = SKAction.moveTo(x: width / 4, duration: 0.9)
        let back = SKAction.moveTo(x: -width / 4, duration: 0.6)
        across.timingMode = .easeInEaseOut
        back.timingMode = .easeInEaseOut
        finger.run(.repeatForever(.sequence([across, .wait(forDuration: 0.25), back])))
    }
}
