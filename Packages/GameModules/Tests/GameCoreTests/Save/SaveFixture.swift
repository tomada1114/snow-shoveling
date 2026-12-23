enum SaveFixture {
    /// 版 1 のビルドが書いたセーブデータ。書き換えない（`SaveCodecTests` を参照）。
    static let version1 = """
    {"state":{"freeSpaceKB":5,"generator":{"state":15755400384260043839},"inboxIndex":0,\
    "inboxRemaining":2,"nextRowID":3,"playTime":[0,1500000000000000000],\
    "rows":[{"id":1,"kind":"plain","mailCount":1},{"id":2,"kind":"attachment","mailCount":1}],\
    "totalRemaining":5},"version":1}
    """

    /// 版 2 のビルドが書いたセーブデータから、計測と行の一部を抜いて短くした物。書き換えない。
    static let version2 = """
    {"state":{"clearedMailCount":624,"freeSpaceKB":984,\
    "generator":{"state":1540406429438732549},"inboxIndex":0,"inboxRemaining":498,\
    "largestBatchMailCount":16,"levels":{"auto-feed":2,"trace":1,"trash-can":1},\
    "nextRowID":638,"pendingGoldRows":0,\
    "perkOffer":["lookahead","gold-rain","generous-trash"],"perks":[],\
    "playTime":[0,11700000000000000000],"rateMeter":{"samples":[\
    {"earnedKB":24,"handRows":16,"time":[0,11100000000000000000]},\
    {"earnedKB":26,"handRows":16,"time":[0,11700000000000000000]}]},\
    "rows":[{"id":617,"isNew":false,"kind":"plain","mailCount":1},\
    {"id":618,"isNew":true,"kind":"plain","mailCount":1},\
    {"id":631,"isNew":false,"kind":"attachment","mailCount":1}],\
    "stoppedSenders":[{"inboxIndex":0,"number":1}],"totalRemaining":999999498,\
    "trashKB":90},"version":2}
    """
}
