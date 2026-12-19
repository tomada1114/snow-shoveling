import Foundation
import GameCore
import GameRendering

/// 区切りと、受信箱が空になった瞬間の検査。小さい受信箱の世界で遊ぶ。
extension Scenario {
    private static let smallInboxes = [
        Tuning.Inbox(mailCount: 4, milestones: [0.5, 1]), Tuning.Inbox(mailCount: 60),
    ]

    /// 4 通のうち `count` 通を払う。
    @MainActor
    private static func smallStage(
        _ name: String, _ outputDirectory: URL, clearing count: Int,
    ) throws -> Stage {
        let stage = try Stage(
            name: name, outputDirectory: outputDirectory, tuning: .plain(inboxes: smallInboxes),
        )
        stage.advance()
        for _ in 0 ..< count {
            stage.swipeRow(at: 0)
            stage.advance(frames: 12)
        }
        return stage
    }

    /// 最後の 1 行を払うと、空の画面を保ってから次の受信箱が出る。
    static let inboxZero = Scenario(name: "inbox-zero") { outputDirectory in
        let stage = try smallStage("inbox-zero", outputDirectory, clearing: 3)
        let scene = stage.scene
        var ready = 0
        var isSettled = false
        scene.onPerksReady = { _ in
            ready += 1
            let first = stage.store.state.rows[0].id
            isSettled = scene.rowPosition(for: first) == scene.layout.rowCenter(at: 0)
        }
        try stage.capture("last-row")
        stage.swipeRow(at: 0)
        try stage.expect(
            stage.store.state.inboxIndex == 1,
            "the state is already in the next inbox",
        )
        try stage.expect(scene.displayedRowIDs.isEmpty, "but no row of it is shown")
        try stage.expect(scene.isShowingEmptyInbox, "the empty screen is shown at once")
        stage.advance(frames: 24)
        let empty = try stage.capture("empty")
        for index in 0 ..< 9 {
            let point = CGPoint(x: 6, y: scene.layout.rowCenter(at: index).y)
            try stage.expect(empty, at: point, is: Theme.emptyInbox, "nothing is drawn")
        }
        try stage.expect(scene.headerTexts[1] == "0", "the inbox reads zero")
        stage.advance(frames: 60)
        try stage.expect(scene.isShowingEmptyInbox, "the empty screen is held")
        try stage.expect(ready == 0, "perks wait for the moment to pass")
        stage.advance(frames: 40)
        try stage.capture("next-inbox")
        try stage.expect(!scene.isShowingEmptyInbox, "the hold ends by itself")
        try stage.expect(
            scene.displayedRowIDs == stage.store.state.rows.map(\.id), "the next inbox is shown",
        )
        try stage.expect(ready == 1, "perks may be shown now")
        try stage.expect(isSettled, "the new rows have settled behind the perks")
    }

    /// 空の画面に触れると、その触れでは何も消えずに次の受信箱が出る。
    static let inboxZeroSkip = Scenario(name: "inbox-zero-skip") { outputDirectory in
        let stage = try smallStage("inbox-zero-skip", outputDirectory, clearing: 4)
        let scene = stage.scene
        try stage.expect(scene.isShowingEmptyInbox, "the empty screen is held")
        let remaining = stage.store.state.totalRemaining
        stage.swipeRow(at: 0)
        try stage.expect(
            stage.store.state.totalRemaining == remaining, "the skipping touch clears nothing",
        )
        try stage.expect(
            scene.displayedRowIDs == stage.store.state.rows.map(\.id), "the next inbox is shown",
        )
        stage.advance(frames: 12)
        try stage.capture("skipped")
        stage.swipeRow(at: 0)
        try stage.expect(
            stage.store.state.totalRemaining == remaining - 1, "the next swipe clears as usual",
        )
    }

    /// 半分で帯が出る。出ている間も払え、終わると特典を見せてよいと知らせる。
    static let milestoneHalf = Scenario(name: "milestone-half") { outputDirectory in
        let stage = try smallStage("milestone-half", outputDirectory, clearing: 1)
        let scene = stage.scene
        var offers: [[Perk]] = []
        scene.onPerksReady = { _ in offers.append(stage.store.state.perkOffer) }
        stage.swipeRow(at: 0)
        stage.advance(frames: 50)
        try stage.expect(scene.isShowingMilestone, "the band is shown")
        try stage.expect(offers.isEmpty, "perks wait for the band")
        try stage.capture("band")
        stage.swipeRow(at: 0)
        try stage.expect(stage.store.state.inboxRemaining == 1, "swiping works under the band")
        stage.advance(frames: 60)
        try stage.expect(!scene.isShowingMilestone, "the band is gone")
        try stage.expect(offers.count == 1 && offers[0].count == 3, "three perks, announced once")
    }
}
