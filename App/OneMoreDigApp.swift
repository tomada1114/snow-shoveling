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
    @State private var scene = GameScene(size: GameScene.defaultSize)

    var body: some View {
        SpriteView(scene: scene)
            .ignoresSafeArea()
    }
}
