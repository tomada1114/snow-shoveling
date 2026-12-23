/// 直近の稼ぎと手の速さ。遊んだ時間だけで測り、時計は読まない。
struct RateMeter: Codable, Equatable {
    private struct Sample: Codable, Equatable {
        var time: Duration
        var earnedKB: Int
        var handRows: Int
    }

    private var samples: [Sample] = []

    /// `time` に起きた稼ぎを足し、窓から外れた分を捨てる。
    mutating func record(earnedKB: Int, handRows: Int, at time: Duration, window: Duration) {
        samples.removeAll { time - $0.time >= window }
        samples.append(Sample(time: time, earnedKB: earnedKB, handRows: handRows))
    }

    func earnedKBPerSecond(at time: Duration, window: Duration) -> Double {
        perSecond(at: time, window: window, amount: \.earnedKB)
    }

    func handRowsPerSecond(at time: Duration, window: Duration) -> Double {
        perSecond(at: time, window: window, amount: \.handRows)
    }

    private func perSecond(
        at time: Duration, window: Duration, amount: (Sample) -> Int,
    ) -> Double {
        guard window > .zero else { return 0 }
        let total = samples.reduce(0) { sum, sample in
            time - sample.time < window ? sum + amount(sample) : sum
        }
        return Double(total) / window.seconds
    }
}
