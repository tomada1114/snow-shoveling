/// 調整する値を一か所に集めたもの。ルールも描画も、数値はここからだけ読む。
///
/// どの値も調整前の出発値で、意味と由来は `docs/product/game-design.md` にある。
/// 値を変えたら、同じ変更でその文書の表も直す。
public struct Tuning: Equatable, Sendable {
    public var feel: Feel
    public var economy: Economy
    public var board: Board
    /// 小さい順に空にする受信箱。
    public var inboxes: [Inbox]

    public init(feel: Feel, economy: Economy, board: Board, inboxes: [Inbox]) {
        self.feel = feel
        self.economy = economy
        self.board = board
        self.inboxes = inboxes
    }

    /// 設計案の出発値。
    public static let starting = Tuning(
        feel: Feel(),
        economy: Economy(),
        board: Board(),
        inboxes: [
            Inbox(mailCount: 1_000),
            Inbox(mailCount: 49_000),
            Inbox(mailCount: 1_950_000),
            Inbox(mailCount: 48_000_000),
            Inbox(mailCount: 950_000_000),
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
        /// 長押しで選択が 1 行広がるのにかかる時間。
        public var holdSpreadInterval: Duration = .milliseconds(40)
        /// 一掃が発動する引っ張り量（pt）。
        public var sweepPullThreshold = 80.0
        /// 流し消しで流れる速さの上限。
        public var flingMaxRowsPerSecond = 40.0
        /// 数字が回って増える時間。
        public var counterRollDuration: Duration = .milliseconds(300)
        /// 一度にこの行数以上消えたら、振動を一段強くする。
        public var hapticMediumBatchSize = 10

        public init() {}
    }

    /// 空き容量（通貨）の稼ぎ。
    public struct Economy: Equatable, Sendable {
        /// 1 通消すと貯まる空き容量。
        public var kilobytesPerMail = 1
        /// 添付つきは空き容量がこの倍になる。
        public var attachmentMultiplier = 5
        /// 流れてくる行のうち添付つきの割合。設計に値が無いので仮に置いた。
        public var attachmentShare = 0.15

        public init() {}
    }

    /// 一覧の大きさ。
    public struct Board: Equatable, Sendable {
        /// 行の高さ（pt）。指で狙える下限が 56。
        public var rowHeight = 56.0
        /// ルールが同時に持つ行数。画面に入る約 11 行より多くし、詰まる行を先に用意する。
        public var rowCapacity = 14

        public init() {}
    }

    public struct Inbox: Equatable, Sendable {
        /// 最初に入っている未読の通数。
        public var mailCount: Int

        public init(mailCount: Int) {
            self.mailCount = mailCount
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
