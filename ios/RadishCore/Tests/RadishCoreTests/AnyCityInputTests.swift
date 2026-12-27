// 沒有整理好資料的城市（東京）：貼行程、貼連結、AI 加站、給 AI 的提示詞、備份。首爾的地點和字眼都不能跑進來。
// 開一趟、重排、花費那些在 AnyCityTests.swift。
import XCTest

@testable import RadishCore

private let TOKYO_OWN: [(n: String, lat: Double, lng: Double, day: Int, part: Part)] = [
    (n: "淺草寺", lat: 35.7148, lng: 139.7967, day: 1, part: .pm),
    (n: "晴空塔", lat: 35.7101, lng: 139.8107, day: 1, part: .eve),
    (n: "明治神宮", lat: 35.6764, lng: 139.6993, day: 2, part: .am),
    (n: "澀谷天空", lat: 35.6584, lng: 139.7022, day: 2, part: .pm),
    (n: "上野公園", lat: 35.7156, lng: 139.7745, day: 3, part: .am),
]

private func tokyoCity() throws -> CityInfo {
    return try XCTUnwrap(
        newCity("東京", cc: "JP", country: "日本", lat: 35.6812, lng: 139.7671, zone: "Asia/Tokyo"))
}

private func blankTokyo() throws -> AppState {
    var draft: TripDraft = TripDraft(start: "2027-04-13", days: 3, arrive: .am, leave: .eve, people: 2)
    draft.setCity(try tokyoCity())
    var d: AppState = AppState()
    var t: Trip = generate(draft, d.settings)
    t.id = "tokyo-1"
    d.trip = t
    return d
}

private func filledTokyo() throws -> AppState {
    var d: AppState = try blankTokyo()
    var t: Trip = try XCTUnwrap(d.trip)
    var seeds: [Seed] = []
    for x in TOKYO_OWN {
        _ = addPlaced(&t, &seeds, x.n, kr: "", lat: x.lat, lng: x.lng, c: .sight, x.day, part: x.part)
    }
    d.trip = t
    return d
}

private func seoulTrip() -> Trip {
    var t: Trip = generate(
        TripDraft(city: "seoul", base: .C, start: "2027-05-04", days: 4, arrive: .am, leave: .pm, people: 2),
        defaultSettings())
    t.id = "seoul-1"
    return t
}

final class AnyCityInputTests: XCTestCase {
    /// 給 AI 的字、手機自己回的話裡不能有首爾的東西
    private func noSeoul(_ text: String, _ what: String, file: StaticString = #filePath, line: UInt = #line) {
        for word in ["首爾", "韓文", "明洞"] {
            XCTAssertFalse(text.contains(word), "\(what)有「\(word)」", file: file, line: line)
        }
        let leaked: [String] = PLACES.map { (p: Place) -> String in p.n }.filter { (n: String) -> Bool in
            return text.contains(n)
        }
        XCTAssertEqual(leaked, [], "\(what)有首爾資料包的站", file: file, line: line)
    }

    /* ---------- 貼行程、貼連結 ---------- */

    func test東京貼景福宮北村只當成自己加的站() throws {
        let c: CityInfo = try tokyoCity()
        for word in ["景福宮", "北村", "Gyeongbokgung"] {
            XCTAssertNil(pastePlace(word, city: c), word)
        }
        XCTAssertNotNil(pastePlace("景福宮"), "首爾照舊認得")

        var d: AppState = try blankTokyo()
        let read: PasteRead = readPaste("第 2 天\n上午 景福宮\n下午 北村", start: "2027-04-13", days: 3, city: c)
        // 看不懂的那幾行也當成一站，兩站都要加得進去
        var picks: [Int: Bool] = [:]
        for i in pasteOpen(read.lines, [:]) { picks[i] = true }
        let chosen: [PastePick] = pasteChosen(read.lines, picks, city: c)
        XCTAssertTrue(chosen.allSatisfy { (x: PastePick) -> Bool in x.stop.place == nil }, "不該對到首爾的代號")
        XCTAssertNotNil(applyPaste(&d, chosen))
        let items: [Found] = allItems(try XCTUnwrap(d.trip))
        XCTAssertEqual(items.count, 2)
        for word in ["景福宮", "北村"] {
            let hit: Found? = items.first { (x: Found) -> Bool in x.it.n.contains(word) }
            let it: Stop = try XCTUnwrap(hit, "\(word)沒有加進去").it
            XCTAssertEqual(it.mine, true)
            XCTAssertNil(it.lat, "不拿首爾的位置")
            XCTAssertNil(it.a)
            XCTAssertTrue(it.kr.isEmpty)
            XCTAssertNil(factOf(it.id))
        }
    }

    func test東京貼大阪的連結會說太遠() throws {
        let c: CityInfo = try tokyoCity()
        let r: LinkRead = readLink(
            "https://www.google.com/maps/place/Osaka+Castle/@34.6873,135.5259,17z/data=!3m1!4b1!4m6!3m5!1s0x0:0x0!8m2!3d34.6873!4d135.5259")
        let lat: Double = try XCTUnwrap(r.lat)
        let lng: Double = try XCTUnwrap(r.lng)
        XCTAssertFalse(inCityReach(c, lat, lng))
        XCTAssertTrue(cityFarText(c).contains("東京"))
        XCTAssertFalse(cityFarText(c).contains("首爾"))
        XCTAssertTrue(inCityReach(c, 35.7148, 139.7967), "淺草寺的連結照收")
        // 沒有名字的連結，請人補的那句也不能叫人打韓文地址
        let bare: LinkRead = readLink("https://map.naver.com/p/entry/place/35597924?placePath=%2Fhome")
        for stay in [false, true] {
            let said: String = try XCTUnwrap(linkLine(bare, stay: stay, city: c))
            XCTAssertFalse(said.contains("韓"), said)
        }
    }

    func test東京文字版貼回來每一站都認得() throws {
        let d: AppState = try filledTokyo()
        let t: Trip = try XCTUnwrap(d.trip)
        let text: String = sharePlanText(sharePlan(t, d.settings, made: "2027-04-01", withStay: false))
        let read: PasteRead = readPaste(text, start: t.start, days: t.days, city: try tokyoCity())
        let got: [String] = pasteChosen(read.lines, [:], city: try tokyoCity()).map { (x: PastePick) -> String in
            return "\(x.stop.day) \(x.stop.part?.rawValue ?? "-") \(x.stop.name)"
        }
        let want: [String] = TOKYO_OWN.map { x -> String in "\(x.day) \(x.part.rawValue) \(x.n)" }
        XCTAssertEqual(got, want, text)
    }

    /// 自己加的站也讀得到傳的人記的訂位時間
    func test東京文字版貼回來訂的時間還在() throws {
        var d: AppState = try filledTokyo()
        let all: [Found] = allItems(try XCTUnwrap(d.trip))
        let tower: Found = try XCTUnwrap(all.first { (x: Found) -> Bool in x.it.n == "晴空塔" })
        d.trip?.slots[tower.si].items[tower.ii].b = true
        d.trip?.slots[tower.si].items[tower.ii].bookAt = "18:30"
        d.checks[bookKey(tower.it.id)] = true
        let t: Trip = try XCTUnwrap(d.trip)
        let text: String = sharePlanText(
            sharePlan(t, d.settings, made: "2027-04-01", withStay: false, checks: d.checks))
        let read: PasteRead = readPaste(text, start: t.start, days: t.days, city: try tokyoCity())
        let timed: [String] = pasteChosen(read.lines, [:], city: try tokyoCity()).compactMap {
            (x: PastePick) -> String? in
            guard let at = x.stop.bookAt else { return nil }
            return "\(x.stop.name) \(at)"
        }
        XCTAssertEqual(timed, ["晴空塔 18:30"], text)
    }

    /* ---------- AI ---------- */

    func testAI給首爾的代號套在東京沒有動() throws {
        var t: Trip = try XCTUnwrap(try filledTokyo().trip)
        let before: Trip = t
        var seeds: [Seed] = []
        let add: [String: Any] = ["op": "add", "day": 2, "part": "eve", "id": "p1"]
        let out = applyOps(&t, &seeds, [add] as [Any])
        XCTAssertEqual(t, before)
        XCTAssertTrue(out.changes.isEmpty)
        let swap: [String: Any] = ["op": "replace", "id": allItems(t)[0].it.id, "with": "p1"]
        let again = applyOps(&t, &seeds, [swap] as [Any], nil, true)
        XCTAssertEqual(t, before)
        XCTAssertTrue(again.changes.isEmpty)
        // 確認卡上那一行也不能念出首爾那一站的名字
        let name: String = try XCTUnwrap(PLACES.first { (p: Place) -> Bool in p.id == "p1" }).n
        XCTAssertFalse(opLine(t, swap).contains(name))
    }

    func testAI回東京的地點留得住座標() throws {
        let cases: [(lat: Double, lng: Double, keep: Bool)] = [
            (lat: 35.6938, lng: 139.7034, keep: true),
            (lat: 34.6937, lng: 135.5023, keep: false),
            (lat: 37.5665, lng: 126.9780, keep: false),
        ]
        for x in cases {
            var t: Trip = try XCTUnwrap(try blankTokyo().trip)
            var seeds: [Seed] = []
            let place: [String: Any] = ["n": "某拉麵店", "kr": "", "c": "eat", "s": "S", "lat": x.lat, "lng": x.lng]
            let add: [String: Any] = ["op": "add", "day": 2, "part": "pm", "place": place]
            _ = applyOps(&t, &seeds, [add] as [Any])
            let it: Stop = try XCTUnwrap(allItems(t).first).it
            XCTAssertEqual(it.ai, true)
            XCTAssertEqual(it.lat, x.keep ? x.lat : nil)
            XCTAssertEqual(it.lng, x.keep ? x.lng : nil)
        }
    }

    func test東京查證AI的地點不對到首爾() throws {
        let c: CityInfo = try tokyoCity()
        let place: [String: Any] = ["n": "景福宮", "kr": "경복궁", "lat": 35.6938, "lng": 139.7034]
        let ask: VetAsk = try XCTUnwrap(vetAsk(place, city: c))
        XCTAssertEqual(ask.lat, 35.6938)
        XCTAssertEqual(ask.lng, 139.7034)
        XCTAssertNil(vetTwin(ask, city: c))
        XCTAssertNotNil(vetTwin(ask), "首爾照舊對得到")
        let far: [String: Any] = ["n": "景福宮", "lat": 37.5796, "lng": 126.9770]
        XCTAssertNil(try XCTUnwrap(vetAsk(far, city: c)).lat, "不在東京附近的位置當作沒給")
        let add: [String: Any] = ["op": "add", "day": 2, "part": "pm", "place": place]
        let plan = vetPlan([add] as [Any], city: c)
        XCTAssertEqual(plan.asks, [ask])
        XCTAssertNil((plan.ops.first as? [String: Any])?["id"], "不能換成首爾的代號")
    }

    func test東京的提示詞沒有首爾的東西() throws {
        let d: AppState = try filledTokyo()
        let t: Trip = try XCTUnwrap(d.trip)
        let clocks: [ChatClock?] = [
            nil, ChatClock(phase: .plan(daysToGo: 12), hour: 9, minute: 0), ChatClock(phase: .trip(day: 2), hour: 13, minute: 0),
        ]
        for clock in clocks {
            let ai: String = aiPrompt("第二天太趕了", t, d.settings, [], clock)
            noSeoul(ai, "aiPrompt ")
            XCTAssertTrue(ai.contains("東京"))
            let route: String = routePrompt(t, d.settings, 2, clock)
            noSeoul(route, "routePrompt ")
            XCTAssertTrue(route.contains("東京"))
            XCTAssertFalse(route.contains("從東京出發"), "不拿城市充當住的地方")
        }
        let seoul: String = aiPrompt("第二天太趕了", seoulTrip(), d.settings, [])
        XCTAssertTrue(seoul.contains("首爾"), "首爾照舊")
    }

    func test東京手機自己回的話不講首爾的事() throws {
        let d: AppState = try filledTokyo()
        for ask in ["附近還有什麼", "第 2 天附近有什麼", "怎麼去", "末班車幾點", "下雨怎麼辦", "有哪些要先訂", "花多少錢"] {
            guard let said = phoneAnswer(ask, d, 2, nil, nil) else { continue }
            noSeoul(said, "「\(ask)」的回答")
            for word in ["地鐵", "₩", "K-ETA"] { XCTAssertFalse(said.contains(word), "\(ask)：\(said)") }
        }
    }

    /* ---------- 問附近 ---------- */

    func test東京旅途中的說法卡有附近還有什麼() throws {
        let d: AppState = try filledTokyo()
        let now: TripNow = TripNow(day: 2, part: .am, clock: "09:00")
        let cards: [SayCard] = localSayCards(d, Phase.trip(day: 2), now, day: 2)
        let near: SayCard = try XCTUnwrap(cards.first { (c: SayCard) -> Bool in c.say == SAY_NEARBY }, "附近那張")
        XCTAssertEqual(near.addDay, 2, "問不到 AI 才列這幾張：按了開今天的自己加一站")
        XCTAssertNil(near.nearbyDay, "附近半頁要請 AI 找，這時候找不了")
        XCTAssertTrue(near.does.contains("自己加一站"), near.does)
        XCTAssertFalse(near.does.contains("AI"), "問不到 AI，不能寫請 AI 找：\(near.does)")
        for c in cards { noSeoul(c.say + c.does, "說法卡 ") }

        // 最後一天晚上在路上、白天過了：排不進去，不放這張
        let late: TripNow = TripNow(day: 3, part: .eve, clock: "20:00")
        let last: [SayCard] = localSayCards(d, Phase.trip(day: 3), late, day: 3)
        XCTAssertFalse(last.contains { (c: SayCard) -> Bool in c.say == SAY_NEARBY })
    }

    func test東京打字問附近_帶去按得到的地方() throws {
        let d: AppState = try filledTokyo()
        let t: Trip = try XCTUnwrap(d.trip)
        for now in [nil, TripNow(day: 2, part: .am, clock: "09:00")] as [TripNow?] {
            XCTAssertNil(phoneAnswer(SAY_NEARBY, d, 2, nil, now), "接了 AI 的要送給 AI，手機不搶答")
            let out: BrainOut = localBrain(SAY_NEARBY, t, now)
            XCTAssertEqual(out.reply, LOCAL_NO_NEARBY)
            XCTAssertTrue(out.ops.isEmpty)
            XCTAssertTrue(out.reply.contains("「\(SAY_NEARBY)」"), "要講按哪一顆：\(out.reply)")
            XCTAssertTrue(out.reply.contains("自己加一站"), out.reply)
            XCTAssertFalse(out.reply.contains("挑不出"), out.reply)
            noSeoul(out.reply, "問附近的回答")
        }
    }

    /* ---------- 備份 ---------- */

    func test備份檔裡首爾和東京各一趟還原後城市都對() throws {
        let tokyo: Trip = try XCTUnwrap(try filledTokyo().trip)
        for pair in [(now: seoulTrip(), side: tokyo), (now: tokyo, side: seoulTrip())] {
            var d: AppState = AppState()
            d.trip = pair.now
            d.shelf = [Shelved(id: "side", trip: pair.side)]
            var data: Data = try backupHead(d, made: "2027-04-01")
            data.append(BACKUP_TAIL)
            guard case .ok(let state, _, _) = readBackup(data) else { return XCTFail("備份檔讀不出來") }
            XCTAssertEqual(state.trip?.cityNow, pair.now.cityNow)
            XCTAssertEqual(state.shelf.first?.trip.cityNow, pair.side.cityNow)
            XCTAssertEqual(state.trip?.slots, pair.now.slots)
            XCTAssertEqual(state.shelf.first?.trip.slots, pair.side.slots)
        }
    }
}
