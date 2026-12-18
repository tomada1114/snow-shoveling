/// 振動の強さ。どのイベントでどれを鳴らすかはルール側で決め、鳴らすのは App が受け持つ。
public enum FeedbackCue: Equatable, Sendable {
    /// 1 行消えた。
    case light
    /// まとめて消えた。
    case medium
    /// 受信箱が 0 件になった。
    case heavy

    /// 1 回の操作で起きたイベントから、鳴らす振動を 1 つだけ選ぶ。何も消えていなければ `nil`。
    public static func cue(for events: [GameEvent], feel: Tuning.Feel) -> FeedbackCue? {
        var clearedRows = 0
        for event in events {
            switch event {
            case .inboxEmptied, .gameCompleted:
                return .heavy
            case .rowCleared:
                clearedRows += 1
            case .rowAppeared, .inboxOpened:
                break
            }
        }
        if clearedRows == 0 {
            return nil
        }
        return clearedRows >= feel.hapticMediumBatchSize ? .medium : .light
    }
}
