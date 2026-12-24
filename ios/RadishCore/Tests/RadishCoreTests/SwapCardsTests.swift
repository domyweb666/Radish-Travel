// 換一個用三張牌（介面重新規劃片 10）：再發三張的翻頁、牌面場景圖的對照表。
import XCTest

@testable import RadishCore

private func swapDraft() -> TripDraft {
    return TripDraft(
        tweaks: nil, city: nil, base: nil, stayName: nil, name: nil, cover: nil,
        start: "2026-12-04", days: 5, arrive: .pm, leave: .pm, people: 2
    )
}

final class SwapCardsTests: XCTestCase {
    /// 拿一個候選夠多的站：不在行程裡、沒有記在哪一帶的小站，候選是全首爾差不多大小的
    private func looseStop(_ t: Trip) throws -> Stop {
        let found: Found? = allItems(t).first { (x: Found) -> Bool in x.it.s == StopSize.S }
        var loose: Stop = try XCTUnwrap(found, "排出來至少有一個小站").it
        loose.id = "不在行程裡"
        loose.a = nil
        return loose
    }

    func test換一個_預設還是前三個_順序跟全部的一樣() throws {
        let st: Settings = defaultSettings()
        let t: Trip = generate(swapDraft(), st)
        let loose: Stop = try looseStop(t)
        let all: [Place] = alternativesAll(t, st, loose)
        XCTAssertTrue(all.count > SWAP_HAND, "全首爾的小站不只一手")
        XCTAssertEqual(alternatives(t, st, loose), Array(all.prefix(SWAP_HAND)))
        XCTAssertEqual(alternatives(t, st, loose, skip: 0), Array(all.prefix(SWAP_HAND)))
        // 負的當成還沒發過
        XCTAssertEqual(alternatives(t, st, loose, skip: -2), Array(all.prefix(SWAP_HAND)))
    }

    func test換一個_再發三張_一手一手接起來就是全部_不重複() throws {
        let st: Settings = defaultSettings()
        let t: Trip = generate(swapDraft(), st)
        let loose: Stop = try looseStop(t)
        let all: [Place] = alternativesAll(t, st, loose)
        var dealt: [Place] = []
        var rounds: Int = 0
        while rounds <= all.count {
            let hand: [Place] = alternatives(t, st, loose, skip: dealt.count)
            if hand.isEmpty { break }
            XCTAssertTrue(hand.count <= SWAP_HAND)
            dealt.append(contentsOf: hand)
            rounds += 1
        }
        XCTAssertEqual(dealt, all, "照同一個順序往下發，沒有跳過也沒有換位置")
        let ids: [String] = dealt.map { (p: Place) -> String in p.id }
        XCTAssertEqual(Set(ids).count, ids.count, "同一張不會發兩次")
    }

    func test換一個_發完了就是空的_不會繞回前面() throws {
        let st: Settings = defaultSettings()
        let t: Trip = generate(swapDraft(), st)
        let loose: Stop = try looseStop(t)
        let all: [Place] = alternativesAll(t, st, loose)
        XCTAssertTrue(alternatives(t, st, loose, skip: all.count).isEmpty)
        XCTAssertTrue(alternatives(t, st, loose, skip: all.count + SWAP_HAND).isEmpty)
        // 最後一手不到三張就有幾張給幾張
        let tail: Int = all.count % SWAP_HAND
        if tail != 0 {
            XCTAssertEqual(alternatives(t, st, loose, skip: all.count - tail).count, tail)
        }
    }

    func test換一個_行程裡的站_翻頁一樣跳過已經排進來的() throws {
        let st: Settings = defaultSettings()
        let t: Trip = generate(swapDraft(), st)
        let used: Set<String> = usedIds(t)
        for x in allItems(t) {
            let all: [Place] = alternativesAll(t, st, x.it)
            XCTAssertFalse(all.contains { (p: Place) -> Bool in used.contains(p.id) }, "\(x.it.n) 的候選不會有已經排的站")
            XCTAssertEqual(alternatives(t, st, x.it), Array(all.prefix(SWAP_HAND)))
            XCTAssertEqual(alternatives(t, st, x.it, skip: SWAP_HAND), Array(all.dropFirst(SWAP_HAND).prefix(SWAP_HAND)))
        }
    }

    /* ---------- 牌面的場景圖 ---------- */

    func test場景圖_對照表有包進來_每個地點都對得到一張() {
        XCTAssertFalse(CardScenes.bundled.scenes.isEmpty, "scenes.json 沒有跟著打包")
        for p in PLACES {
            XCTAssertNotNil(sceneOf(p.id), "「\(p.n)」（\(p.id)）沒有對到場景圖，補進 scenes.json")
        }
        XCTAssertNil(sceneOf("不在資料包裡"))
    }

    func test場景圖_對照表沒有不存在的地點_一個地點只對一張() {
        let known: Set<String> = Set(PLACES.map { (p: Place) -> String in p.id })
        var seen: Set<String> = []
        for (scene, ids) in CardScenes.bundled.scenes {
            XCTAssertFalse(ids.isEmpty, "\(scene) 底下沒有地點")
            for id in ids {
                XCTAssertTrue(known.contains(id), "\(scene) 底下的 \(id) 不在資料包裡")
                XCTAssertFalse(seen.contains(id), "\(id) 寫在兩張圖底下")
                seen.insert(id)
            }
        }
    }

    func test場景圖_同一個地點寫兩次_留代號排前面的那張() {
        let table: [String: String] = cardSceneTable(CardScenes(scenes: ["b": ["x", "y"], "a": ["y"]]))
        XCTAssertEqual(table["x"], "b")
        XCTAssertEqual(table["y"], "a")
    }
}
