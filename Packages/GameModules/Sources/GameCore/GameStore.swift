import Foundation
import Observation

/// 遊んでいる一局の持ち主。シーンと SwiftUI の画面が同じ 1 つを共有する。
///
/// 状態を変えるのは `send(_:)` と `advance(by:)` だけ。シーンは返ってきたイベントで演出し、
/// SwiftUI は `state` を見て描き直す。
@MainActor
@Observable
public final class GameStore {
    /// 今の状態。
    public private(set) var state: GameState
    /// この一局が使う調整値。
    public let tuning: Tuning
    /// セーブデータを読めなかった理由。読めていれば `nil`。
    ///
    /// これがある間は `save()` が書き込まない。読めなかったデータを新しい一局で上書きして
    /// 失わないため。
    public private(set) var loadFailure: SaveError?

    private let saves: any SaveStoring

    /// セーブデータがあれば続きから、無ければ `seed` で新しい一局を始める。
    public init(saves: any SaveStoring, seed: UInt64, tuning: Tuning = .starting) {
        self.saves = saves
        self.tuning = tuning
        do {
            if let data = try saves.load() {
                state = try SaveCodec.decode(data)
            } else {
                state = GameState(seed: seed, tuning: tuning)
            }
        } catch {
            state = GameState(seed: seed, tuning: tuning)
            loadFailure = error
        }
    }

    /// 操作を 1 つ送り、起きたことを返す。
    @discardableResult
    public func send(_ command: Command) -> [GameEvent] {
        state.apply(command, tuning: tuning)
    }

    /// 時間を進め、起きたことを返す。
    @discardableResult
    public func advance(by delta: Duration) -> [GameEvent] {
        state.advance(by: delta)
    }

    /// 今の状態を保存する。保存できたら `true`。
    @discardableResult
    public func save() -> Bool {
        guard loadFailure == nil else { return false }
        do {
            try saves.save(SaveCodec.encode(state))
            return true
        } catch {
            return false
        }
    }

    /// セーブデータを消し、`seed` で新しい一局を始める。できたら `true`。
    ///
    /// 消せなければ前の一局をそのまま続ける。読めなかったセーブデータもここで消えるので、
    /// 以後はまた保存できる。
    @discardableResult
    public func restart(seed: UInt64) -> Bool {
        do {
            try saves.erase()
        } catch {
            return false
        }
        state = GameState(seed: seed, tuning: tuning)
        loadFailure = nil
        return true
    }
}
