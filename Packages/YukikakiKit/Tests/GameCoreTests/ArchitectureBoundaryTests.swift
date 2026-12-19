import Foundation
import Testing

/// 層の約束をソースの import から確かめる。同じ一覧が `.swiftlint.yml` の
/// `no_ui_import_in_core` と `no_swiftui_in_rendering` にもあり、変えるときは一緒に変える。
@Suite("Architecture boundaries")
struct ArchitectureBoundaryTests {
    private static let bannedInCore = [
        "SpriteKit", "SwiftUI", "UIKit", "AppKit", "Cocoa", "Metal", "GameplayKit",
        "CoreGraphics", "QuartzCore", "AVFoundation", "CoreHaptics",
    ]

    @Test func `GameCore imports no UI, rendering or device framework`() throws {
        let imports = try Self.imports(inTarget: "GameCore")

        #expect(!imports.isEmpty)
        for (file, module) in imports {
            #expect(!Self.bannedInCore.contains(module), "\(file) imports \(module)")
        }
    }

    @Test func `GameCore and GameSimulation do not depend on rendering`() throws {
        for target in ["GameCore", "GameSimulation"] {
            for (file, module) in try Self.imports(inTarget: target) {
                #expect(module != "GameRendering", "\(file) imports GameRendering")
            }
        }
    }

    @Test func `GameRendering does not import SwiftUI`() throws {
        for (file, module) in try Self.imports(inTarget: "GameRendering") {
            #expect(module != "SwiftUI", "\(file) imports SwiftUI")
        }
    }

    /// `Sources/<target>` 以下の Swift ファイルにある import を、(ファイル名, モジュール名) で返す。
    private static func imports(inTarget target: String) throws -> [(
        file: String,
        module: String,
    )] {
        let sources = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources").appendingPathComponent(target)
        let enumerator = try #require(FileManager.default.enumerator(
            at: sources,
            includingPropertiesForKeys: nil,
        ))
        var found: [(file: String, module: String)] = []
        for case let url as URL in enumerator where url.pathExtension == "swift" {
            for line in try String(contentsOf: url, encoding: .utf8).split(separator: "\n") {
                let words = line.split(separator: " ")
                // `import X`、`@testable import X`、`import struct X.Y` のどれでも、モジュール名を取る。
                guard let position = words.firstIndex(of: "import"), position <= 2,
                      let last = words.last, last != "import"
                else { continue }
                let module = last.split(separator: ".").first.map(String.init) ?? String(last)
                found.append((url.lastPathComponent, module))
            }
        }
        return found
    }
}
