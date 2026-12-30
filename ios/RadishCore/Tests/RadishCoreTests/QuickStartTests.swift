// 今天就出發的短流程（QuickStart.swift）：「幾點到」怎麼換算、今天還排得到哪幾段、到的那天是哪一天、沒問的預設值。
// 最後一段是排整趟的提示：今天才出發、時段已經過了，不能再講上午下午都有空（WholePlan.swift 的 wholeEdgeFull）。
import XCTest

@testable import RadishCore

final class QuickStartTests: XCTestCase {
    private func ends(_ arrive: Part, _ early: Bool = false) -> QuickEnds {
        return QuickEnds(arrive: arrive, early: early)
    }

    /* ---------- 已經到了：照現在幾點 ---------- */

    func test已經到了_中午前算一早就到_上午下午晚上都排() {
        for hour in [4, 9, 11] {
            XCTAssertEqual(quickEnds(.here, hour: hour), ends(.am, true), "\(hour) 點")
            XCTAssertEqual(quickTodayParts(.here, hour: hour), [.am, .pm, .eve], "\(hour) 點")
        }
        XCTAssertEqual(quickTodayNote(.here, hour: 11), "今天從上午開始排。")
    }

    func test已經到了_十二點到下午六點前_從下午排() {
        for hour in [12, 15, 17] {
            XCTAssertEqual(quickEnds(.here, hour: hour), ends(.am), "\(hour) 點")
            XCTAssertEqual(quickTodayParts(.here, hour: hour), [.pm, .eve], "\(hour) 點")
        }
        XCTAssertEqual(quickTodayNote(.here, hour: 12), "今天從下午開始排。")
    }

    func test已經到了_下午六點後只排晚上_九點後今天不排() {
        for hour in [18, 20] {
            XCTAssertEqual(quickEnds(.here, hour: hour), ends(.pm), "\(hour) 點")
            XCTAssertEqual(quickTodayParts(.here, hour: hour), [.eve], "\(hour) 點")
        }
        XCTAssertEqual(quickTodayNote(.here, hour: 18), "今天只排晚上。")
        for hour in [QUICK_LATE, 23] {
            XCTAssertEqual(quickEnds(.here, hour: hour), ends(.eve), "\(hour) 點")
            XCTAssertEqual(quickTodayParts(.here, hour: hour), [], "\(hour) 點")
            XCTAssertEqual(quickTodayNote(.here, hour: hour), "今天不排站，明天開始排。", "\(hour) 點")
        }
    }

    /// 換算出來的到的時段，剛好就是現在之後還排得到的那幾段（跟排行程用的 endsOpenParts 對）
    func test已經到了換算的_就是現在之後還排得到的時段() {
        for hour in 4..<QUICK_LATE {
            let got: QuickEnds = quickEnds(.here, hour: hour)
            let open: [Part] = endsOpenParts(3, got.arrive, QUICK_LEAVE, 1, early: got.early)
            let now: TripNow = TripNow(day: 1, part: partAt(hour), clock: "")
            let left: [Part] = PARTS.filter { (p: Part) -> Bool in !slotPast(now, 1, p) }
            XCTAssertEqual(open, left, "\(hour) 點")
        }
    }

    /* ---------- 凌晨：已經到了算前一天，還沒到的是今天 ---------- */

    func test已經到了_凌晨四點前算前一天_不排站() {
        for hour in 0...3 {
            XCTAssertEqual(quickStartDay("2026-12-30", hour: hour, pick: .here), "2026-12-29", "\(hour) 點")
            XCTAssertEqual(quickDayHour(.here, hour: hour), hour + 24)
            XCTAssertEqual(quickEnds(.here, hour: hour), ends(.eve), "\(hour) 點")
            XCTAssertEqual(quickTodayNote(.here, hour: hour), "已經過半夜了，先不排站，天亮後開始排。")
        }
        XCTAssertEqual(quickStartDay("2026-12-30", hour: 4, pick: .here), "2026-12-30")
        XCTAssertEqual(quickStartDay("2026-12-30", hour: 23, pick: .here), "2026-12-30")
        // 跟 phaseNow 同一套：這樣開出來的一趟，凌晨 3 點是第 1 天，不是第 2 天
        let start: String = quickStartDay("2026-12-30", hour: 3, pick: .here)
        XCTAssertEqual(phaseNow(start, 3, "2026-12-30", nil, hour: 3), .trip(day: 1))
    }

    func test還沒到的_凌晨選的是手機上的今天() {
        for pick in [QuickArrive.early, .am, .pm, .eve] {
            XCTAssertEqual(quickStartDay("2026-12-30", hour: 3, pick: pick), "2026-12-30", pick.rawValue)
            XCTAssertEqual(quickDayHour(pick, hour: 3), 3)
        }
        // 半夜等一早的飛機：上午照排，app 當成出發日凌晨、還沒出發
        XCTAssertEqual(quickEnds(.early, hour: 3), ends(.am, true))
        XCTAssertEqual(quickTodayParts(.early, hour: 3), [.am, .pm, .eve])
        XCTAssertEqual(phaseNow("2026-12-30", 3, "2026-12-30", nil, hour: 3), .plan(daysToGo: 0))
    }

    /* ---------- 自己選時段 ---------- */

    func test自己選的四顆_跟三步的第一天幾點到一樣() {
        XCTAssertEqual(quickEnds(.early, hour: 8), ends(.am, true))
        XCTAssertEqual(quickEnds(.am, hour: 8), ends(.am))
        XCTAssertEqual(quickEnds(.pm, hour: 8), ends(.pm))
        XCTAssertEqual(quickEnds(.eve, hour: 8), ends(.eve))
        XCTAssertEqual(quickTodayNote(.early, hour: 8), "今天從上午開始排。")
        XCTAssertEqual(quickTodayNote(.am, hour: 8), "今天從下午開始排。")
        XCTAssertEqual(quickTodayNote(.pm, hour: 8), "今天只排晚上。")
        XCTAssertEqual(quickTodayNote(.eve, hour: 8), "今天不排站，明天開始排。")
    }

    func test選的時段已經過了_照現在還剩的講() {
        // 下午三點才說一早就到：上午過了，講從下午開始
        XCTAssertEqual(quickTodayParts(.early, hour: 15), [.pm, .eve])
        XCTAssertEqual(quickTodayNote(.early, hour: 15), "今天從下午開始排。")
        XCTAssertEqual(quickTodayParts(.am, hour: 19), [.eve])
        // 很晚了，選哪一顆今天都不排
        for pick in QuickArrive.allCases {
            XCTAssertEqual(quickEnds(pick, hour: 22), ends(.eve), pick.rawValue)
            XCTAssertEqual(quickTodayNote(pick, hour: 22), "今天不排站，明天開始排。", pick.rawValue)
        }
    }

    /* ---------- 預設值、還沒選的 ---------- */

    func test沒問的先當下午走兩個人() {
        XCTAssertEqual(QUICK_LEAVE, .pm)
        XCTAssertEqual(QUICK_PEOPLE, 2)
        XCTAssertEqual(QUICK_LATE, 21)
        XCTAssertTrue(QUICK_DAYS_CHIPS >= TRIP_DAYS_FLOOR && QUICK_DAYS_CHIPS < TRIP_DAYS_MAX)
    }

    /* ---------- 只有一天的行程：當天就要走 ---------- */

    func test一天的行程_沒問幾點走先當晚上走() {
        XCTAssertEqual(quickLeave(days: 1), .eve)
        XCTAssertEqual(quickLeave(days: 2), QUICK_LEAVE)
        XCTAssertEqual(quickLeave(days: nil), QUICK_LEAVE)
    }

    func test一天的行程_白天排得到_晚上不排() {
        XCTAssertEqual(quickTodayParts(.early, hour: 8, days: 1), [.am, .pm])
        XCTAssertEqual(quickTodayNote(.early, hour: 8, days: 1), "今天從上午開始排。")
        XCTAssertEqual(quickTodayParts(.am, hour: 8, days: 1), [.pm])
        XCTAssertEqual(quickTodayNote(.am, hour: 8, days: 1), "今天從下午開始排。")
        XCTAssertEqual(quickTodayParts(.here, hour: 13, days: 1), [.pm])
    }

    func test一天的行程_今天排不到就不講明天() {
        XCTAssertEqual(quickTodayParts(.pm, hour: 8, days: 1), [])
        XCTAssertEqual(quickTodayNote(.pm, hour: 8, days: 1), "今天排不到站了。")
        XCTAssertEqual(quickTodayNote(.here, hour: 19, days: 1), "今天排不到站了。")
        XCTAssertEqual(quickTodayNote(.early, hour: 22, days: 1), "今天排不到站了。")
        // 兩天以上照舊
        XCTAssertEqual(quickTodayNote(.early, hour: 22, days: 2), "今天不排站，明天開始排。")
        XCTAssertEqual(quickTodayNote(.pm, hour: 8), "今天只排晚上。")
    }

    func test還沒選的照畫面順序列出來() {
        XCTAssertEqual(quickMissing(city: false, arrive: nil, days: nil), ["去哪", "幾點到", "去幾天"])
        XCTAssertEqual(quickMissing(city: true, arrive: .here, days: 0), ["去幾天"])
        XCTAssertEqual(quickMissing(city: true, arrive: .eve, days: 2), [])
    }

    /* ---------- 排整趟的提示：已經過了的時段不講有空 ---------- */

    private func kyoto(early: Bool, leave: Part) throws -> Trip {
        var d: TripDraft = TripDraft(start: "2027-04-13", days: 3, arrive: .am, leave: leave, people: 2)
        d.setCity(try XCTUnwrap(newCity("京都", cc: "JP", country: "日本", lat: 35.0116, lng: 135.7681)))
        d.early = early ? true : nil
        return blankTrip(d)
    }

    func test今天才出發_上午過了就不講上午下午都有空() throws {
        let t: Trip = try kyoto(early: true, leave: .eve)
        let line: String = "第 1 天一早就到，上午、下午都有空"
        XCTAssertTrue(wholeEdgeFull(t, 1))
        XCTAssertTrue(tripHabitText(t, defaultSettings(), whole: true).contains(line))
        let morning: TripNow = TripNow(day: 1, part: .am, clock: "09:00")
        XCTAssertTrue(wholeEdgeFull(t, 1, now: morning), "上午還沒過")
        XCTAssertTrue(tripHabitText(t, defaultSettings(), whole: true, now: morning).contains(line))
        let noon: TripNow = TripNow(day: 1, part: .pm, clock: "15:00")
        XCTAssertFalse(wholeEdgeFull(t, 1, now: noon), "上午過了")
        XCTAssertFalse(tripHabitText(t, defaultSettings(), whole: true, now: noon).contains(line))
        // 最後一天還沒到，照舊講
        XCTAssertTrue(wholeEdgeFull(t, 3, now: noon))
        XCTAssertTrue(tripHabitText(t, defaultSettings(), whole: true, now: noon).contains("最後一天晚上才走"))
        let lastNight: TripNow = TripNow(day: 3, part: .eve, clock: "19:00")
        XCTAssertFalse(wholeEdgeFull(t, 3, now: lastNight))
        XCTAssertFalse(tripHabitText(t, defaultSettings(), whole: true, now: lastNight).contains("最後一天晚上才走"))
    }
}
