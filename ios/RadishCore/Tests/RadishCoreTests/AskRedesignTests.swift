// 問 AI 改版（改版研究 2026-11-28 第 1、3、6 項，多米 2026-12-09 決定 8、9）：
// 卡上列每一站從哪到哪、套用前先試算、說法卡都是手機聽得懂的、同意卡三列只講程式裡寫的事。
// 2026-12-15：說法卡照這趟走到哪換、試得過才放；輕鬆一點不拿吃的和自己加的；AI 提的地點標在那一行。
// SwiftUI 版才有，mobile/tests 沒有對應的。
import XCTest

@testable import RadishCore

final class AskRedesignTests: XCTestCase {
    private func trip() -> Trip {
        let d: TripDraft = TripDraft(start: "2026-12-04", days: 5, arrive: .pm, leave: .pm, people: 2)
        return generate(d, defaultSettings())
    }

    /// 上午、下午都有站的那一天
    private func fullDay(_ t: Trip) throws -> Int {
        for day in 1...t.days {
            let stops: [Found] = dayStops(t, day)
            let am: Bool = stops.contains { (x: Found) -> Bool in x.s.part == .am }
            let pm: Bool = stops.contains { (x: Found) -> Bool in x.s.part == .pm }
            if am && pm { return day }
        }
        throw XCTSkip("這趟沒有上午下午都有站的一天")
    }

    /* ---------- 前後比一比 ---------- */

    func test上午下午對調_每一站寫從哪到哪_看的是那一天() throws {
        let t: Trip = trip()
        let day: Int = try fullDay(t)
        var after: Trip = t
        var seeds: [Seed] = []
        let r: (changes: [String], notes: [String]) = applyOps(&after, &seeds, [Op.swapParts(day: day, a: .am, b: .pm)])
        XCTAssertFalse(r.changes.isEmpty)
        let diff: TripDiff = tripDiff(t, after, seeds: seeds)
        XCTAssertEqual(diff.day, day)
        let am: Found = try XCTUnwrap(dayStops(t, day).first { (x: Found) -> Bool in x.s.part == .am })
        XCTAssertTrue(diff.lines.contains("\(am.it.n)　上午 → 下午"), diff.lines.joined(separator: "\n"))
        XCTAssertFalse(diff.lines.contains { (l: String) -> Bool in l.contains("第 \(day) 天") }, "同一天只寫時段")
    }

    func test整天對調_跨天寫天數_看第幾天是改動所在的天() throws {
        let t: Trip = trip()
        var after: Trip = t
        var seeds: [Seed] = []
        _ = applyOps(&after, &seeds, [Op.swapDays(a: 2, b: 4)])
        let diff: TripDiff = tripDiff(t, after, seeds: seeds)
        XCTAssertFalse(diff.isEmpty)
        XCTAssertNotEqual(diff.day, 1, "不是固定看第 1 天")
        let first: StopChange = try XCTUnwrap(diff.stops.first)
        XCTAssertEqual(diff.day, first.toDay)
        let from: Int = try XCTUnwrap(first.fromDay)
        XCTAssertTrue(first.line.contains("第 \(from) 天"), first.line)
    }

    func test拿掉的站_寫放進下次再來() throws {
        let t: Trip = trip()
        let x: Found = try XCTUnwrap(dayStops(t, 2).first)
        var after: Trip = t
        var seeds: [Seed] = []
        _ = applyOps(&after, &seeds, [Op.remove(id: x.it.id)])
        let diff: TripDiff = tripDiff(t, after, seeds: seeds)
        XCTAssertEqual(diff.stops.count, 1)
        XCTAssertEqual(diff.lines.first, "\(x.it.n)　→ 下次再來")
        XCTAssertEqual(diff.day, 2)
        XCTAssertEqual(diff.rests, [], "拿掉最後一站自動留白的不另外講")
    }

    func test一樣的行程_沒有改動() {
        let t: Trip = trip()
        XCTAssertTrue(tripDiff(t, t).isEmpty)
        XCTAssertEqual(roundLines(t, t, seeds: [], opLines: ["原本的講法"]), ["原本的講法"], "比不出來用每一步自己的講法")
    }

    /* ---------- 套用前先試算（決定 9） ---------- */

    func test試算_動到自己加的站_列出會動哪幾站_行程本身不動() throws {
        var t: Trip = trip()
        for si in t.slots.indices {
            for ii in t.slots[si].items.indices {
                t.slots[si].items[ii].mine = true
            }
        }
        let pick: Found = try XCTUnwrap(dayStops(t, 3).first)
        let out: BrainOut = localBrain("不要\(pick.it.n)", t)
        XCTAssertEqual(out.reply, NEED_CONFIRM)
        let split: (direct: [Any], confirm: [[String: Any]]) = splitOps(t, out.ops)
        let id: String = try XCTUnwrap(split.confirm.first?["id"] as? String)
        let x: Found = try XCTUnwrap(findItem(t, id))
        let p: AskPreview = askPreview(t, [], split.confirm, nil)
        XCTAssertEqual(p.diff.lines, ["\(x.it.n)　→ 下次再來"])
        XCTAssertNil(askPreviewNote(p, onTrip: false), "有站會動就列站，不寫那一句")
        XCTAssertNotNil(findItem(t, x.it.id), "試算是在複本上，行程沒動")

        // 試算跟按了套用之後真的改的一樣
        var real: Trip = t
        var seeds: [Seed] = []
        _ = applyOps(&real, &seeds, unpackOps(packOps(split.confirm)), nil, true)
        XCTAssertEqual(tripDiff(t, real, seeds: seeds).lines, p.diff.lines)
    }

    func test試算_這趟想輕鬆一點_站不會動_照實講() throws {
        let t: Trip = trip()
        let out: BrainOut = localBrain("這趟想輕鬆一點", t)
        let split: (direct: [Any], confirm: [[String: Any]]) = splitOps(t, out.ops)
        XCTAssertEqual(split.confirm.count, 1)
        let p: AskPreview = askPreview(t, [], split.confirm, nil)
        XCTAssertTrue(p.diff.isEmpty)
        XCTAssertTrue(p.tweak)
        XCTAssertFalse(p.failed)
        let before: String = try XCTUnwrap(askPreviewNote(p, onTrip: false))
        XCTAssertTrue(before.contains("站不會動"), before)
        let onTrip: String = try XCTUnwrap(askPreviewNote(p, onTrip: true))
        XCTAssertTrue(onTrip.contains("旅途中不整趟重排"), onTrip)
        XCTAssertNil(t.tweaks, "試算沒有記到行程上")
    }

    func test要確認的那句_不再寫操作說明() {
        XCTAssertFalse(NEED_CONFIRM.contains("下面那張卡"))
        XCTAssertFalse(NEED_CONFIRM.contains("套用"))
    }

    /* ---------- 說法卡（第 6 項；2026-12-15 照階段換、試得過才放） ---------- */

    private func state(_ t: Trip) -> AppState {
        var d: AppState = AppState()
        d.trip = t
        return d
    }

    /// 每一站都改一下
    private func eachStop(_ t: Trip, _ change: (inout Stop) -> Void) -> Trip {
        var out: Trip = t
        for si in out.slots.indices {
            for ii in out.slots[si].items.indices {
                change(&out.slots[si].items[ii])
            }
        }
        return out
    }

    /// 每一張都是手機做得成的：只回答的由手機答；會改行程的本機指令真的拿得出動作；開附近半頁的不用送
    private func assertDoable(
        _ cards: [SayCard], _ d: AppState, _ now: TripNow?, file: StaticString = #filePath, line: UInt = #line
    ) throws {
        let t: Trip = try XCTUnwrap(d.trip, file: file, line: line)
        for c in cards {
            if c.nearbyDay != nil { continue }
            if c.does == SAY_ONLY_ANSWER {
                XCTAssertNotNil(phoneAnswer(c.say, d, 1, nil, now), c.say, file: file, line: line)
                continue
            }
            XCTAssertNil(phoneAnswer(c.say, d, 1, nil, now), "這句會改行程，不該給手機答：\(c.say)", file: file, line: line)
            let out: BrainOut = localBrain(c.say, t, now)
            XCTAssertNotEqual(out.reply, LOCAL_LOST, c.say, file: file, line: line)
            XCTAssertFalse(out.ops.isEmpty, "\(c.say)：\(out.reply)", file: file, line: line)
        }
    }

    private func says(_ cards: [SayCard]) -> [String] {
        return cards.map { (c: SayCard) -> String in c.say }
    }

    func test出發前_照這句問的那天_做得成的才放() throws {
        let t: Trip = trip()
        let d: AppState = state(t)
        let cards: [SayCard] = localSayCards(d, Phase.plan(daysToGo: 10), nil, day: 2)
        let list: [String] = says(cards)
        XCTAssertEqual(list.first, "第 2 天輕鬆一點", list.joined(separator: "、"))
        XCTAssertTrue(list.contains("第 2 天要注意什麼"), list.joined(separator: "、"))
        XCTAssertTrue(cards.contains(SAY_BOOKING))
        XCTAssertTrue(list.contains("第 2 天上午下午對調"), "跟著這句問的那天")
        XCTAssertEqual(list.last, "第 2 天跟第 3 天對調")
        XCTAssertFalse(list.contains("這趟想輕鬆一點"), "只記調整、站不會動的那張不放")
        // 順序固定：輕鬆一點、要注意什麼、要先訂、上午下午對調、兩天對調
        let order: [String] = ["第 2 天輕鬆一點", "第 2 天要注意什麼", "有哪些要先訂", "第 2 天上午下午對調", "第 2 天跟第 3 天對調"]
        XCTAssertEqual(list, order.filter { (s: String) -> Bool in list.contains(s) })
        try assertDoable(cards, d, nil)
        // phase 沒給當成出發前
        XCTAssertEqual(localSayCards(d, nil, nil, day: 2), cards)
    }

    func test出發前_做不成的那張不放() throws {
        // 第 1 天上午在路上，上午下午對調做不成
        let t: Trip = trip()
        XCTAssertNil(slotAt(t, 1, .am))
        let first: [String] = says(localSayCards(state(t), nil, nil, day: 1))
        XCTAssertFalse(first.contains("第 1 天上午下午對調"), first.joined(separator: "、"))
        // 整天空的：沒有站可以拿、沒有要注意的
        var empty: Trip = t
        for si in empty.slots.indices where empty.slots[si].day == 3 {
            empty.slots[si].items = []
        }
        let third: [String] = says(localSayCards(state(empty), nil, nil, day: 3))
        XCTAssertFalse(third.contains("第 3 天輕鬆一點"), third.joined(separator: "、"))
        XCTAssertFalse(third.contains("第 3 天要注意什麼"), third.joined(separator: "、"))
        XCTAssertTrue(third.contains("有哪些要先訂"))
        try assertDoable(localSayCards(state(empty), nil, nil, day: 3), state(empty), nil)
    }

    func test旅途中_接下來去哪_今天輕鬆一點_附近_要注意什麼() throws {
        let t: Trip = trip()
        let d: AppState = state(t)
        let now: TripNow = TripNow(day: 2, part: .am, clock: "09:00")
        let cards: [SayCard] = localSayCards(d, Phase.trip(day: 2), now, day: 4)
        let list: [String] = says(cards)
        XCTAssertEqual(list.first, "接下來去哪", list.joined(separator: "、"))
        XCTAssertTrue(list.contains("今天要注意什麼"))
        XCTAssertTrue(list.contains("明天要注意什麼"), "不是最後一天")
        XCTAssertFalse(list.contains { (s: String) -> Bool in s.contains("第 4 天") }, "旅途中講今天，不跟著這句問的那天")
        let light: SayCard = try XCTUnwrap(cards.first { (c: SayCard) -> Bool in c.say == LIGHTEN_TODAY })
        XCTAssertTrue(light.does.hasPrefix("拿掉「"), light.does)
        XCTAssertTrue(light.does.contains("下次再來"), light.does)
        let near: SayCard = try XCTUnwrap(cards.first { (c: SayCard) -> Bool in c.say == SAY_NEARBY }, "附近那張")
        XCTAssertEqual(near.nearbyDay, 2, "按了開今天的附近半頁，不送成一句話")
        try assertDoable(cards, d, now)

        // 最後一天沒有明天
        let last: TripNow = TripNow(day: 5, part: .am, clock: "09:00")
        XCTAssertFalse(says(localSayCards(d, Phase.trip(day: 5), last, day: 5)).contains("明天要注意什麼"))
    }

    func test旅途中_都拔完了_不放接下來去哪和今天輕鬆一點() {
        let t: Trip = eachStop(trip()) { (s: inout Stop) -> Void in s.status = .pulled }
        let now: TripNow = TripNow(day: 2, part: .am, clock: "09:00")
        let list: [String] = says(localSayCards(state(t), Phase.trip(day: 2), now, day: 2))
        XCTAssertFalse(list.contains("接下來去哪"), list.joined(separator: "、"))
        XCTAssertFalse(list.contains(LIGHTEN_TODAY), list.joined(separator: "、"))
    }

    func test回來後_去了哪些地方_下次再來_有才放() {
        let t: Trip = trip()
        XCTAssertEqual(localSayCards(state(t), Phase.done, nil, day: 1), [], "沒拔過、下次再來是空的，兩張都不放")
        var d: AppState = state(eachStop(t) { (s: inout Stop) -> Void in s.status = .pulled })
        d.seeds = [Seed(id: "s1", n: "望遠市場", a: "弘大", why: "測試")]
        let cards: [SayCard] = localSayCards(d, Phase.done, nil, day: 1)
        XCTAssertEqual(says(cards), ["這趟去了哪些地方", "下次再來有哪些"])
        for c in cards {
            XCTAssertEqual(c.does, SAY_ONLY_ANSWER)
            XCTAssertNotNil(phoneAnswer(c.say, d, 1, nil, nil), c.say)
        }
        XCTAssertTrue((phoneAnswer("下次再來有哪些", d, 1, nil, nil) ?? "").contains("在「我」的下次再來"))
    }

    func test最後一天_整天對調換成前一天() {
        let t: Trip = trip()
        let cards: [SayCard] = localSayCards(state(t), nil, nil, day: 5)
        XCTAssertTrue(cards.contains { (c: SayCard) -> Bool in c.say == "第 4 天跟第 5 天對調" })
    }

    func test兩天對調那張_換不過去的時段要講() throws {
        let t: Trip = trip()
        // 第 1 天上午在路上，第 2 天上午的站換不過去
        XCTAssertNil(slotAt(t, 1, .am))
        XCTAssertTrue(dayStops(t, 2).contains { (x: Found) -> Bool in x.s.part == .am })
        XCTAssertTrue(swapLeft(t, 1, 2).contains("第 2 天上午"))
        XCTAssertTrue(swapLeft(t, 2, 3).isEmpty)
        let cards: [SayCard] = localSayCards(state(t), nil, nil, day: 1)
        let swap: SayCard = try XCTUnwrap(cards.first { (c: SayCard) -> Bool in c.say == "第 1 天跟第 2 天對調" })
        XCTAssertTrue(swap.does.contains("第 2 天上午") && swap.does.hasSuffix("的站不動"), swap.does)
    }

    func test上午下午對調那張_第二行寫哪一站改到哪() throws {
        let t: Trip = trip()
        let day: Int = try fullDay(t)
        let cards: [SayCard] = localSayCards(state(t), nil, nil, day: day)
        let swap: SayCard = try XCTUnwrap(cards.first { (c: SayCard) -> Bool in c.say == "第 \(day) 天上午下午對調" })
        let am: Found = try XCTUnwrap(dayStops(t, day).first { (x: Found) -> Bool in x.s.part == .am })
        XCTAssertTrue(swap.does.contains("\(am.it.n)改下午"), swap.does)
    }

    func test兩天對調那張_第二行也是試算出來的() throws {
        let t: Trip = trip()
        let cards: [SayCard] = localSayCards(state(t), nil, nil, day: 2)
        let swap: SayCard = try XCTUnwrap(cards.first { (c: SayCard) -> Bool in c.say == "第 2 天跟第 3 天對調" })
        XCTAssertTrue(swap.does.contains("改到第"), swap.does)
        // 沒列出名字的那幾站，講清楚也會換天
        let count: Int = dayStops(t, 2).count + dayStops(t, 3).count
        XCTAssertGreaterThan(count, 2)
        XCTAssertTrue(swap.does.hasSuffix("，另外 \(count - 2) 站也會換天"), swap.does)
    }

    func test接了AI的說法卡_對調做不成的那天換別句() {
        let t: Trip = trip()
        // 第 1 天上午在路上
        XCTAssertNil(slotAt(t, 1, .am))
        XCTAssertFalse(dayStops(t, 1).isEmpty)
        let first: [SayCard] = aiSayCards(t, nil, day: 1)
        XCTAssertEqual(says(first), ["第 1 天要注意什麼", "多排一間咖啡廳", "有哪些要先訂"])
        XCTAssertEqual(first.first?.does, SAY_ONLY_ANSWER)
        XCTAssertEqual(says(aiSayCards(t, nil, day: 2)), ["第 2 天上午下午對調", "多排一間咖啡廳", "有哪些要先訂"])
        // 整天沒有站：對調和要注意什麼都不放
        var empty: Trip = t
        for si in empty.slots.indices where empty.slots[si].day == 1 {
            empty.slots[si].items = []
        }
        XCTAssertEqual(says(aiSayCards(empty, nil, day: 1)), ["多排一間咖啡廳", "有哪些要先訂"])
    }

    func test要先訂的回答_不講打勾() {
        var d: AppState = AppState()
        d.trip = trip()
        let answer: String? = phoneAnswer("有哪些要先訂", d, 1, nil, nil)
        XCTAssertNotNil(answer)
        XCTAssertFalse((answer ?? "").contains("打勾"), answer ?? "")
    }

    /* ---------- 輕鬆一點挑哪一站（2026-12-15） ---------- */

    func test輕鬆一點_主要景點優先_沒有就挑不是吃的() throws {
        let t: Trip = trip()
        let day: Int = try fullDay(t)
        let stops: [Found] = dayStops(t, day)
        if let big = stops.first(where: { (x: Found) -> Bool in isBig(x.it) }) {
            let out: BrainOut = localBrain("第 \(day) 天輕鬆一點", t)
            XCTAssertEqual((out.ops.first as? [String: Any])?["id"] as? String, big.it.id, out.reply)
        }
        // 全部變成小站：第一站是吃的、第二站是景點，拿的是景點
        var seen: Int = 0
        let small: Trip = eachStop(t) { (s: inout Stop) -> Void in
            s.s = .S
            s.c = seen == 0 ? Cat.eat : Cat.sight
            seen += 1
        }
        let first: Found = try XCTUnwrap(allItems(small).first)
        XCTAssertEqual(first.it.c, Cat.eat)
        let head: Int = first.s.day
        let picked: BrainOut = localBrain("第 \(head) 天輕鬆一點", small)
        if dayStops(small, head).count >= 2 {
            let id: String = try XCTUnwrap((picked.ops.first as? [String: Any])?["id"] as? String, picked.reply)
            XCTAssertNotEqual(id, first.it.id, "不拿吃的")
        }
    }

    func test輕鬆一點_抵達日只剩吃的_不拿() throws {
        let eats: Trip = eachStop(trip()) { (s: inout Stop) -> Void in
            s.s = .S
            s.c = Cat.eat
        }
        // 有排站的第一天（抵達那天下午到，通常就是第 1 天）
        let day: Int = try XCTUnwrap(allItems(eats).first).s.day
        let out: BrainOut = localBrain("第 \(day) 天輕鬆一點", eats)
        XCTAssertTrue(out.ops.isEmpty, "吃的不拿")
        XCTAssertEqual(out.reply, "第 \(day) 天已經很鬆了，這趟沒有動。")
        let cafes: Trip = eachStop(trip()) { (s: inout Stop) -> Void in
            s.s = .S
            s.c = Cat.cafe
        }
        XCTAssertTrue(localBrain("第 3 天輕鬆一點", cafes).ops.isEmpty)
    }

    func test輕鬆一點_自己加的不拿_只剩一站不拿() throws {
        let mine: Trip = eachStop(trip()) { (s: inout Stop) -> Void in s.mine = true }
        let out: BrainOut = localBrain("第 3 天輕鬆一點", mine)
        XCTAssertTrue(out.ops.isEmpty, out.reply)
        XCTAssertEqual(out.reply, "第 3 天已經很鬆了，這趟沒有動。")
        // 只留一站
        var one: Trip = trip()
        var kept: Bool = false
        for si in one.slots.indices where one.slots[si].day == 3 {
            if kept || one.slots[si].items.isEmpty {
                one.slots[si].items = []
            } else {
                one.slots[si].items = [one.slots[si].items[0]]
                kept = true
            }
        }
        XCTAssertEqual(dayStops(one, 3).count, 1)
        XCTAssertEqual(localBrain("第 3 天輕鬆一點", one).reply, "第 3 天已經很鬆了，這趟沒有動。")
    }

    /* ---------- AI 提的地點標在那一行（2026-12-15） ---------- */

    func testAI提的地點_那一行後面標未核對() throws {
        let t: Trip = trip()
        var after: Trip = t
        var seeds: [Seed] = []
        let place: [String: Any] = ["n": "測試咖啡", "kr": "테스트", "c": "cafe", "s": "S", "lat": 37.55, "lng": 126.98]
        let add: [String: Any] = ["op": "add", "day": 3, "part": "pm", "place": place]
        let r: (changes: [String], notes: [String]) = applyOps(&after, &seeds, [add], nil, true)
        XCTAssertEqual(r.changes.count, 1, r.notes.joined(separator: "、"))
        let diff: TripDiff = tripDiff(t, after, seeds: seeds)
        let line: String = try XCTUnwrap(diff.lines.first)
        XCTAssertTrue(line.hasPrefix("測試咖啡　加在第 3 天下午"), line)
        XCTAssertTrue(line.hasSuffix(AI_UNCHECKED_MARK), line)
        // 候選清單裡的（不是 AI 自己提的）不標
        var moved: Trip = t
        _ = applyOps(&moved, &seeds, [Op.swapDays(a: 2, b: 4)])
        XCTAssertFalse(tripDiff(t, moved).lines.contains { (l: String) -> Bool in l.contains(AI_UNCHECKED_MARK) })
    }

    /* ---------- 同意卡三列（第 3 項） ---------- */

    func test電腦CLI_沒加密那列用警告色_要同一個WiFi() throws {
        let rows: [AIWhereRow] = aiWhereRows(AIDest(kind: .bridge, origin: "http://192.168.1.23:8787"))
        XCTAssertEqual(rows.count, 3)
        XCTAssertEqual(rows[0].title, "送到你連的那台電腦（192.168.1.23:8787）")
        XCTAssertEqual(rows[1].title, "用那台電腦登入的 Claude 帳號")
        XCTAssertFalse(rows[1].title.contains("費用"), "程式沒寫 CLI 的費用怎麼算，不寫錢")
        XCTAssertEqual(rows[2].title, "手機到電腦這一段沒有加密")
        XCTAssertTrue(rows[2].warn)
        XCTAssertEqual(rows[2].note, "手機跟電腦要在同一個 Wi-Fi")

        let safe: [AIWhereRow] = aiWhereRows(AIDest(kind: .bridge, origin: "https://my-mac.example.com"))
        XCTAssertFalse(safe[2].warn)
        XCTAssertFalse(safe[2].title.contains("沒有加密"))
    }

    func test金鑰_第二列寫費用算在你的帳號_走https才寫有加密() {
        XCTAssertTrue(CLAUDE_URL.hasPrefix("https://"), "金鑰那條路真的走 https")
        let rows: [AIWhereRow] = aiWhereRows(AIDest(kind: .key, origin: aiOrigin(CLAUDE_URL)))
        XCTAssertEqual(rows.count, 3)
        XCTAssertEqual(rows[1].title, "費用算在你的 Anthropic 帳號")
        XCTAssertFalse(rows[2].warn)
        XCTAssertTrue(rows[2].title.contains("有加密"))
    }

    func test後端_http的照實寫沒有加密() {
        let plain: [AIWhereRow] = aiWhereRows(AIDest(kind: .server, origin: "http://api.example.com"))
        XCTAssertTrue(plain[2].warn)
        XCTAssertTrue(plain[2].title.contains("沒有加密"))
        let safe: [AIWhereRow] = aiWhereRows(AIDest(kind: .server, origin: "https://api.example.com"))
        XCTAssertFalse(safe[2].warn)
        XCTAssertTrue(safe[0].title.contains("api.example.com"))
    }
}
