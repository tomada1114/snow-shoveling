/// 指 1 本の動きを、どの操作として読むか。
public enum DragIntent: Equatable, Sendable {
    /// まだ決まらない。
    case undecided
    /// 横に払っている。
    case swipe
    /// 縦になぞって選んでいる。
    case trace
}

/// 「払う」と「なぞる」の読み分け。一度決まったら、指を離すまで変えないのは呼ぶ側の役目。
public enum DragGesture {
    /// 始点からの移動量で決める。先に大きく動いた向きが勝ち、同じなら払う。
    ///
    /// なぞるを持っていない間の縦の動きは決まらないままで、あとから横に動けば払える。
    public static func intent(
        horizontal: Double, vertical: Double, canTrace: Bool, feel: Tuning.Feel,
    ) -> DragIntent {
        let across = abs(horizontal)
        let along = abs(vertical)
        guard max(across, along) >= feel.gestureDecisionDistance else { return .undecided }
        if across >= along {
            return .swipe
        }
        return canTrace ? .trace : .undecided
    }
}
