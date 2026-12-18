import GameCore
import GameRendering
import SpriteKit
import SwiftUI
import UIKit

/// アプリの組み立て。保存先、乱数の種、振動といった端末に依存する物をここで選び、
/// `GameStore` と `GameScene` に渡す。ルールも演出もここには書かない。
@main
struct UnreadZeroApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var store: GameStore
    @State private var scene: GameScene

    init() {
        let saveFile = URL.applicationSupportDirectory.appending(path: "save.json")
        // 新しい一局の種は、ここでだけ端末の乱数から取る。ルールの中では時計も乱数も読まない。
        let gameStore = GameStore(
            saves: FileSaveStore(fileURL: saveFile),
            seed: .random(in: .min ... .max),
        )
        let gameScene = GameScene(size: GameScene.defaultSize, store: gameStore)
        // SKView の無い GamePreview では .resizeFill だとサイズが 0 になるため、アプリ側で設定する。
        gameScene.scaleMode = .resizeFill
        gameScene.onFeedback = Haptics.play
        _store = State(initialValue: gameStore)
        _scene = State(initialValue: gameScene)
    }

    var body: some Scene {
        WindowGroup {
            GameView(scene: scene)
        }
        .onChange(of: scenePhase) { _, phase in
            // 前面を離れるたびに保存する。好きな所でやめて、続きから遊べる。
            if phase != .active {
                store.save()
            }
        }
    }
}

struct GameView: View {
    let scene: GameScene

    var body: some View {
        GeometryReader { geometry in
            SpriteView(scene: scene)
                .ignoresSafeArea()
                .onChange(of: geometry.safeAreaInsets, initial: true) { _, insets in
                    scene.safeArea = SafeArea(top: insets.top, bottom: insets.bottom)
                }
        }
    }
}

/// `FeedbackCue` を端末の振動にする。
@MainActor
enum Haptics {
    static func play(_ cue: FeedbackCue) {
        let style: UIImpactFeedbackGenerator.FeedbackStyle = switch cue {
        case .light: .light
        case .medium: .medium
        case .heavy: .heavy
        }
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }
}
