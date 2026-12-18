import GameRendering
import SpriteKit
import SwiftUI

@main
struct OneMoreDigApp: App {
    var body: some Scene {
        WindowGroup {
            GameView()
        }
    }
}

struct GameView: View {
    @State private var scene = {
        let scene = GameScene(size: GameScene.defaultSize)
        // SKView の無い GamePreview では .resizeFill だとサイズが 0 になるため、アプリ側で設定する。
        scene.scaleMode = .resizeFill
        return scene
    }()

    var body: some View {
        SpriteView(scene: scene)
            .ignoresSafeArea()
    }
}
