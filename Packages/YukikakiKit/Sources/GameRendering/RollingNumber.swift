/// 回って変わる数字。表示中の値から行き先へ、決まった時間で動く。
///
/// 途中で行き先が変わったら、今の表示から向かい直す。積み上げないので、行き過ぎも戻りもしない。
public struct RollingNumber: Equatable, Sendable {
    private var start: Int
    private var target: Int
    private var elapsed = 0.0
    private var duration = 0.0

    public init(_ value: Int) {
        start = value
        target = value
    }

    /// 今表示する値。
    public var value: Int {
        guard elapsed < duration else { return target }
        return start + Int(Double(target - start) * elapsed / duration)
    }

    /// 今の表示から `newTarget` へ、`seconds` 秒かけて向かう。
    public mutating func roll(to newTarget: Int, seconds: Double) {
        guard newTarget != target else { return }
        start = value
        target = newTarget
        elapsed = 0
        duration = seconds
    }

    /// 時間を進める。
    public mutating func advance(by seconds: Double) {
        elapsed = min(elapsed + max(seconds, 0), duration)
    }
}
