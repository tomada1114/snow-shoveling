import Foundation

/// 状態とセーブデータの相互変換。版番号つきの封筒に入れる。
///
/// 出荷後のセーブデータは遊ぶ人の端末に残る契約。`GameState` の保存される形を変えるときは
/// 版を上げ、前の版を読んで今の形に直す分岐を `decode` に足す。前の版の読み込みは消さない。
public enum SaveCodec {
    /// このビルドが書く版。
    public static let currentVersion = 2

    private struct Envelope: Codable {
        var version: Int
        var state: GameState
    }

    private struct EnvelopeV1: Decodable {
        var state: SavedStateV1
    }

    private struct VersionOnly: Decodable {
        var version: Int
    }

    /// 状態を今の版のセーブデータにする。
    public static func encode(_ state: GameState) throws(SaveError) -> Data {
        let encoder = JSONEncoder()
        // 同じ状態からは同じバイト列にする。
        encoder.outputFormatting = [.sortedKeys]
        do {
            return try encoder.encode(Envelope(version: currentVersion, state: state))
        } catch {
            throw .unwritable
        }
    }

    /// セーブデータを状態に戻す。知っている版ならどれでも読む。
    public static func decode(_ data: Data) throws(SaveError) -> GameState {
        let decoder = JSONDecoder()
        guard let header = try? decoder.decode(VersionOnly.self, from: data) else {
            throw .corrupted
        }
        switch header.version {
        case currentVersion:
            guard let envelope = try? decoder.decode(Envelope.self, from: data) else {
                throw .corrupted
            }
            return envelope.state
        case 1:
            guard let envelope = try? decoder.decode(EnvelopeV1.self, from: data) else {
                throw .corrupted
            }
            return GameState(envelope.state)
        default:
            throw .unsupportedVersion(header.version)
        }
    }
}
