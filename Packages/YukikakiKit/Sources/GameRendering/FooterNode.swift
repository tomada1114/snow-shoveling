import SpriteKit

/// 下端のバー。「機能」ボタンとゴミ箱を置く。当たりの領域は `BoardLayout` が決める。
final class FooterNode: SKNode {
    /// バーの上の押せる物。
    enum Button {
        case shop
        case trash
    }

    private let background = SKSpriteNode(color: Theme.header.color, size: .zero)
    private let shopButton = FooterButtonNode()
    private let shopLabel = SKLabelNode(fontNamed: Theme.japaneseFont)
    private let trash = TrashNode()

    /// 「機能」が光っているか。
    private(set) var isShopLit = false
    /// 表示しているゴミ箱の割合。出していなければ `nil`。
    private(set) var trashShare: Double?

    override init() {
        super.init()
        background.anchorPoint = .zero
        shopLabel.text = "機能"
        shopLabel.fontSize = 18
        shopLabel.verticalAlignmentMode = .center
        shopLabel.zPosition = 1
        shopButton.addChild(shopLabel)
        for child in [background, shopButton, trash] {
            addChild(child)
        }
        for button in [shopButton, trash] {
            button.zPosition = 1
        }
        trash.isHidden = true
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    /// 地は画面の下端まで伸ばし、ホームバーの後ろも塗る。
    func layout(_ layout: BoardLayout) {
        background.size = CGSize(width: layout.size.width, height: layout.footerFrame.maxY)
        shopButton.layout(frame: layout.shopButtonFrame)
        trash.layout(frame: layout.trashFrame)
    }

    /// `trashShare` は 0〜1。ゴミ箱を持っていなければ `nil`。
    func show(isShopLit: Bool, trashShare: Double?, reducesMotion: Bool) {
        self.isShopLit = isShopLit
        self.trashShare = trashShare
        shopButton.setLit(isShopLit, reducesMotion: reducesMotion)
        shopLabel.fontColor = (isShopLit ? Theme.buttonLitText : Theme.secondaryText).color
        trash.isHidden = trashShare == nil
        trash.show(share: trashShare ?? 0, reducesMotion: reducesMotion)
    }

    func setPressed(_ isPressed: Bool, _ button: Button) {
        switch button {
        case .shop: shopButton.setPressed(isPressed)
        case .trash: trash.setPressed(isPressed)
        }
    }
}

/// 下端のボタンの地。光っている間は、色に加えて外側の輪がゆっくり広がる。
class FooterButtonNode: SKNode {
    private static let haloKey = "halo"

    private let halo = SKShapeNode()
    private let body = SKShapeNode()
    private var isLit = false
    private var isPressed = false

    override init() {
        super.init()
        halo.lineWidth = 3
        halo.strokeColor = Theme.buttonLit.color
        halo.fillColor = .clear
        halo.isHidden = true
        body.lineWidth = 0
        body.zPosition = 0.1
        addChild(halo)
        addChild(body)
        recolor()
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    func layout(frame: CGRect) {
        position = CGPoint(x: frame.midX, y: frame.midY)
        let rect = CGRect(
            x: -frame.width / 2, y: -frame.height / 2, width: frame.width, height: frame.height,
        )
        body.path = CGPath(
            roundedRect: rect.insetBy(dx: 4, dy: 4), cornerWidth: 12, cornerHeight: 12,
            transform: nil,
        )
        halo.path = CGPath(
            roundedRect: rect.insetBy(dx: 1.5, dy: 1.5), cornerWidth: 15, cornerHeight: 15,
            transform: nil,
        )
    }

    /// 1 往復 1.2 秒。1 秒に 3 回を超える点滅にならない速さにしてある。
    func setLit(_ isLit: Bool, reducesMotion: Bool) {
        self.isLit = isLit
        halo.isHidden = !isLit
        if !isLit || reducesMotion {
            halo.removeAction(forKey: Self.haloKey)
            halo.alpha = 1
        } else if halo.action(forKey: Self.haloKey) == nil {
            let breathe = SKAction.sequence([
                .fadeAlpha(to: 0.15, duration: 0.6), .fadeAlpha(to: 1, duration: 0.6),
            ])
            halo.run(.repeatForever(breathe), withKey: Self.haloKey)
        }
        recolor()
    }

    func setPressed(_ isPressed: Bool) {
        self.isPressed = isPressed
        recolor()
    }

    private func recolor() {
        body.fillColor = if isPressed {
            Theme.buttonPressed.color
        } else {
            (isLit ? Theme.buttonLit : Theme.button).color
        }
    }
}

/// ゴミ箱。貯まった割合を、箱の中の高さと数字で見せる。いっぱいになるとふたが開く。
final class TrashNode: FooterButtonNode {
    private static let bodySize = CGSize(width: 26, height: 26)
    private static let wall: CGFloat = 2

    private let can = SKSpriteNode(color: Theme.trashBody.color, size: bodySize)
    private let inside = SKSpriteNode(
        color: Theme.row.color,
        size: CGSize(width: bodySize.width - wall * 2, height: bodySize.height - wall * 2),
    )
    private let fill = SKSpriteNode(color: Theme.trashBody.color, size: .zero)
    private let lid = SKSpriteNode(
        color: Theme.trashBody.color, size: CGSize(width: bodySize.width + 6, height: 4),
    )
    private let label = SKLabelNode(fontNamed: Theme.japaneseFont)

    override init() {
        super.init()
        let center = CGPoint(x: -34, y: -3)
        can.position = center
        inside.position = center
        fill.anchorPoint = CGPoint(x: 0.5, y: 0)
        fill.position = CGPoint(x: center.x, y: center.y - inside.size.height / 2)
        label.fontSize = 14
        label.verticalAlignmentMode = .center
        label.position = CGPoint(x: 19, y: 0)
        for (depth, child) in [can, inside, fill, lid, label].enumerated() {
            child.zPosition = 1 + CGFloat(depth) / 10
            addChild(child)
        }
        show(share: 0, reducesMotion: false)
    }

    func show(share: Double, reducesMotion: Bool) {
        let isFull = share >= 1
        setLit(isFull, reducesMotion: reducesMotion)
        let ink = isFull ? Theme.buttonLitText : Theme.trashBody
        can.color = ink.color
        lid.color = ink.color
        inside.color = (isFull ? Theme.buttonLit : Theme.row).color
        fill.color = ink.color
        fill.size = CGSize(width: inside.size.width, height: inside.size.height * share)
        let closed = CGPoint(x: can.position.x, y: can.position.y + Self.bodySize.height / 2 + 4)
        lid.position = isFull ? CGPoint(x: closed.x + 2, y: closed.y + 2) : closed
        lid.zRotation = isFull ? -.pi / 12 : 0
        label.text = isFull ? "空にする" : "\(Int(share * 100))%"
        label.fontColor = (isFull ? Theme.buttonLitText : Theme.secondaryText).color
    }
}
