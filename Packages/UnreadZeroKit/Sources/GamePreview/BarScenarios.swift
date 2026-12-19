import Foundation
import GameCore
import GameRendering

/// 見出しと下端のバー、珍しい行の検査。
extension Scenario {
    /// 「機能」は、買える物が出た瞬間に光り、無くなると消える。押すと 1 回だけ知らせる。
    static let shopButton = Scenario(name: "shop-button") { outputDirectory in
        let stage = try Stage(
            name: "shop-button", outputDirectory: outputDirectory, tuning: .plain(),
        )
        let scene = stage.scene
        let button = scene.layout.shopButtonFrame
        let probe = CGPoint(x: button.minX + 12, y: button.midY)
        var requests = 0
        scene.onShopRequested = { requests += 1 }
        stage.advance()
        try stage.expect(stage.capture("dark"), at: probe, is: Theme.button, "nothing to buy")

        // いちばん安い物の値段に 1 KB 足りない所まで貯める。1 行 1 KB。
        let state = stage.store.state
        let prices = state.shopOffers(tuning: stage.store.tuning).compactMap(\.priceKB)
        for _ in 1 ..< (prices.min() ?? 0) {
            stage.swipeRow(at: 0)
            stage.advance(frames: 10)
        }
        try stage.expect(!scene.isShopLit, "one KB short buys nothing")
        stage.swipeRow(at: 0)
        stage.advance()
        try stage.expect(
            stage.capture("lit"),
            at: probe,
            is: Theme.buttonLit,
            "the exact price lights it",
        )
        let frame = try stage.render()
        let columns = stride(from: button.midX - 20, to: button.midX + 20, by: 1)
        let hasLabel = columns.contains { column in
            frame.color(at: CGPoint(x: column, y: button.midY)).red > 0.9
        }
        try stage.expect(hasLabel, "the label is drawn on the button")

        stage.tap(CGPoint(x: button.midX, y: button.midY))
        try stage.expect(requests == 1, "a tap asks for the shop once")
        // 行を払う途中でバーに入って離しても、押したことにしない。
        stage.drag(
            from: scene.layout.rowCenter(at: 8), to: CGPoint(x: button.midX, y: button.midY),
        )
        scene.pointerUp(at: CGPoint(x: button.midX, y: button.midY))
        try stage.expect(requests == 1, "a row drag that ends on the bar is not a tap")

        // 買い物の画面と同じく、シーンを止めてから買う。
        scene.isSuspended = true
        let playTime = stage.store.state.playTime
        scene.send(.purchase(.upgrade(.swipeBlast)))
        stage.advance(frames: 30)
        try stage.expect(stage.store.state.playTime == playTime, "time stops behind the shop")
        scene.isSuspended = false
        stage.advance(frames: 2)
        try stage.expect(
            stage.store.state.playTime - playTime <= .milliseconds(17),
            "the pause is not counted after resuming",
        )
        try stage.expect(stage.capture("spent"), at: probe, is: Theme.button, "it goes dark again")
    }

    /// ゴミ箱は買うと現れ、貯まり、いっぱいになると押せると分かり、空にすると上乗せが出る。
    static let trashFillEmpty = Scenario(name: "trash-fill-empty") { outputDirectory in
        let locked = try Stage(
            name: "trash-fill-empty", outputDirectory: outputDirectory, tuning: .plain(),
        )
        try locked.expect(locked.scene.trashShare == nil, "no trash before it is bought")

        let stage = try Stage(
            name: "trash-fill-empty", outputDirectory: outputDirectory, tuning: .plain(),
            owning: [.trashCan, .trace],
        )
        let scene = stage.scene
        let layout = scene.layout
        let trash = CGPoint(x: layout.trashFrame.midX, y: layout.trashFrame.midY)
        stage.advance()
        stage.tap(trash)
        try stage.expect(scene.trashShare == 0, "an empty trash stays empty")
        try stage.expect(scene.bannerText == nil, "and gives nothing")

        let capacity = stage.store.state.trashCapacityKB(tuning: stage.store.tuning)
        var captured = false
        while (scene.trashShare ?? 1) < 1 {
            stage.drag(from: layout.rowCenter(at: 9), to: layout.rowCenter(at: 0))
            scene.pointerUp(at: layout.rowCenter(at: 0))
            stage.advance(frames: 30)
            let share = Double(stage.store.state.trashKB) / Double(capacity)
            try stage.expect(scene.trashShare == share, "the shown share matches the state")
            if !captured, share >= 0.5 {
                captured = true
                try stage.capture("half")
            }
        }
        let body = CGPoint(x: layout.trashFrame.minX + 12, y: layout.trashFrame.midY)
        try stage.expect(stage.capture("full"), at: body, is: Theme.buttonLit, "a full trash")

        let before = stage.store.state.freeSpaceKB
        stage.tap(trash)
        try stage.expect(
            stage.store.state.freeSpaceKB == before + capacity / 2, "half of it comes back",
        )
        try stage.expect(
            scene.bannerText == "ゴミ箱を空にした +\(capacity / 2) KB", "the gain is named",
        )
        stage.advance(frames: 4)
        try stage.expect(stage.capture("emptied"), at: body, is: Theme.button, "back to rest")
        try stage.expect(scene.trashShare == 0, "the trash is empty")
    }

    /// 新着の行には印があり、使い回しても残らない。配信停止で割合が下がる。
    static let newMail = Scenario(name: "new-mail") { outputDirectory in
        let stage = try Stage(name: "new-mail", outputDirectory: outputDirectory, seed: 3)
        let scene = stage.scene
        stage.advance()
        try stage.expect(scene.headerTexts[2] == "新着 40%", "the share starts at 40%")
        for round in 0 ..< 4 {
            let frame = try round == 0 ? stage.capture("marks") : stage.render()
            for (index, row) in stage.store.state.rows.prefix(10).enumerated() {
                try stage.expect(
                    frame, at: scene.newMarkPoint(at: index),
                    is: row.isNew ? Theme.newMark : Theme.row, "row \(index) of round \(round)",
                )
            }
            for _ in 0 ..< 10 {
                stage.swipeRow(at: 0)
                stage.advance(frames: 12)
            }
        }
        let sender = ShopItem.unsubscribe(Sender(inboxIndex: 0, number: 0))
        var isAffordable = false
        while !isAffordable {
            stage.swipeRow(at: 0)
            stage.advance(frames: 12)
            let offers = stage.store.state.shopOffers(tuning: stage.store.tuning)
            isAffordable = offers.contains { $0.item == sender && $0.isAffordable }
        }
        scene.send(.purchase(sender))
        stage.advance()
        try stage.expect(scene.headerTexts[2] == "新着 20%", "one sender less")
        try stage.capture("unsubscribed")
    }

    /// 金の行はひし形で、払うと稼ぎの 30 秒ぶんが入る。
    static let goldMail = Scenario(name: "gold-mail") { outputDirectory in
        var tuning = Tuning.plain()
        tuning.economy.goldShare = 0.12
        tuning.economy.attachmentShare = 0.15
        let stage = try Stage(
            name: "gold-mail", outputDirectory: outputDirectory, tuning: tuning,
        )
        let scene = stage.scene
        stage.advance()
        for _ in 0 ..< 30 {
            guard let index = stage.store.state.rows.prefix(9).firstIndex(where: { row in
                row.kind != .gold
            }) else { break }
            stage.swipeRow(at: index)
            stage.advance(frames: 17)
        }
        guard let gold = stage.store.state.rows.prefix(9).firstIndex(where: { $0.kind == .gold })
        else { throw PreviewError("no gold mail in view") }
        let frame = try stage.capture("waiting")
        let center = scene.iconPoint(at: gold)
        try stage.expect(frame, at: center, is: Theme.goldCore, "the bright core")
        try stage.expect(
            frame, at: CGPoint(x: center.x, y: center.y + 12), is: Theme.icon(for: .gold),
            "the diamond reaches above a square icon",
        )
        let before = stage.store.state.freeSpaceKB
        stage.swipeRow(at: gold)
        let gained = stage.store.state.freeSpaceKB - before
        try stage.expect(gained >= 60, "30 seconds of earning, not one mail: \(gained)")
        try stage.expect(scene.bannerText == "金のメール +\(gained) KB", "the gain is named")
        stage.advance(frames: 6)
        try stage.capture("collected")
    }

    /// 数字は 300ms かけて回り、行き過ぎずに状態と合う。続けて消しても増えて見えない。
    static let counterRoll = Scenario(name: "counter-roll") { outputDirectory in
        let stage = try Stage(
            name: "counter-roll", outputDirectory: outputDirectory, tuning: .plain(),
            owning: [.trace],
        )
        let scene = stage.scene
        let layout = scene.layout
        stage.advance()
        var last = "1,000,000,000"
        var sawMiddle = false
        for round in 0 ..< 3 {
            stage.drag(from: layout.rowCenter(at: 9), to: layout.rowCenter(at: 0))
            scene.pointerUp(at: layout.rowCenter(at: 0))
            if round == 0 {
                try stage.capture("released")
            }
            // 2 回目までは、回り終わる前に次を消す。
            for frame in 0 ..< (round == 2 ? 20 : 5) {
                stage.advance()
                let shown = scene.headerTexts[0]
                try stage.expect(
                    (shown.count, shown) <= (last.count, last), "the total never goes up",
                )
                sawMiddle = sawMiddle || (last != shown && frame > 0)
                last = shown
                if round == 0, frame == 4 {
                    try stage.capture("rolling")
                }
            }
        }
        try stage.expect(sawMiddle, "the total passes through values in between")
        let state = stage.store.state
        try stage.expect(
            scene.headerTexts[0] == CountFormat.grouped(state.totalRemaining)
                && scene.headerTexts[1] == CountFormat.grouped(state.inboxRemaining)
                && scene.headerTexts[3] == CountFormat.storage(kilobytes: state.freeSpaceKB),
            "every counter lands on the state",
        )
        try stage.capture("landed")
    }

    /// まだ 1 通も消していない一局にだけ、指の影が出る。
    static let swipeHint = Scenario(name: "swipe-hint") { outputDirectory in
        let stage = try Stage(name: "swipe-hint", outputDirectory: outputDirectory)
        let scene = stage.scene
        stage.advance()
        try stage.expect(scene.isShowingSwipeHint, "the hint is there from the start")
        let center = scene.layout.rowCenter(at: 0)
        let start = CGPoint(x: center.x - scene.size.width / 4, y: center.y)
        let dark = try stage.capture("start").color(at: start)
        try stage.expect(dark.red < 0.8, "the hint is drawn over the first row")
        stage.advance(frames: 30)
        try stage.capture("moving")
        stage.swipeRow(at: 0)
        stage.advance(frames: 20)
        try stage.expect(!scene.isShowingSwipeHint, "one cleared row removes the hint")

        // 1 通消した一局を続きから始める。
        let resumed = try GameScene(
            size: scene.size,
            store: GameStore(
                saves: NoSaveStore(initial: SaveCodec.encode(stage.store.state)), seed: 9,
            ),
        )
        try stage.expect(!resumed.isShowingSwipeHint, "a resumed game has no hint")
    }
}
