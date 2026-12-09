// 問 AI 改版（改版研究 2026-11-28 第 1、3、6 項，多米 2026-12-09 決定 8、9）：
// 卡上列每一站從哪到哪、套用前先試算、說法卡都是手機聽得懂的、同意卡三列只講程式裡寫的事。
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

    /* ---------- 說法卡（第 6 項） ---------- */

    /// 每一張都是手機聽得懂的：本機指令不回「聽不懂」，只回答的那張由手機答
    private func assertUnderstood(_ cards: [SayCard], _ t: Trip, _ now: TripNow?, file: StaticString = #filePath, line: UInt = #line) {
        var d: AppState = AppState()
        d.trip = t
        for c in cards {
            if c == SAY_BOOKING {
                XCTAssertNotNil(phoneAnswer(c.say, d, 1, nil, now), c.say, file: file, line: line)
                continue
            }
            XCTAssertNil(phoneAnswer(c.say, d, 1, nil, now), "這句會改行程，不該給手機答：\(c.say)", file: file, line: line)
            let out: BrainOut = localBrain(c.say, t, now)
            XCTAssertNotEqual(out.reply, LOCAL_LOST, c.say, file: file, line: line)
            XCTAssertFalse(out.ops.isEmpty, "\(c.say)：\(out.reply)", file: file, line: line)
        }
    }

    func test出發前_第一張是這趟想輕鬆一點_四句都聽得懂() {
        let t: Trip = trip()
        let cards: [SayCard] = localSayCards(t, [], nil, day: 2)
        XCTAssertEqual(cards.count, 4)
        XCTAssertEqual(cards.first?.say, "這趟想輕鬆一點")
        XCTAssertEqual(cards.last, SAY_BOOKING)
        XCTAssertEqual(cards[1].say, "第 2 天上午下午對調", "跟著這句問的那天")
        XCTAssertEqual(cards[2].say, "第 2 天跟第 3 天對調")
        assertUnderstood(cards, t, nil)
    }

    func test旅途中_第一張是今天輕鬆一點_第二行寫會拿掉哪一站() throws {
        let t: Trip = trip()
        let now: TripNow = TripNow(day: 2, part: .am, clock: "09:00")
        let cards: [SayCard] = localSayCards(t, [], now, day: 2)
        XCTAssertEqual(cards.first?.say, LIGHTEN_TODAY)
        let out: BrainOut = localBrain(LIGHTEN_TODAY, t, now)
        XCTAssertFalse(out.ops.isEmpty, out.reply)
        let first: SayCard = try XCTUnwrap(cards.first)
        XCTAssertTrue(first.does.hasPrefix("拿掉「"), first.does)
        XCTAssertTrue(first.does.contains("下次再來"), first.does)
        assertUnderstood(cards, t, now)
    }

    func test最後一天_整天對調換成前一天() {
        let t: Trip = trip()
        let cards: [SayCard] = localSayCards(t, [], nil, day: 5)
        XCTAssertTrue(cards.contains { (c: SayCard) -> Bool in c.say == "第 4 天跟第 5 天對調" })
    }

    func test上午下午對調那張_第二行寫哪一站改到哪() throws {
        let t: Trip = trip()
        let day: Int = try fullDay(t)
        let cards: [SayCard] = localSayCards(t, [], nil, day: day)
        let swap: SayCard = try XCTUnwrap(cards.first { (c: SayCard) -> Bool in c.say == "第 \(day) 天上午下午對調" })
        let am: Found = try XCTUnwrap(dayStops(t, day).first { (x: Found) -> Bool in x.s.part == .am })
        XCTAssertTrue(swap.does.contains("\(am.it.n)改下午"), swap.does)
    }

    func test要先訂的回答_不講打勾() {
        var d: AppState = AppState()
        d.trip = trip()
        let answer: String? = phoneAnswer("有哪些要先訂", d, 1, nil, nil)
        XCTAssertNotNil(answer)
        XCTAssertFalse((answer ?? "").contains("打勾"), answer ?? "")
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
