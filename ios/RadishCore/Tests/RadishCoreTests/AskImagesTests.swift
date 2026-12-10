// 問 AI 附圖（2026-12-10 多米改版：「ai 能看截圖，能塞圖片檔案」）：送給 Claude 的那一則怎麼組、舊存檔讀得出來。
import XCTest

@testable import RadishCore

final class AskImagesTests: XCTestCase {
    /// 沒附圖：跟以前一樣只送一段字
    func testNoImagesIsPlainText() {
        let out: Any = claudeContent("首爾明天會下雨嗎", [])
        XCTAssertEqual(out as? String, "首爾明天會下雨嗎")
    }

    /// 附了圖：圖在前、字在最後，每張是 base64 的 JPEG
    func testImagesComeBeforeText() throws {
        let out: Any = claudeContent("這張菜單寫什麼", ["AAA", "BBB"])
        let blocks: [[String: Any]] = try XCTUnwrap(out as? [[String: Any]])
        XCTAssertEqual(blocks.count, 3)
        XCTAssertEqual(blocks[0]["type"] as? String, "image")
        let source: [String: Any] = try XCTUnwrap(blocks[0]["source"] as? [String: Any])
        XCTAssertEqual(source["type"] as? String, "base64")
        XCTAssertEqual(source["media_type"] as? String, "image/jpeg")
        XCTAssertEqual(source["data"] as? String, "AAA")
        XCTAssertEqual(blocks[2]["type"] as? String, "text")
        XCTAssertEqual(blocks[2]["text"] as? String, "這張菜單寫什麼")
        // 整包要能變成 JSON 送出去
        XCTAssertNoThrow(try JSONSerialization.data(withJSONObject: blocks, options: []))
    }

    /// 舊的對話沒有 imgs，照樣讀得出來；新的存了再讀回來還在
    func testChatImagesRoundTrip() throws {
        let old: Data = Data(#"{"r":"me","t":"你好"}"#.utf8)
        let m: ChatMsg = try JSONDecoder().decode(ChatMsg.self, from: old)
        XCTAssertNil(m.imgs)
        var mine: ChatMsg = ChatMsg(r: .me, t: "看這張")
        mine.imgs = ["p1.jpg"]
        let back: ChatMsg = try JSONDecoder().decode(ChatMsg.self, from: JSONEncoder().encode(mine))
        XCTAssertEqual(back.imgs, ["p1.jpg"])
    }
}
