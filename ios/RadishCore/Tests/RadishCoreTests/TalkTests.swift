// 跟 AI 講（片 2、片 3）：在看哪裡怎麼帶進句子、手機答得出的先答、改完每一天差多少、舊的對話存檔讀得出來。
// SwiftUI 版才有，mobile/tests 沒有對應的。
import XCTest

@testable import RadishCore

final class TalkTests: XCTestCase {
    private func trip() -> Trip {
        let d: TripDraft = TripDraft(start: "2026-12-04", days: 5, arrive: .pm, leave: .pm, people: 2)
        return generate(d, defaultSettings())
    }

    func test在看哪一天_這天換成第幾天_沒講哪天的補上_講整趟的不動() {
        let t: Trip = trip()
        XCTAssertEqual(talkLocal("這天太滿", t, 3, nil, true), "第 3 天太滿")
        XCTAssertEqual(talkLocal("上午下午對調", t, 3, nil, true), "第 3 天上午下午對調")
        XCTAssertEqual(talkLocal("第 2 天上午下午對調", t, 3, nil, true), "第 2 天上午下午對調")
        XCTAssertEqual(talkLocal("這趟想輕鬆一點", t, 3, nil, true), "這趟想輕鬆一點")
        let out: BrainOut = localBrain(talkLocal("上午下午對調", t, 3, nil, true), t)
        XCTAssertEqual(out.ops.count, 1, "補上第 3 天之後本機指令聽得懂")
    }

    func test在看某一站_這一站換成站名() throws {
        let t: Trip = trip()
        let x: Found = try XCTUnwrap(dayStops(t, 3).first, "第 3 天應該有站")
        let heard: String = talkLocal("不去這一站", t, x.s.day, x.it.id, false)
        XCTAssertFalse(heard.contains("這一站"))
        XCTAssertEqual(localBrain(heard, t).ops.count, 1, "換成站名之後本機指令拿得掉")
        XCTAssertTrue(talkFocus(t, nil, x.it.id).contains(x.it.id))
        XCTAssertTrue(talkFocus(t, 3, nil).contains("第 3 天"))
        XCTAssertEqual(talkFocus(t, 99, nil), "")
    }

    func test手機答得出的先答_要改這趟的不答() {
        var d: AppState = AppState()
        d.trip = trip()
        let count: String? = phoneAnswer("第 3 天還剩幾站？", d, 1, nil, nil)
        XCTAssertNotNil(count)
        XCTAssertTrue(count?.hasPrefix("第 3 天還剩") == true)
        XCTAssertNotNil(phoneAnswer("有哪些要先訂", d, 3, nil, nil))
        XCTAssertNotNil(phoneAnswer("下次再來有哪些", d, 3, nil, nil))
        XCTAssertNil(phoneAnswer("多排一間咖啡廳", d, 3, nil, nil))
        XCTAssertNil(phoneAnswer("第 3 天太滿", d, 3, nil, nil))
        XCTAssertNil(phoneAnswer("下一站換掉", d, 3, nil, nil))
        XCTAssertEqual(phoneAnswer("第 9 天還剩幾站", d, 3, nil, nil), "這趟只有 5 天。")
    }

    func test說今天明天_旅途中照今天算() {
        let now: TripNow = TripNow(day: 2, part: .am, clock: "09:00")
        XCTAssertEqual(talkDay("明天要注意什麼", 1, now), 3)
        XCTAssertEqual(talkDay("今天還剩幾站", 1, now), 2)
        XCTAssertEqual(talkDay("明天要注意什麼", 4, nil), 4, "不在旅途中，明天不知道是哪天")
        XCTAssertEqual(talkDay("第 5 天呢", 1, now), 5)
    }

    func test改完每一天差多少_沒變的天不寫() throws {
        let before: Trip = trip()
        var after: Trip = before
        var seeds: [Seed] = []
        let x: Found = try XCTUnwrap(dayStops(before, 3).first)
        applyOps(&after, &seeds, [opJSON(.remove(id: x.it.id))])
        let lines: [String] = dayDeltas(before, after, defaultSettings())
        XCTAssertEqual(lines.count, 1)
        XCTAssertTrue(lines.first?.hasPrefix("第 3 天：") == true)
        XCTAssertTrue(lines.first?.hasSuffix("分鐘（估）") == true)
        XCTAssertEqual(dayDeltas(before, before, defaultSettings()), [])
    }

    /// 沒填住哪、只剩一站：來回算不出來，不是真的 0 分鐘
    func test剩一站沒有路段可算_只寫站數() throws {
        let city: CityInfo = try XCTUnwrap(newCity("東京", cc: "JP", country: "日本", lat: 35.6812, lng: 139.7671))
        var draft: TripDraft = TripDraft(start: "2027-04-13", days: 3, arrive: .am, leave: .eve, people: 2)
        draft.setCity(city)
        var before: Trip = generate(draft, defaultSettings())
        var seeds: [Seed] = []
        _ = addPlaced(&before, &seeds, "淺草寺", kr: "", lat: 35.7148, lng: 139.7967, c: .sight, 2, part: .am)
        _ = addPlaced(&before, &seeds, "上野公園", kr: "", lat: 35.7156, lng: 139.7745, c: .nature, 2, part: .pm)
        XCTAssertEqual(dayStops(before, 2).count, 2)
        var one: Trip = before
        let first: Found = try XCTUnwrap(dayStops(before, 2).first)
        one.slots[first.si].items.remove(at: first.ii)
        XCTAssertEqual(dayDeltas(before, one, defaultSettings()), ["第 2 天：2 站 → 1 站"])
        // 一站都不剩：真的不用走，照寫 0
        var none: Trip = before
        for si in none.slots.indices where none.slots[si].day == 2 { none.slots[si].items = [] }
        let gone: String = try XCTUnwrap(dayDeltas(before, none, defaultSettings()).first)
        XCTAssertTrue(gone.contains("→ 0 分鐘（估）"), gone)
    }

    func test提示詞帶上在看哪裡() {
        let t: Trip = trip()
        let focus: String = talkFocus(t, 3, nil)
        XCTAssertTrue(aiPrompt("這天太滿", t, defaultSettings(), [], nil, focus).contains(focus))
        XCTAssertFalse(aiPrompt("這天太滿", t, defaultSettings(), []).contains("使用者現在在看"))
    }

    func test舊的對話存檔讀得出來_新欄位是空的() throws {
        let old: String = #"{"r":"ai","t":"好了。","changes":["第 2 天上午和下午對調"]}"#
        let m: ChatMsg = try JSONDecoder().decode(ChatMsg.self, from: Data(old.utf8))
        XCTAssertEqual(m.t, "好了。")
        XCTAssertNil(m.local)
        XCTAssertNil(m.failed)
        XCTAssertNil(m.undo)
        XCTAssertNil(m.day)
    }

    func test直接問Claude_回的文字裡夾著JSON也讀得出來() throws {
        let text: String = "好的。 {\"reply\":\"第 3 天少排一站。\",\"ops\":[{\"op\":\"remove\",\"id\":\"p3\"}]}"
        let out: BrainOut = try brainFromText(text)
        XCTAssertEqual(out.reply, "第 3 天少排一站。")
        XCTAssertEqual(out.ops.count, 1)
        // 沒有 JSON 以前當成「好了。」，現在算沒回好（TalkFixesTests）
        XCTAssertThrowsError(try brainFromText("沒有 JSON"))
    }

    func test有填金鑰就算接上AI() {
        let oldKey: String = CLAUDE_KEY
        let oldEnd: String = AI_ENDPOINT
        defer {
            CLAUDE_KEY = oldKey
            AI_ENDPOINT = oldEnd
        }
        CLAUDE_KEY = ""
        AI_ENDPOINT = ""
        XCTAssertFalse(aiReady())
        CLAUDE_KEY = "sk-ant-test"
        XCTAssertTrue(aiReady())
        XCTAssertEqual(AskError.badKey(401).description, "Claude API 金鑰不能用（HTTP 401），到「我」的「AI 和資料」，點「開發測試用」重新填")
    }

    func test句數_只有走後端才算_第一趟20句之後100句() {
        var t: Trip = trip()
        XCTAssertNil(aiLeft(t, firstTrip: true, metered: false), "自己的金鑰或電腦 CLI 不限")
        XCTAssertEqual(aiLeft(t, firstTrip: true, metered: true), 20)
        XCTAssertEqual(aiLeft(t, firstTrip: false, metered: true), 100)
        t.aiUsed = 25
        XCTAssertEqual(aiLeft(t, firstTrip: true, metered: true), 0, "用超過也不會變負的")
        let oldKey: String = CLAUDE_KEY
        let oldEnd: String = AI_ENDPOINT
        let oldBridge: String = BRIDGE_URL
        defer {
            CLAUDE_KEY = oldKey
            AI_ENDPOINT = oldEnd
            BRIDGE_URL = oldBridge
        }
        CLAUDE_KEY = ""
        BRIDGE_URL = ""
        AI_ENDPOINT = "https://example.com/ai"
        XCTAssertTrue(aiMetered())
        BRIDGE_URL = "http://192.168.1.2:8787/ask?t=abc"
        XCTAssertFalse(aiMetered())
    }

    func test電腦CLI的網址要有ask和密碼() {
        XCTAssertTrue(looksLikeBridge("http://192.168.1.23:8787/ask?t=0123abcd"))
        XCTAssertFalse(looksLikeBridge("http://192.168.1.23:8787/ask"))
        XCTAssertFalse(looksLikeBridge("http://192.168.1.23:8787/ping?t=0123"))
        XCTAssertFalse(looksLikeBridge("隨便一串字"))
    }

    /* ---------- 2026-12-15：打字聽得懂（中文數字、名字在前、照順序抓時段） ---------- */

    func test第二天_全形數字_換成本機指令認得的() {
        XCTAssertEqual(chatDigits("第二天輕鬆一點"), "第 2 天輕鬆一點")
        XCTAssertEqual(chatDigits("第十四天"), "第 14 天")
        XCTAssertEqual(chatDigits("第十天跟第 十一 天對調"), "第 10 天跟第 11 天對調")
        XCTAssertEqual(chatDigits("第２天上午下午對調"), "第2天上午下午對調")
        XCTAssertEqual(chatDigits("三清洞不去了"), "三清洞不去了", "站名裡的數字不動")
        XCTAssertTrue(talkMentionsDay("第二天輕鬆一點"))
        XCTAssertEqual(talkDay("第三天要注意什麼", 1, nil), 3)
        let t: Trip = trip()
        // 在看第 3 天時打「第二天…」：不會再補成第 3 天，改錯天
        XCTAssertEqual(talkLocal("第二天輕鬆一點", t, 3, nil, true), "第 2 天輕鬆一點")
        var d: AppState = AppState()
        d.trip = t
        XCTAssertEqual(phoneAnswer("第九天還剩幾站", d, 3, nil, nil), "這趟只有 5 天。")
    }

    /// 這句是不是剛好拿掉那一站
    private func removes(_ say: String, _ t: Trip, _ id: String) -> Bool {
        let out: BrainOut = localBrain(say, t)
        guard out.ops.count == 1, let o = out.ops.first as? [String: Any] else { return false }
        return (o["op"] as? String) == "remove" && (o["id"] as? String) == id
    }

    /// 這句是不是剛好那一步對調
    private func swaps(_ say: String, _ t: Trip, _ want: [String: String]) -> Bool {
        let out: BrainOut = localBrain(say, t)
        guard out.ops.count == 1, let o = out.ops.first as? [String: Any] else { return false }
        for (k, v) in want {
            let got: String = (o[k] as? String) ?? (o[k] as? Int).map { (n: Int) -> String in String(n) } ?? ""
            if got != v { return false }
        }
        return true
    }

    func test十句常見說法_至少九句改對() throws {
        let t: Trip = trip()
        let x: Found = try XCTUnwrap(dayStops(t, 3).first, "第 3 天應該有站")
        let name: String = x.it.n.replacingOccurrences(of: "（.*?）", with: "", options: .regularExpression)
        // 原本就聽得懂的講法挑到哪一站，名字在前的講法也要挑到同一站
        let base: BrainOut = localBrain("不要\(name)", t)
        let id: String = try XCTUnwrap((base.ops.first as? [String: Any])?["id"] as? String, base.reply)
        // 下午、晚上都有站的那一天
        var late: Int = 2
        for day in 1...t.days {
            let stops: [Found] = dayStops(t, day)
            let pm: Bool = stops.contains { (s: Found) -> Bool in s.s.part == .pm }
            let eve: Bool = stops.contains { (s: Found) -> Bool in s.s.part == .eve }
            if pm && eve {
                late = day
                break
            }
        }
        var right: [String] = []
        var wrong: [String] = []
        func mark(_ say: String, _ ok: Bool) {
            if ok {
                right.append(say)
            } else {
                wrong.append("\(say) → \(localBrain(say, t).reply)")
            }
        }
        let ease: BrainOut = localBrain("第二天輕鬆一點", t)
        let easeId: String = ((ease.ops.first as? [String: Any])?["id"] as? String) ?? ""
        mark("第二天輕鬆一點", dayStops(t, 2).contains { (s: Found) -> Bool in s.it.id == easeId })
        mark("把\(name)拿掉", removes("把\(name)拿掉", t, id))
        mark("\(name)不去了", removes("\(name)不去了", t, id))
        mark("刪除\(name)", removes("刪除\(name)", t, id))
        mark("取消\(name)", removes("取消\(name)", t, id))
        mark("\(name)不要了", removes("\(name)不要了", t, id))
        mark("把第 3 天的\(name)拿掉", removes("把第 3 天的\(name)拿掉", t, id))
        let lateSay: String = "第 \(late) 天下午晚上對調"
        mark(lateSay, swaps(lateSay, t, ["op": "swapParts", "day": String(late), "a": "pm", "b": "eve"]))
        mark("第二天跟第三天對調", swaps("第二天跟第三天對調", t, ["op": "swapDays", "a": "2", "b": "3"]))
        mark("第２天上午下午對調", swaps("第２天上午下午對調", t, ["op": "swapParts", "day": "2", "a": "am", "b": "pm"]))
        XCTAssertEqual(right.count + wrong.count, 10)
        XCTAssertGreaterThanOrEqual(right.count, 9, wrong.joined(separator: "\n"))
    }

    func test上午下午對調_照句子裡的順序抓時段_沒講滿就是上午下午() {
        let t: Trip = trip()
        XCTAssertTrue(swaps("第 2 天晚上跟下午對調", t, ["op": "swapParts", "a": "eve", "b": "pm"]) || localBrain("第 2 天晚上跟下午對調", t).ops.isEmpty)
        let plain: BrainOut = localBrain("第 2 天對調", t)
        if let o = plain.ops.first as? [String: Any] {
            XCTAssertEqual(o["a"] as? String, "am")
            XCTAssertEqual(o["b"] as? String, "pm")
        }
    }

    func test名字在前_動詞後面還有別的字就不當成拿掉() {
        let t: Trip = trip()
        // 「上午取消留白」不是要拿掉一站；手機聽不懂就老實說
        let out: BrainOut = localBrain("第 2 天上午取消留白", t)
        XCTAssertTrue(out.ops.isEmpty, out.reply)
        XCTAssertEqual(localBrain("下午不去了", t).reply, LOCAL_LOST)
        XCTAssertEqual(localBrain("不要了", t).reply, LOCAL_LOST)
    }
}
