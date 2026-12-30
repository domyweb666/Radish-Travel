// PlanEdits.swift：改到離時間只動頭尾兩天（reslotEnds）、兩站對調（swapStops）、整天對調列哪幾天、
// 移過去從哪裡過去、今天排輕一點拿哪一站。行程都是這裡手刻的，跟資料包、核對資料無關。
// SwiftUI 版才有（2026-12-15），mobile/tests/ 沒有對應的。
import XCTest

@testable import RadishCore

private func editStop(
    _ id: String, _ name: String, size: StopSize = .S, mine: Bool = false, pulled: Bool = false,
    lat: Double? = nil, lng: Double? = nil
) -> Stop {
    return Stop(
        id: id, n: name, kr: "", a: mine ? nil : .C, s: size, c: .sight, lat: lat, lng: lng,
        status: pulled ? .pulled : .kept, swaps: 0, why: "測試", mine: mine ? true : nil
    )
}

/// 空的一趟，2027-04-13 出發。在路上的時段照到離時間標（跟 generate 一樣三個時段都有，在路上的是 off）
private func editTrip(_ days: Int = 3, arrive: Part = .am, leave: Part = .eve) -> Trip {
    var slots: [Slot] = []
    for day in 1...days {
        let open: [Part] = endsOpenParts(days, arrive, leave, day)
        for part in PARTS {
            let on: Bool = open.contains(part)
            slots.append(Slot(day: day, part: part, off: on ? nil : true, rest: on, items: []))
        }
    }
    return Trip(start: "2027-04-13", days: days, arrive: arrive, leave: leave, people: 2, slots: slots)
}

/// 在不在路上都找得到的那一格
private func editSlot(_ t: Trip, _ day: Int, _ part: Part) -> Int {
    let hit: Int? = t.slots.firstIndex { (s: Slot) -> Bool in s.day == day && s.part == part }
    return hit ?? 0
}

private func editPut(_ t: inout Trip, _ day: Int, _ part: Part, _ it: Stop) {
    let si: Int = editSlot(t, day, part)
    t.slots[si].items.append(it)
    t.slots[si].rest = false
}

private func editNames(_ t: Trip, _ day: Int, _ part: Part) -> [String] {
    return t.slots[editSlot(t, day, part)].items.map { (x: Stop) -> String in x.n }
}

private func editOff(_ t: Trip, _ day: Int, _ part: Part) -> Bool {
    return t.slots[editSlot(t, day, part)].off == true
}

final class PlanEditsTests: XCTestCase {
    /* ---------- 到離時間那張表 ---------- */

    func test哪幾個時段在路上_跟排行程同一張表() {
        for days in [1, 2, 3, 5] {
            for arrive in PARTS {
                for leave in PARTS {
                    let d: TripDraft = TripDraft(
                        city: "seoul", start: "2027-04-13", days: days, arrive: arrive, leave: leave, people: 2)
                    let t: Trip = generate(d, defaultSettings())
                    for s in t.slots {
                        let open: Bool = endsOpenParts(days, arrive, leave, s.day).contains(s.part)
                        let tag: String = "\(days) 天 \(arrive.rawValue)/\(leave.rawValue) 第 \(s.day) 天 \(s.part.rawValue)"
                        XCTAssertEqual(s.off != true, open, tag)
                    }
                }
            }
        }
        XCTAssertEqual(endsOpenParts(3, .am, .eve, 2), [.am, .pm, .eve], "中間的天三個時段都在")
        XCTAssertEqual(endsOpenParts(1, .am, .eve, 1), [.pm])
        XCTAssertEqual(endsOpenParts(1, .am, .pm, 1), [])
    }

    /* ---------- 改到離時間 ---------- */

    func test晚到_第一天新變成在路上的時段關掉_那裡的站放到下次再來_其他不動() {
        var t: Trip = editTrip()
        editPut(&t, 1, .pm, editStop("a", "甲"))
        editPut(&t, 1, .eve, editStop("b", "乙"))
        editPut(&t, 2, .am, editStop("c", "丙"))
        editPut(&t, 3, .pm, editStop("d", "丁"))
        var seeds: [Seed] = []
        let moved: [String] = reslotEnds(&t, &seeds, arrive: .pm, leave: .eve)
        XCTAssertEqual(moved, ["甲"])
        XCTAssertEqual(t.arrive, .pm)
        XCTAssertTrue(editOff(t, 1, .pm), "第一天下午現在在路上")
        XCTAssertTrue(editNames(t, 1, .pm).isEmpty)
        XCTAssertEqual(editNames(t, 1, .eve), ["乙"], "第一天晚上的站沒動")
        XCTAssertEqual(editNames(t, 2, .am), ["丙"])
        XCTAssertEqual(editNames(t, 3, .pm), ["丁"])
        XCTAssertEqual(seeds.count, 1)
        XCTAssertEqual(seeds.first?.n, "甲")
        XCTAssertEqual(seeds.first?.stop?.id, "a", "整站留著，之後排得回來")
        XCTAssertEqual(seeds.first?.from, SeedFrom(day: 1, part: .pm))
        XCTAssertNil(findItem(t, "a"))
    }

    func test早走_最後一天的站照順序放到下次再來() {
        var t: Trip = editTrip()
        editPut(&t, 3, .am, editStop("d", "丁"))
        editPut(&t, 3, .pm, editStop("e", "戊"))
        editPut(&t, 2, .eve, editStop("c", "丙"))
        var seeds: [Seed] = []
        let moved: [String] = reslotEnds(&t, &seeds, arrive: .am, leave: .am)
        XCTAssertEqual(moved, ["丁", "戊"])
        XCTAssertEqual(t.leave, .am)
        XCTAssertTrue(editOff(t, 3, .am))
        XCTAssertTrue(editOff(t, 3, .pm))
        XCTAssertEqual(editNames(t, 2, .eve), ["丙"])
        let kept: Set<String> = Set(seeds.map { (s: Seed) -> String in s.n })
        XCTAssertEqual(kept, ["丁", "戊"])
    }

    func test變長_多出來的時段打開先空著_排好的站一站都不動() {
        var t: Trip = editTrip(3, arrive: .eve, leave: .am)
        editPut(&t, 2, .am, editStop("c", "丙"))
        editPut(&t, 2, .eve, editStop("f", "己"))
        let before: Trip = t
        var seeds: [Seed] = []
        let moved: [String] = reslotEnds(&t, &seeds, arrive: .am, leave: .eve)
        XCTAssertTrue(moved.isEmpty)
        XCTAssertTrue(seeds.isEmpty)
        for part in [Part.pm, Part.eve] {
            XCTAssertFalse(editOff(t, 1, part), "第一天\(part.rawValue)打開了")
            XCTAssertNotNil(slotAt(t, 1, part))
            XCTAssertTrue(editNames(t, 1, part).isEmpty, "先空著，不自己塞站")
        }
        XCTAssertTrue(editOff(t, 1, .am), "中午前到，第一天上午還是在路上")
        for part in [Part.am, Part.pm] {
            XCTAssertNotNil(slotAt(t, 3, part))
        }
        XCTAssertTrue(editOff(t, 3, .eve))
        for part in PARTS {
            XCTAssertEqual(
                t.slots[editSlot(t, 2, part)], before.slots[editSlot(before, 2, part)], "中間那天不動")
        }
    }

    func test沒改就什麼都不動() {
        var t: Trip = editTrip()
        editPut(&t, 1, .pm, editStop("a", "甲"))
        let before: Trip = t
        var seeds: [Seed] = []
        XCTAssertTrue(reslotEnds(&t, &seeds, arrive: .am, leave: .eve).isEmpty)
        XCTAssertEqual(t, before)
    }

    func test旅途中已經過了的時段不動() {
        var t: Trip = editTrip()
        editPut(&t, 1, .pm, editStop("a", "甲"))
        editPut(&t, 1, .eve, editStop("b", "乙"))
        var seeds: [Seed] = []
        let now: TripNow = TripNow(day: 1, part: .eve, clock: "19:00")
        let moved: [String] = reslotEnds(&t, &seeds, arrive: .eve, leave: .eve, now: now)
        XCTAssertEqual(moved, ["乙"], "下午已經過了不動，晚上還沒過才關")
        XCTAssertEqual(editNames(t, 1, .pm), ["甲"])
        XCTAssertFalse(editOff(t, 1, .pm))
        XCTAssertTrue(editOff(t, 1, .eve))
    }

    func test有拔起來的站的時段不關_去過的紀錄不能洗掉() {
        var t: Trip = editTrip()
        editPut(&t, 3, .am, editStop("d", "丁", pulled: true))
        editPut(&t, 3, .am, editStop("g", "庚"))
        editPut(&t, 3, .pm, editStop("e", "戊"))
        var seeds: [Seed] = []
        let moved: [String] = reslotEnds(&t, &seeds, arrive: .am, leave: .am)
        XCTAssertEqual(moved, ["戊"])
        XCTAssertEqual(editNames(t, 3, .am), ["丁", "庚"], "有去過的站，那個時段整個留著")
        XCTAssertFalse(editOff(t, 3, .am))
        XCTAssertTrue(editOff(t, 3, .pm))
    }

    /* ---------- 兩站對調 ---------- */

    func test兩站對調_各自到對方的位置_旁邊的站不動() {
        var t: Trip = editTrip()
        editPut(&t, 1, .pm, editStop("a", "甲"))
        editPut(&t, 2, .am, editStop("x", "旁邊"))
        editPut(&t, 2, .am, editStop("b", "乙"))
        XCTAssertTrue(canSwapStops(t, "a", "b"))
        XCTAssertNil(swapStops(&t, "a", "b"))
        XCTAssertEqual(editNames(t, 1, .pm), ["乙"])
        XCTAssertEqual(editNames(t, 2, .am), ["旁邊", "甲"])
        XCTAssertNil(swapStops(&t, "a", "a"), "自己跟自己不動")
        XCTAssertFalse(canSwapStops(t, "a", "a"))
        XCTAssertNotNil(swapStops(&t, "a", "nope"))
    }

    func test對調_有一邊的時段已經過了就不換() {
        var t: Trip = editTrip()
        editPut(&t, 2, .am, editStop("a", "甲"))
        editPut(&t, 3, .am, editStop("b", "乙"))
        let before: Trip = t
        let now: TripNow = TripNow(day: 2, part: .pm, clock: "14:00")
        let err: String = swapStops(&t, "a", "b", now) ?? ""
        XCTAssertTrue(err.contains("已經過了"), err)
        XCTAssertEqual(t, before, "沒換成就不能動到行程")
        XCTAssertFalse(canSwapStops(t, "b", "a", now), "反過來也一樣")
        let morning: TripNow = TripNow(day: 2, part: .am, clock: "09:00")
        XCTAssertTrue(canSwapStops(t, "a", "b", morning), "現在這個時段還沒過")
    }

    func test對調_拔起來的站不換() {
        var t: Trip = editTrip()
        editPut(&t, 2, .am, editStop("a", "甲", pulled: true))
        editPut(&t, 3, .am, editStop("b", "乙"))
        let before: Trip = t
        XCTAssertNotNil(swapStops(&t, "a", "b"))
        XCTAssertEqual(t, before)
        XCTAssertFalse(canSwapStops(t, "b", "a"))
    }

    /* ---------- 整天對調 ---------- */

    /// 四天，晚上到（第 1 天整天在路上）、晚上走（第 4 天只有上午下午）。第 2、3 天有站，第 4 天空的
    private func fourDays() -> Trip {
        var t: Trip = editTrip(4, arrive: .eve, leave: .eve)
        editPut(&t, 2, .am, editStop("a", "甲"))
        editPut(&t, 2, .eve, editStop("n", "夜市"))
        editPut(&t, 3, .pm, editStop("b", "乙"))
        return t
    }

    func test整天對調列哪幾天_整天在路上的不列_不能搬的不列() {
        var t: Trip = fourDays()
        XCTAssertEqual(swapDayChoices(t, 2), [3, 4])
        XCTAssertEqual(swapDayChoices(t, 1), [], "整天在路上")
        XCTAssertEqual(swapDayChoices(t, 4), [2, 3])
        let morning: TripNow = TripNow(day: 2, part: .am, clock: "09:00")
        XCTAssertEqual(swapDayChoices(t, 2, morning), [3, 4], "今天上午還沒有過去的時段")
        let noon: TripNow = TripNow(day: 2, part: .pm, clock: "13:00")
        XCTAssertEqual(swapDayChoices(t, 2, noon), [], "今天上午過了，今天不能整天搬")
        XCTAssertEqual(swapDayChoices(t, 3, noon), [4], "今天不列")
        editPut(&t, 3, .am, editStop("v", "去過的", pulled: true))
        XCTAssertEqual(swapDayChoices(t, 2), [4], "有拔起來的站那天不列")
        XCTAssertEqual(swapDayChoices(t, 3), [])
    }

    func test整天對調列哪幾天_兩邊對得上的時段都空著不列() {
        var t: Trip = editTrip(4)
        editPut(&t, 2, .am, editStop("a", "甲"))
        XCTAssertEqual(swapDayChoices(t, 3), [2], "第 4 天跟第 3 天都空著，換了也沒變")
    }

    func test整天對調_只有一邊有的時段留在原地會講() {
        var t: Trip = fourDays()
        editPut(&t, 4, .am, editStop("d", "丁"))
        let said: String = swapWholeDays(&t, 2, 4)
        XCTAssertTrue(said.hasPrefix("第 2 天跟第 4 天對調了。"), said)
        XCTAssertEqual(editNames(t, 4, .am), ["甲"])
        XCTAssertEqual(editNames(t, 2, .am), ["丁"])
        XCTAssertEqual(editNames(t, 2, .eve), ["夜市"], "第 4 天晚上在路上，夜市留在第 2 天")
        XCTAssertTrue(said.contains("第 2 天晚上"), said)
        XCTAssertTrue(said.contains("留在原地"), said)

        var plain: Trip = fourDays()
        let ok: String = swapWholeDays(&plain, 2, 3)
        XCTAssertEqual(ok, "第 2 天跟第 3 天對調了。")
        XCTAssertEqual(editNames(plain, 3, .eve), ["夜市"])
        XCTAssertEqual(editNames(plain, 2, .pm), ["乙"])
    }

    func test整天對調_有過了的時段或拔起來的站就不動() {
        var t: Trip = fourDays()
        let before: Trip = t
        let noon: TripNow = TripNow(day: 2, part: .pm, clock: "13:00")
        let said: String = swapWholeDays(&t, 2, 3, noon)
        XCTAssertTrue(said.contains("不能整天對調"), said)
        XCTAssertEqual(t, before)
    }

    /* ---------- 移過去從哪裡過去 ---------- */

    func test移過去從那個時段最後一站過去_沒有就從住的地方() {
        var t: Trip = editTrip()
        editPut(&t, 1, .pm, editStop("me", "要移的", lat: 37.5760, lng: 126.9800))
        editPut(&t, 2, .am, editStop("p", "前一站", lat: 37.5700, lng: 126.9800))
        editPut(&t, 2, .eve, editStop("q", "晚上那站", lat: 37.5600, lng: 126.9800))
        let st: Settings = defaultSettings()

        let same: MoveFrom = moveFrom(t, st, "me", 2, .am)
        XCTAssertEqual(same.name, "前一站", "那個時段已經有站：接在它後面")
        XCTAssertEqual(same.leg?.mode, "走路")
        let text: String = moveFromText(same)
        XCTAssertTrue(text.hasPrefix("從前一站過去・走路約 "), text)
        XCTAssertTrue(text.hasSuffix(" 分鐘（估）"), text)

        let later: MoveFrom = moveFrom(t, st, "me", 2, .pm)
        XCTAssertEqual(later.name, "前一站", "那個時段空著：從那天前面最後一站過去，後面的不算")

        let home: MoveFrom = moveFrom(t, st, "me", 3, .am)
        XCTAssertTrue(home.name.hasPrefix("住的地方（"), home.name)
        XCTAssertNotNil(home.leg)

        let own: MoveFrom = moveFrom(t, st, "me", 1, .eve)
        XCTAssertTrue(own.name.hasPrefix("住的地方（"), "同一天前面只有它自己，不能算從自己過去：\(own.name)")
    }

    func test移過去_沒有位置的站講距離不明_就在旁邊不寫幾分鐘() {
        var t: Trip = editTrip()
        editPut(&t, 1, .pm, editStop("m", "自己加的店", mine: true))
        editPut(&t, 2, .am, editStop("p", "前一站", lat: 37.5700, lng: 126.9800))
        editPut(&t, 3, .am, editStop("r", "隔壁", lat: 37.5701, lng: 126.9800))
        let st: Settings = defaultSettings()
        let lost: MoveFrom = moveFrom(t, st, "m", 2, .am)
        XCTAssertNil(lost.leg)
        XCTAssertEqual(moveFromText(lost), "從前一站過去・距離不明，到時候查地圖")
        let near: MoveFrom = moveFrom(t, st, "r", 2, .am)
        XCTAssertEqual(moveFromText(near), "從前一站過去・就在旁邊（估）")
    }

    /* ---------- 今天排輕一點 ---------- */

    func test排輕一點_先拿主要景點_跳過自己加的和去過的() {
        var t: Trip = editTrip()
        editPut(&t, 2, .am, editStop("m", "自己加的店", size: .L, mine: true))
        editPut(&t, 2, .am, editStop("v", "去過的宮", size: .L, pulled: true))
        editPut(&t, 2, .pm, editStop("s", "小地方"))
        editPut(&t, 2, .pm, editStop("big", "大景點", size: .L))
        XCTAssertEqual(lightenPick(t, 2, [:])?.id, "big")
    }

    func test排輕一點_只剩自己加的才拿自己加的_只有小地方就沒有() {
        var mine: Trip = editTrip()
        editPut(&mine, 2, .am, editStop("v", "去過的宮", size: .L, pulled: true))
        editPut(&mine, 2, .pm, editStop("m1", "自己加的店", size: .L, mine: true))
        editPut(&mine, 2, .eve, editStop("m2", "另一家", mine: true))
        XCTAssertEqual(lightenPick(mine, 2, [:])?.id, "m1")

        var mixed: Trip = editTrip()
        editPut(&mixed, 2, .am, editStop("s", "小地方"))
        editPut(&mixed, 2, .pm, editStop("m", "自己加的店", size: .L, mine: true))
        XCTAssertNil(lightenPick(mixed, 2, [:]), "還有別的站時，不拿自己加的")
        XCTAssertNil(lightenPick(editTrip(), 2, [:]), "那天沒排站")
    }

    func test排輕一點_標訂好的站不拿_沒標訂好照樣拿() {
        // 代號不在資料包裡，要不要先訂看站自己的 b（Book.swift 的 needsBook）
        var booked: Stop = editStop("bk", "訂好的秀", size: .L)
        booked.b = true
        var t: Trip = editTrip()
        editPut(&t, 2, .am, booked)
        editPut(&t, 2, .pm, editStop("big", "大景點", size: .L))
        let checks: [String: Bool] = [bookKey("bk"): true]
        XCTAssertEqual(lightenPick(t, 2, [:])?.id, "bk", "還沒標訂好，照樣是那天第一個主要景點")
        XCTAssertEqual(lightenPick(t, 2, checks)?.id, "big", "標訂好的不拿，拿下一個主要景點")
        // 不用先訂的站留著以前的勾，不算訂好（stopBooked）
        XCTAssertEqual(lightenPick(t, 2, [bookKey("big"): true])?.id, "bk")

        // 那天的主要景點只有訂好的那一站：沒有可以拿的，不會退而拿小地方
        var only: Trip = editTrip()
        editPut(&only, 2, .am, booked)
        editPut(&only, 2, .pm, editStop("s", "小地方"))
        XCTAssertNil(lightenPick(only, 2, checks))
    }

    /* ---------- 排順序 ---------- */

    /// 第 2 天：上午甲、乙，下午丙，晚上空著。第 1 天上午在路上
    private func orderTrip() -> Trip {
        var t: Trip = editTrip()
        editPut(&t, 2, .am, editStop("a", "甲"))
        editPut(&t, 2, .am, editStop("b", "乙"))
        editPut(&t, 2, .pm, editStop("c", "丙"))
        return t
    }

    func test排順序_列出三個時段_站照順序() {
        let t: Trip = orderTrip()
        XCTAssertEqual(
            orderRows(t, 2),
            [.head(.am), .stop("a"), .stop("b"), .head(.pm), .stop("c"), .head(.eve)])
        XCTAssertEqual(orderRows(t, 1), [.head(.am), .head(.pm), .head(.eve)], "在路上的時段也有標題")
    }

    func test排順序_同一個時段對調() {
        var t: Trip = orderTrip()
        var rows: [OrderRow] = orderRows(t, 2)
        XCTAssertNil(orderMove(&rows, t, 2, 2, 1))
        XCTAssertNil(orderDay(&t, 2, rows))
        XCTAssertEqual(editNames(t, 2, .am), ["乙", "甲"])
        XCTAssertEqual(editNames(t, 2, .pm), ["丙"])
    }

    func test排順序_往下拖_拖到最上面_標題不能拖() {
        let t: Trip = orderTrip()
        var rows: [OrderRow] = orderRows(t, 2)
        // onMove 往下拖給的位置是拿起來之前的：甲拖到乙後面是 3
        XCTAssertNil(orderMove(&rows, t, 2, 1, 3))
        XCTAssertEqual(rows, [.head(.am), .stop("b"), .stop("a"), .head(.pm), .stop("c"), .head(.eve)])
        // 丙拖到「上午」上面，算上午最前面
        XCTAssertNil(orderMove(&rows, t, 2, 4, 0))
        XCTAssertEqual(rows, [.head(.am), .stop("c"), .stop("b"), .stop("a"), .head(.pm), .head(.eve)])
        let before: [OrderRow] = rows
        XCTAssertNil(orderMove(&rows, t, 2, 4, 1))
        XCTAssertNil(orderMove(&rows, t, 2, 99, 1))
        XCTAssertEqual(rows, before)
    }

    func test排順序_跨時段_搬空的記留白_站數不變不重複_一步復原() throws {
        var d: AppState = AppState()
        d.trip = orderTrip()
        let before: AppState = d
        var t: Trip = try XCTUnwrap(d.trip)
        var rows: [OrderRow] = orderRows(t, 2)
        // 丙拖到甲、乙中間，乙拖到晚上
        XCTAssertNil(orderMove(&rows, t, 2, 4, 2))
        XCTAssertNil(orderMove(&rows, t, 2, 3, 6))
        XCTAssertNil(orderDay(&t, 2, rows))
        XCTAssertEqual(editNames(t, 2, .am), ["甲", "丙"])
        XCTAssertEqual(editNames(t, 2, .pm), [])
        XCTAssertEqual(editNames(t, 2, .eve), ["乙"])
        XCTAssertTrue(t.slots[editSlot(t, 2, .pm)].rest, "搬空了是留白，跟移一站一樣")
        XCTAssertFalse(t.slots[editSlot(t, 2, .am)].rest)
        let ids: [String] = allItems(t).map { (x: Found) -> String in x.it.id }
        XCTAssertEqual(ids.sorted(), ["a", "b", "c"])
        d.trip = t
        _ = applyUndo(&d, undoSnap(before, swap: false))
        XCTAssertEqual(d.trip?.slots, before.trip?.slots)
    }

    func test排順序_沒變就不動() {
        var t: Trip = orderTrip()
        let before: Trip = t
        XCTAssertNil(orderDay(&t, 2, orderRows(t, 2)))
        XCTAssertEqual(t, before)
    }

    func test排順序_在路上的時段放不進去() {
        var t: Trip = editTrip()
        editPut(&t, 1, .pm, editStop("a", "甲"))
        editPut(&t, 1, .eve, editStop("b", "乙"))
        var rows: [OrderRow] = orderRows(t, 1)
        let before: [OrderRow] = rows
        // [上午, 下午, 甲, 晚上, 乙]：甲拖到上午和下午中間
        XCTAssertEqual(orderMove(&rows, t, 1, 2, 1), "第 1 天上午你在路上，放不進去")
        XCTAssertEqual(rows, before)
        let same: Trip = t
        XCTAssertNotNil(orderDay(&t, 1, [.head(.am), .stop("a"), .head(.pm), .head(.eve), .stop("b")]))
        XCTAssertEqual(t, same)
    }

    func test排順序_過了的時段_去過的站不能動() {
        let now: TripNow = TripNow(day: 2, part: .pm, clock: "13:00")
        var t: Trip = orderTrip()
        editPut(&t, 2, .pm, editStop("d", "丁"))
        var rows: [OrderRow] = orderRows(t, 2)
        let before: [OrderRow] = rows
        // [上午, 甲, 乙, 下午, 丙, 丁, 晚上]
        XCTAssertEqual(orderMove(&rows, t, 2, 4, 1, now), "第 2 天上午已經過了，不能再排")
        XCTAssertEqual(orderMove(&rows, t, 2, 2, 1, now), "第 2 天上午已經過了，不能再排", "過了的時段裡面不能換先後")
        XCTAssertEqual(rows, before)
        // 過了的時段裡還沒去的站可以拖到後面（2026-12-30）
        let a: Found? = findItem(t, "a")
        XCTAssertEqual(a.map { (x: Found) -> Bool in orderFixed(x, now) }, false)
        var late: [OrderRow] = rows
        XCTAssertNil(orderMove(&late, t, 2, 1, 5, now), "上午還沒去的甲可以拖到下午")
        var moved: Trip = t
        XCTAssertNil(orderDay(&moved, 2, late, now))
        XCTAssertEqual(editNames(moved, 2, .am), ["乙"])
        XCTAssertEqual(editNames(moved, 2, .pm), ["丙", "甲", "丁"])
        XCTAssertNil(orderMove(&rows, t, 2, 5, 4, now), "還沒過的時段照樣能排")

        // 丙去過了：丁不能插到它前面，丙自己也不能搬走
        t.slots[editSlot(t, 2, .pm)].items[0].status = .pulled
        rows = orderRows(t, 2)
        XCTAssertNotNil(orderMove(&rows, t, 2, 5, 4, now))
        XCTAssertNotNil(orderMove(&rows, t, 2, 4, 7, now))
        XCTAssertNil(orderMove(&rows, t, 2, 5, 7, now), "丁可以移到晚上")
        XCTAssertNil(orderDay(&t, 2, rows, now))
        XCTAssertEqual(editNames(t, 2, .pm), ["丙"])
        XCTAssertEqual(editNames(t, 2, .eve), ["丁"])
    }

    func test排順序_鎖住的可以動() {
        var t: Trip = orderTrip()
        t.slots[editSlot(t, 2, .am)].items[0].lock = true
        var rows: [OrderRow] = orderRows(t, 2)
        XCTAssertNil(orderMove(&rows, t, 2, 1, 5))
        XCTAssertNil(orderDay(&t, 2, rows))
        XCTAssertEqual(editNames(t, 2, .pm), ["丙", "甲"])
        XCTAssertEqual(findItem(t, "a")?.it.lock, true, "鎖還在")
    }

    func test排順序_站對不上就不動() {
        var t: Trip = orderTrip()
        let before: Trip = t
        XCTAssertNotNil(orderDay(&t, 2, [.head(.am), .stop("a"), .stop("a"), .head(.pm), .stop("c"), .head(.eve)]))
        XCTAssertNotNil(orderDay(&t, 2, [.head(.am), .stop("a"), .head(.pm), .head(.eve)]))
        XCTAssertEqual(t, before)
    }

    func test排順序_能動的不到兩站就沒有() {
        let now: TripNow = TripNow(day: 2, part: .pm, clock: "13:00")
        let t: Trip = orderTrip()
        XCTAssertTrue(canOrderDay(t, 2))
        XCTAssertTrue(canOrderDay(t, 2, now), "上午過了、還沒去的甲乙可以拖到後面")
        var went: Trip = t
        let am: Int = editSlot(went, 2, .am)
        went.slots[am].items[0].status = .pulled
        went.slots[am].items[1].status = .pulled
        XCTAssertFalse(canOrderDay(went, 2, now), "上午兩站都去過了，只剩丙")
        XCTAssertFalse(canOrderDay(t, 3), "一站都沒有")
    }
}
