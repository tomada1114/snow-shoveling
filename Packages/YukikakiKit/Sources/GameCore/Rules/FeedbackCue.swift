/// 振動の強さ。どのイベントでどれを鳴らすかはルール側で決め、鳴らすのは App が受け持つ。
public enum FeedbackCue: Equatable, Sendable {
    /// 1 行か、数行が消えた。
    case light
    /// まとめて消えた。買い物、金のメール、ゴミ箱、区切りもここ。
    case medium
    /// 受信箱が 0 件になった。
    case heavy

    /// 1 回の操作で起きたイベントから、鳴らす振動を 1 つだけ選ぶ。何も起きていなければ `nil`。
    public static func cue(for events: [GameEvent], feel: Tuning.Feel) -> FeedbackCue? {
        SoundCue.cue(for: events, feel: feel).map(FeedbackCue.init)
    }

    /// 音の合図と同じ出来事を、振動の 3 段階にする。
    private init(_ sound: SoundCue) {
        self = switch sound {
        case .row, .batch(.small): .light
        case .batch, .purchase, .gold, .trash, .milestone: .medium
        case .inboxZero, .completed: .heavy
        }
    }
}
