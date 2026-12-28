// 客群模擬的卡點，開一趟和這趟的設定那一包（2026-12-29）：一早就到、兩天一夜、哪幾段沒空、中途換住的地方、改特別想要的那句。
import XCTest

@testable import RadishCore

final class PersonaP2Tests: XCTestCase {
    private let tokyo: CityInfo = CityInfo(
        key: "jp-東京-36_140", name: "東京", country: "日本", lat: 35.68, lng: 139.76, cc: "JP")

    private func draft(_ days: Int, seoul: Bool = false) -> TripDraft {
        var d: TripDraft = TripDraft(start: "2027-04-13", days: days, arrive: .am, leave: .pm, people: 2)
        d.setCity(seoul ? SEOUL_CITY : tokyo)
        return d
    }

    private func stop(_ id: String, _ lat: Double, _ lng: Double) -> Stop {
        return Stop(
            id: id, n: id, kr: "", s: .S, c: .sight, lat: lat, lng: lng, status: .kept, swaps: 0, why: "測試",
            mine: true)
    }

    private func slot(_ t: Trip, _ day: Int, _ part: Part) -> Slot? {
        return t.slots.first { (s: Slot) -> Bool in s.day == day && s.part == part }
    }

    /* ---------- 一早就到、兩天一夜 ---------- */

    func test一早就到_第一天上午也開() {
        XCTAssertEqual(endsOpenParts(3, .am, .pm, 1, early: true), [.am, .pm, .eve])
        XCTAssertEqual(endsOpenParts(3, .am, .pm, 1), [.pm, .eve])
        XCTAssertEqual(endsOpenParts(3, .eve, .pm, 1, early: true), [], "晚上到的不算一早")
        XCTAssertEqual(tripParts(1, days: 2, arrive: .am, leave: .pm, early: true), [.am, .pm, .eve])
        for seoul in [true, false] {
            var d: TripDraft = draft(2, seoul: seoul)
            d.early = true
            let t: Trip = generate(d, defaultSettings())
            XCTAssertEqual(t.slots.count, 6)
            XCTAssertNil(slot(t, 1, .am)?.off, "上午沒有開")
            XCTAssertEqual(t.early, true)
        }
    }

    func test改到離時間_一早就到存得進去_改掉就清掉() {
        var t: Trip = blankTrip(draft(3))
        var seeds: [Seed] = []
        XCTAssertEqual(slot(t, 1, .am)?.off, true)
        reslotEnds(&t, &seeds, arrive: .am, leave: .pm, early: true)
        XCTAssertNil(slot(t, 1, .am)?.off)
        XCTAssertEqual(t.early, true)
        reslotEnds(&t, &seeds, arrive: .pm, leave: .pm, early: true)
        XCTAssertNil(t.early, "下午到就不是一早到")
        XCTAssertEqual(slot(t, 1, .am)?.off, true)
    }

    /* ---------- 哪幾段沒空 ---------- */

    func test沒空的時段_手機排的時候不排() {
        var d: TripDraft = draft(4, seoul: true)
        d.busy = [TripBusy(day: 2, part: .am), TripBusy(day: 3, part: .eve)]
        let t: Trip = generate(d, defaultSettings())
        XCTAssertEqual(slot(t, 2, .am)?.items, [])
        XCTAssertEqual(slot(t, 3, .eve)?.items, [])
        XCTAssertNil(slot(t, 2, .am)?.off, "沒空不是在路上")
        XCTAssertFalse(slot(t, 2, .pm)?.items.isEmpty ?? true)
    }

    func test整趟重排_不把站換到沒空的時段_一站都不少() {
        var t: Trip = blankTrip(draft(3))
        for (i, part) in [Part.am, .pm, .eve].enumerated() {
            guard let si = slotAt(t, 2, part) else { return XCTFail("第 2 天少了時段") }
            t.slots[si].items = [stop("t\(i)", 35.6 + Double(i) / 50, 139.7)]
        }
        var d: TripDraft = draftOf(t)
        d.busy = [TripBusy(day: 2, part: .am)]
        let next: Trip = replanTrip(t, d, defaultSettings())
        XCTAssertEqual(slot(next, 2, .am)?.items, [])
        XCTAssertEqual(allItems(next).count, 3)
    }

    func test標成沒空_原本的站留著並講是哪幾站() {
        var t: Trip = blankTrip(draft(3))
        guard let si = slotAt(t, 2, .am) else { return XCTFail("第 2 天上午不見了") }
        t.slots[si].items = [stop("淺草寺", 35.71, 139.79)]
        let busy: [TripBusy] = [TripBusy(day: 2, part: .am), TripBusy(day: 2, part: .pm)]
        XCTAssertEqual(setBusy(&t, busy), ["淺草寺"])
        XCTAssertEqual(slot(t, 2, .am)?.items.count, 1)
        XCTAssertEqual(slot(t, 2, .pm)?.rest, true)
        XCTAssertEqual(setBusy(&t, busy), [], "沒有新加的就不再講")
        XCTAssertEqual(setBusy(&t, nil), [])
        XCTAssertEqual(slot(t, 2, .pm)?.rest, false)
    }

    func test沒空的時段整理_在路上的和超過天數的不留() {
        let raw: [TripBusy] = [
            TripBusy(day: 9, part: .am), TripBusy(day: 2, part: .pm), TripBusy(day: 1, part: .am),
            TripBusy(day: 2, part: .am), TripBusy(day: 2, part: .am),
        ]
        let out: [TripBusy]? = busyClean(raw, days: 3, arrive: .am, leave: .pm)
        XCTAssertEqual(out, [TripBusy(day: 2, part: .am), TripBusy(day: 2, part: .pm)])
        XCTAssertEqual(busyText(out), "第 2 天上午、第 2 天下午")
        XCTAssertNil(busyClean([], days: 3, arrive: .am, leave: .pm))
    }

    /* ---------- 中途換住的地方 ---------- */

    func test換住的地方可以選哪幾天() {
        XCTAssertNil(stayNextDay([], days: 2), "兩天只住一晚，沒得換")
        XCTAssertEqual(stayNextDay([], days: 3), 2)
        let two: [TripStay] = [TripStay(from: 3), TripStay(from: 6)]
        XCTAssertEqual(stayNextDay(two, days: 7), 2, "後面沒有了，找前面空的")
        XCTAssertEqual(stayNextDay(two, days: 8), 7)
        XCTAssertEqual(stayFreeDays(two, 0, days: 7), [2, 3, 4, 5], "別間沒用到的都能選")
        XCTAssertEqual(stayFreeDays(two, 1, days: 7), [2, 4, 5, 6], "可以插到前面")
    }

    /* ---------- 這趟特別想要的 ---------- */

    func test改了特別想要的_舊的回覆不算在新的那句() {
        var t: Trip = blankTrip(draft(3))
        t.wish = "想看夜景"
        t.wishChanges = ["加了東京鐵塔"]
        var chat: [ChatMsg] = [ChatMsg(r: .me, t: "想看夜景", wish: true), ChatMsg(r: .ai, t: "好")]
        changeWish(&t, &chat, "想看夜景")
        XCTAssertEqual(t.wishChanges ?? [], ["加了東京鐵塔"], "沒改就不動")
        changeWish(&t, &chat, "不要太趕")
        XCTAssertEqual(t.wish, "不要太趕")
        XCTAssertEqual(wishStatus(t, chat, false), .held)
        XCTAssertEqual(chat.count, 2, "講過的話留著")
    }
}
