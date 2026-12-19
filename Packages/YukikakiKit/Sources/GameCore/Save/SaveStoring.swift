import Foundation

/// セーブデータの置き場所。ルールは中身のバイト列を渡すだけで、どこに書くかは知らない。
public protocol SaveStoring: Sendable {
    /// 保存されているデータ。まだ一度も保存していなければ `nil`。
    func load() throws(SaveError) -> Data?
    /// データを置き換える。失敗したら前のデータが残る。
    func save(_ data: Data) throws(SaveError)
    /// データを消す。無ければ何もしない。失敗したら前のデータが残る。
    func erase() throws(SaveError)
}

public enum SaveError: Error, Equatable, Sendable {
    /// 置き場所から読めなかった。
    case unreadable
    /// 置き場所に書けなかった。
    case unwritable
    /// データが壊れていて、状態に戻せない。
    case corrupted
    /// このビルドが知らない版のデータ。新しいビルドが書いたもの。
    case unsupportedVersion(Int)
}
