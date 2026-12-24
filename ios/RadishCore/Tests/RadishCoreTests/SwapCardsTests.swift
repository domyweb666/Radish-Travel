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

    /* ---------- 看別帶的（2026-12-25） ---------- */

    private func place(_ id: String) throws -> Place {
        return try XCTUnwrap(PLACES.first { (p: Place) -> Bool in p.id == id }, id)
    }

    /// 整趟只有這幾站：第 2 天上午水原華城（p49），其他的放第 3 天上午。近郊隔壁沒有別帶，主要景點只有三個
    private func suwonTrip(_ others: [String] = []) throws -> (trip: Trip, it: Stop) {
        var t: Trip = generate(swapDraft(), defaultSettings())
        for i in t.slots.indices { t.slots[i].items = [] }
        let two: Int = try XCTUnwrap(slotAt(t, 2, .am))
        t.slots[two].items = [planToStop(try place("p49"), "測試")]
        let three: Int = try XCTUnwrap(slotAt(t, 3, .am))
        for id in others { t.slots[three].items.append(planToStop(try place(id), "測試")) }
        return (trip: t, it: try XCTUnwrap(findItem(t, "p49")).it)
    }

    func test看別帶的_這一帶沒有_發別的區的_不含已經排的() throws {
        let st: Settings = defaultSettings()
        let (t, it): (Trip, Stop) = try suwonTrip(["p50", "p51", "p0"])
        XCTAssertTrue(alternativesAll(t, st, it).isEmpty)
        let far: [Place] = alternativesElsewhere(t, st, it)
        XCTAssertFalse(far.isEmpty)
        for p in far {
            XCTAssertNotEqual(p.a, AreaKey.J, "\(p.n) 是同一帶的")
            XCTAssertEqual(p.s, it.s, "\(p.n) 大小不一樣")
            XCTAssertFalse(usedIds(t).contains(p.id), "\(p.n) 已經排了")
            XCTAssertNil(closedOnTripDay(t.start, 2, p.id, closedByFacts), "\(p.n) 那天不開")
            XCTAssertNil(closedAtTripPart(t.start, 2, .am, p.id, partClosedByFacts), "\(p.n) 那個時段不開")
        }
        XCTAssertEqual(swapNoneText(t, st, it), "這一帶沒有可以換的。")
    }

    /// 這一帶、隔壁、別帶加起來剛好是整個城市，沒有漏掉也沒有重複
    func test看別帶的_跟這一帶的不重複_合起來是全部() throws {
        let st: Settings = defaultSettings()
        let t: Trip = generate(swapDraft(), st)
        for x in allItems(t) where x.it.a != nil {
            var loose: Stop = x.it
            loose.a = nil
            let near: [String] = alternativesAll(t, st, x.it).map { (p: Place) -> String in p.id }
            let far: [String] = alternativesElsewhere(t, st, x.it).map { (p: Place) -> String in p.id }
            let every: [String] = alternativesAll(t, st, loose).map { (p: Place) -> String in p.id }
            XCTAssertTrue(Set<String>(near).isDisjoint(with: far), x.it.n)
            XCTAssertEqual(Set<String>(near + far), Set<String>(every), x.it.n)
            XCTAssertTrue(alternativesElsewhere(t, st, loose).isEmpty, "沒有記在哪一帶的，本來就看全部")
        }
    }

    func test看別帶的_這一帶有但那個時段都不開() throws {
        let st: Settings = defaultSettings()
        let (t, it): (Trip, Stop) = try suwonTrip()
        let open: ClosedCheck = { (_: String, _: String) -> String? in nil }
        let nearShut: PartCheck = { (id: String, _: String, _: Part) -> String? in
            return ["p50", "p51"].contains(id) ? "還沒開" : nil
        }
        XCTAssertTrue(alternativesAll(t, st, it, closed: open, parts: nearShut).isEmpty)
        XCTAssertFalse(alternativesElsewhere(t, st, it, closed: open, parts: nearShut).isEmpty)
        XCTAssertEqual(
            swapNoneText(t, st, it, closed: open, parts: nearShut), "這一帶有別的可以換，但第 2 天上午都不開。")

        let allShut: PartCheck = { (_: String, _: String, _: Part) -> String? in "還沒開" }
        XCTAssertTrue(alternativesElsewhere(t, st, it, closed: open, parts: allShut).isEmpty)
        XCTAssertEqual(
            swapNoneText(t, st, it, closed: open, parts: allShut),
            "這一帶有別的可以換，但第 2 天上午都不開。別帶的也都不開。")
        let (full, same): (Trip, Stop) = try suwonTrip(["p50", "p51"])
        XCTAssertEqual(
            swapNoneText(full, st, same, closed: open, parts: allShut),
            "這一帶沒有可以換的。別帶有，但第 2 天上午都不開。")
    }

    func test看別帶的_別帶也沒有_照實講() throws {
        var st: Settings = defaultSettings()
        st.learned = PLACES.filter { (p: Place) -> Bool in p.s == .L }.map { (p: Place) -> Learned in
            return Learned(id: p.id, kind: .place, key: p.id, n: p.n, source: "測試")
        }
        let (t, it): (Trip, Stop) = try suwonTrip()
        XCTAssertTrue(alternativesElsewhere(t, st, it).isEmpty)
        XCTAssertEqual(swapNoneText(t, st, it), "這一帶沒有可以換的。別帶也沒有可以換的。")
    }

    func test看別帶的_寫離上一站多久_換過去算一輪() throws {
        let st: Settings = defaultSettings()
        let (t, it): (Trip, Stop) = try suwonTrip(["p50", "p51"])
        let p: Place = try XCTUnwrap(alternativesElsewhere(t, st, it).first)
        // 這天第一站：從住的地方算
        let first: String = try XCTUnwrap(swapFromPrev(t, st, it.id, p))
        XCTAssertTrue(first.contains("住的地方") && first.hasSuffix("（估）"), first)
        // 同一格的第二站：從前一站算
        let second: String = try XCTUnwrap(swapFromPrev(t, st, "p51", p))
        XCTAssertTrue(second.contains("上一站") && second.hasSuffix("（估）"), second)
        XCTAssertNil(swapFromPrev(t, st, "不在這趟裡", p))

        var next: Trip = t
        XCTAssertNil(replaceWith(&next, it.id, p))
        XCTAssertEqual(try XCTUnwrap(findItem(next, p.id)).it.swaps, it.swaps + 1)
        XCTAssertNil(findItem(next, it.id))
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
