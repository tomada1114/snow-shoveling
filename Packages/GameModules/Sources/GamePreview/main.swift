// 共有シーンを Simulator なしで描画し、操作列を再生して検査する。
//
//   swift run GamePreview still <出力先.png> [幅x高さ]   最初の画面を 1 枚描く
//   swift run GamePreview scenarios <出力先フォルダ>      全シナリオを走らせる
//   swift run GamePreview scenario <名前> <出力先フォルダ> 1 本だけ走らせる
//   swift run GamePreview list                            シナリオの名前を出す
//
// 失敗したら、シナリオ名とフレーム番号を標準エラーに出して非ゼロで終わる。
import Foundation
import GameRendering

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("error: \(message)\n".utf8))
    exit(1)
}

let usage = "usage: GamePreview still <output.png> [WxH] | scenarios <dir> | scenario <name> <dir> | list"

func outputDirectory(_ path: String) -> URL {
    let url = URL(fileURLWithPath: path, isDirectory: true)
    do {
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    } catch {
        fail("could not create \(path)")
    }
    return url
}

/// シナリオを順に走らせ、失敗した数を返す。
@MainActor
func run(_ scenarios: [Scenario], into directory: URL) -> Int {
    var failures = 0
    for scenario in scenarios {
        do {
            try scenario.run(directory)
            print("PASS \(scenario.name)")
        } catch {
            failures += 1
            FileHandle.standardError.write(Data("FAIL \(scenario.name): \(error)\n".utf8))
        }
    }
    return failures
}

/// `幅x高さ` を読む。省かれていれば既定の大きさ。
func stillSize(_ text: String?) -> CGSize {
    guard let text else { return GameScene.defaultSize }
    let parts = text.split(separator: "x").compactMap { Double($0) }
    guard parts.count == 2, parts[0] > 0, parts[1] > 0 else { fail(usage) }
    return CGSize(width: parts[0], height: parts[1])
}

let arguments = Array(CommandLine.arguments.dropFirst())

switch arguments.first {
case "still" where arguments.count == 2 || arguments.count == 3:
    let size = stillSize(arguments.count == 3 ? arguments[2] : nil)
    let output = URL(fileURLWithPath: arguments[1])

    do {
        let stage = try Stage(
            name: "still",
            outputDirectory: output.deletingLastPathComponent(),
            size: size,
        )
        stage.advance()
        try FileManager.default.createDirectory(
            at: output.deletingLastPathComponent(), withIntermediateDirectories: true,
        )
        try stage.render().writePNG(to: output)
        print(output.path)
    } catch {
        fail("\(error)")
    }

case "scenarios" where arguments.count == 2:
    let failures = run(Scenario.all, into: outputDirectory(arguments[1]))

    if failures > 0 {
        fail("\(failures) scenario(s) failed")
    }

case "scenario" where arguments.count == 3:
    guard let scenario = Scenario.all.first(where: { $0.name == arguments[1] }) else {
        fail("no scenario named \(arguments[1])")
    }
    if run([scenario], into: outputDirectory(arguments[2])) > 0 {
        fail("\(scenario.name) failed")
    }

case "list" where arguments.count == 1:
    for scenario in Scenario.all {
        print(scenario.name)
    }

default:
    fail(usage)
}
