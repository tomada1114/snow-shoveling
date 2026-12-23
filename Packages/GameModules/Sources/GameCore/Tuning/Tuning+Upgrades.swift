/// 値段や量を「どの受信箱の稼ぎで、何秒ぶんか」で表したもの。
public struct EarningSpan: Equatable, Sendable {
    /// 基準にする受信箱（0 始まり）。強化の段なら、並び始める受信箱でもある。
    public var inboxIndex: Int
    public var seconds: Double

    public init(inboxIndex: Int, seconds: Double) {
        self.inboxIndex = inboxIndex
        self.seconds = seconds
    }
}

extension Tuning {
    /// 強化の値段と効き。値段は段ごとに 1 つずつ並べる。
    public struct Upgrades: Equatable, Sendable {
        /// 巻き込みの値段。
        public var swipeBlast = Self.spans([(0, 3.5), (0, 30), (0, 70)])
        /// なぞるの値段。
        public var trace = Self.spans([(0, 12)])
        /// 自動送りの値段。
        public var autoFeed = Self.spans([(0, 45), (0, 50), (1, 110), (2, 150), (3, 190)])
        /// ゴミ箱の値段。
        public var trashCan = Self.spans([(0, 40)])
        /// ゴミ箱の大きさの値段。
        public var trashSize = Self.spans([(0, 50), (1, 110), (2, 150), (3, 190), (4, 225)])
        /// 配信停止の値段（秒）。受信箱ごとに、差出人の順。足りない分は最後の値を使う。
        public var unsubscribeSeconds: [[Double]] = [[42, 50], [110], [150], [190], [225]]

        /// 巻き込む上下の行数。段 0 から。
        public var swipeBlastReach = [0, 1, 2, 3]
        /// 自動送りの速さ（行/秒）。段 0 から。
        public var autoFeedRowsPerSecond: [Double] = [0, 6, 9, 12, 16, 20]
        /// ゴミ箱に入る量。大きさの段 0 から。
        public var trashCapacity = Self.spans(
            [(0, 30), (0, 60), (1, 60), (2, 60), (3, 60), (4, 60)],
        )
        /// ゴミ箱を空にしたときの上乗せ。中身に対する割合。
        public var trashBonusShare = 0.5
        /// 区切りで並べる特典の数。
        public var perkOfferSize = 3

        public init() {}

        /// 段ごとの値段。
        public func prices(of upgrade: Upgrade) -> [EarningSpan] {
            switch upgrade {
            case .swipeBlast: swipeBlast
            case .trace: trace
            case .autoFeed: autoFeed
            case .trashCan: trashCan
            case .trashSize: trashSize
            }
        }

        private static func spans(_ values: [(Int, Double)]) -> [EarningSpan] {
            values.map { EarningSpan(inboxIndex: $0.0, seconds: $0.1) }
        }
    }
}
