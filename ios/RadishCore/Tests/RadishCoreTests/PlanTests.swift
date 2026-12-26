// 排行程規則的測試。照 mobile/tests/plan.test.ts 一個一個搬。
import XCTest

@testable import RadishCore

private func planDraft(
    days: Int = 5, arrive: Part = .pm, leave: Part = .pm, start: String = "2026-12-04", tweaks: [Tweak]? = nil
) -> TripDraft {
    return TripDraft(
        tweaks: tweaks, city: nil, base: nil, stayName: nil, name: nil, cover: nil,
        start: start, days: days, arrive: arrive, leave: leave, people: 2
    )
}

/// TS 的 n.replace(/（.*?）/g, '')
private func stripParens(_ s: String) -> String {
    guard let re = try? NSRegularExpression(pattern: "（.*?）", options: []) else { return s }
    let range: NSRange = NSRange(s.startIndex..<s.endIndex, in: s)
    return re.stringByReplacingMatches(in: s, options: [], range: range, withTemplate: "")
}

final class PlanTests: XCTestCase {
    func test排出來的行程守住機制規則() throws {
        let daysList: [Int] = [3, 4, 5, 7, 10, 14]
        let paces: [Pace] = [.slow, .mid, .fast]
        for days in daysList {
            for pace in paces {
                var st: Settings = defaultSettings()
                st.pace = pace
                let t: Trip = generate(planDraft(days: days), st)
                XCTAssertEqual(t.slots.count, days * 3)
                let all: [Found] = allItems(t)
                let ids: [String] = all.map { (x: Found) -> String in x.it.id }
                XCTAssertEqual(Set(ids).count, ids.count, "同一站不會排兩次")
                for d in 1...days {
                    XCTAssertTrue(bigCount(t, d) <= 2, "第 \(d) 天大站不超過 2")
                }
                XCTAssertEqual(bigCount(t, 1), 0, "第一天不排大站")
                XCTAssertEqual(bigCount(t, days), 0, "最後一天不排大站")
                let allWhy: Bool = all.allSatisfy { (x: Found) -> Bool in x.it.why.count > 0 }
                XCTAssertTrue(allWhy, "每一站都有為什麼")
            }
        }
    }

    func test下午到的第一天_上午是在路上() throws {
        let t: Trip = generate(planDraft(arrive: .pm), defaultSettings())
        let am: Slot? = t.slots.first { (s: Slot) -> Bool in s.day == 1 && s.part == .am }
        let eve: Slot? = t.slots.first { (s: Slot) -> Bool in s.day == 1 && s.part == .eve }
        XCTAssertEqual(am?.off, true)
        XCTAssertNil(eve?.off)
    }

    func test拿掉的站進下次再來_可以排回原本的時段() throws {
        var t: Trip = generate(planDraft(), defaultSettings())
        var seeds: [Seed] = []
        let x: Found = try XCTUnwrap(dayStops(t, 2).first)
        let before: Int = allItems(t).count
        _ = seedOut(&t, &seeds, x.it.id, "測試")
        XCTAssertEqual(allItems(t).count, before - 1)
        XCTAssertEqual(seeds.count, 1)
        let seedId: String = try XCTUnwrap(seeds.first).id
        let msg: String = restoreSeed(&t, &seeds, seedId)
        XCTAssertTrue(msg.contains("第 \(x.s.day) 天"), msg)
        XCTAssertEqual(allItems(t).count, before)
        XCTAssertEqual(seeds.count, 0)
    }

    func test移動_對調_換一個_自己加() throws {
        let st: Settings = defaultSettings()
        var t: Trip = generate(planDraft(), st)
        let x: Found = try XCTUnwrap(dayStops(t, 2).first)
        let id: String = x.it.id
        let moved: String? = moveItem(&t, id, 3, .pm)
        XCTAssertNil(moved)
        let day3: [Found] = dayStops(t, 3)
        XCTAssertTrue(day3.contains { (y: Found) -> Bool in y.it.id == id })
        let blocked: String = moveItem(&t, id, 1, .am) ?? ""
        XCTAssertTrue(blocked.contains("在路上"), blocked)
        let swapped: String? = swapParts(&t, 2, .am, .pm)
        XCTAssertNil(swapped)
        // 加了星級之後第 3 天第一站變成樂天世界：蠶室和隔壁兩帶沒有別的大站，換不了。
        // 這條測的是「換一個」接得起來，所以挑第 3 天第一個有得換的站，不綁死第一站
        let hasAlt: Found? = dayStops(t, 3).first { (y: Found) -> Bool in !alternatives(t, st, y.it).isEmpty }
        let target: Stop = try XCTUnwrap(hasAlt, "第 3 天至少有一站換得了").it
        let alts: [Place] = alternatives(t, st, target)
        XCTAssertTrue(alts.count > 0)
        let alt: Place = try XCTUnwrap(alts.first)
        let replaced: String? = replaceWith(&t, target.id, alt)
        XCTAssertNil(replaced)
        let after: [Found] = allItems(t)
        XCTAssertTrue(after.contains { (y: Found) -> Bool in y.it.id == alt.id })
        var seeds: [Seed] = []
        let added: String = addOwn(&t, &seeds, "我想去的店")
        XCTAssertTrue(added.contains("排在第"), added)
    }

    func test本機指令聽得懂的那幾種() throws {
        var t: Trip = generate(planDraft(), defaultSettings())
        var seeds: [Seed] = []
        let a: BrainOut = localBrain("第 2 天上午下午對調", t)
        let ra = applyOps(&t, &seeds, a.ops)
        XCTAssertEqual(ra.changes.count, 1)
        let third: Found = try XCTUnwrap(dayStops(t, 3).first)
        let name: String = stripParens(third.it.n)
        let b: BrainOut = localBrain("不要\(name)", t)
        let r = applyOps(&t, &seeds, b.ops)
        XCTAssertEqual(r.changes.count, 1)
        XCTAssertEqual(seeds.count, 1)
        XCTAssertEqual(localBrain("重排", t).regen, true)
        XCTAssertEqual(localBrain("今天天氣如何", t).ops.count, 0)
        let bad: [Op] = [Op.move(id: "nope", day: 2, part: .am)]
        let rbad = applyOps(&t, &seeds, bad)
        XCTAssertEqual(rbad.notes, ["找不到那一站"])
    }

    func test花費與路程算得出數字() throws {
        let st: Settings = defaultSettings()
        let t: Trip = generate(planDraft(), st)
        let c: (rows: [CostRow], total: Double, people: Int) = cost(t, st)
        XCTAssertTrue(c.total > 0 && c.total.isFinite)
        let legs: [Leg?] = dayLegs(t, st, 2)
        XCTAssertEqual(legs.count, dayStops(t, 2).count + 1)
        XCTAssertTrue(planText(t).contains("第 5 天"))
    }

    func test日期() throws {
        XCTAssertEqual(addDays("2026-12-30", 3), "2027-01-02")
        XCTAssertEqual(diffDays("2026-12-04", "2026-12-08"), 4)
        XCTAssertEqual(fmtDay("2026-12-04"), "12/4（五）")
        let grid: [String?] = monthGrid(2026, 12)
        let filled: [String] = grid.compactMap { (x: String?) -> String? in x }
        XCTAssertEqual(filled.count, 31)
        XCTAssertEqual(phaseOf("2026-12-04", 5, "2026-11-15", nil), Phase.plan(daysToGo: 19))
        XCTAssertEqual(phaseOf("2026-12-04", 5, "2026-12-06", nil), Phase.trip(day: 3))
        XCTAssertEqual(phaseOf("2026-12-04", 5, "2026-12-09", nil), Phase.done)
        XCTAssertEqual(phaseOf("2026-12-04", 5, "2026-11-15", 2), Phase.trip(day: 2))
    }

    /* ---------- 自己加一站查得到（2026-12-15） ---------- */

    func test自己加一站_指定時段_排得進就排那格_算小站() throws {
        var t: Trip = ownTrip()
        var seeds: [Seed] = []
        let msg: String = addOwn(&t, &seeds, "那家店", 2, nil, part: .eve)
        XCTAssertEqual(msg, "「那家店」排在第 2 天晚上")
        let x: Found = try XCTUnwrap(allItems(t).first)
        XCTAssertEqual(x.s.day, 2)
        XCTAssertEqual(x.s.part, .eve)
        XCTAssertEqual(x.it.s, .S, "自己加的站算小站")
        XCTAssertEqual(x.it.c, .shop)
        XCTAssertEqual(x.it.mine, true)
        XCTAssertNil(x.it.lat, "只記名字的沒有位置")
        XCTAssertEqual(seeds.count, 0)
    }

    func test自己加一站_指定的時段在路上或過了_照舊找那天最空的_講清楚() throws {
        var t: Trip = ownTrip()
        var seeds: [Seed] = []
        let road: String = addOwn(&t, &seeds, "甲", 1, nil, part: .am)
        XCTAssertEqual(road, "第 1 天上午你在路上，「甲」排在第 1 天下午")
        let now: TripNow = TripNow(day: 2, part: .pm, clock: "14:00")
        let past: String = addOwn(&t, &seeds, "乙", 2, now, part: .am)
        XCTAssertEqual(past, "第 2 天上午已經過了，「乙」排在第 2 天下午")
        XCTAssertEqual(ownPartBlock(t, 1, .am, nil), "在路上")
        XCTAssertEqual(ownPartBlock(t, 2, .am, now), "過了")
        XCTAssertNil(ownPartBlock(t, 2, .pm, now), "現在所在的時段還能排")
        XCTAssertEqual(ownDefaultPart(t, 2, now, want: .eve), .eve, "點進來的那格能排就用它")
        XCTAssertEqual(ownDefaultPart(t, 2, now, want: .am), .pm, "那格過了就這天最空的")
        XCTAssertEqual(ownDefaultPart(t, 3, now), .am, "沒指定就這天最空的白天")
        XCTAssertNil(ownDefaultPart(t, 1, now), "整天都過了")
    }

    func test自己加一站_查得到位置的_帶座標和韓文地址_算得出交通() throws {
        var t: Trip = ownTrip()
        var seeds: [Seed] = []
        let st: Settings = defaultSettings()
        let near: Place = try XCTUnwrap(PLACES.first)
        let msg: String = addPlaced(
            &t, &seeds, "明洞那家咖啡", kr: "서울특별시 중구 명동길 14", lat: near.lat, lng: near.lng, c: .cafe, 2, nil,
            part: .pm)
        XCTAssertEqual(msg, "「明洞那家咖啡」排在第 2 天下午")
        let x: Found = try XCTUnwrap(allItems(t).first)
        XCTAssertEqual(x.it.lat, near.lat)
        XCTAssertEqual(x.it.lng, near.lng)
        XCTAssertEqual(x.it.kr, "서울특별시 중구 명동길 14")
        XCTAssertEqual(x.it.c, .cafe)
        XCTAssertEqual(x.it.s, .S)
        XCTAssertEqual(x.it.mine, true)
        XCTAssertEqual(x.it.why, OWN_PLACED_WHY, "位置哪裡查的要照實寫")
        XCTAssertNotNil(x.it.a, "旁邊就有資料包的地點，要歸得出哪一帶")
        let legs: [Leg?] = dayLegs(t, st, 2)
        XCTAssertEqual(legs.count, 2)
        XCTAssertTrue(legs.allSatisfy { (l: Leg?) -> Bool in l != nil }, "有位置，前後的交通算得出來")
        XCTAssertNotNil(routeMinutes(t, st, 2))
        // 釜山：離資料包的地點都很遠，不硬歸哪一帶
        XCTAssertNil(nearestArea(35.1796, 129.0756))
        XCTAssertNil(placedStop("遠的", kr: "", lat: 35.1796, lng: 129.0756, c: .shop).a)
    }

    func test自己加的站不算主要景點_舊存檔存成大站的也不算() throws {
        var t: Trip = ownTrip()
        var seeds: [Seed] = []
        _ = addOwn(&t, &seeds, "那家店", 2)
        XCTAssertEqual(bigCount(t, 2), 0)
        var old: Stop = Stop(
            id: "m-old", n: "舊的自己加的", kr: "", a: nil, s: .L, c: .sight, lat: nil, lng: nil,
            status: .kept, swaps: 0, why: "你自己加的", mine: true
        )
        let si: Int = try XCTUnwrap(slotAt(t, 2, .pm))
        t.slots[si].items.append(old)
        XCTAssertFalse(isBig(old))
        XCTAssertEqual(bigCount(t, 2), 0, "舊存檔裡存成大站的自己加的站不算")
        XCTAssertTrue(planText(t, true).contains("舊的自己加的(小地方,"), planText(t, true))
        old.id = "x-big"
        old.n = "不是自己加的大站"
        old.mine = nil
        t.slots[si].items.append(old)
        XCTAssertTrue(isBig(old))
        XCTAssertEqual(bigCount(t, 2), 1)
        XCTAssertTrue(planText(t, true).contains("不是自己加的大站(主要景點,"), planText(t, true))
    }

    func test打字先比對資料包的地點_選了帶整份資料_已經在這趟不重複加() throws {
        let palace: Place = try XCTUnwrap(PLACES.first { (p: Place) -> Bool in p.n == "景福宮" })
        XCTAssertEqual(matchPlaces("景福宮").first?.id, palace.id, "一模一樣的排最前面")
        XCTAssertTrue(matchPlaces(" 景福 ").contains { (p: Place) -> Bool in p.id == palace.id }, "前後空白不算")
        XCTAssertTrue(matchPlaces(palace.kr).contains { (p: Place) -> Bool in p.id == palace.id }, "韓文名也對得到")
        XCTAssertTrue(matchPlaces("宮").isEmpty, "只打一個字不跳一排")
        XCTAssertTrue(matchPlaces("  ").isEmpty)
        XCTAssertTrue(matchPlaces("資料包裡沒有這個名字").isEmpty)
        XCTAssertTrue(matchPlaces("景福宮", limit: 0).isEmpty)
        XCTAssertTrue(matchPlaces("洞", limit: 2).count <= 2)

        let open: ClosedCheck = { (_: String, _: String) -> String? in nil }
        let openParts: PartCheck = { (_: String, _: String, _: Part) -> String? in nil }
        var t: Trip = ownTrip()
        var seeds: [Seed] = []
        let msg: String = addKnown(&t, &seeds, palace, 2, nil, part: .am, closed: open, parts: openParts)
        XCTAssertEqual(msg, "「景福宮」排在第 2 天上午")
        let x: Found = try XCTUnwrap(findItem(t, palace.id))
        XCTAssertNil(x.it.mine, "資料包的地點帶整份資料，不當成自己加的")
        XCTAssertEqual(x.it.lat, palace.lat)
        XCTAssertEqual(x.it.kr, palace.kr)
        XCTAssertEqual(x.it.s, palace.s)
        let again: String = addKnown(&t, &seeds, palace, 3, nil, part: .pm, closed: open, parts: openParts)
        XCTAssertEqual(again, "「景福宮」已經排在第 2 天上午，沒有再加一次")
        XCTAssertEqual(allItems(t).count, 1)

        // 排進去的那天它不開：照排，講出來
        var u: Trip = ownTrip()
        let shut: ClosedCheck = { (_: String, iso: String) -> String? in iso == "2026-12-02" ? "每週三休" : nil }
        let told: String = addKnown(&u, &seeds, palace, 2, nil, part: .am, closed: shut, parts: openParts)
        XCTAssertEqual(told, "「景福宮」排在第 2 天上午，但那天它\(closedWord(palace.c))（每週三休）")
        XCTAssertNotNil(findItem(u, palace.id))
        // 那個時段不開也講
        var v: Trip = ownTrip()
        let late: PartCheck = { (_: String, _: String, part: Part) -> String? in part == .am ? "還沒開，12:00 才開" : nil }
        let partTold: String = addKnown(&v, &seeds, palace, 2, nil, part: .am, closed: open, parts: late)
        XCTAssertEqual(partTold, "「景福宮」排在第 2 天上午，但那時候它不開（還沒開，12:00 才開）")
        XCTAssertEqual(seeds.count, 0)
    }

    func test替沒位置的站補位置_只補座標韓文和哪一帶_其他不動() throws {
        var t: Trip = ownTrip()
        var seeds: [Seed] = []
        let st: Settings = defaultSettings()
        _ = addOwn(&t, &seeds, "那家店", 2, nil, part: .am)
        let x: Found = try XCTUnwrap(allItems(t).first)
        XCTAssertNil(routeMinutes(t, st, 2), "沒有位置，算不出這天路上幾分鐘")
        let near: Place = try XCTUnwrap(PLACES.first)
        let msg: String? = locateStop(&t, x.it.id, kr: "서울 어딘가", lat: near.lat, lng: near.lng, why: OWN_PLACED_WHY)
        XCTAssertEqual(msg, "「那家店」的位置補上了，地圖上看得到，前後的交通也算得出來（估）")
        let y: Found = try XCTUnwrap(findItem(t, x.it.id))
        XCTAssertEqual(y.it.lat, near.lat)
        XCTAssertEqual(y.it.lng, near.lng)
        XCTAssertEqual(y.it.kr, "서울 어딘가")
        XCTAssertNotNil(y.it.a)
        XCTAssertEqual(y.it.why, OWN_PLACED_WHY)
        XCTAssertEqual(y.it.n, "那家店")
        XCTAssertEqual(y.it.mine, true)
        XCTAssertEqual(y.s.day, 2)
        XCTAssertEqual(y.s.part, .am)
        XCTAssertNotNil(routeMinutes(t, st, 2), "補了位置就算得出來")
        // 原本有韓文的不蓋掉
        _ = locateStop(&t, x.it.id, kr: "別的字", lat: near.lat, lng: near.lng)
        XCTAssertEqual(try XCTUnwrap(findItem(t, x.it.id)).it.kr, "서울 어딘가")
        XCTAssertNil(locateStop(&t, "nope", kr: "", lat: near.lat, lng: near.lng), "找不到那一站")
    }

    func test有位置的先不排_整站放下次再來_排回來位置還在() throws {
        var seeds: [Seed] = []
        let near: Place = try XCTUnwrap(PLACES.first)
        let it: Stop = placedStop("明洞那家咖啡", kr: "서울 어딘가", lat: near.lat, lng: near.lng, c: .cafe)
        XCTAssertEqual(keepForLater(&seeds, it), "「明洞那家咖啡」放進下次再來，位置留著，之後可以排回這趟")
        XCTAssertEqual(seeds.count, 1)
        XCTAssertEqual(keepForLater(&seeds, it), "「明洞那家咖啡」已經在下次再來裡，沒有再放一次")
        XCTAssertEqual(seeds.count, 1, "同一站不放兩次")
        var t: Trip = ownTrip()
        let seedId: String = try XCTUnwrap(seeds.first).id
        let msg: String = restoreSeed(&t, &seeds, seedId)
        XCTAssertTrue(msg.contains("排回第"), msg)
        let x: Found = try XCTUnwrap(findItem(t, it.id))
        XCTAssertEqual(x.it.lat, near.lat, "排回來位置還在")
        XCTAssertEqual(x.it.kr, "서울 어딘가")
        XCTAssertTrue(seeds.isEmpty)
    }
}

/// 空的三天，12/1（二）到 12/3（四）。第 1 天上午在路上
private func ownTrip() -> Trip {
    var slots: [Slot] = []
    for day in 1...3 {
        for part in PARTS {
            let off: Bool = day == 1 && part == .am
            slots.append(Slot(day: day, part: part, off: off ? true : nil, items: []))
        }
    }
    return Trip(start: "2026-12-01", days: 3, arrive: .pm, leave: .eve, people: 2, slots: slots)
}
