/// 音の合図。1 回の操作につき 1 つだけで、一番大きい出来事が勝つ。
///
/// case は小さい順に並べてある。
public enum SoundCue: Comparable, Hashable, Sendable {
    /// まとめ消しの大きさ。
    public enum BatchSize: Comparable, Hashable, Sendable {
        /// `Tuning.Feel.hapticMediumBatchSize` 行に届かない。
        case small
        case medium
        /// `Tuning.Feel.soundLargeBatchSize` 行以上。
        case large
    }

    case row
    case batch(BatchSize)
    case purchase
    case gold
    case trash
    case milestone
    case inboxZero
    case completed

    /// 1 回の操作で起きたイベントから、鳴らす音を 1 つだけ選ぶ。
    public static func cue(for events: [GameEvent], feel: Tuning.Feel) -> SoundCue? {
        events.compactMap { cue(for: $0, feel: feel) }.max()
    }

    private static func cue(for event: GameEvent, feel: Tuning.Feel) -> SoundCue? {
        switch event {
        case .rowCleared: .row
        case let .batchCleared(rowCount, _, _): .batch(size(of: rowCount, feel: feel))
        case .purchased: .purchase
        case .goldCollected: .gold
        case .trashEmptied: .trash
        case .milestoneReached: .milestone
        case .inboxEmptied: .inboxZero
        case .gameCompleted: .completed
        case .rowAppeared, .trashFilled, .perkGranted, .inboxOpened: nil
        }
    }

    private static func size(of rowCount: Int, feel: Tuning.Feel) -> BatchSize {
        if rowCount >= feel.soundLargeBatchSize {
            return .large
        }
        return rowCount >= feel.hapticMediumBatchSize ? .medium : .small
    }
}

/// 速く続く合図を、短い窓に 1 つにまとめる。窓の中では、前より大きい合図だけが通る。
public struct CueThrottle: Equatable, Sendable {
    private struct Played: Equatable {
        var cue: SoundCue
        var time: Duration
    }

    private var last: Played?

    public init() {}

    /// `time` に来た合図を鳴らすなら `true`。
    public mutating func admits(_ cue: SoundCue, at time: Duration, window: Duration) -> Bool {
        if let last, time - last.time < window, cue <= last.cue {
            return false
        }
        last = Played(cue: cue, time: time)
        return true
    }
}
