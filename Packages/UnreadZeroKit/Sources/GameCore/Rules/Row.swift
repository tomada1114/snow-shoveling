/// 一覧の 1 行。道具が進むと、1 行が複数の通数を表す。
public struct Row: Identifiable, Codable, Equatable, Sendable {
    /// 一局の中で使い回さない番号。遅れて届いた操作が別の行に当たらないようにする。
    public let id: Int
    public let kind: MailKind
    /// この行が表す未読の通数。
    public let mailCount: Int

    public init(id: Int, kind: MailKind, mailCount: Int) {
        self.id = id
        self.kind = kind
        self.mailCount = mailCount
    }
}

/// メールの種類。文字ではなく色とアイコンで見分ける。
///
/// 保存データに名前が入るので、出荷後は case の名前を変えない。
public enum MailKind: String, Codable, CaseIterable, Sendable {
    /// ふつう。
    case plain
    /// 添付つき。空き容量が `Tuning.Economy.attachmentMultiplier` 倍になる。
    case attachment
}
