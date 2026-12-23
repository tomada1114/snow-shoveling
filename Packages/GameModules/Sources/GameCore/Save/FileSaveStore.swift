import Foundation

/// セーブデータを 1 つのファイルに置く。
public struct FileSaveStore: SaveStoring {
    private let fileURL: URL

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    public func load() throws(SaveError) -> Data? {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }
        do {
            return try Data(contentsOf: fileURL)
        } catch {
            throw .unreadable
        }
    }

    public func save(_ data: Data) throws(SaveError) {
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true,
            )
            // 書き終えてから入れ替えるので、途中で落ちても前のデータが残る。
            try data.write(to: fileURL, options: .atomic)
        } catch {
            throw .unwritable
        }
    }

    public func erase() throws(SaveError) {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
        do {
            try FileManager.default.removeItem(at: fileURL)
        } catch {
            throw .unwritable
        }
    }
}
