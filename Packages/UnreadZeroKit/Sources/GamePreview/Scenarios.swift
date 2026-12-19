import Foundation
import GameCore
import GameRendering

/// 操作列を再生して、状態・ノード・画素を照らし合わせる検査。
///
/// 新しい操作や演出を足したら、ここにシナリオを足す。名前は `GamePreview scenario <名前>` で使う。
@MainActor
struct Scenario {
    let name: String
    let run: @MainActor (_ outputDirectory: URL) throws -> Void

    static let all: [Scenario] = [
        swipeRow, shortSwipeReturns, swipeBlast, traceRows, traceCancel, traceAutoFeed,
        shopButton, trashFillEmpty, newMail, goldMail, counterRoll, swipeHint,
        inboxZero, inboxZeroSkip, milestoneHalf, layoutSizes,
    ]

    /// 行を幅の 25% 以上払うと消え、下の行が詰まる。
    static let swipeRow = Scenario(name: "swipe-row") { outputDirectory in
        let stage = try Stage(
            name: "swipe-row", outputDirectory: outputDirectory, tuning: .plain(),
        )
        let scene = stage.scene
        let rowCenter = scene.layout.rowCenter(at: 0)
        // 行の左端近く。行が右へ動くと、ここに地の色が見える。
        let probe = CGPoint(x: 6, y: rowCenter.y)
        let first = scene.displayedRowIDs[0]
        let second = scene.displayedRowIDs[1]

        stage.advance()
        try stage.expect(stage.capture("start"), at: probe, is: Theme.row, "row at rest")

        scene.pointerDown(at: rowCenter)
        for step in 1 ... 6 {
            scene.pointerMoved(to: CGPoint(x: rowCenter.x + CGFloat(step) * 20, y: rowCenter.y))
            stage.advance()
        }
        try stage.expect(
            scene.rowPosition(for: first)?.x == rowCenter.x + 120,
            "the row follows the finger",
        )
        try stage.expect(
            stage.capture("dragging"),
            at: probe,
            is: Theme.listBackground,
            "row dragged aside",
        )
        try stage.expect(
            stage.store.state.totalRemaining == 1_000_000_000,
            "nothing is cleared before release",
        )

        scene.pointerUp(at: CGPoint(x: rowCenter.x + 120, y: rowCenter.y))
        try stage.expect(
            stage.store.state.totalRemaining == 999_999_999,
            "the total drops on release",
        )
        try stage.expect(stage.store.state.freeSpaceKB > 0, "free space is earned on release")
        stage.advance(frames: 3)
        try stage.expect(scene.exitingRowCount == 1, "the row is flying out")
        try stage.capture("exiting")

        stage.advance(frames: 30)
        let settled = try stage.capture("settled")
        try stage.expect(scene.exitingRowCount == 0, "the flown row is gone")
        try stage.expect(scene.displayedRowIDs.first == second, "the next row is on top")
        try stage.expect(scene.rowPosition(for: second) == rowCenter, "the next row closed the gap")
        try stage.expect(
            scene.displayedRowIDs.count == stage.store.tuning.board.rowCapacity,
            "the list is full again",
        )
        try stage.expect(settled, at: probe, is: Theme.row, "row at rest after the gap closed")
    }

    /// 25% に届かずに離すと、何も消えずに行が戻る。
    static let shortSwipeReturns = Scenario(name: "short-swipe-returns") { outputDirectory in
        let stage = try Stage(name: "short-swipe-returns", outputDirectory: outputDirectory)
        let scene = stage.scene
        let rowCenter = scene.layout.rowCenter(at: 2)
        let target = scene.displayedRowIDs[2]
        let before = stage.store.state
        stage.advance()

        scene.pointerDown(at: rowCenter)
        scene.pointerMoved(to: CGPoint(x: rowCenter.x - 60, y: rowCenter.y))
        stage.advance()
        try stage.capture("dragging")
        scene.pointerUp(at: CGPoint(x: rowCenter.x - 60, y: rowCenter.y))
        stage.advance(frames: 30)

        try stage.capture("returned")
        var after = stage.store.state
        // 遊んだ時間だけは進む。それ以外が同じかを見るため、同じだけ進めた元の状態と比べる。
        var expected = before
        _ = expected.advance(by: after.playTime - before.playTime)
        _ = after.advance(by: .zero)
        try stage.expect(after == expected, "a short swipe changes nothing but play time")
        try stage.expect(scene.rowPosition(for: target) == rowCenter, "the row returned")
        try stage.expect(scene.exitingRowCount == 0, "no row is flying out")
    }

    /// 小さい端末から大きい端末まで、見出しとバーが画面に収まり、数字や札が重ならない。
    static let layoutSizes = Scenario(name: "layout-sizes") { outputDirectory in
        let sizes = [
            (CGSize(width: 375, height: 667), SafeArea(top: 20, bottom: 0)),
            (CGSize(width: 390, height: 844), SafeArea(top: 59, bottom: 34)),
            (CGSize(width: 440, height: 956), SafeArea(top: 62, bottom: 34)),
        ]
        for (size, safeArea) in sizes {
            let stage = try Stage(
                name: "layout-\(Int(size.width))x\(Int(size.height))",
                outputDirectory: outputDirectory,
                size: size,
                safeArea: safeArea,
                tuning: .wideNumbers,
                owning: [.trace, .trashCan],
            )
            stage.advance()
            let frame = try stage.capture("still")
            let layout = stage.scene.layout
            let screen = CGRect(origin: .zero, size: size)
            try stage.expect(screen.contains(stage.scene.badgeFrame), "the badge fits on screen")
            try stage.expect(
                stage.scene.badgeFrame.maxY <= size.height - safeArea.top,
                "the badge clears the safe area",
            )
            try stage.expect(
                layout.rowCenter(at: 0).y + layout.rowHeight / 2 == layout.listTop,
                "rows start under the header",
            )
            let badgeEdge = CGPoint(
                x: stage.scene.badgeFrame.minX + 3,
                y: stage.scene.badgeFrame.midY,
            )
            try stage.expect(frame, at: badgeEdge, is: Theme.badge, "the badge is drawn")
            let icon = stage.scene.iconPoint(at: 0)
            let outside = CGPoint(x: icon.x - 16, y: icon.y)
            let inside = CGPoint(x: icon.x - 12, y: icon.y)
            try stage.expect(frame, at: outside, is: Theme.row, "rows keep the left margin")
            try stage.expect(
                frame.color(at: inside) != frame.color(at: outside), "the icon starts after it",
            )
            try checkBar(stage, frame: frame, screen: screen)
            try checkWidestText(stage, screen: screen)
        }
    }

    /// バーがセーフエリアの上に収まり、2 つのボタンが重ならない。
    private static func checkBar(_ stage: Stage, frame: Frame, screen: CGRect) throws {
        let layout = stage.scene.layout
        try stage.expect(screen.contains(layout.footerFrame), "the bar fits on screen")
        try stage.expect(
            layout.footerFrame.minY == layout.safeArea.bottom, "the bar clears the home indicator",
        )
        try stage.expect(
            !layout.shopButtonFrame.intersects(layout.trashFrame), "the buttons do not overlap",
        )
        let gap = CGPoint(x: layout.size.width / 2, y: layout.footerFrame.midY)
        try stage.expect(frame, at: gap, is: Theme.header, "the bar covers the rows")
    }

    /// 残りが 10 億、空き容量が TB でも、見出しの数字と札が重ならず画面に収まる。
    private static func checkWidestText(_ stage: Stage, screen: CGRect) throws {
        let scene = stage.scene
        stage.drag(from: scene.layout.rowCenter(at: 5), to: scene.layout.rowCenter(at: 0))
        scene.pointerUp(at: scene.layout.rowCenter(at: 0))
        stage.advance(frames: 30)
        try stage.capture("widest")
        try stage.expect(scene.headerTexts[3].hasSuffix("TB"), "free space reads in TB")
        let frames = scene.counterFrames
        for (left, right) in zip(frames, frames.dropFirst()) {
            try stage.expect(left.maxX + 8 <= right.minX, "the counters do not overlap")
        }
        try stage.expect(
            frames.allSatisfy(screen.contains) && screen.contains(scene.bannerFrame),
            "the counters and the banner fit on screen",
        )
    }
}

extension Tuning {
    /// 見出しの数字がいちばん長くなる世界。受信箱 1 つに 10 億通、1 通で数十 TB。
    static var wideNumbers: Tuning {
        var tuning = Tuning.starting
        tuning.inboxes = [Inbox(mailCount: 1_000_000_000, senderCount: 2)]
        tuning.economy.kilobytesPerMail = 98_000_000_000
        return tuning
    }
}
