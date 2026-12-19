import GameCore
import GameRendering
import Observation
import SpriteKit

/// 遊んでいる一局と、その上に重なる画面の出し入れ。
///
/// 重なる画面が出ている間はシーンを止める。何が買えるか、何を選べるかの判断は GameCore が持つ。
@MainActor
@Observable
final class GameSession {
    /// 一覧の上に重なる画面。
    enum Panel: Equatable {
        case shop
        /// 特典。`granted` は選ばずにもらった物で、選ぶ候補は `state.perkOffer` にある。
        case perks(granted: Perk?)
    }

    let store: GameStore
    let scene: GameScene
    let preferences: Preferences
    private let haptics = Haptics()
    private let sounds = SoundPlayer()

    var panel: Panel? {
        didSet {
            scene.isSuspended = panel != nil
            // 画面を開くまでに消した分を残す。
            store.save()
        }
    }

    var isShopOpen: Bool {
        get { panel == .shop }
        set { panel = newValue ? .shop : nil }
    }

    init(store: GameStore, preferences: Preferences) {
        self.store = store
        self.preferences = preferences
        scene = GameScene(size: GameScene.defaultSize, store: store)
        // SKView の無い GamePreview では .resizeFill だとサイズが 0 になるため、アプリ側で設定する。
        scene.scaleMode = .resizeFill
        scene.reducesMotion = preferences.reducesMotion
        scene.onFeedback = { [haptics, preferences] cue in
            if preferences.isHapticsOn {
                haptics.play(cue)
            }
        }
        scene.onSound = { [sounds, preferences] cue in
            if preferences.isSoundOn {
                sounds.play(cue)
            }
        }
        scene.onShopRequested = { [weak self] in
            self?.panel = .shop
        }
        scene.onPerksReady = { [weak self] granted in
            self?.panel = .perks(granted: granted)
        }
    }

    /// 新しい一局の種。ルールの中では時計も乱数も読まないので、端末の乱数はここでだけ使う。
    static func newSeed() -> UInt64 {
        .random(in: .min ... .max)
    }

    /// 買う。画面を開いたまま終了されても、買った物が残るように、その場で保存する。
    func buy(_ item: ShopItem) {
        scene.send(.purchase(item))
        store.save()
    }

    func choose(_ perk: Perk) {
        scene.send(.choosePerk(perk))
        store.save()
        // 続けて候補があれば、そのまま次を見せる。
        if store.state.perkOffer.isEmpty {
            panel = nil
        }
    }

    func setReducesMotion(_ reducesMotion: Bool) {
        preferences.reducesMotion = reducesMotion
        scene.reducesMotion = reducesMotion
    }

    /// データを消して、10 億から始め直す。消せなければ何も変えず `false`。
    func eraseEverything() -> Bool {
        guard store.restart(seed: Self.newSeed()) else { return false }
        scene.reload()
        panel = nil
        return true
    }
}

/// 端末の好み。一局のセーブデータには入れず、データを消しても残る。
@MainActor
@Observable
final class Preferences {
    private enum Key {
        static let haptics = "isHapticsOn"
        static let sound = "isSoundOn"
        static let reducesMotion = "reducesMotion"
    }

    private let defaults: UserDefaults

    var isHapticsOn: Bool {
        didSet { defaults.set(isHapticsOn, forKey: Key.haptics) }
    }

    var isSoundOn: Bool {
        didSet { defaults.set(isSoundOn, forKey: Key.sound) }
    }

    /// 揺れと光を弱める。自分で変えるまでは、端末の「視差効果を減らす」に合わせる。
    var reducesMotion: Bool {
        didSet { defaults.set(reducesMotion, forKey: Key.reducesMotion) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        isHapticsOn = defaults.object(forKey: Key.haptics) as? Bool ?? true
        isSoundOn = defaults.object(forKey: Key.sound) as? Bool ?? true
        reducesMotion = defaults.object(forKey: Key.reducesMotion) as? Bool
            ?? UIAccessibility.isReduceMotionEnabled
    }
}
