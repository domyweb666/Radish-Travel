// Now.swift 和它接進對話的地方：AI 知道現在第幾天幾點，過去的時段和拔起來的站不動。
// SwiftUI 版才有，mobile/tests 沒有對應的。
import XCTest

@testable import RadishCore

final class NowTests: XCTestCase {
    /// 12/4（五）出發，五天
    private func trip() -> Trip {
        let d: TripDraft = TripDraft(start: "2026-12-04", days: 5, arrive: .pm, leave: .pm, people: 2)
        return generate(d, defaultSettings())
    }

    /// 第 3 天（12/6 星期日）下午兩點五分
    private let clock: ChatClock = ChatClock(phase: .trip(day: 3), hour: 14, minute: 5)

    func test幾點算哪個時段_旅途中才有現在() {
        XCTAssertEqual(partAt(11), Part.am)
        XCTAssertEqual(partAt(12), Part.pm)
        XCTAssertEqual(partAt(17), Part.pm)
        XCTAssertEqual(partAt(18), Part.eve)
        XCTAssertNil(tripNow(ChatClock(phase: .plan(daysToGo: 12), hour: 9, minute: 0)))
        XCTAssertNil(tripNow(ChatClock(phase: .done, hour: 9, minute: 0)))
        XCTAssertNil(tripNow(nil))
        XCTAssertEqual(tripNow(clock), TripNow(day: 3, part: .pm, clock: "14:05"))
    }

    func test過去的時段_前幾天和今天更早的時段算過了_現在這段不算() {
        let now: TripNow? = tripNow(clock)
        XCTAssertTrue(slotPast(now, 2, .eve))
        XCTAssertTrue(slotPast(now, 3, .am))
        XCTAssertFalse(slotPast(now, 3, .pm))
        XCTAssertFalse(slotPast(now, 4, .am))
        XCTAssertFalse(slotPast(nil, 1, .am), "還沒出發時什麼都沒過")
    }

    /// 2026-12-30 起：過了的時段裡還沒去的站，用講的可以移到後面、拿掉（睡過頭那天）。
    /// 排進過了的時段、動去過的站、把過了的站換成別的，照舊擋
    func test旅途中_過了的時段不能排進去_去過的不動_還沒去的可以移走拿掉() throws {
        var t: Trip = trip()
        var seeds: [Seed] = []
        let now: TripNow? = tripNow(clock)
        let old: Found = try XCTUnwrap(dayStops(t, 2).first, "第 2 天應該有站")
        // 過了的時段裡另一站標成去過了
        let other: Found? = allItems(t).first { (x: Found) -> Bool in
            return slotPast(now, x.s.day, x.s.part) && x.it.id != old.it.id
        }
        let been: Found = try XCTUnwrap(other, "過了的時段應該不只一站")
        t.slots[been.si].items[been.ii].status = .pulled
        let before: Trip = t

        // 去過的站：移走、拿掉都不行
        let moveBeen: [Any] = [["op": "move", "id": been.it.id, "day": 4, "part": "pm"] as [String: Any]]
        let r0: (changes: [String], notes: [String]) = applyOps(&t, &seeds, moveBeen, now)
        XCTAssertEqual(r0.changes.count, 0)
        XCTAssertTrue(r0.notes.first?.contains("去過了") == true)
        let removeBeen: [Any] = [opJSON(.remove(id: been.it.id))]
        XCTAssertEqual(applyOps(&t, &seeds, removeBeen, now).changes.count, 0)

        // 還沒去的站搬進過了的時段：不行
        let back: [Any] = [["op": "move", "id": old.it.id, "day": 3, "part": "am"] as [String: Any]]
        let r1: (changes: [String], notes: [String]) = applyOps(&t, &seeds, back, now)
        XCTAssertEqual(r1.changes.count, 0)
        XCTAssertTrue(r1.notes.first?.contains("已經過了") == true)

        // 過了的站換成別的地方：不行
        let swapOut: [Any] = [["op": "replace", "id": old.it.id, "with": ["n": "測試咖啡"]] as [String: Any]]
        let r2: (changes: [String], notes: [String]) = applyOps(&t, &seeds, swapOut, now)
        XCTAssertEqual(r2.changes.count, 0)
        XCTAssertTrue(r2.notes.first?.contains("已經過了") == true)

        let add: [Any] = [["op": "add", "day": 3, "part": "am", "place": ["n": "測試咖啡"]] as [String: Any]]
        XCTAssertTrue(applyOps(&t, &seeds, add, now).notes.first?.contains("已經過了") == true)

        let swapToday: [Any] = [opJSON(.swapDays(a: 3, b: 4))]
        XCTAssertTrue(applyOps(&t, &seeds, swapToday, now).notes.first?.contains("不能整天對調") == true)

        XCTAssertEqual(seeds.count, 0)
        XCTAssertEqual(t, before, "擋下來的動作一個都沒改到行程")

        // 還沒去的站拿掉：可以，收進下次再來（用另一份試，下面還要移它）
        var cut: Trip = before
        var cutSeeds: [Seed] = []
        let remove: [Any] = [opJSON(.remove(id: old.it.id))]
        XCTAssertEqual(applyOps(&cut, &cutSeeds, remove, now).changes.count, 1)
        XCTAssertNil(findItem(cut, old.it.id))
        XCTAssertEqual(cutSeeds.map { (s: Seed) -> String? in s.stop?.id }, [old.it.id])

        // 還沒去的站移到還沒過的時段：可以
        let move: [Any] = [["op": "move", "id": old.it.id, "day": 4, "part": "pm"] as [String: Any]]
        let r3: (changes: [String], notes: [String]) = applyOps(&t, &seeds, move, now)
        XCTAssertEqual(r3.changes.count, 1)
        XCTAssertTrue(r3.notes.isEmpty, "\(r3.notes)")
        let at: Found = try XCTUnwrap(findItem(t, old.it.id))
        XCTAssertEqual(at.s.day, 4)
        XCTAssertEqual(at.s.part, Part.pm)
        XCTAssertEqual(seeds.count, 0)

        let later: [Any] = [opJSON(.swapDays(a: 4, b: 5))]
        XCTAssertEqual(applyOps(&t, &seeds, later, now).changes.count, 1, "還沒到的兩天照常對調")

        // 沒給現在（還沒出發），第 2 天的站照常能動
        var free: Trip = trip()
        let id: String = try XCTUnwrap(dayStops(free, 2).first).it.id
        let ok: [Any] = [["op": "move", "id": id, "day": 4, "part": "pm"] as [String: Any]]
        XCTAssertEqual(applyOps(&free, &seeds, ok).changes.count, 1)
    }

    func test拔起來的站_不管什麼時候都不動() throws {
        var t: Trip = trip()
        var seeds: [Seed] = []
        let x: Found = try XCTUnwrap(dayStops(t, 4).first, "第 4 天應該有站")
        t.slots[x.si].items[x.ii].status = .pulled
        let r: (changes: [String], notes: [String]) = applyOps(&t, &seeds, [opJSON(.remove(id: x.it.id))])
        XCTAssertEqual(r.changes.count, 0)
        XCTAssertTrue(r.notes.first?.contains("去過了") == true)
        XCTAssertTrue(applyOps(&t, &seeds, [opJSON(.swapDays(a: 4, b: 5))]).notes.first?.contains("不能整天對調") == true)
    }

    func test本機指令_今天就是第幾天_旅途中不整趟重排() {
        let t: Trip = trip()
        let now: TripNow? = tripNow(clock)
        let out: BrainOut = localBrain("今天好累", t, now)
        for raw in out.ops {
            guard let o = raw as? [String: Any], let id = o["id"] as? String, let x = findItem(t, id) else {
                XCTFail("拿掉的應該是行程裡的站")
                continue
            }
            XCTAssertEqual(x.s.day, 3)
            XCTAssertFalse(slotPast(now, x.s.day, x.s.part), "不會拿掉今天已經過了的時段")
        }
        let regen: BrainOut = localBrain("重排", t, now)
        XCTAssertNil(regen.regen)
        XCTAssertEqual(regen.reply, NO_REGEN_ON_TRIP)
        XCTAssertEqual(localBrain("重排", t).regen, true, "還沒出發照常重排")
    }

    func test提示詞_講現在_每天有星期幾_標出過了和拔起來的() throws {
        var t: Trip = trip()
        let x: Found = try XCTUnwrap(dayStops(t, 4).first)
        t.slots[x.si].items[x.ii].status = .pulled
        let st: Settings = defaultSettings()
        let p: String = aiPrompt("下一站去哪", t, st, [], clock)
        XCTAssertTrue(p.contains("現在是旅途中第 3 天 12/6（日） 14:05，下午。"))
        XCTAssertTrue(p.contains("第 1 天 12/4（五）"))
        XCTAssertTrue(p.contains("第 3 天 12/6（日）（今天）"))
        XCTAssertTrue(p.contains("；已經過了"))
        XCTAssertTrue(p.contains(",去過了"))
        XCTAssertTrue(p.contains("旅途中不要整趟重排"))

        let plan: String = aiPrompt("下一站去哪", t, st, [], ChatClock(phase: .plan(daysToGo: 12), hour: 9, minute: 0))
        XCTAssertTrue(plan.contains("現在還沒出發，離出發還有 12 天。"))
        XCTAssertTrue(plan.contains("第 1 天 12/4（五）"))
        XCTAssertFalse(plan.contains("已經過了"))

        let old: String = aiPrompt("下一站去哪", t, st, [])
        XCTAssertFalse(old.contains("現在是"))
    }

    func test旅途中移站_移到已經過了的時段擋掉_跟用講的同一句_今天現在和之後可以() throws {
        var t: Trip = trip()
        let now: TripNow? = tripNow(clock)
        let x: Found = try XCTUnwrap(dayStops(t, 4).first, "第 4 天應該有站")
        let id: String = x.it.id
        XCTAssertNotNil(slotAt(t, 2, .pm))
        XCTAssertNotNil(slotAt(t, 3, .am))
        XCTAssertNotNil(slotAt(t, 3, .pm))
        XCTAssertNotNil(slotAt(t, 5, .am))
        let before: Trip = t

        // 前一天：擋掉，行程沒動
        XCTAssertEqual(moveItem(&t, id, 2, .pm, now), "第 2 天下午已經過了，不能再排")
        // 今天更早的時段也算過了
        XCTAssertEqual(moveItem(&t, id, 3, .am, now), "第 3 天上午已經過了，不能再排")
        XCTAssertEqual(t, before, "擋下來的移站沒改到行程")

        // 用講的移到同一個時段，講的是同一句
        var chat: Trip = t
        var seeds: [Seed] = []
        let ops: [Any] = [["op": "move", "id": id, "day": 2, "part": "pm"] as [String: Any]]
        let r: (changes: [String], notes: [String]) = applyOps(&chat, &seeds, ops, now)
        XCTAssertEqual(r.notes.first, "第 2 天下午已經過了，不能再排")

        // 今天現在這個時段、之後的日子照常移
        XCTAssertNil(moveItem(&t, id, 3, .pm, now))
        XCTAssertTrue(dayStops(t, 3).contains { (y: Found) -> Bool in y.it.id == id && y.s.part == .pm })
        XCTAssertNil(moveItem(&t, id, 5, .am, now))
        XCTAssertTrue(dayStops(t, 5).contains { (y: Found) -> Bool in y.it.id == id && y.s.part == .am })

        // 還沒出發（沒有現在）：哪一天都能移
        XCTAssertNil(moveItem(&t, id, 2, .pm))
        XCTAssertTrue(dayStops(t, 2).contains { (y: Found) -> Bool in y.it.id == id })
    }

    /* ---------- 2026-12-15：固定現在幾點、下一站照時段挑、今天開放那一行 ---------- */

    func test固定現在幾點_nowHour和chatClock都用固定的_拿掉就照手機() {
        defer { PINNED_HOUR = nil }
        let date: Date = Date(timeIntervalSince1970: 1_797_000_000)
        let real: Int = Calendar.current.component(.hour, from: date)
        XCTAssertEqual(nowHour(date), real, "沒固定時照手機當地的時間")
        PINNED_HOUR = 15
        XCTAssertEqual(nowHour(date), 15)
        XCTAssertEqual(nowHour(), 15)
        let c: ChatClock = chatClock(.trip(day: 2), date)
        XCTAssertEqual(c.hour, 15)
        XCTAssertEqual(tripNow(c)?.part, Part.pm, "下午三點算下午")
        PINNED_HOUR = 99
        XCTAssertEqual(nowHour(date), 23, "超過的夾在 0 到 23")
        PINNED_HOUR = -3
        XCTAssertEqual(nowHour(date), 0)
        PINNED_HOUR = nil
        XCTAssertEqual(nowHour(date), real)
    }

    /// 第 3 天上午、下午各放一站，晚上空著
    private func twoStopDay() throws -> (trip: Trip, am: String, pm: String) {
        var t: Trip = trip()
        var took: [Stop] = []
        for i in t.slots.indices where t.slots[i].day == 3 {
            took += t.slots[i].items
            t.slots[i].items = []
        }
        let first: Stop = try XCTUnwrap(took.first, "第 3 天應該有站")
        let second: Stop = try XCTUnwrap(took.dropFirst().first, "第 3 天應該至少排了兩站")
        let am: Int = try XCTUnwrap(slotAt(t, 3, .am))
        let pm: Int = try XCTUnwrap(slotAt(t, 3, .pm))
        t.slots[am].items = [first]
        t.slots[pm].items = [second]
        return (trip: t, am: first.id, pm: second.id)
    }

    func test下一站照現在幾點挑_時段過了的不當下一站_另外列出來() throws {
        let made: (trip: Trip, am: String, pm: String) = try twoStopDay()
        var t: Trip = made.trip
        let morning: TripNow? = tripNow(ChatClock(phase: .trip(day: 3), hour: 9, minute: 0))
        let afternoon: TripNow? = tripNow(clock)
        let night: TripNow? = tripNow(ChatClock(phase: .trip(day: 3), hour: 19, minute: 30))

        XCTAssertEqual(nextStopId(t, morning), made.am)
        XCTAssertTrue(pastStops(t, morning).isEmpty, "上午什麼都還沒過")

        // 下午打開、上午那站沒拔：下一站是下午那站，上午那站在時段已過裡
        XCTAssertEqual(nextStopId(t, afternoon), made.pm)
        XCTAssertEqual(pastStops(t, afternoon).map { (x: Found) -> String in x.it.id }, [made.am])

        // 晚上：兩站的時段都過了，沒有下一站
        XCTAssertNil(nextStopId(t, night))
        XCTAssertEqual(pastStops(t, night).map { (x: Found) -> String in x.it.id }, [made.am, made.pm])

        // 上午那站標去過了，就不再列在時段已過
        let x: Found = try XCTUnwrap(findItem(t, made.am))
        t.slots[x.si].items[x.ii].status = .pulled
        XCTAssertTrue(pastStops(t, afternoon).isEmpty)
        XCTAssertEqual(nextStopId(t, afternoon), made.pm)

        // 不在旅途中沒有下一站，也沒有時段已過
        XCTAssertNil(nextStopId(t, nil))
        XCTAssertTrue(pastStops(t, nil).isEmpty)
    }

    func test剛去過的那一站_今天最後拔的而且還沒寫一句_寫了或拔了後面的就換() throws {
        let made: (trip: Trip, am: String, pm: String) = try twoStopDay()
        var t: Trip = made.trip
        let now: TripNow? = tripNow(clock)
        XCTAssertNil(justVisited(t, now), "今天還沒拔過")

        let a: Found = try XCTUnwrap(findItem(t, made.am))
        t.slots[a.si].items[a.ii].status = .pulled
        XCTAssertEqual(justVisited(t, now)?.it.id, made.am)
        XCTAssertNil(justVisited(t, tripNow(ChatClock(phase: .trip(day: 4), hour: 9, minute: 0))), "隔天就不出現")
        XCTAssertNil(justVisited(t, nil))

        // 拔了後面那一站：換成它
        let b: Found = try XCTUnwrap(findItem(t, made.pm))
        t.slots[b.si].items[b.ii].status = .pulled
        XCTAssertEqual(justVisited(t, now)?.it.id, made.pm)

        // 寫了一句就不出現，也不退回前一站
        t.slots[b.si].items[b.ii].say = "排了十分鐘，值得"
        XCTAssertNil(justVisited(t, now))
    }

    func test快關了沒_兩小時內才算_分段的看現在這段_都關了也算() {
        XCTAssertFalse(closesSoon(["09:00-17:30"], hour: 9, minute: 0))
        XCTAssertFalse(closesSoon(["09:00-17:30"], hour: 15, minute: 29))
        XCTAssertTrue(closesSoon(["09:00-17:30"], hour: 15, minute: 30))
        XCTAssertTrue(closesSoon(["09:00-17:30"], hour: 18, minute: 0), "已經關了也要講")
        XCTAssertTrue(closesSoon(["12:00-15:00", "18:00-22:00"], hour: 13, minute: 30), "午休前那一段快結束")
        XCTAssertFalse(closesSoon(["12:00-15:00", "18:00-22:00"], hour: 16, minute: 0))
        XCTAssertFalse(closesSoon(["18:00-25:00"], hour: 22, minute: 0), "開到隔天 1 點")
        XCTAssertTrue(closesSoon(["18:00-25:00"], hour: 23, minute: 0))
        XCTAssertFalse(closesSoon([], hour: 23, minute: 0), "沒有時段不猜")
        XCTAssertFalse(closesSoon(["整天"], hour: 23, minute: 0), "寫得不對不猜")
    }

    func test末場過了就標過了_講不準的照原句() {
        let at: Int = 15 * 60 + 50
        XCTAssertEqual(lastLineNow("後苑英文末場 14:30", at), "後苑英文末場 14:30（過了）")
        XCTAssertEqual(lastLineNow("宮殿 16:30 前要進去", at), "宮殿 16:30 前要進去")
        XCTAssertEqual(lastLineNow("午餐點到 13:00，晚餐點到 19:30", at), "午餐點到 13:00，晚餐點到 19:30", "兩個時間")
        XCTAssertEqual(lastLineNow("平日 14:00 最後點餐", at), "平日 14:00 最後點餐", "今天不一定是平日")
        XCTAssertEqual(lastLineNow("閉園前 1 小時停止入場", at), "閉園前 1 小時停止入場", "沒寫幾點")
    }

    func test今天開放那一行_快關了或有最後入場才有_不開的那天沒有() {
        // 2026-12-06 是星期日
        let iso: String = "2026-12-06"
        let morning: ChatClock = ChatClock(phase: .trip(day: 3), hour: 9, minute: 0)
        let late: ChatClock = ChatClock(phase: .trip(day: 3), hour: 16, minute: 0)

        let plain: PlaceFact = PlaceFact(status: .official, checked: "2026-11-25", src: [], times: ["09:00-17:30"])
        XCTAssertNil(todayOpenLine(plain, iso, morning), "離關門還久、也沒有最後入場：不畫")
        XCTAssertEqual(todayOpenLine(plain, iso, late), "今天 9:00 開到 17:30")

        let entry: PlaceFact = PlaceFact(
            status: .official, checked: "2026-11-25", src: [], last: "最後入場 16:30", times: ["09:00-17:30"])
        XCTAssertEqual(todayOpenLine(entry, iso, morning), "今天 9:00 開到 17:30・最後入場 16:30")

        let closing: ChatClock = ChatClock(phase: .trip(day: 3), hour: 16, minute: 30)
        XCTAssertEqual(todayOpenLine(entry, iso, closing), "今天 9:00 開到 17:30・最後入場 16:30（過了）")

        let shut: PlaceFact = PlaceFact(
            status: .official, checked: "2026-11-25", src: [], closed: [0], last: "最後入場 16:30",
            times: ["09:00-17:30"])
        XCTAssertNil(todayOpenLine(shut, iso, late), "星期日休：那天不開就不講開到幾點")

        let unknown: PlaceFact = PlaceFact(
            status: .second, checked: "2026-11-25", src: [], hours: "早上到傍晚", last: "最後入場 16:30")
        XCTAssertNil(todayOpenLine(unknown, iso, late), "只有一句整年的寫法，算不出今天開到幾點")
    }
}
