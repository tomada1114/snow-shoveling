import Foundation
import GameCore
import Testing

@Suite("SaveCodec")
struct SaveCodecTests {
    @Test func `a state survives a round trip, generator included`() throws {
        var state = GameState(seed: 5, tuning: .starting)
        _ = state.apply(.swipe(rowID: state.rows[2].id), tuning: .starting)
        _ = state.advance(by: .milliseconds(750))

        var restored = try SaveCodec.decode(SaveCodec.encode(state))

        #expect(restored == state)
        // 続きの行も同じになる。乱数が保存されていなければここで分かれる。
        for _ in 0 ..< 20 {
            _ = state.apply(.swipe(rowID: state.rows[0].id), tuning: .starting)
            _ = restored.apply(.swipe(rowID: restored.rows[0].id), tuning: .starting)
        }
        #expect(restored == state)
    }

    @Test func `the same state always encodes to the same bytes`() throws {
        let state = GameState(seed: 5, tuning: .starting)

        let first = try SaveCodec.encode(state)
        let again = try SaveCodec.encode(state)

        #expect(first == again)
    }

    @Test func `garbage is corrupted, and a newer version is refused by number`() {
        #expect(throws: SaveError.corrupted) { try SaveCodec.decode(Data("not json".utf8)) }
        #expect(throws: SaveError.corrupted) { try SaveCodec.decode(Data(#"{"version":1}"#.utf8)) }
        #expect(throws: SaveError.unsupportedVersion(99)) {
            try SaveCodec.decode(Data(#"{"version":99,"state":{}}"#.utf8))
        }
    }

    /// 出荷後は、ここにある版 1 のデータを読めることが遊ぶ人への約束になる。
    /// このテストを通すために文字列を書き換えない。形を変えるなら版を上げる。
    @Test func `a version 1 save written by an earlier build still loads`() throws {
        let state = try SaveCodec.decode(Data(SaveFixture.version1.utf8))

        #expect(state.inboxIndex == 0)
        #expect(state.inboxRemaining == 2)
        #expect(state.totalRemaining == 5)
        #expect(state.freeSpaceKB == 5)
        #expect(state.playTime == .milliseconds(1_500))
        #expect(state.rows == [
            Row(id: 1, kind: .plain, mailCount: 1),
            Row(id: 2, kind: .attachment, mailCount: 1),
        ])
    }
}

@Suite("FileSaveStore")
struct FileSaveStoreTests {
    @Test func `nothing is stored at first, and what is saved is what loads`() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("unread-zero-tests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = FileSaveStore(fileURL: directory.appendingPathComponent("nested/save.json"))

        #expect(try store.load() == nil)
        try store.save(Data("first".utf8))
        try store.save(Data("second".utf8))

        #expect(try store.load() == Data("second".utf8))
    }
}

@MainActor
@Suite("GameStore")
struct GameStoreTests {
    @Test func `with no save, a new game starts from the seed`() {
        let store = GameStore(saves: InMemorySaveStore(), seed: 9)

        #expect(store.state == GameState(seed: 9, tuning: .starting))
        #expect(store.loadFailure == nil)
    }

    @Test func `a saved game resumes where it stopped, whatever the new seed`() {
        let saves = InMemorySaveStore()
        let first = GameStore(saves: saves, seed: 9)
        first.send(.swipe(rowID: first.state.rows[0].id))
        first.advance(by: .seconds(3))
        #expect(first.save())

        let second = GameStore(saves: saves, seed: 1_234)

        #expect(second.state == first.state)
    }

    @Test func `an unreadable save starts a new game but is never overwritten`() {
        let saves = InMemorySaveStore(data: Data("damaged".utf8))

        let store = GameStore(saves: saves, seed: 9)

        #expect(store.loadFailure == .corrupted)
        #expect(store.state == GameState(seed: 9, tuning: .starting))
        #expect(!store.save())
        #expect(saves.data == Data("damaged".utf8))
        #expect(saves.saveCount == 0)
    }

    @Test func `a failed write reports false and the game goes on`() {
        let store = GameStore(saves: InMemorySaveStore(saveError: .unwritable), seed: 9)

        #expect(!store.save())
        #expect(!store.send(.swipe(rowID: store.state.rows[0].id)).isEmpty)
    }
}
