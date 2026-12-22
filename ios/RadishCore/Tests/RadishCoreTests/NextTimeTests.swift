// 排太滿的那天那一句（Plan.swift 的 dayFullLine）、走完問「下次要記得什麼」（NextTime.swift）。
// 2026-12-23 加的。SwiftUI 版才有，mobile/tests 沒有對應的。
import XCTest

@testable import RadishCore

final class NextTimeTests: XCTestCase {
    private func stop(_ id: String, _ s: StopSize, mine: Bool? = nil, status: StopStatus = .kept) -> Stop {
        return Stop(id: id, n: id, kr: "", a: nil, s: s, c: .sight, status: status, mine: mine)
    }

    /// 三天，第 2 天上午放這幾站
    private func trip(_ items: [Stop], kind: TripKind? = nil) -> Trip {
        var slots: [Slot] = []
        for day in 1...3 {
            for part in PARTS {
                slots.append(Slot(day: day, part: part, items: day == 2 && part == .am ? items : []))
            }
        }
        return Trip(
            start: "2026-12-01", days: 3, arrive: .am, leave: .eve, people: 2, slots: slots, id: "t1", kind: kind)
    }

    private func bigs(_ n: Int) -> [Stop] {
        return (0..<n).map { (i: Int) -> Stop in stop("big\(i)", .L) }
    }

    /// 走完、去過一站的這趟
    private func doneState(_ kind: TripKind?, pace: Pace = .mid) -> AppState {
        var d: AppState = AppState()
        d.settings.pace = pace
        d.trip = trip([stop("a", .S, status: .pulled)], kind: kind)
        return d
    }

    /* ---------- 排太滿 ---------- */

    func test主要景點兩個不講_三個才講() {
        let phase: Phase = Phase.plan(daysToGo: 5)
        XCTAssertNil(dayFullLine(trip(bigs(2)), 2, phase))
        XCTAssertEqual(dayFullLine(trip(bigs(3)), 2, phase), "這天有 3 個主要景點，會很累。")
        XCTAssertNil(dayFullLine(trip(bigs(3)), 1, phase), "別天不受影響")
        let open: ClosedCheck = { (_: String, _: String) -> String? in nil }
        XCTAssertEqual(warnings(trip(bigs(3)), closed: open), ["第 2 天現在有 3 個主要景點，會很累。"])
        XCTAssertTrue(warnings(trip(bigs(2)), closed: open).isEmpty)
    }

    func test自己加的站和小站不算太滿() {
        let phase: Phase = Phase.plan(daysToGo: 5)
        let mine: Stop = stop("mine", .L, mine: true)
        XCTAssertNil(dayFullLine(trip(bigs(2) + [mine, stop("small", .S)]), 2, phase))
    }

    func test回來後和過去的天不講太滿() {
        let t: Trip = trip(bigs(3))
        XCTAssertNil(dayFullLine(t, 2, Phase.done))
        XCTAssertNil(dayFullLine(t, 2, Phase.trip(day: 3)))
        XCTAssertNotNil(dayFullLine(t, 2, Phase.trip(day: 2)), "今天還要講")
        XCTAssertNotNil(dayFullLine(t, 2, Phase.trip(day: 1)))
    }

    /* ---------- 下次要記得：選項 ---------- */

    func test選了沒差的不列() {
        var d: AppState = doneState(.solo)
        XCTAssertEqual(nextTimeOptions(d), [.pace, .walk, .wake, .same])
        d.settings.pace = .slow
        XCTAssertEqual(nextTimeOptions(d), [.walk, .wake, .same])
        d.settings.walk = .less
        XCTAssertEqual(nextTimeOptions(d), [.wake, .same])
        d.settings.wake = .late
        XCTAssertTrue(nextTimeOptions(d).isEmpty, "沒有東西可以改就不問")
    }

    func test一站都沒去過_沒有這趟_都不問() {
        var d: AppState = AppState()
        XCTAssertTrue(nextTimeOptions(d).isEmpty)
        d.trip = trip([stop("a", .S)], kind: .solo)
        XCTAssertTrue(nextTimeOptions(d).isEmpty)
    }

    /* ---------- 下次要記得：記下來 ---------- */

    func test三個選項各改一項_不叫人重排() {
        var a: AppState = doneState(.solo, pace: .fast)
        XCTAssertEqual(answerNextTime(&a, .pace), "記住了，下次一天少排一點。")
        XCTAssertEqual(a.settings.pace, .mid, "排滿降一級是中間")
        XCTAssertEqual(a.trip?.nextTime, .pace)
        XCTAssertFalse(a.settingsDirty)
        XCTAssertTrue(a.settings.tuned, "下次開一趟要照這一套")
        XCTAssertTrue(nextTimeOptions(a).isEmpty, "答過就不再問")
        XCTAssertEqual(nextTimeDone(a), "記住了：下次一天少排一點。到「我」的「平常的我」可以改。")
        XCTAssertNil(answerNextTime(&a, .walk), "答過了不能再改一次")
        XCTAssertEqual(a.settings.walk, .normal)

        var b: AppState = doneState(.solo)
        answerNextTime(&b, .pace)
        XCTAssertEqual(b.settings.pace, .slow)

        var c: AppState = doneState(.solo)
        answerNextTime(&c, .walk)
        XCTAssertEqual(c.settings.walk, .less)
        XCTAssertEqual(c.settings.pace, .mid)

        var e: AppState = doneState(.solo)
        answerNextTime(&e, .wake)
        XCTAssertEqual(e.settings.wake, .late)
        XCTAssertEqual(e.settings.walk, .normal)
    }

    func test這次這樣就好_什麼都不改() {
        var d: AppState = doneState(.solo)
        let before: Settings = d.settings
        answerNextTime(&d, .same)
        XCTAssertEqual(d.settings, before)
        XCTAssertTrue(d.kindSettings.isEmpty)
        XCTAssertEqual(d.trip?.nextTime, .same)
        XCTAssertEqual(nextTimeDone(d), "這次這樣就好，平常的我沒有動。")
    }

    func test舊檔沒記哪一種_當成個人遊() {
        var d: AppState = doneState(nil)
        answerNextTime(&d, .walk)
        XCTAssertEqual(d.settings.walk, .less)
    }

    func test套到這趟那一種_別種不動() throws {
        var d: AppState = doneState(.family)
        var family: Settings = defaultSettings()
        family.pace = .fast
        d.kindSettings[.family] = family
        answerNextTime(&d, .pace)
        XCTAssertEqual(d.kindSettings[.family]?.pace, .mid)
        XCTAssertEqual(d.settings.pace, .mid, "個人遊那一套本來就是中間，沒有動")
        XCTAssertFalse(d.settings.tuned)
        XCTAssertFalse(d.settingsDirty)
        let line: String = try XCTUnwrap(nextTimeDone(d))
        XCTAssertTrue(line.contains("記在「親子遊」那一套"), line)
    }

    func test那一種還沒有一套_從現在這一套抄一份再改() {
        var d: AppState = doneState(.couple, pace: .fast)
        d.settings.budget = 4321
        answerNextTime(&d, .wake)
        XCTAssertEqual(d.kindSettings[.couple]?.wake, .late)
        XCTAssertEqual(d.kindSettings[.couple]?.pace, .fast)
        XCTAssertEqual(d.kindSettings[.couple]?.budget, 4321)
        XCTAssertEqual(d.settings.wake, .normal)
    }

    /* ---------- 復原 ---------- */

    func test復原_設定和答案一起退() {
        for kind in [TripKind.solo, TripKind.family] {
            for pick in NextTime.allCases {
                var d: AppState = doneState(kind, pace: .fast)
                syncAIUsed(&d)
                let before: AppState = d
                let snap: UndoSnap = undoSnap(d, swap: false)
                answerNextTime(&d, pick)
                applyUndo(&d, snap)
                XCTAssertEqual(d.settings, before.settings, "\(kind) \(pick)")
                XCTAssertEqual(d.kindSettings, before.kindSettings, "抄出來的那一份也要拿掉")
                XCTAssertNil(d.trip?.nextTime)
                XCTAssertFalse(d.settingsDirty)
            }
        }
    }

    func test答完自己又改過平常的我_復原只退答案那一項() {
        var d: AppState = doneState(.solo, pace: .fast)
        let snap: UndoSnap = undoSnap(d, swap: false)
        answerNextTime(&d, .pace)
        d.settings.budget = 4321
        applyUndo(&d, snap)
        XCTAssertEqual(d.settings.pace, .fast)
        XCTAssertEqual(d.settings.budget, 4321)

        var e: AppState = doneState(.solo, pace: .fast)
        let old: UndoSnap = undoSnap(e, swap: false)
        answerNextTime(&e, .pace)
        e.settings.pace = .slow
        applyUndo(&e, old)
        XCTAssertEqual(e.settings.pace, .slow, "自己後來選的不蓋掉")
    }

    func test答完換看別種_復原退到對的那一套() {
        var d: AppState = doneState(.solo, pace: .fast)
        let snap: UndoSnap = undoSnap(d, swap: false)
        answerNextTime(&d, .pace)
        switchKind(&d, .couple)
        applyUndo(&d, snap)
        XCTAssertEqual(settingsOf(d, .solo)?.pace, .fast)
        XCTAssertEqual(d.settings.pace, .mid, "情侶那一套是使用者自己換過去的，不動")
    }

    func test復原別的步_不動平常的我() {
        var d: AppState = doneState(.solo, pace: .fast)
        answerNextTime(&d, .pace)
        let snap: UndoSnap = undoSnap(d, swap: false)
        d.trip?.stayName = "改過"
        applyUndo(&d, snap)
        XCTAssertEqual(d.settings.pace, .mid)
        XCTAssertEqual(d.trip?.nextTime, .pace)
    }

    /* ---------- 存檔 ---------- */

    func test舊存檔沒有這一欄讀得進來_答案存得回來() throws {
        var d: AppState = doneState(.solo)
        let old: Data = try JSONEncoder().encode(d)
        let text: String = String(decoding: old, as: UTF8.self)
        XCTAssertFalse(text.contains("nextTime"), "沒答就不寫這一欄，跟舊檔一樣")
        let loaded: AppState = try XCTUnwrap(AppState.hydrate(old))
        XCTAssertNotNil(loaded.trip)
        XCTAssertNil(loaded.trip?.nextTime)

        answerNextTime(&d, .walk)
        let back: AppState = try XCTUnwrap(AppState.hydrate(try JSONEncoder().encode(d)))
        XCTAssertEqual(back.trip?.nextTime, .walk)
        XCTAssertEqual(back.settings.walk, .less)
    }
}
