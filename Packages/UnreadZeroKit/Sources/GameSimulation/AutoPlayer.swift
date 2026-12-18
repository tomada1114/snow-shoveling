import GameCore

/// 決まった手順で遊ぶ自動プレイヤー。人が遊ぶ前に、進む速さと経済の釣り合いを数字で見る。
///
/// 画面も指も使わず、ルールに `Command` を送って時間を進めるだけ。同じ種からは同じ結果になる。
public struct AutoPlayer: Sendable {
    /// 一局の結果。
    public struct Report: Equatable, Sendable {
        /// 送った操作の数。
        public var commandCount = 0
        /// 消した通数。
        public var mailsCleared = 0
        /// 終わったときの空き容量。
        public var freeSpaceKB = 0
        /// かかった時間（遊んだ時間）。
        public var playTime: Duration = .zero
    }

    public var tuning: Tuning
    /// 1 秒に払う行数。
    public var swipesPerSecond: Double

    public init(tuning: Tuning = .starting, swipesPerSecond: Double = 3) {
        self.tuning = tuning
        self.swipesPerSecond = swipesPerSecond
    }

    /// いちばん上の行を払い続け、`inboxIndex` 番の受信箱が空になるまで遊ぶ。
    public func play(_ state: inout GameState, untilInboxIsEmpty inboxIndex: Int) -> Report {
        var report = Report()
        let startRemaining = state.totalRemaining
        let startTime = state.playTime
        let interval = Duration.seconds(1 / swipesPerSecond)
        while !state.isCompleted, state.inboxIndex <= inboxIndex, let row = state.rows.first {
            _ = state.advance(by: interval)
            _ = state.apply(.swipe(rowID: row.id), tuning: tuning)
            report.commandCount += 1
        }
        report.mailsCleared = startRemaining - state.totalRemaining
        report.freeSpaceKB = state.freeSpaceKB
        report.playTime = state.playTime - startTime
        return report
    }
}
