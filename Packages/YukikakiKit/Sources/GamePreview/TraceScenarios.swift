import Foundation
import GameCore
import GameRendering

/// まとめて消す操作（巻き込み、なぞる、自動送り）の検査。
extension Scenario {
    /// 巻き込みを持って払うと、上下の行も順にずれて飛ぶ。
    static let swipeBlast = Scenario(name: "swipe-blast") { outputDirectory in
        let stage = try Stage(
            name: "swipe-blast", outputDirectory: outputDirectory, tuning: .plain(),
            owning: [.swipeBlast, .swipeBlast],
        )
        let scene = stage.scene
        let survivors = scene.displayedRowIDs.filter { !(2 ... 6).contains($0) }
        stage.advance()

        stage.swipeRow(at: 4)
        try stage.expect(
            stage.store.state.totalRemaining == 1_000_000_000 - 5, "five rows are cleared",
        )
        try stage.expect(scene.exitingRowCount == 5, "five rows are flying out")
        try stage.expect(scene.bannerText == "まとめ消し ×5", "the batch is named")
        stage.advance(frames: 4)
        try stage.capture("exiting")
        stage.advance(frames: 40)
        try stage.capture("settled")
        try stage.expect(scene.exitingRowCount == 0, "the flown rows are gone")
        try stage.expect(
            Array(scene.displayedRowIDs.prefix(survivors.count)) == survivors,
            "the other rows closed the gap",
        )
    }

    /// 縦になぞると通った行が選ばれ、離すとまとめて飛ぶ。
    static let traceRows = Scenario(name: "trace-rows") { outputDirectory in
        let stage = try Stage(
            name: "trace-rows", outputDirectory: outputDirectory, tuning: .plain(),
            owning: [.trace],
        )
        let scene = stage.scene
        let layout = scene.layout
        let ids = scene.displayedRowIDs
        let probe = CGPoint(x: 6, y: layout.rowCenter(at: 5).y)
        stage.advance()

        scene.pointerDown(at: layout.rowCenter(at: 9))
        stage.advance()
        try stage.expect(
            stage.render(), at: CGPoint(x: 6, y: layout.rowCenter(at: 9).y),
            is: Theme.rowTouched, "the touched row changes color at once",
        )
        try stage.expect(stage.render(), at: probe, is: Theme.row, "a row not reached yet")
        // 1 フレームで何行も飛び越える速さで、0 番まで上げて 3 番まで戻す。
        for index in [7, 4, 0, 3] {
            scene.pointerMoved(to: layout.rowCenter(at: index))
            stage.advance()
        }
        try stage.expect(
            scene.selectedRowIDs == Array(ids[0 ... 9].reversed()),
            "every row on the path is selected once, and stays selected",
        )
        try stage.expect(scene.bannerText == "×10", "the count is shown while selecting")
        try stage.expect(
            stage.capture("selecting"), at: probe, is: Theme.rowSelected, "a selected row",
        )
        try stage.expect(
            stage.store.state.totalRemaining == 1_000_000_000,
            "nothing is cleared before release",
        )

        scene.pointerUp(at: layout.rowCenter(at: 3))
        try stage.expect(
            stage.store.state.totalRemaining == 999_999_990, "ten rows are cleared on release",
        )
        try stage.expect(scene.bannerText == "まとめ消し ×10 +10 KB", "the gain is shown")
        stage.advance(frames: 2)
        try stage.capture("holding")
        stage.advance(frames: 8)
        try stage.capture("exiting")
        try stage.expect(scene.exitingRowCount > 0, "rows are still flying out")
        stage.advance(frames: 20)
        try stage.expect(
            stage.capture("settled"), at: probe, is: Theme.row, "unselected rows filled the list",
        )
        try stage.expect(scene.exitingRowCount == 0, "the flown rows are gone")
        try stage.expect(scene.displayedRowIDs.first == ids[10], "the next row is on top")
        try stage.expect(
            scene.rowPosition(for: ids[10]) == layout.rowCenter(at: 0), "the gap closed",
        )
    }

    /// なぞっている途中で指が取り上げられたら、何も消えずに選択が解ける。解放前の縦の動きも
    /// 何も消さない。
    static let traceCancel = Scenario(name: "trace-cancel") { outputDirectory in
        for upgrades in [[Upgrade.trace], []] {
            let stage = try Stage(
                name: "trace-cancel", outputDirectory: outputDirectory, tuning: .plain(),
                owning: upgrades,
            )
            let scene = stage.scene
            let layout = scene.layout
            let before = scene.displayedRowIDs
            stage.advance()
            stage.drag(from: layout.rowCenter(at: 6), to: layout.rowCenter(at: 2))
            let isOwned = !upgrades.isEmpty
            try stage.expect(
                scene.selectedRowIDs.count == (isOwned ? 5 : 0),
                "only an unlocked trace selects",
            )
            if isOwned {
                scene.pointerCancelled()
            } else {
                scene.pointerUp(at: layout.rowCenter(at: 2))
            }
            stage.advance(frames: 20)
            try stage.expect(scene.selectedRowIDs.isEmpty, "the selection is released")
            try stage.expect(scene.bannerText == nil, "the count is gone")
            try stage.expect(scene.displayedRowIDs == before, "the list is unchanged")
            try stage.expect(
                stage.store.state.totalRemaining == 1_000_000_000, "nothing is cleared",
            )
            try stage.expect(
                stage.capture(isOwned ? "cancelled" : "locked"),
                at: CGPoint(x: 6, y: layout.rowCenter(at: 4).y), is: Theme.row, "a row at rest",
            )
        }
    }

    /// なぞる指を端で止めると一覧が流れ、離すと「段の速さ × 止めた時間」の行も一緒に消える。
    static let traceAutoFeed = Scenario(name: "trace-auto-feed") { outputDirectory in
        for (label, start, end) in [("bottom", 3, 9), ("top", 6, 0)] {
            let stage = try Stage(
                name: "trace-auto-feed-\(label)", outputDirectory: outputDirectory,
                owning: [.trace, .autoFeed, .autoFeed],
            )
            let scene = stage.scene
            let layout = scene.layout
            let edge = CGPoint(
                x: layout.size.width / 2,
                y: label == "bottom" ? layout.listBottom + 20 : layout.listTop - 20,
            )
            let untouched = stage.store.state
            stage.advance()
            stage.drag(from: layout.rowCenter(at: start), to: layout.rowCenter(at: end))
            scene.pointerMoved(to: edge)
            let boardCount = scene.selectedRowIDs.count
            stage.advance(frames: 31)
            try stage.capture("feeding")
            stage.advance(frames: 59)
            // 段 2 は毎秒 9 行。90 フレーム（1.5 秒）で 13 行。
            try stage.expect(scene.fedRowCount == 13, "the list has flowed for 1.5 s")
            try stage.expect(scene.bannerText == "×\(boardCount + 13)", "fed rows are counted")
            let frame = try stage.capture("fed")
            let upcoming = stage.store.state.upcomingRows(
                count: 13, tuning: stage.store.tuning,
            )
            // 指の所には、最後に流れてきた行がいる。
            let anchor = label == "bottom" ? Int(layout.rowPosition(atHeight: edge.y).rounded()) : 0
            let drift = 0.5 * layout.rowHeight * (label == "bottom" ? 1 : -1)
            var icon = scene.iconPoint(at: anchor)
            icon.y += drift
            if let last = upcoming.last, last.kind != .gold {
                try stage.expect(
                    frame, at: icon, is: Theme.icon(for: last.kind),
                    "the fed row looks like the row that will be cleared",
                )
            }
            scene.pointerUp(at: edge)
            try stage.expect(
                scene.bannerText?.hasPrefix("まとめ消し ×\(boardCount + 13)") == true,
                "board rows and fed rows leave as one batch",
            )
            let state = stage.store.state
            try stage.expect(
                state.clearedMailCount == untouched.clearedMailCount + boardCount + 13,
                "the cleared rows match what was shown",
            )
            stage.advance(frames: 40)
            try stage.capture("settled")
            try stage.expect(scene.exitingRowCount == 0, "the flown rows are gone")
            for (index, id) in scene.displayedRowIDs.enumerated() {
                try stage.expect(
                    scene.rowPosition(for: id) == layout.rowCenter(at: index),
                    "row \(index) is back in place",
                )
            }
        }
    }
}
