// 牌面的場景圖：首爾每一站都要有「畫好的」圖。
// 圖畫在 app 那一側（Radish/Components/SceneArt.swift 的 SceneKind），這裡編不到，
// 所以直接讀那個檔的 case 來對 scenes.json：少畫一張、代號打錯，牌面只會默默退回種類圖示，要靠這條擋。
import Foundation
import XCTest

@testable import RadishCore

final class SceneArtTests: XCTestCase {
    /// SceneArt.swift 裡 SceneKind 的 case。讀不到檔就丟錯，不當成沒有圖
    private func drawnScenes() throws -> Set<String> {
        // …/ios/RadishCore/Tests/RadishCoreTests/SceneArtTests.swift 往上四層是 ios
        var ios: URL = URL(fileURLWithPath: #filePath)
        for _ in 0..<4 {
            ios.deleteLastPathComponent()
        }
        let file: URL = ios.appendingPathComponent("Radish/Components/SceneArt.swift")
        let text: String = try String(contentsOf: file, encoding: .utf8)
        var out: Set<String> = []
        for line in text.components(separatedBy: "\n") {
            // 列舉的 case 縮四格、整行只有名字；switch 的 case 前面有點，不會混進來
            let prefix: String = "    case "
            guard line.hasPrefix(prefix) else { continue }
            let name: String = String(line.dropFirst(prefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
            if !name.isEmpty && name.allSatisfy({ (c: Character) -> Bool in c.isLetter }) {
                out.insert(name)
            }
        }
        return out
    }

    func test首爾每一站都有場景圖() throws {
        let drawn: Set<String> = try drawnScenes()
        XCTAssertFalse(PLACES.isEmpty)
        for p in PLACES {
            guard let scene = sceneOf(p.id) else {
                XCTFail("「\(p.n)」（\(p.id)）沒有對到場景圖，補進 scenes.json")
                continue
            }
            XCTAssertTrue(drawn.contains(scene), "「\(p.n)」（\(p.id)）用的 \(scene) 還沒畫")
        }
    }

    func test畫好的圖和對照表的代號一樣多() throws {
        let drawn: Set<String> = try drawnScenes()
        XCTAssertEqual(drawn, Set<String>(CardScenes.bundled.scenes.keys))
    }
}
