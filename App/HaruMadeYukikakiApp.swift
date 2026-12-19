import GameCore
import GameRendering
import SwiftUI

/// アプリの組み立て。保存先、乱数の種、音と振動といった端末に依存する物をここで選び、
/// `GameStore` と `GameScene` に渡す。ルールも演出もここには書かない。
@main
struct HaruMadeYukikakiApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var session: GameSession

    init() {
        let tuning = LaunchOptions.tuning
        let saveFile = URL.applicationSupportDirectory.appending(path: LaunchOptions.saveFileName)
        let store = GameStore(
            saves: FileSaveStore(fileURL: saveFile), seed: GameSession.newSeed(), tuning: tuning,
        )
        _session = State(initialValue: GameSession(store: store, preferences: Preferences()))
    }

    var body: some Scene {
        WindowGroup {
            GameView(session: session)
                // 一覧は明るい画面だけで作ってある。時計や電池の文字も、それに合わせて暗くする。
                .preferredColorScheme(.light)
        }
        .onChange(of: scenePhase) { _, phase in
            // 前面を離れるたびに保存する。好きな所でやめて、続きから遊べる。
            if phase != .active {
                session.store.save()
            }
        }
    }
}

/// 起動のしかた。開発用のビルドだけ、`-quickInbox YES` を付けて起動すると、小さい受信箱で
/// 始まり、区切りや 3 択をすぐ見られる。配るビルドには入らず、セーブも分けてある。
enum LaunchOptions {
    #if DEBUG
        private static let isQuick = UserDefaults.standard.bool(forKey: "quickInbox")
        static let saveFileName = isQuick ? "quick-save.json" : "save.json"
        static var tuning: Tuning {
            var tuning = Tuning.starting
            if isQuick {
                tuning.inboxes[0].mailCount = 20
                tuning.economy.kilobytesPerMail = 20
            }
            return tuning
        }
    #else
        static let saveFileName = "save.json"
        static let tuning = Tuning.starting
    #endif
}
