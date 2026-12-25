// 場景圖的資料：每一張都解得開、首爾每一站都有圖、顏色跟畫圖的來源一樣。
// 少一張、解不開，畫面只會默默退回種類圖示，要靠這裡擋。
import Foundation
import XCTest

@testable import RadishCore

final class SceneArtTests: XCTestCase {
    private let book: SceneBook = SceneBook.bundled

    func test每張圖都解得開() throws {
        XCTAssertGreaterThanOrEqual(book.ids.count, 956, "scene-art.json 沒有跟著打包，或少了圖")
        XCTAssertEqual(Set<String>(book.ids).count, book.ids.count, "有重複的代號")
        for id in book.ids {
            do {
                let drawing: SceneDrawing = try XCTUnwrap(try book.drawing(id))
                XCTAssertFalse(drawing.label.isEmpty, "\(id) 沒有給旁白的說明")
                XCTAssertFalse(drawing.pieces.isEmpty, "\(id) 是空的")
            } catch {
                XCTFail("\(id) 解不開：\(error)")
            }
        }
        XCTAssertNil(try book.drawing("沒有這張"))
        XCTAssertNil(sceneDrawing("沒有這張"))
    }

    func test首爾每一站都有場景圖() {
        XCTAssertFalse(PLACES.isEmpty)
        for p in PLACES {
            guard let scene = sceneOf(p.id) else {
                XCTFail("「\(p.n)」（\(p.id)）沒有對到場景圖，補進 scenes.json")
                continue
            }
            XCTAssertNotNil(sceneDrawing(scene), "「\(p.n)」（\(p.id)）用的 \(scene) 還沒畫")
        }
    }

    /// 有專屬圖的地點用自己那張，不跟別站共用；晚上的牌照舊，只是圖換成自己的
    func test首爾有專屬圖的站用自己那張() {
        let own: [String: String] = [
            "p2": "s_bukchon", "p6": "s_changdeok", "p9": "s_gwangjang", "p36": "s_yeouido", "p41": "s_dongdaemun",
            "p44": "s_nmk", "p50": "s_everland",
        ]
        for (id, scene) in own {
            XCTAssertEqual(sceneOf(id), scene)
        }
        for (scene, ids) in CardScenes.bundled.scenes where scene.hasPrefix("s_") {
            XCTAssertEqual(ids.count, 1, "\(scene) 是單一地點的圖")
        }
        XCTAssertTrue(CARD_EVENING.isSuperset(of: ["p9", "p29", "p36", "p41"]))
    }

    func test解出來的形狀跟文字一樣() throws {
        let pieces: [ScenePiece] = try scenePieces(
            "sky r0 0 100 100;roof pM2 56L10 44H42.5V-1.25Z;pink s3M1 2Q3 4 5 6C1 2 3 4 5-6;purple g50 50 8 6 2;cream o1 2 3 4")
        XCTAssertEqual(pieces.count, 5)
        XCTAssertEqual(pieces[0], ScenePiece(ink: .sky, shape: .rect(x: 0, y: 0, w: 100, h: 100)))
        XCTAssertEqual(
            pieces[1],
            ScenePiece(
                ink: .roof,
                shape: .fill([
                    .move(ScenePoint(x: 2, y: 56)), .line(ScenePoint(x: 10, y: 44)), .line(ScenePoint(x: 42.5, y: 44)),
                    .line(ScenePoint(x: 42.5, y: -1.25)), .close,
                ])))
        XCTAssertEqual(
            pieces[2],
            ScenePiece(
                ink: .pink,
                shape: .stroke(
                    [
                        .move(ScenePoint(x: 1, y: 2)),
                        .quad(to: ScenePoint(x: 5, y: 6), control: ScenePoint(x: 3, y: 4)),
                        .curve(
                            to: ScenePoint(x: 5, y: -6), control1: ScenePoint(x: 1, y: 2),
                            control2: ScenePoint(x: 3, y: 4)),
                    ], width: 3)))
        XCTAssertEqual(pieces[3], ScenePiece(ink: .purple, shape: .ring(cx: 50, cy: 50, rx: 8, ry: 6, width: 2)))
        XCTAssertEqual(pieces[4], ScenePiece(ink: .cream, shape: .oval(cx: 1, cy: 2, rx: 3, ry: 4)))
    }

    func test看不懂的就丟錯不畫一半() {
        let bad: [String] = [
            "gold r0 0 1 1", "sky", "sky x1 2", "sky r0 0 1", "sky r0 0 1 1 1", "sky pL1 2", "sky pM1 2A1 1 0 0 1 3 3",
            "sky pM1 2l3 4", "sky pM1 2L3", "sky pM1 2L3 4 5 6", "sky s3", "sky pM1 2",
        ]
        for text in bad {
            XCTAssertThrowsError(try scenePieces(text), "「\(text)」應該要解不開")
        }
    }

    /// 顏色代號、色碼：scenes.py、SceneInk、app 的 SceneArt.swift 三邊一樣
    func test顏色三邊一樣() throws {
        XCTAssertEqual(
            Set<String>(book.inks.keys), Set<String>(SceneInk.allCases.map { (k: SceneInk) -> String in k.rawValue }))
        // …/ios/RadishCore/Tests/RadishCoreTests/SceneArtTests.swift 往上四層是 ios
        var ios: URL = URL(fileURLWithPath: #filePath)
        for _ in 0..<4 {
            ios.deleteLastPathComponent()
        }
        let file: URL = ios.appendingPathComponent("Radish/Components/SceneArt.swift")
        let text: String = try String(contentsOf: file, encoding: .utf8)
        for (name, hex) in book.inks {
            let line: String = "case .\(name): return Color(domyLight: 0x\(hex), domyDark: 0x\(hex))"
            XCTAssertTrue(text.contains(line), "SceneArt.swift 的 \(name) 跟 scenes.py 不一樣")
        }
    }
}
