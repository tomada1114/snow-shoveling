/// 調整する値を一か所に集めたもの。ルールも描画も、数値はここからだけ読む。
///
/// どの値も調整前の出発値で、意味と由来は `docs/product/game-design.md` にある。
/// 値を変えたら、同じ変更でその文書の表も直す。
public struct Tuning: Equatable, Sendable {
    public var feel: Feel
    public var economy: Economy
    public var upgrades: Upgrades
    public var board: Board
    /// 小さい順に空にする受信箱。
    public var inboxes: [Inbox]

    public init(
        feel: Feel, economy: Economy, upgrades: Upgrades, board: Board, inboxes: [Inbox],
    ) {
        self.feel = feel
        self.economy = economy
        self.upgrades = upgrades
        self.board = board
        self.inboxes = inboxes
    }

    /// 設計案の出発値。
    public static let starting = Tuning(
        feel: Feel(),
        economy: Economy(),
        upgrades: Upgrades(),
        board: Board(),
        inboxes: [
            Inbox(mailCount: 1_000, senderCount: 2, milestones: [0.5, 1]),
            Inbox(mailCount: 49_000, senderCount: 2, milestones: [0.5, 1]),
            Inbox(mailCount: 1_950_000, senderCount: 3, milestones: [0.5, 1]),
            Inbox(mailCount: 48_000_000, senderCount: 3, milestones: [0.5, 1]),
            Inbox(mailCount: 950_000_000, senderCount: 2, milestones: [1.0 / 3, 2.0 / 3]),
        ],
    )

    /// 全受信箱の合計。出発値ではちょうど 10 億。
    public var totalMailCount: Int {
        inboxes.reduce(0) { $0 + $1.mailCount }
    }
}

extension Tuning {
    /// 手触り。名前は設計の「手触りの出発値」の表と同じにしてある。
    public struct Feel: Equatable, Sendable {
        /// 払うかなぞるかを決める移動量（pt）。
        public var gestureDecisionDistance = 10.0
        /// 行の幅に対する割合。これ以上払ったら消える。
        public var swipeCommitDistance = 0.25
        /// 行が飛んでいく時間。
        public var rowExitDuration: Duration = .milliseconds(120)
        /// 下の行が詰まる時間。
        public var rowCollapseDuration: Duration = .milliseconds(90)
        /// まとめ消しで行が順に飛ぶ間隔（1 行あたり）。
        public var batchStagger: Duration = .milliseconds(12)
        /// `batchStagger` を足し合わせた上限。
        public var batchStaggerLimit: Duration = .milliseconds(250)
        /// 選んだ行を光らせて止める一瞬。
        public var batchHoldBeforeExit: Duration = .milliseconds(70)
        /// 自動送りが始まる、一覧の端からの範囲（行）。
        public var autoFeedEdgeRows = 1.0
        /// 長押しで選択が 1 行広がるのにかかる時間。
        public var holdSpreadInterval: Duration = .milliseconds(40)
        /// 一掃が発動する引っ張り量（pt）。
        public var sweepPullThreshold = 80.0
        /// 流し消しで流れる速さの上限。
        public var flingMaxRowsPerSecond = 40.0
        /// 数字が回って増える時間。
        public var counterRollDuration: Duration = .milliseconds(300)
        /// 「まとめ消し ×12」や「+6.2 MB」を出しておく時間。
        public var gainDisplayDuration: Duration = .milliseconds(900)
        /// 受信箱の区切りの演出の長さ。
        public var milestoneDuration: Duration = .milliseconds(1_500)
        /// 受信箱が 0 件になったとき、空の画面を保つ長さ。
        public var inboxZeroHold: Duration = .milliseconds(1_500)
        /// 一度にこの行数以上消えたら、振動と音を一段強くする。
        public var hapticMediumBatchSize = 10
        /// 一度にこの行数以上消えたら、まとめ消しの音をもう一段大きくする。
        public var soundLargeBatchSize = 30
        /// 速く続く音を 1 つにまとめる窓。
        public var cueWindow: Duration = .milliseconds(80)

        public init() {}

        /// まとめ消しの `count` 行のうち `index` 番目が、最初の行から何秒遅れて飛ぶか。
        ///
        /// 行が多いときは間隔を縮め、最後の行でも `batchStaggerLimit` に収める。
        public func exitStagger(at index: Int, of count: Int) -> Duration {
            guard count > 1 else { return .zero }
            return min(batchStagger, batchStaggerLimit / (count - 1)) * index
        }
    }

    /// 空き容量（通貨）の稼ぎ。
    public struct Economy: Equatable, Sendable {
        /// 1 通消すと貯まる空き容量。
        public var kilobytesPerMail = 1
        /// 添付つきは空き容量がこの倍になる。
        public var attachmentMultiplier = 5
        /// 特典「重い添付」を持っているときの、添付つきの倍率。
        public var heavyAttachmentMultiplier = 15
        /// 流れてくる行のうち添付つきの割合。
        public var attachmentShare = 0.15
        /// 流れてくる行のうち金のメールの割合。
        public var goldShare = 1.0 / 300
        /// 特典「金の雨」を持っているとき、`goldShare` にかける倍率。
        public var goldRainMultiplier = 3.0
        /// 金のメールを払うと、直近の稼ぎのこの時間ぶんが入る。
        public var goldPayoutDuration: Duration = .seconds(30)
        /// 「直近の稼ぎ」と「手の速さ」を測る窓。
        public var rateWindow: Duration = .seconds(10)
        /// 受信箱 1 つの差出人が全員届いているときの新着の割合。件数で等分する。
        public var newMailSharePerInbox = 0.4
        /// 差出人を止めずに進んだときの、新着の割合の上限。
        public var newMailShareLimit = 0.7
        /// 受信箱ごとの想定の稼ぎ（KB/秒）。値段とゴミ箱の大きさは、これに秒数をかけて決まる。
        ///
        /// 受信箱 1 は、毎秒 3 行に添付つき（平均 1.6 倍）とゴミ箱の上乗せ（約 1.5 倍）を含む。
        public var expectedKilobytesPerSecond: [Double] = [7, 50, 900, 18_000, 350_000]

        public init() {}

        /// 「どの受信箱の稼ぎで何秒ぶんか」を空き容量に直す。遊んでいる最中の稼ぎでは変わらない。
        public func kilobytes(for span: EarningSpan) -> Int {
            Int((expectedKilobytesPerSecond[clamped: span.inboxIndex] * span.seconds).rounded())
        }
    }

    /// 一覧の大きさ。
    public struct Board: Equatable, Sendable {
        /// 行の高さ（pt）。指で狙える下限が 56。
        public var rowHeight = 56.0
        /// ルールが同時に持つ行数。画面に入る約 10 行より多くし、詰まる行を先に用意する。
        public var rowCapacity = 14

        public init() {}
    }

    public struct Inbox: Equatable, Sendable {
        /// 最初に入っている未読の通数。
        public var mailCount: Int
        /// この受信箱で届き始める差出人の数。
        public var senderCount: Int
        /// 区切り。最初の通数のうち、消した割合で書く。
        public var milestones: [Double]

        public init(mailCount: Int, senderCount: Int = 0, milestones: [Double] = []) {
            self.mailCount = mailCount
            self.senderCount = senderCount
            self.milestones = milestones
        }
    }
}

extension Duration {
    /// 秒数。描画の時間指定（`TimeInterval`）に渡すためのもの。
    public var seconds: Double {
        let parts = components
        return Double(parts.seconds) + Double(parts.attoseconds) / 1e18
    }
}
