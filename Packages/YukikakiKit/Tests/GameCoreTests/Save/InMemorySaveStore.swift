import Foundation
import GameCore
import Synchronization

/// テスト用のセーブ置き場。失敗を注入でき、書かれた回数を数える。
final class InMemorySaveStore: SaveStoring {
    private struct Storage {
        var data: Data?
        var loadError: SaveError?
        var saveError: SaveError?
        var saveCount = 0
    }

    private let storage: Mutex<Storage>

    init(data: Data? = nil, loadError: SaveError? = nil, saveError: SaveError? = nil) {
        storage = Mutex(Storage(data: data, loadError: loadError, saveError: saveError))
    }

    var data: Data? {
        storage.withLock { $0.data }
    }

    var saveCount: Int {
        storage.withLock { $0.saveCount }
    }

    func load() throws(SaveError) -> Data? {
        let (stored, error) = storage.withLock { ($0.data, $0.loadError) }
        if let error {
            throw error
        }
        return stored
    }

    func save(_ data: Data) throws(SaveError) {
        let error: SaveError? = storage.withLock { stored in
            if stored.saveError == nil {
                stored.data = data
                stored.saveCount += 1
            }
            return stored.saveError
        }
        if let error {
            throw error
        }
    }

    func erase() throws(SaveError) {
        let error: SaveError? = storage.withLock { stored in
            if stored.saveError == nil {
                stored.data = nil
            }
            return stored.saveError
        }
        if let error {
            throw error
        }
    }
}
