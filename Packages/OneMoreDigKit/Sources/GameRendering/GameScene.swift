import GameCore
import SpriteKit

/// iOS アプリと macOS の GamePreview が共有するシーン。
public final class GameScene: SKScene {
    public static let defaultSize = CGSize(width: 390, height: 844)

    private let state = GameState()
    private let titleLabel = SKLabelNode(text: "One More Dig")

    override public init(size: CGSize) {
        super.init(size: size)
        scaleMode = .resizeFill
        backgroundColor = SKColor(red: 0.06, green: 0.09, blue: 0.19, alpha: 1)
        titleLabel.fontSize = 40
        titleLabel.verticalAlignmentMode = .center
        addChild(titleLabel)
        layout()
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override public func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        layout()
    }

    private func layout() {
        titleLabel.position = CGPoint(x: size.width / 2, y: size.height / 2)
    }
}
