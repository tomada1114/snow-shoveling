enum SaveFixture {
    /// 版 1 のビルドが書いたセーブデータ。書き換えない（`SaveCodecTests` を参照）。
    static let version1 = """
    {"state":{"freeSpaceKB":5,"generator":{"state":15755400384260043839},"inboxIndex":0,\
    "inboxRemaining":2,"nextRowID":3,"playTime":[0,1500000000000000000],\
    "rows":[{"id":1,"kind":"plain","mailCount":1},{"id":2,"kind":"attachment","mailCount":1}],\
    "totalRemaining":5},"version":1}
    """
}
