// 旅行牌和「哪幾項是他答過的」：送給 AI 的字、寫進哪一套、只加不刪、復原、舊存檔、第一趟之前要不要問。
import XCTest

@testable import RadishCore

final class TravelCardTests: XCTestCase {
    private func full(_ who: TripKind = .solo) -> TravelPicks {
        return TravelPicks(who: who, why: .eat, food: .street, stay: .cheap, pace: .mid)
    }

    private func trip() -> Trip {
        return blankTrip(TripDraft(start: "2027-03-18", days: 3, arrive: .am, leave: .pm, people: 2))
    }

    /* ---------- 送給 AI 的字 ---------- */

    func test沒填過_不送預設值_過敏照送() {
        var st: Settings = defaultSettings()
        let plain: String = settingsSummary(st)
        XCTAssertEqual(plain, "他沒填過平常的喜好，不要當成他有什麼習慣，照一般第一次去的人排")
        st.allergy = ["花生"]
        st.avoid = ["牛肉"]
        let next: String = settingsSummary(st, pack: false)
        XCTAssertTrue(next.hasPrefix("他沒填過"), next)
        XCTAssertTrue(next.contains("過敏：花生"), next)
        XCTAssertTrue(next.contains("絕對不吃牛肉"), next)
        XCTAssertFalse(next.contains("NT$"), next)
    }

    func test五題答完_跟預設一樣的也算他說的_沒問的寫沒填() {
        var st: Settings = defaultSettings()
        applyTravelPicks(full(), to: &st)
        XCTAssertTrue(st.tuned)
        let text: String = settingsSummary(st)
        XCTAssertTrue(text.contains("住宿偏好：\(STAY[need: .cheap].label)"), text)
        XCTAssertTrue(text.contains("節奏剛好"), text)
        XCTAssertTrue(text.contains("旅行想吃到爽"), text)
        XCTAssertTrue(text.contains("其他沒填，不要當成他說的（一天吃喝多少錢、喜歡做什麼、幾點出門、怎麼移動）"), text)
        XCTAssertFalse(text.contains("NT$"), text)
        XCTAssertFalse(text.contains("最愛"), text)
        XCTAssertFalse(text.contains("一帶"), text)
    }

    func test舊存檔_改過的算他說的_跟預設一樣的寫明() throws {
        let raw: Data = Data("{\"tuned\":true,\"pace\":\"slow\"}".utf8)
        let st: Settings = try JSONDecoder().decode(Settings.self, from: raw)
        XCTAssertNil(st.told)
        XCTAssertEqual(toldOf(st), [.pace])
        let text: String = settingsSummary(st)
        XCTAssertTrue(text.hasPrefix("節奏輕鬆；下面幾樣是 app 的預設值，他沒有特別改過"), text)
        XCTAssertTrue(text.contains("不要當成他說的（住宿偏好："), text)
    }

    func test舊存檔_開始記之後_原本改過的不掉() {
        var st: Settings = defaultSettings()
        st.tuned = true
        st.pace = .slow
        let was: Settings = st
        st.stay = .nice
        noteTold(&st, was: was)
        XCTAssertEqual(toldOf(st), [.pace, .stay])
        // 點了本來就選著的也算
        noteTold(&st, was: st, also: [.wake])
        XCTAssertEqual(toldOf(st), [.pace, .stay, .wake])
    }

    func test每一條送給AI的路都沒有預設值() throws {
        let st: Settings = defaultSettings()
        let t: Trip = trip()
        XCTAssertTrue(aiPrompt("換一站", t, st, []).contains("他沒填過平常的喜好"))
        XCTAssertTrue(wholePlanPrompt(t, st).contains("他沒填過平常的喜好"))
        let chat: String = try XCTUnwrap(serverChatInput("換一站", t, st, [])["habit"] as? String)
        XCTAssertTrue(chat.hasPrefix("他沒填過"), chat)
        let input: [String: Any] = serverPlanInput(t, st)
        let habit: String = try XCTUnwrap(input["habit"] as? String)
        XCTAssertTrue(habit.hasPrefix("他沒填過"), habit)
        XCTAssertNil(input["base"], "沒選住哪一帶，不能送明洞")
    }

    func test這趟選過住哪一帶才送() {
        var t: Trip = trip()
        XCTAssertNil(tripArea(t, defaultSettings()))
        t.base = .D
        let text: String = aiPrompt("換一站", t, defaultSettings(), [])
        XCTAssertTrue(text.contains("這趟住\(HOTEL[need: .D].n)一帶"), text)
    }

    /* ---------- 讀出來、寫回去 ---------- */

    func test只帶他答過的() {
        var st: Settings = defaultSettings()
        XCTAssertEqual(travelPicks(from: st, kind: nil), TravelPicks())
        st.told = ["pace"]
        let picks: TravelPicks = travelPicks(from: st, kind: .couple)
        XCTAssertEqual(picks.pace, .mid)
        XCTAssertEqual(picks.who, .couple)
        XCTAssertNil(picks.stay)
        XCTAssertFalse(picks.done)
    }

    func test寫進去再讀出來一樣() {
        for food in FoodKind.allCases {
            var st: Settings = defaultSettings()
            var p: TravelPicks = full(.family)
            p.food = food
            p.tags = Set<TravelTag>(TravelTag.allCases)
            p.said = "不要住太貴"
            applyTravelPicks(p, to: &st)
            XCTAssertEqual(travelPicks(from: st, kind: .family), p)
        }
        // 標籤記的字，過敏和不吃的那一頁要認得
        for x in ["蝦蟹", "貝類", "魚"] {
            XCTAssertTrue(ALLERGENS.contains { (a: Allergen) -> Bool in a.n == x }, x)
        }
        XCTAssertTrue(AVOID.contains("牛肉") && AVOID.contains("辣"))
    }

    func test既有的清單只加不刪_取消的才拿掉() {
        var st: Settings = defaultSettings()
        st.allergy = ["花生"]
        st.avoid = ["內臟", "辣"]
        var shown: TravelPicks = travelPicks(from: st, kind: nil)
        XCTAssertEqual(shown.tags, [.noSpicy])
        var p: TravelPicks = shown
        p.tags = [.noSpicy, .noBeef, .seafood]
        applyTravelPicks(p, to: &st, shown: shown)
        XCTAssertEqual(st.allergy, ["花生", "蝦蟹", "貝類", "魚"])
        XCTAssertEqual(st.avoid, ["內臟", "辣", "牛肉"])

        shown = travelPicks(from: st, kind: nil)
        p = shown
        p.tags = [.noBeef, .seafood]
        applyTravelPicks(p, to: &st, shown: shown)
        XCTAssertEqual(st.avoid, ["內臟", "牛肉"])
        XCTAssertEqual(st.allergy, ["花生", "蝦蟹", "貝類", "魚"])
    }

    func test沒動過的題目_細的設定不被壓平() {
        var st: Settings = defaultSettings()
        st.purposes = [.rest, .eat]
        st.food = [.street: 1, .local: 1, .famous: 2, .fine: 0]
        st.tuned = true
        let shown: TravelPicks = travelPicks(from: st, kind: .solo)
        var p: TravelPicks = shown
        p.stay = .lux
        applyTravelPicks(p, to: &st, shown: shown)
        XCTAssertEqual(st.purposes, [.rest, .eat])
        XCTAssertEqual(st.food[.famous], 2)
        XCTAssertEqual(st.stay, .lux)
    }

    func test取消走路和早上_回到沒答過() {
        var st: Settings = defaultSettings()
        var p: TravelPicks = full()
        p.tags = [.lessWalk, .lateWake]
        applyTravelPicks(p, to: &st)
        XCTAssertTrue(settingsSummary(st).contains("睡到自然醒"))
        let shown: TravelPicks = travelPicks(from: st, kind: .solo)
        p.tags = []
        applyTravelPicks(p, to: &st, shown: shown)
        XCTAssertEqual(st.walk, .normal)
        XCTAssertEqual(st.wake, .normal)
        XCTAssertFalse(toldOf(st).contains(.wake))
        XCTAssertFalse(toldOf(st).contains(.walk))
    }

    /* ---------- 四套平常的我 ---------- */

    func test跟誰去決定寫進哪一套_其他不動() throws {
        var d: AppState = AppState()
        d.settings.pace = .slow
        d.settings.tuned = true
        var couple: Settings = defaultSettings()
        couple.budget = 4000
        d.kindSettings[.couple] = couple
        var family: Settings = defaultSettings()
        family.allergy = ["蛋"]
        family.wish = "小孩怕黑"
        d.kindSettings[.family] = family
        d.eatShared = false
        mergeEats(&d)
        couple = try XCTUnwrap(d.kindSettings[.couple])
        let solo: Settings = d.settings
        let shown: TravelPicks = travelPicks(d)
        var p: TravelPicks = full(.family)
        p.tags = [.noBeef]
        putTravelCard(&d, p, shown: shown)
        XCTAssertEqual(d.kind, .family)
        XCTAssertEqual(d.settings.allergy, ["蛋"], "過敏四套共用")
        XCTAssertEqual(settingsOf(d, .solo)?.avoid, ["牛肉"])
        XCTAssertEqual(settingsOf(d, .couple)?.avoid, ["牛肉"])
        XCTAssertEqual(d.settings.avoid, ["牛肉"])
        XCTAssertEqual(d.settings.wish, "小孩怕黑")
        XCTAssertEqual(d.kindSettings[.solo], solo)
        XCTAssertEqual(d.kindSettings[.couple], couple)
        XCTAssertNil(d.kindSettings[.friends])
        XCTAssertEqual(d.travelAsked, true)
        XCTAssertEqual(travelPicks(d).who, .family)
    }

    func test復原_整個退回去() {
        for who in TripKind.allCases {
            var d: AppState = AppState()
            d.settings.allergy = ["花生"]
            let before: AppState = d
            var snap: UndoSnap = undoSnap(d, swap: false)
            putTravelCard(&d, full(who), shown: travelPicks(d))
            snap.travel = TravelWas(before: before, after: d)
            applyUndo(&d, snap)
            XCTAssertEqual(d.settings, before.settings, who.rawValue)
            XCTAssertEqual(d.kind, before.kind)
            XCTAssertEqual(d.kindSettings, before.kindSettings, who.rawValue)
            XCTAssertNil(d.kindTold)
            XCTAssertEqual(d.travelAsked, true, "退了也不再自動跳出來")
        }
    }

    func test復原_之後自己又改過的留著() {
        var d: AppState = AppState()
        let before: AppState = d
        var snap: UndoSnap = undoSnap(d, swap: false)
        var p: TravelPicks = full()
        p.stay = .lux
        putTravelCard(&d, p, shown: travelPicks(d))
        snap.travel = TravelWas(before: before, after: d)
        let was: Settings = d.settings
        d.settings.pace = .fast
        noteTold(&d.settings, was: was)
        applyUndo(&d, snap)
        XCTAssertEqual(d.settings.pace, .fast)
        XCTAssertEqual(d.settings.stay, before.settings.stay)
        XCTAssertEqual(toldOf(d.settings), [.pace])
    }

    /* ---------- 要不要先問、做到一半 ---------- */

    func test第一趟之前才問() {
        XCTAssertTrue(needsTravelCard(AppState()))
        var skipped: AppState = AppState()
        skipped.travelAsked = true
        XCTAssertFalse(needsTravelCard(skipped))
        var tuned: AppState = AppState()
        tuned.settings.tuned = true
        XCTAssertFalse(needsTravelCard(tuned), "設過平常的我的舊使用者")
        var had: AppState = AppState()
        had.trip = trip()
        XCTAssertFalse(needsTravelCard(had))
        shelveCurrent(&had)
        XCTAssertFalse(needsTravelCard(had), "排好的放在一邊也算有")
    }

    func test做到一半_存得住_不算答過() throws {
        var d: AppState = AppState()
        var half: TravelPicks = TravelPicks()
        half.who = .friends
        half.why = .see
        half.tags = [.noBeef]
        d.travelHalf = half
        let data: Data = try JSONEncoder().encode(d)
        let back: AppState = try JSONDecoder().decode(AppState.self, from: data)
        XCTAssertEqual(travelOpening(back), half)
        XCTAssertTrue(needsTravelCard(back))
        XCTAssertTrue(toldOf(back.settings).isEmpty)
        XCTAssertTrue(settingsSummary(back.settings).hasPrefix("他沒填過"))
    }

    func test做到一半之後又加的過敏_不會被當成取消() {
        var d: AppState = AppState()
        var half: TravelPicks = full()
        half.tags = [.noBeef]
        d.travelHalf = half
        d.settings.allergy = ["蝦蟹", "貝類", "魚"]
        d.settings.wish = "怕黑"
        let shown: TravelPicks = travelPicks(d)
        let opened: TravelPicks = travelOpening(d)
        XCTAssertEqual(opened.tags, [.noBeef, .seafood])
        putTravelCard(&d, opened, shown: shown)
        XCTAssertEqual(d.settings.allergy, ["蝦蟹", "貝類", "魚"])
        XCTAssertEqual(d.settings.avoid, ["牛肉"])
        XCTAssertEqual(d.settings.wish, "怕黑")
    }

    func test自己打的那句寫到住處_四條路都換掉() throws {
        var st: Settings = defaultSettings()
        st.wish = "住在藍鯨小屋，早餐不要太遠"
        var t: Trip = trip()
        t.stayName = "藍鯨小屋"
        let chat: String = try XCTUnwrap(serverChatInput("換一站", t, st, [])["habit"] as? String)
        let plan: String = try XCTUnwrap(serverPlanInput(t, st)["habit"] as? String)
        for text in [chat, plan, aiPrompt("換一站", t, st, []), wholePlanPrompt(t, st)] {
            XCTAssertFalse(text.contains("藍鯨小屋"), text)
            XCTAssertTrue(text.contains("早餐不要太遠"), text)
        }
    }

    /* ---------- 過敏和絕對不吃的四套共用 ---------- */

    /// 舊存檔：四套各記各的，沒有 eatShared
    private func oldFile() throws -> Data {
        var d: AppState = AppState()
        d.settings.allergy = ["花生"]
        d.settings.meh = ["香菜", "內臟"]
        let sets: [(TripKind, [String], [String])] = [
            (.family, ["蛋", "花生"], ["生食"]), (.couple, ["魚"], ["內臟"]), (.friends, [], ["辣"]),
        ]
        for (k, a, b) in sets {
            var st: Settings = defaultSettings()
            st.allergy = a
            st.avoid = b
            d.kindSettings[k] = st
        }
        let raw: Any = try JSONSerialization.jsonObject(with: try JSONEncoder().encode(d))
        var box: [String: Any] = try XCTUnwrap(raw as? [String: Any])
        XCTAssertNotNil(box.removeValue(forKey: "eatShared"))
        return try JSONSerialization.data(withJSONObject: box)
    }

    func test舊存檔_四套過敏取聯集_其他各套分開() throws {
        let d: AppState = try XCTUnwrap(AppState.hydrate(try oldFile()))
        XCTAssertTrue(d.eatShared)
        XCTAssertEqual(d.settings.allergy.first, "花生")
        for k in TripKind.allCases {
            let st: Settings = try XCTUnwrap(settingsOf(d, k))
            XCTAssertEqual(Set<String>(st.allergy), ["花生", "蛋", "魚"], k.rawValue)
            XCTAssertEqual(st.allergy.count, 3)
            XCTAssertEqual(Set<String>(st.avoid), ["生食", "內臟", "辣"], k.rawValue)
            XCTAssertTrue(toldOf(st).isSuperset(of: [.allergy, .avoid]), k.rawValue)
            let text: String = settingsSummary(st)
            XCTAssertTrue(text.contains("過敏：花生、"), text)
            XCTAssertTrue(text.contains("絕對不吃"), text)
        }
        XCTAssertEqual(settingsOf(d, .family)?.meh, [])
        XCTAssertEqual(d.settings.meh, ["香菜", "內臟"], "不愛吃的不動")
        XCTAssertEqual(mehShown(d.settings), ["香菜"])
        XCTAssertTrue(settingsSummary(d.settings).contains("不愛吃香菜"), settingsSummary(d.settings))
    }

    func test刪掉的過敏_切換和重開都不會回來() throws {
        var d: AppState = try XCTUnwrap(AppState.hydrate(try oldFile()))
        // 跟平常的我裡改一樣，改完記下他答過（AppStore 的 setSettings）
        let was: Settings = d.settings
        d.settings.allergy = ["魚"]
        d.settings.avoid = []
        noteTold(&d.settings, was: was)
        for k in TripKind.allCases {
            switchKind(&d, k)
            XCTAssertEqual(d.settings.allergy, ["魚"], k.rawValue)
            XCTAssertEqual(d.settings.avoid, [], k.rawValue)
            // 每切一次就存檔重開
            d = try XCTUnwrap(AppState.hydrate(try JSONEncoder().encode(d)))
        }
        let text: String = settingsSummary(d.settings)
        XCTAssertTrue(text.contains("過敏：魚"), text)
        XCTAssertTrue(text.contains("絕對不吃那一題他填過，現在一樣都沒有"), text)
        syncEats(&d)
        XCTAssertTrue(d.kindSettings.values.allSatisfy { (st: Settings) -> Bool in st.allergy == ["魚"] })
    }

    func test文字備份也併一次() throws {
        guard case .ok(let state, _, _) = readBackup(try oldFile()) else { return XCTFail("讀不出備份") }
        XCTAssertEqual(Set<String>(state.settings.allergy), ["花生", "蛋", "魚"])
        XCTAssertTrue(state.eatShared)
    }

    func test切到還沒設過的那一套_過敏跟著() {
        var d: AppState = AppState()
        d.settings.allergy = ["花生"]
        switchKind(&d, .couple)
        XCTAssertEqual(d.settings.allergy, ["花生"])
        d.settings.allergy = ["花生", "蛋"]
        switchKind(&d, .solo)
        XCTAssertEqual(d.settings.allergy, ["花生", "蛋"])
    }

    func test旅行牌取消海鮮_每一套都拿掉那三樣_別的不動_退得回來() throws {
        var d: AppState = AppState()
        d.settings.allergy = ["花生", "蝦蟹", "貝類", "魚"]
        d.kindSettings[.family] = defaultSettings()
        syncEats(&d)
        let before: AppState = d
        var snap: UndoSnap = undoSnap(d, swap: false)
        let shown: TravelPicks = travelPicks(d)
        XCTAssertEqual(shown.tags, [.seafood])
        putTravelCard(&d, full(.family), shown: shown)
        XCTAssertEqual(d.kind, .family)
        XCTAssertEqual(d.settings.allergy, ["花生"])
        XCTAssertEqual(settingsOf(d, .solo)?.allergy, ["花生"])
        snap.travel = TravelWas(before: before, after: d)
        // 之後換到別套，又自己加了蛋：退的時候蛋留著，海鮮回來
        switchKind(&d, .couple)
        d.settings.allergy.append("蛋")
        applyUndo(&d, snap)
        XCTAssertEqual(Set<String>(d.settings.allergy), ["花生", "蛋", "蝦蟹", "貝類", "魚"])
        XCTAssertEqual(settingsOf(d, .family)?.allergy, d.settings.allergy)
    }

    func test下次要記得的復原_過敏改過的留著() {
        var d: AppState = AppState()
        var t: Trip = trip()
        t.kind = .family
        d.trip = t
        let snap: UndoSnap = undoSnap(d, swap: false)
        answerNextTime(&d, .walk)
        XCTAssertNotNil(d.kindSettings[.family])
        d.settings.allergy = ["蛋"]
        applyUndo(&d, snap)
        XCTAssertNil(d.kindSettings[.family], "抄出來的那一份照樣拿掉")
        XCTAssertEqual(d.settings.allergy, ["蛋"])
    }

    func test舊存檔沒有這幾欄讀得回來() throws {
        let back: AppState = try JSONDecoder().decode(AppState.self, from: Data("{}".utf8))
        XCTAssertNil(back.travelAsked)
        XCTAssertNil(back.travelHalf)
        XCTAssertNil(back.kindTold)
        XCTAssertFalse(kindSaid(back))
        XCTAssertNil(travelLines(travelPicks(back)))
    }

    func test小牌那兩行_沒答完要講還沒做完() {
        var p: TravelPicks = TravelPicks()
        XCTAssertNil(travelLines(p))
        p.who = .family
        XCTAssertEqual(travelLines(p)?.head, "帶小孩")
        XCTAssertEqual(travelLines(p)?.more, "旅行牌還沒做完，點這裡接著選。")
        p.tags = [.noBeef]
        XCTAssertEqual(travelLines(p)?.more, "旅行牌還沒做完。不吃牛")
        p.who = nil
        XCTAssertEqual(travelLines(p)?.head, "旅行牌還沒做完")
        XCTAssertEqual(travelLines(p)?.more, "不吃牛")
    }

    func test小牌那兩行_五題都答了_標籤和那句沒填也算做完() {
        var p: TravelPicks = TravelPicks()
        p.who = .friends
        p.why = .eat
        p.food = .local
        p.stay = .lux
        XCTAssertEqual(travelLines(p)?.more.hasPrefix("旅行牌還沒做完。"), true, "差一題也要講")
        p.pace = Pace.allCases.first
        XCTAssertTrue(p.done)
        let lines: (head: String, more: String)? = travelLines(p)
        XCTAssertEqual(lines?.head.hasPrefix("跟朋友・"), true)
        XCTAssertEqual(lines?.more.hasPrefix("愛吃"), true)
        XCTAssertEqual(lines?.more.contains("還沒做完"), false)
    }

    func test下次要記得的那一題_也算他答過() {
        var d: AppState = AppState()
        var t: Trip = trip()
        t.kind = .solo
        d.trip = t
        answerNextTime(&d, .walk)
        XCTAssertEqual(toldOf(d.settings), [.walk])
    }

    func test為什麼排這幾站_沒說的不列() {
        var t: Trip = trip()
        var a: Stop = planToStop(PLACES[0], "你說想吃到爽")
        a.id = "x1"
        var b: Stop = planToStop(PLACES[1], WHOLE_PACK_WHY)
        b.id = "x2"
        t.slots[0].items = [a, b]
        XCTAssertTrue(wholeWhyLines(t).isEmpty, "不是 AI 排的不講")
        t.planNotes = WholeNotes()
        XCTAssertEqual(wholeWhyLines(t), ["\(PLACES[0].n)：你說想吃到爽"])
    }
}
