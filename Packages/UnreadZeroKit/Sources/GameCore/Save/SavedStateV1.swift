/// 版 1 のセーブデータの形。前のビルドが書いた形の写しなので、直さない。
struct SavedStateV1: Decodable {
    struct SavedRow: Decodable {
        var id: Int
        var kind: MailKind
        var mailCount: Int
    }

    var inboxIndex: Int
    var inboxRemaining: Int
    var totalRemaining: Int
    var freeSpaceKB: Int
    var rows: [SavedRow]
    var playTime: Duration
    var generator: SeededGenerator
    var nextRowID: Int
}
