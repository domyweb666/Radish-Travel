// 排整趟：提示詞、讀 AI 回來的那一份、收到之後的檢查（WholePlan.swift、WholePlanCheck.swift），
// 還有開一趟多存的跟誰去、喜好摘要補的四樣。
// whole-plan/ 裡五份是 2026-12-25 實測時模型回來的原文（博多、首爾、東京、曼谷、高松各一次），原樣收著，不要手改。
// 首爾那份是照沒有合併核對資料的舊清單排的，所以裡面有現在已經拆掉的 p5，也有排了兩次的 p10，剛好拿來測。
import Foundation
import XCTest

@testable import RadishCore

private struct NotBuilt: Error {}

private func rawText(_ name: String) throws -> String {
    let here: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
    let file: URL = here.appendingPathComponent("whole-plan").appendingPathComponent(name + ".raw.txt")
    return String(decoding: try Data(contentsOf: file), as: UTF8.self)
}

private func cityTrip(
    _ name: String, cc: String, country: String, lat: Double, lng: Double, start: String, days: Int,
    arrive: Part, leave: Part, people: Int = 2
) throws -> Trip {
    var d: TripDraft = TripDraft(start: start, days: days, arrive: arrive, leave: leave, people: people)
    d.setCity(try XCTUnwrap(newCity(name, cc: cc, country: country, lat: lat, lng: lng)))
    return blankTrip(d)
}

/// 博多那次：1/2（六）上午到，1/6 下午走
private func hakataTrip() throws -> Trip {
    return try cityTrip(
        "福岡", cc: "JP", country: "日本", lat: 33.5902, lng: 130.4017, start: "2027-01-02", days: 5,
        arrive: .am, leave: .pm)
}

/// 東京三天：上午到、晚上走。第 1 天上午、第 3 天晚上在路上
private func tokyoTrip() throws -> Trip {
    return try cityTrip(
        "東京", cc: "JP", country: "日本", lat: 35.6812, lng: 139.7671, start: "2027-07-10", days: 3,
        arrive: .am, leave: .eve)
}

private func seoulTrip() -> Trip {
    return blankTrip(TripDraft(base: .C, start: "2027-03-18", days: 4, arrive: .am, leave: .pm, people: 2))
}

private func done(_ r: WholeBuilt, file: StaticString = #filePath, line: UInt = #line) throws -> (
    trip: Trip, notes: WholeNotes
) {
    guard case .ok(let trip, let notes) = r else {
        XCTFail("沒排成：\(r)", file: file, line: line)
        throw NotBuilt()
    }
    return (trip: trip, notes: notes)
}

/// 每一天上午、下午、晚上各幾站
private func counts(_ t: Trip) -> [[Int]] {
    var out: [[Int]] = []
    for day in stride(from: 1, through: t.days, by: 1) {
        out.append(
            PARTS.map { (p: Part) -> Int in
                let slot: Slot? = t.slots.first { (s: Slot) -> Bool in s.day == day && s.part == p }
                return slot?.items.count ?? 0
            })
    }
    return out
}

private func names(_ t: Trip) -> [String] {
    return allItems(t).map { (x: Found) -> String in x.it.n }
}

/// 不分城市都要成立的：在路上的時段沒有站、一天主要景點不超過 2、一段不超過上限
private func assertSound(_ t: Trip, cap: Int = WHOLE_PART_MAX, file: StaticString = #filePath, line: UInt = #line) {
    for s in t.slots {
        if s.off == true {
            XCTAssertTrue(s.items.isEmpty, "第 \(s.day) 天 \(s.part.rawValue) 在路上卻有站", file: file, line: line)
        }
        XCTAssertLessThanOrEqual(s.items.count, cap, "第 \(s.day) 天 \(s.part.rawValue)", file: file, line: line)
    }
    for day in stride(from: 1, through: t.days, by: 1) {
        XCTAssertLessThanOrEqual(bigCount(t, day), WHOLE_BIG_MAX, "第 \(day) 天", file: file, line: line)
    }
}

/// 手造的一站。位置預設在東京車站旁邊
private func ws(
    _ n: String, _ s: StopSize = .S, id: String? = nil, lat: Double? = 35.68, lng: Double? = 139.76,
    c: Cat = .sight, go: String = "", tip: String = "", why: String = ""
) -> WholeStop {
    return WholeStop(id: id, n: n, local: "", c: c, s: s, lat: lat, lng: lng, go: go, tip: tip, why: why)
}

/// 手造的一份：每一天哪個時段放哪幾站
private func plan(_ days: [[Part: [WholeStop]]]) -> WholePlanOut {
    var out: [WholeDay] = []
    var at: Int = 0
    for d in days {
        at += 1
        var parts: [Part: WholePart] = [:]
        for (p, stops) in d { parts[p] = WholePart(off: false, stops: stops) }
        out.append(WholeDay(day: at, parts: parts))
    }
    return WholePlanOut(reply: "排好了", warn: [], days: out, left: [])
}

/// 第 day 天的 part 放進一站
private func put(_ t: inout Trip, _ day: Int, _ part: Part, _ it: Stop) throws {
    let si: Int = try XCTUnwrap(slotAt(t, day, part))
    t.slots[si].items.append(it)
}

private func lockedStop() -> Stop {
    return Stop(
        id: "ai-lock", n: "淺草寺", kr: "浅草寺", s: .L, c: .sight, lat: 35.7148, lng: 139.7967, ai: true,
        lock: true)
}

final class WholePlanTests: XCTestCase {
    /* ---------- 實測回來的五份 ---------- */

    func test博多那份_解析得出來_22站都排進去() throws {
        let out: WholePlanOut = try XCTUnwrap(readWholePlan(try rawText("hakata")))
        XCTAssertEqual(out.stopCount, 22)
        XCTAssertEqual(out.days.count, 5)
        XCTAssertFalse(out.reply.isEmpty)
        // 它回了 10 條，最多留 8 條
        XCTAssertEqual(out.warn.count, WHOLE_WARN_MAX)
        XCTAssertEqual(out.left.count, 3)
        XCTAssertTrue(out.noSpot.isEmpty)
        let r: (trip: Trip, notes: WholeNotes) = try done(
            buildWholeTrip(out, try hakataTrip(), defaultSettings(), on: "2026-12-25"))
        assertSound(r.trip)
        XCTAssertEqual(counts(r.trip), [[0, 3, 2], [2, 3, 1], [1, 2, 1], [1, 3, 2], [1, 0, 0]])
        XCTAssertTrue(r.notes.cut.isEmpty, "\(r.notes.cut)")
        XCTAssertTrue(r.notes.fixed.isEmpty, "\(r.notes.fixed)")
        XCTAssertEqual(r.trip.planBy, PlanBy.ai)
        XCTAssertEqual(r.trip.planAt, "2026-12-25")
        // 沒有資料的城市每一站都是 AI 加的，還沒查過地圖（seen 是 nil，整趟對地圖時會查）
        for x in allItems(r.trip) {
            XCTAssertEqual(x.it.ai, true)
            XCTAssertNil(x.it.seen)
            XCTAssertEqual(aiTag(x.it), "AI 加的・未核對")
        }
    }

    func test首爾那份_帶id的對回資料包_不同天排兩次的都留() throws {
        let out: WholePlanOut = try XCTUnwrap(readWholePlan(try rawText("seoul")))
        XCTAssertEqual(out.stopCount, 20)
        XCTAssertEqual(out.warn.count, 8)
        XCTAssertEqual(out.left.count, 3)
        let r: (trip: Trip, notes: WholeNotes) = try done(buildWholeTrip(out, seoulTrip(), defaultSettings()))
        assertSound(r.trip)
        // 20 站裡 p10 第 1 天、第 4 天各一次，都留，第二次換代號；第 2 天下午 4 站，最後一站接到晚上最前面
        XCTAssertEqual(counts(r.trip), [[0, 2, 2], [2, 3, 3], [2, 3, 1], [2, 0, 0]])
        XCTAssertEqual(r.notes.fixed.filter { (s: String) -> Bool in s.contains("排了兩次") }.count, 0)
        XCTAssertEqual(r.notes.fixed.filter { (s: String) -> Bool in s.contains("移到晚上") }.count, 1)
        XCTAssertTrue(r.notes.cut.isEmpty, "\(r.notes.cut)")
        let all: [Stop] = allItems(r.trip).map { (x: Found) -> Stop in x.it }
        XCTAssertEqual(all.filter { (it: Stop) -> Bool in it.id == "p10" }.count, 1)
        // 帶 id 的 10 個裡 p5 現在的資料包沒有了，當一般 AI 加的站
        XCTAssertEqual(all.filter { (it: Stop) -> Bool in it.ai != true }.count, 10)
        XCTAssertNil(findItem(r.trip, "p5"))
        // 對回資料包的站，名字、大小、位置用查過的那一份，不掛 AI 加的
        let palace: Found = try XCTUnwrap(findItem(r.trip, "p0"))
        let pack: Place = try XCTUnwrap(placeOf("p0", r.trip))
        XCTAssertEqual(palace.it.n, pack.n)
        XCTAssertEqual(palace.it.lat, pack.lat)
        XCTAssertNil(aiTag(palace.it))
        // 景福宮週二休，3/18 是週四出發，不會排在 3/23 以前的週二：這趟沒有週二
        XCTAssertNil(closedOnTripDay(r.trip.start, palace.s.day, "p0", closedByFacts))
    }

    func test東京那份_17站_到的那天下午也在路上() throws {
        let out: WholePlanOut = try XCTUnwrap(readWholePlan(try rawText("tokyo")))
        XCTAssertEqual(out.stopCount, 17)
        let trip: Trip = try cityTrip(
            "東京", cc: "JP", country: "日本", lat: 35.6812, lng: 139.7671, start: "2027-07-10", days: 5,
            arrive: .pm, leave: .pm, people: 3)
        let r: (trip: Trip, notes: WholeNotes) = try done(buildWholeTrip(out, trip, defaultSettings()))
        assertSound(r.trip)
        XCTAssertEqual(counts(r.trip), [[0, 0, 2], [1, 2, 2], [1, 1, 1], [1, 3, 1], [2, 0, 0]])
        XCTAssertTrue(r.notes.cut.isEmpty && r.notes.fixed.isEmpty)
    }

    func test東京那份_節奏輕鬆的一段最多兩站() throws {
        let out: WholePlanOut = try XCTUnwrap(readWholePlan(try rawText("tokyo")))
        let trip: Trip = try cityTrip(
            "東京", cc: "JP", country: "日本", lat: 35.6812, lng: 139.7671, start: "2027-07-10", days: 5,
            arrive: .pm, leave: .pm, people: 3)
        var st: Settings = defaultSettings()
        st.pace = .slow
        let r: (trip: Trip, notes: WholeNotes) = try done(buildWholeTrip(out, trip, st))
        assertSound(r.trip, cap: WHOLE_PART_MAX_SLOW)
        // 第 4 天下午 3 站，多的一站接到晚上，一站都沒少
        XCTAssertEqual(counts(r.trip), [[0, 0, 2], [1, 2, 2], [1, 1, 1], [1, 2, 2], [2, 0, 0]])
        XCTAssertEqual(r.notes.fixed.count, 1)
    }

    func test曼谷那份_走的那天晚上在路上_排在那裡的拿掉() throws {
        let out: WholePlanOut = try XCTUnwrap(readWholePlan(try rawText("bangkok")))
        XCTAssertEqual(out.stopCount, 20)
        XCTAssertEqual(out.left.count, 1)
        let trip: Trip = try cityTrip(
            "曼谷", cc: "TH", country: "泰國", lat: 13.7563, lng: 100.5018, start: "2027-04-12", days: 4,
            arrive: .am, leave: .eve, people: 3)
        let r: (trip: Trip, notes: WholeNotes) = try done(buildWholeTrip(out, trip, defaultSettings()))
        assertSound(r.trip)
        XCTAssertEqual(counts(r.trip), [[0, 3, 2], [1, 3, 2], [1, 3, 1], [1, 2, 0]])
        XCTAssertEqual(r.notes.cut.count, 1)
        XCTAssertTrue(r.notes.cut[0].contains("第 4 天晚上在路上"), r.notes.cut[0])
        // AI 自己講的排不進去的還在，沒有被蓋掉
        XCTAssertEqual(r.notes.left, out.left)
    }

    func test高松那份_一段四站的移到隔壁_順序不變() throws {
        let out: WholePlanOut = try XCTUnwrap(readWholePlan(try rawText("takamatsu")))
        XCTAssertEqual(out.stopCount, 16)
        let trip: Trip = try cityTrip(
            "高松", cc: "JP", country: "日本", lat: 34.3428, lng: 134.0466, start: "2027-05-17", days: 3,
            arrive: .am, leave: .eve, people: 1)
        let r: (trip: Trip, notes: WholeNotes) = try done(buildWholeTrip(out, trip, defaultSettings()))
        assertSound(r.trip)
        XCTAssertEqual(counts(r.trip), [[0, 3, 2], [1, 3, 2], [2, 3, 0]])
        XCTAssertEqual(r.notes.fixed.count, 2)
        XCTAssertTrue(r.notes.cut.isEmpty)
        // 只是換到隔壁的時段，整天走的順序跟 AI 排的一樣，「從上一站怎麼來」也都還在
        var asked: [String] = []
        for d in out.days {
            for p in PARTS { asked += (d.parts[p]?.stops ?? []).map { (s: WholeStop) -> String in s.n } }
        }
        XCTAssertEqual(names(r.trip), asked)
        XCTAssertTrue(allItems(r.trip).allSatisfy { (x: Found) -> Bool in x.it.go != nil })
    }

    /* ---------- 讀 AI 回來的字 ---------- */

    func test讀得懂前後多的字和圍欄_缺位置的站留著記下來() throws {
        let text: String = """
            好的，排好了：
            ```json
            {"reply":"排好了","warn":"只有一句","days":[
              {"pm":{"stops":[{"n":"一蘭","c":"eat","s":"S","lat":"33.59","lng":"130.40"},{"local":"名前だけ"},{"c":"eat"}]}},
              {"day":3,"am":[{"n":"沒位置的站","s":"L","lat":0,"lng":0}],"pm":{"off":true}}
            ]}
            ```
            以上。
            """
        let out: WholePlanOut = try XCTUnwrap(readWholePlan(text))
        XCTAssertEqual(out.reply, "排好了")
        XCTAssertEqual(out.warn, ["只有一句"])
        XCTAssertEqual(out.left, [])
        XCTAssertEqual(out.days.map { (d: WholeDay) -> Int in d.day }, [1, 3])
        // 沒有名字的那一站跳過；只寫當地名稱的拿它當名字
        let first: [WholeStop] = out.days[0].parts[.pm]?.stops ?? []
        XCTAssertEqual(first.map { (s: WholeStop) -> String in s.n }, ["一蘭", "名前だけ"])
        XCTAssertEqual(first[0].lat, 33.59)
        XCTAssertEqual(first[0].c, Cat.eat)
        XCTAssertNil(first[1].lat)
        XCTAssertEqual(out.days[1].parts[.am]?.stops.first?.s, StopSize.L)
        XCTAssertEqual(out.days[1].parts[.pm]?.off, true)
        XCTAssertEqual(out.noSpot, ["名前だけ", "沒位置的站"])
        XCTAssertEqual(out.stopCount, 3)
    }

    func test不是JSON的回nil() {
        XCTAssertNil(readWholePlan("抱歉，我排不出來。"))
        XCTAssertNil(readWholePlan("{這不是 JSON}"))
        XCTAssertNil(readWholePlan("[1,2,3]"))
        XCTAssertNil(readWholePlan(""))
    }

    /* ---------- 收到之後的檢查，一列一條 ---------- */

    func test在路上的時段排了東西_拿掉記下來() throws {
        let out: WholePlanOut = plan([[.am: [ws("機場拉麵")], .pm: [ws("淺草寺")]], [:], [.eve: [ws("東京鐵塔夜景")]]])
        let r: (trip: Trip, notes: WholeNotes) = try done(buildWholeTrip(out, try tokyoTrip(), defaultSettings()))
        XCTAssertEqual(names(r.trip), ["淺草寺"])
        XCTAssertEqual(r.notes.cut.count, 2)
        XCTAssertTrue(r.notes.cut[0].contains("機場拉麵") && r.notes.cut[0].contains("第 1 天上午在路上"))
        XCTAssertTrue(r.notes.cut[1].contains("東京鐵塔夜景") && r.notes.cut[1].contains("第 3 天晚上在路上"))
        assertSound(r.trip)
    }

    func test一天超過兩個主要景點_多的改成小地方照樣留著() throws {
        let out: WholePlanOut = plan([
            [:], [.am: [ws("上野動物園", .L)], .pm: [ws("晴空塔", .L), ws("淺草寺", .L)], .eve: [ws("居酒屋")]],
        ])
        let r: (trip: Trip, notes: WholeNotes) = try done(buildWholeTrip(out, try tokyoTrip(), defaultSettings()))
        XCTAssertEqual(names(r.trip), ["上野動物園", "晴空塔", "淺草寺", "居酒屋"])
        XCTAssertEqual(bigCount(r.trip, 2), 2)
        let sizes: [StopSize] = allItems(r.trip).map { (x: Found) -> StopSize in x.it.s }
        XCTAssertEqual(sizes, [.L, .L, .S, .S])
        XCTAssertEqual(r.notes.fixed.count, 1)
        XCTAssertTrue(r.notes.fixed[0].contains("淺草寺") && r.notes.fixed[0].contains("改成小站"))
    }

    func test一段超過上限_移到同一天比較空的那段() throws {
        let five: [WholeStop] = ["一", "二", "三", "四", "五"].map { (n: String) -> WholeStop in ws("第" + n + "站") }
        let out: WholePlanOut = plan([[:], [.pm: five]])
        let r: (trip: Trip, notes: WholeNotes) = try done(buildWholeTrip(out, try tokyoTrip(), defaultSettings()))
        // 最後一站接到晚上，第一站接到上午，中間三站留在下午
        XCTAssertEqual(counts(r.trip)[1], [1, 3, 1])
        XCTAssertEqual(names(r.trip), ["第一站", "第二站", "第三站", "第四站", "第五站"])
        XCTAssertEqual(r.notes.fixed.count, 2)
        XCTAssertTrue(r.notes.cut.isEmpty)
        assertSound(r.trip)
    }

    func test一段超過上限_整天都滿了就放進排不進去的() throws {
        func four(_ tag: String) -> [WholeStop] {
            return (1...4).map { (i: Int) -> WholeStop in ws("\(tag)\(i)") }
        }
        let out: WholePlanOut = plan([[:], [.am: four("早"), .pm: four("午"), .eve: four("晚")]])
        let r: (trip: Trip, notes: WholeNotes) = try done(buildWholeTrip(out, try tokyoTrip(), defaultSettings()))
        XCTAssertEqual(counts(r.trip)[1], [3, 3, 3])
        XCTAssertEqual(r.notes.cut.count, 3)
        XCTAssertTrue(r.notes.cut.allSatisfy { (s: String) -> Bool in s.contains("排太滿") })
        XCTAssertEqual(allItems(r.trip).count + r.notes.cut.count, out.stopCount)
    }

    func test離市中心超過150公里_拿掉() throws {
        // 大阪城離東京車站直線約 400 公里；日光約 120 公里，收
        let out: WholePlanOut = plan([
            [:], [.am: [ws("日光東照宮", lat: 36.758, lng: 139.599)], .pm: [ws("大阪城", lat: 34.6873, lng: 135.5262)]],
        ])
        let r: (trip: Trip, notes: WholeNotes) = try done(buildWholeTrip(out, try tokyoTrip(), defaultSettings()))
        XCTAssertEqual(names(r.trip), ["日光東照宮"])
        XCTAssertEqual(r.notes.cut.count, 1)
        XCTAssertTrue(r.notes.cut[0].contains("大阪城") && r.notes.cut[0].contains("超過 150 公里"), r.notes.cut[0])
    }

    func test同一段排了兩次_留第一次() throws {
        let out: WholePlanOut = plan([[:], [.am: [ws("淺草寺"), ws("淺草寺 "), ws("上野公園")]]])
        let r: (trip: Trip, notes: WholeNotes) = try done(buildWholeTrip(out, try tokyoTrip(), defaultSettings()))
        XCTAssertEqual(names(r.trip), ["淺草寺", "上野公園"])
        XCTAssertEqual(r.notes.fixed, ["「淺草寺」排了兩次，留第一次"])
    }

    func test鎖住的站被移走或拿掉_要重叫() throws {
        var old: Trip = try tokyoTrip()
        try put(&old, 2, .am, lockedStop())
        let moved: WholePlanOut = plan([[:], [.pm: [ws("淺草寺", .L, id: "ai-lock"), ws("仲見世")]]])
        XCTAssertEqual(buildWholeTrip(moved, old, defaultSettings()), WholeBuilt.redo("淺草寺"))
        let gone: WholePlanOut = plan([[:], [.am: [ws("上野公園")]]])
        XCTAssertEqual(buildWholeTrip(gone, old, defaultSettings()), WholeBuilt.redo("淺草寺"))
    }

    func test鎖住的站留在原位_原樣放回去() throws {
        var old: Trip = try tokyoTrip()
        var mine: Stop = lockedStop()
        mine.say = "跟媽媽來過"
        mine.go = "上一版寫的，過期了"
        try put(&old, 2, .am, mine)
        old.id = "trip-1"
        old.flight = 12000
        // 一次帶 id，一次 AI 忘了帶 id、只寫名字
        for id in ["ai-lock", nil] as [String?] {
            let out: WholePlanOut = plan([[:], [.am: [ws("上野公園"), ws("淺草寺", .S, id: id, lat: nil, lng: nil)]]])
            let r: (trip: Trip, notes: WholeNotes) = try done(buildWholeTrip(out, old, defaultSettings()))
            XCTAssertEqual(names(r.trip), ["上野公園", "淺草寺"])
            let kept: Found = try XCTUnwrap(findItem(r.trip, "ai-lock"))
            XCTAssertEqual(kept.s.day, 2)
            XCTAssertEqual(kept.s.part, Part.am)
            // AI 寫的大小、位置不算數，原本那一站原樣留著；只有過期的「怎麼來」清掉
            var want: Stop = mine
            want.go = nil
            XCTAssertEqual(kept.it, want)
            XCTAssertTrue(r.notes.noSpot.isEmpty)
            // 這趟自己的東西都還在
            XCTAssertEqual(r.trip.id, "trip-1")
            XCTAssertEqual(r.trip.flight, 12000)
        }
    }

    func test去過的站也不能動_沒留著的舊站換掉() throws {
        var old: Trip = try tokyoTrip()
        try put(
            &old, 1, .pm,
            Stop(id: "s-been", n: "東京車站", kr: "", s: .S, c: .sight, lat: 35.6812, lng: 139.7671, status: .pulled))
        try put(&old, 2, .am, Stop(id: "s-old", n: "舊的站", kr: "", s: .S, c: .sight, lat: 35.68, lng: 139.76))
        XCTAssertEqual(wholeHeld(old), ["s-been"])
        let dropped: WholePlanOut = plan([[.pm: [ws("別的地方")]]])
        XCTAssertEqual(buildWholeTrip(dropped, old, defaultSettings()), WholeBuilt.redo("東京車站"))
        let kept: WholePlanOut = plan([[.pm: [ws("東京車站", id: "s-been"), ws("丸之內")]], [.am: [ws("皇居外苑")]]])
        let r: (trip: Trip, notes: WholeNotes) = try done(buildWholeTrip(kept, old, defaultSettings()))
        XCTAssertEqual(names(r.trip), ["東京車站", "丸之內", "皇居外苑"])
        XCTAssertEqual(findItem(r.trip, "s-been")?.it.status, StopStatus.pulled)
        XCTAssertNil(findItem(r.trip, "s-old"))
        // 呼叫端可以自己多留幾站
        let more: WholeBuilt = buildWholeTrip(kept, old, defaultSettings(), held: ["s-been", "s-old"])
        XCTAssertEqual(more, WholeBuilt.redo("舊的站"))
    }

    func test自己加的站AI沒留在原位_手機放回去_不重叫() throws {
        var old: Trip = try tokyoTrip()
        try put(&old, 2, .am, Stop(id: "m1", n: "朋友開的咖啡", kr: "", s: .S, c: .cafe, lat: 35.68, lng: 139.76, mine: true))
        try put(&old, 2, .pm, Stop(id: "m2", n: "故宮", kr: "", s: .L, c: .sight, lat: 35.68, lng: 139.76, mine: true))
        // 東京沒有資料包：手機規則不釘自己加的站，請 AI 排才釘
        XCTAssertTrue(tripHeld(old, [:]).isEmpty)
        let held: Set<String> = tripHeldAI(old, [:])
        XCTAssertEqual(held, ["m1", "m2"])
        // AI 把咖啡拿掉、故宮移到晚上
        let out: WholePlanOut = plan([[:], [.am: [ws("上野公園")], .pm: [ws("美術館")], .eve: [ws("故宮", .L)]]])
        // 沒說可以自己放回去的，照舊重叫
        XCTAssertEqual(buildWholeTrip(out, old, defaultSettings(), held: held), WholeBuilt.redo("朋友開的咖啡"))
        let r: (trip: Trip, notes: WholeNotes) = try done(
            buildWholeTrip(out, old, defaultSettings(), held: held, soft: held))
        XCTAssertEqual(names(r.trip), ["朋友開的咖啡", "上野公園", "故宮", "美術館"])
        let cafe: Found = try XCTUnwrap(findItem(r.trip, "m1"))
        XCTAssertEqual(cafe.s.part, Part.am)
        XCTAssertEqual(cafe.it.mine, true)
        XCTAssertNil(cafe.it.ai)
        XCTAssertEqual(findItem(r.trip, "m2")?.s.part, Part.pm)
        XCTAssertEqual(r.notes.fixed.count, 1)
        XCTAssertTrue(r.notes.fixed[0].contains("朋友開的咖啡") && r.notes.fixed[0].contains("故宮"), r.notes.fixed[0])
        // AI 有照做的，帶名字就認得回原本那一站
        let good: WholePlanOut = plan([[:], [.am: [ws("朋友開的咖啡"), ws("上野公園")], .pm: [ws("故宮", .L, id: "m2")]]])
        let ok: (trip: Trip, notes: WholeNotes) = try done(
            buildWholeTrip(good, old, defaultSettings(), held: held, soft: held))
        XCTAssertEqual(names(ok.trip), ["朋友開的咖啡", "上野公園", "故宮"])
        XCTAssertNotNil(findItem(ok.trip, "m1"))
        XCTAssertTrue(ok.notes.fixed.isEmpty)
    }

    func test一站都沒有_報錯() throws {
        let old: Trip = try tokyoTrip()
        let empty: WholePlanOut = try XCTUnwrap(readWholePlan("{\"reply\":\"排不出來\",\"days\":[]}"))
        XCTAssertEqual(buildWholeTrip(empty, old, defaultSettings()), WholeBuilt.fail(.empty))
        XCTAssertEqual(
            buildWholeTrip(try XCTUnwrap(readWholePlan("{\"error\":\"x\"}")), old, defaultSettings()),
            WholeBuilt.fail(.empty))
        // 每一站都被檢查拿掉，也算沒排成
        let allOff: WholePlanOut = plan([[.am: [ws("機場拉麵")]]])
        XCTAssertEqual(buildWholeTrip(allOff, old, defaultSettings()), WholeBuilt.fail(.empty))
    }

    func test帶id的對回資料包_id不存在的當AI加的() throws {
        let out: WholePlanOut = plan([
            [.pm: [
                ws("景福宮（穿韓服去）", .S, id: "p0", lat: 1, lng: 1, tip: "他點餐前先問", why: "想拍韓服照"),
                ws("不存在的店", id: "zz9", lat: 37.57, lng: 126.98, c: .eat),
            ]]
        ])
        let r: (trip: Trip, notes: WholeNotes) = try done(buildWholeTrip(out, seoulTrip(), defaultSettings()))
        let pack: Place = try XCTUnwrap(placeOf("p0", r.trip))
        let a: Stop = try XCTUnwrap(findItem(r.trip, "p0")).it
        XCTAssertEqual(a.n, pack.n)
        XCTAssertEqual(a.s, pack.s)
        XCTAssertEqual(a.lat, pack.lat)
        XCTAssertEqual(a.tip, pack.tip)
        XCTAssertEqual(a.aiTip, "他點餐前先問")
        XCTAssertEqual(a.why, "想拍韓服照")
        XCTAssertNil(a.ai)
        let b: Stop = allItems(r.trip)[1].it
        XCTAssertNotEqual(b.id, "zz9")
        XCTAssertEqual(b.n, "不存在的店")
        XCTAssertEqual(b.ai, true)
        XCTAssertNil(b.seen)
        XCTAssertEqual(b.why, WHOLE_AI_WHY)
        // 首爾的 id 拿到別的城市不認
        let far: WholeBuilt = buildWholeTrip(
            plan([[.pm: [ws("景福宮", id: "p0")]]]), try tokyoTrip(), defaultSettings())
        let other: Stop = try done(far).trip.slots.flatMap { (s: Slot) -> [Stop] in s.items }[0]
        XCTAssertNotEqual(other.id, "p0")
        XCTAssertEqual(other.ai, true)
    }

    func test前一站被拿掉_從上一站怎麼來就不留() throws {
        let out: WholePlanOut = plan([
            [:],
            [.am: [
                ws("上野公園", go: "從旅館搭地鐵約 15 分（估）"),
                ws("大阪城", lat: 34.6873, lng: 135.5262, go: "走路 5 分（估）"),
                ws("阿美橫町", go: "從大阪城走路 5 分（估）"),
            ], .pm: [ws("淺草寺", go: "搭地鐵約 10 分（估）")]],
        ])
        let r: (trip: Trip, notes: WholeNotes) = try done(buildWholeTrip(out, try tokyoTrip(), defaultSettings()))
        let gos: [String?] = allItems(r.trip).map { (x: Found) -> String? in x.it.go }
        XCTAssertEqual(gos, ["從旅館搭地鐵約 15 分（估）", nil, "搭地鐵約 10 分（估）"])
    }

    func test旅途中_已經過了的時段整段不動() throws {
        var old: Trip = try tokyoTrip()
        try put(&old, 1, .pm, Stop(id: "s-a", n: "昨天去的", kr: "", s: .S, c: .sight, status: .pulled))
        try put(&old, 1, .eve, Stop(id: "s-b", n: "昨天沒去成的", kr: "", s: .S, c: .eat))
        let now: TripNow = TripNow(day: 2, part: .am, clock: "09:00")
        let out: WholePlanOut = plan([[.eve: [ws("想補排到昨天")]], [.am: [ws("今天的站")]]])
        let r: (trip: Trip, notes: WholeNotes) = try done(buildWholeTrip(out, old, defaultSettings(), now: now))
        XCTAssertEqual(names(r.trip), ["昨天去的", "昨天沒去成的", "今天的站"])
        XCTAssertEqual(r.notes.cut.count, 1)
        XCTAssertTrue(r.notes.cut[0].contains("已經過了"))
    }

    /* ---------- 提示詞 ---------- */

    func test博多的提示詞_沒有候選清單_在路上的時段直接講() throws {
        let text: String = wholePlanPrompt(try hakataTrip(), defaultSettings())
        XCTAssertFalse(text.contains("app 查過的地點"))
        XCTAssertFalse(text.contains("[p0]"))
        XCTAssertFalse(text.contains("\"id\""))
        XCTAssertTrue(text.contains("城市：福岡（日本）"), text)
        XCTAssertTrue(text.contains("2027-01-02（六）到 2027-01-06（三），共 5 天，2 個人"), text)
        XCTAssertTrue(text.contains("第 1 天 1/2（六）：am 在路上（標 off）、pm 可以排、eve 可以排"), text)
        XCTAssertTrue(text.contains("第 3 天 1/4（一）：am 可以排、pm 可以排、eve 可以排"), text)
        XCTAssertTrue(text.contains("第 5 天 1/6（三）：am 可以排、pm 在路上（標 off）、eve 在路上（標 off）"), text)
        XCTAssertTrue(text.contains("一段最多 3 站，吃飯也算"))
        XCTAssertTrue(text.contains("不確定有沒有這家店就不要排"))
        XCTAssertTrue(text.contains("都用繁體字"))
        XCTAssertTrue(text.contains("\"lat\":33.6,\"lng\":130.4"), text)
        // 沒有資料的城市沒有「哪一帶」可以送
        XCTAssertFalse(text.contains("- 住"))
        // 一餐上限是預設值（沒選過）不送
        XCTAssertFalse(text.contains("一餐最多"))
        // 沒填過喜好：講明沒填，預設的移動習慣也不當成他說的
        XCTAssertFalse(text.contains("移動習慣搭大眾運輸"), text)
        XCTAssertTrue(text.contains("他沒填過平常的喜好"), text)
    }

    func test有資料包的城市_附候選清單和住哪一帶() {
        let text: String = wholePlanPrompt(seoulTrip(), defaultSettings())
        XCTAssertTrue(text.contains("app 查過的地點"))
        XCTAssertTrue(text.contains("\n[p0] 景福宮("), text)
        XCTAssertTrue(text.contains("\"id\":\"清單裡的 id，沒有就不寫\""))
        XCTAssertTrue(text.contains("- 住明洞一帶。"))
        XCTAssertTrue(text.contains("不要排在不開的那天"))
        let line: String = text.components(separatedBy: "\n").first { (s: String) -> Bool in s.hasPrefix("[p0] ") } ?? ""
        XCTAssertTrue(line.contains(",大,") && line.contains("週二休") && line.hasSuffix(",讀過官方頁)"), line)
        // 歇業搬走的不給
        for p in PLACES where factOf(p.id)?.gone != nil {
            XCTAssertFalse(text.contains("\n[\(p.id)] "), p.n)
        }
    }

    func test節奏輕鬆的提示詞寫一段最多兩站() throws {
        var st: Settings = defaultSettings()
        st.pace = .slow
        XCTAssertTrue(wholePlanPrompt(try hakataTrip(), st).contains("一段最多 2 站，吃飯也算"))
        // 這趟說想輕鬆一點也算
        var trip: Trip = try hakataTrip()
        trip.tweaks = [.easy]
        XCTAssertTrue(wholePlanPrompt(trip, defaultSettings()).contains("一段最多 2 站，吃飯也算"))
    }

    func test重排的提示詞列出鎖住和去過的站() throws {
        var old: Trip = try tokyoTrip()
        try put(&old, 2, .am, lockedStop())
        try put(&old, 1, .pm, Stop(id: "s-been", n: "東京車站", kr: "", s: .S, c: .sight, status: .pulled))
        try put(&old, 2, .pm, Stop(id: "s-free", n: "可以換掉的站", kr: "", s: .S, c: .shop))
        let text: String = wholePlanPrompt(
            old, defaultSettings(), basket: ["teamLab", " ", "teamLab"], note: "這次不要那麼趕", redo: true)
        XCTAssertTrue(text.contains("下面這幾站不能動"))
        XCTAssertTrue(text.contains("  第 2 天上午（am）：[ai-lock] 淺草寺（鎖住）"), text)
        XCTAssertTrue(text.contains("  第 1 天下午（pm）：[s-been] 東京車站（去過了）"), text)
        XCTAssertFalse(text.contains("[s-free]"))
        XCTAssertTrue(text.contains("\"id\":\"清單裡的 id，沒有就不寫\""))
        XCTAssertTrue(text.contains("使用者另外說：這次不要那麼趕"))
        XCTAssertTrue(text.contains("這是重排"))
        XCTAssertTrue(text.contains("可以換掉的站"))
        XCTAssertTrue(text.contains("還沒排的（優先排進去；排不進去的寫進 left，講原因）：teamLab\n"), text)
        // 第一次排，沒有不能動的站就不講
        let first: String = wholePlanPrompt(try tokyoTrip(), defaultSettings())
        XCTAssertFalse(first.contains("不能動"))
        XCTAssertFalse(first.contains("這是重排"))
        XCTAssertFalse(first.contains("還沒排的"))
    }

    func test住宿店名不會出現在提示詞裡() throws {
        var trip: Trip = try hakataTrip()
        trip.stayName = "博多東急REI飯店"
        trip.staySpot = StaySpot(name: "Hakata Tokyu REI Hotel", kr: "福岡市博多区博多駅南1-2-3", lat: 33.5872, lng: 130.4212)
        trip.wish = "住博多東急REI飯店，從那裡走得到的優先。媽媽不吃牛"
        try put(&trip, 2, .eve, Stop(id: "s-stay", n: "博多東急REI飯店", kr: "", s: .S, c: .shop, lock: true))
        let text: String = wholePlanPrompt(
            trip, defaultSettings(), basket: ["博多東急REI飯店旁邊的拉麵"], note: "晚上早點回博多東急REI飯店")
        XCTAssertFalse(text.contains("博多東急"), text)
        XCTAssertFalse(text.lowercased().contains("tokyu"))
        XCTAssertFalse(text.contains("博多駅南"))
        XCTAssertFalse(text.contains("33.587"))
        XCTAssertFalse(text.contains("130.421"))
        XCTAssertTrue(text.contains("- 住緯度 33.59、經度 130.42 附近一帶。"), text)
        XCTAssertTrue(text.contains("每天從這裡出發、回到這裡"), text)
        XCTAssertTrue(text.contains("這趟想要的（使用者自己打的）：住\(STAY_WORD)，從那裡走得到的優先。媽媽不吃牛"), text)
        XCTAssertTrue(text.contains("[s-stay] \(STAY_WORD)（鎖住）"), text)
    }

    /// 每個城市同一條規則：查到位置就送大概的位置，沒有位置也沒選過哪一帶就不送
    func test住的大概位置_哪個城市都一樣() throws {
        let spot: StaySpot = StaySpot(name: "某旅館", kr: "某地址 1-2-3", lat: -8.50694, lng: 115.26248)
        for var trip: Trip in [try hakataTrip(), try tokyoTrip()] {
            trip.staySpot = nil
            XCTAssertNil(wholeHomeArea(trip, defaultSettings()))
            XCTAssertFalse(wholePlanPrompt(trip, defaultSettings()).contains("附近一帶"))
            trip.staySpot = spot
            XCTAssertEqual(wholeHomeArea(trip, defaultSettings()), "緯度 -8.51、經度 115.26 附近")
        }
        var pack: Trip = seoulTrip()
        pack.staySpot = nil
        XCTAssertEqual(wholeHomeArea(pack, defaultSettings()), hotelPt(defaultSettings(), pack).n)
        pack.staySpot = spot
        XCTAssertEqual(wholeHomeArea(pack, defaultSettings()), "緯度 -8.51、經度 115.26 附近")
    }

    func test跟誰去和這趟特別想要的送給AI() throws {
        var trip: Trip = try hakataTrip()
        trip.who = [.elders, .kids, .partner]
        trip.kidAge = "5 歲"
        trip.wish = String(repeating: "想", count: 250)
        let text: String = wholePlanPrompt(trip, defaultSettings())
        XCTAssertTrue(text.contains("- 跟誰去：另一半、帶小孩（小孩 5 歲）、帶長輩。"), text)
        XCTAssertTrue(text.contains("這趟有長輩同行"))
        XCTAssertTrue(text.contains("這趟有小孩同行"))
        // 自己打的字最多送 200 個
        XCTAssertTrue(text.contains("：" + String(repeating: "想", count: TRIP_WISH_MAX) + "\n"))
        XCTAssertFalse(text.contains(String(repeating: "想", count: TRIP_WISH_MAX + 1)))
        // 都沒填就不講
        let plain: String = wholePlanPrompt(try hakataTrip(), defaultSettings())
        XCTAssertFalse(plain.contains("跟誰去"))
        XCTAssertFalse(plain.contains("這趟想要的"))
        XCTAssertFalse(plain.contains("同行："))
    }

    /* ---------- 這趟的事：跟誰去、幾歲、特別想要的 ---------- */

    func test舊的存檔沒有新欄位_照樣讀得回來() throws {
        let raw: String = """
            {"trip":{"start":"2026-12-04","days":2,"arrive":"pm","leave":"pm","people":2,"base":"G","flight":0,
            "wish":"想吃烤肉",
            "slots":[{"day":1,"part":"eve","rest":false,"items":[
              {"id":"ai1","n":"某家店","kr":"","s":"S","c":"eat","status":"kept","swaps":0,"why":"AI 提的，還沒核對過","ai":true}
            ]}]}}
            """
        let d: AppState = try XCTUnwrap(AppState.hydrate(Data(raw.utf8)))
        let t: Trip = try XCTUnwrap(d.trip)
        XCTAssertNil(t.who)
        XCTAssertNil(t.kidAge)
        XCTAssertEqual(t.wish, "想吃烤肉")
        let it: Stop = try XCTUnwrap(t.slots.first?.items.first)
        XCTAssertNil(it.go)
        XCTAssertNil(it.aiTip)
        XCTAssertEqual(aiTag(it), "AI 加的・未核對")
        let draft: TripDraft = try JSONDecoder().decode(
            TripDraft.self,
            from: Data("{\"start\":\"2026-12-04\",\"days\":2,\"arrive\":\"pm\",\"leave\":\"pm\",\"people\":2}".utf8))
        XCTAssertNil(draft.who)
        XCTAssertNil(draft.wish)
    }

    func test沒填的不多出欄位_填了的存得回來() throws {
        let blank: String = String(decoding: try JSONEncoder().encode(seoulTrip()), as: UTF8.self)
        XCTAssertFalse(blank.contains("\"who\""))
        XCTAssertFalse(blank.contains("kidAge"))
        var d: TripDraft = TripDraft(base: .C, start: "2027-03-18", days: 4, arrive: .am, leave: .pm, people: 3)
        d.who = [.partner, .kids]
        d.kidAge = "5 歲"
        d.wish = "他對蝦蟹過敏"
        // 首爾（generate）和別的城市（blankTrip）開出來都帶著
        for t in [generate(d, defaultSettings()), blankTrip(d)] {
            XCTAssertEqual(t.who, [.partner, .kids])
            XCTAssertEqual(t.kidAge, "5 歲")
            XCTAssertEqual(t.wish, "他對蝦蟹過敏")
            let back: Trip = try JSONDecoder().decode(Trip.self, from: try JSONEncoder().encode(t))
            XCTAssertEqual(back, t)
            XCTAssertEqual(draftOf(t).who, [.partner, .kids])
            XCTAssertEqual(draftOf(t).kidAge, "5 歲")
        }
    }

    func test重排不會把跟誰去弄丟() {
        var d: TripDraft = TripDraft(base: .C, start: "2027-03-18", days: 4, arrive: .am, leave: .pm, people: 3)
        d.who = [.kids, .elders]
        d.kidAge = "8 歲"
        let old: Trip = generate(d, defaultSettings())
        // 表單沒帶這兩樣（舊的呼叫端）也留著
        let bare: TripDraft = TripDraft(base: .C, start: "2027-03-18", days: 4, arrive: .am, leave: .pm, people: 3)
        let again: Trip = replanTrip(old, bare, defaultSettings())
        XCTAssertEqual(again.who, [.kids, .elders])
        XCTAssertEqual(again.kidAge, "8 歲")
        // 改成不帶小孩，年紀跟著拿掉
        var changed: TripDraft = draftOf(old)
        changed.who = [.elders]
        let next: Trip = replanTrip(old, changed, defaultSettings())
        XCTAssertEqual(next.who, [.elders])
        XCTAssertNil(next.kidAge)
    }

    func test跟誰去存之前整理() {
        let a: (who: [TripWho]?, kidAge: String?) = cleanWho([.kids, .me, .kids], kidAge: "  5 歲 ")
        XCTAssertEqual(a.who, [.me, .kids])
        XCTAssertEqual(a.kidAge, "5 歲")
        let b: (who: [TripWho]?, kidAge: String?) = cleanWho([.elders], kidAge: "5 歲")
        XCTAssertEqual(b.who, [.elders])
        XCTAssertNil(b.kidAge)
        XCTAssertNil(cleanWho([], kidAge: "5 歲").who)
        XCTAssertEqual(cleanKidAge(String(repeating: "歲", count: 50))?.count, KID_AGE_MAX)
        XCTAssertEqual(whoText([.me], nil), "自己")
        XCTAssertEqual(whoText(nil, "5 歲"), "")
        // 每一顆都有字，不然 need 會閃退
        for k in TripWho.allCases { XCTAssertFalse(TRIP_WHO[need: k].isEmpty) }
        XCTAssertEqual(Set<TripWho>(TRIP_WHOS), Set<TripWho>(TripWho.allCases))
    }

    /* ---------- 喜好摘要補的四樣 ---------- */

    func test喜好摘要補上一餐上限_幾點出門_怎麼移動_排隊() {
        var st: Settings = defaultSettings()
        st.told = ["budget", "wake", "move"]
        let plain: String = settingsSummary(st)
        // 一餐上限、排隊能等多久等於預設值：iPhone 版沒有地方改，當成沒選過，不送
        XCTAssertFalse(plain.contains("一餐最多"), plain)
        XCTAssertFalse(plain.contains("排一下隊"), plain)
        XCTAssertTrue(plain.contains("；出門不特別早也不特別晚；移動習慣搭地鐵公車"), plain)
        st.told = ["budget", "wake", "move", "mealMax", "queue"]
        st.mealMax = 800
        XCTAssertTrue(settingsSummary(st).contains("一天吃喝 NT$ 1,500；"), settingsSummary(st))
        XCTAssertTrue(settingsSummary(st).contains("；一餐最多 NT$ 800；"), settingsSummary(st))
        st.mealMax = 0
        st.wake = .late
        st.move = .taxi
        st.queue = .no
        let next: String = settingsSummary(st, pack: false)
        XCTAssertFalse(next.contains("一餐最多"))
        XCTAssertTrue(next.contains("；睡到自然醒，上午不排主要景點；移動多搭計程車；不想排隊"), next)
        st.wake = .early
        st.move = .transit
        st.queue = .all
        let third: String = settingsSummary(st, pack: false)
        XCTAssertTrue(third.contains("；習慣早起出門；移動習慣搭大眾運輸；排隊久一點沒關係"), third)
        // 聊天的提示詞用同一份，接起來還是一句話
        let prompt: String = aiPrompt("第 2 天想輕鬆一點", seoulTrip(), defaultSettings(), [])
        XCTAssertTrue(prompt.contains("照一般第一次去的人排。這趟 2 人"), prompt)
    }
}
