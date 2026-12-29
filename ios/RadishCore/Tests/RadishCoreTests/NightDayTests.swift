// 旅途中過了半夜到凌晨 4 點前，整個今日頁都算前一晚（TripFixes.swift 的 phaseNow、Now.swift 的 chatClock）。
// 飛機那幾種在 TripDepartTests，換住處那天回哪一間在 PersonaR3Tests，末班在 HintsTests。
import XCTest

@testable import RadishCore

final class NightDayTests: XCTestCase {
    override func tearDown() {
        PINNED_HOUR = nil
        super.tearDown()
    }

    /// 12/4（五）出發，五天，最後一天 12/8
    private func now(_ today: String, _ hour: Int, days: Int = 5, debug: Int? = nil) -> Phase {
        return phaseNow("2026-12-04", days, today, debug, hour: hour)
    }

    private func stop(_ id: String) -> Stop {
        return Stop(
            id: id, n: id, kr: "", a: nil, s: .S, c: .sight, lat: 35.68, lng: 139.76, status: .kept, swaps: 0, why: "",
            ai: true)
    }

    /// 東京五天，第 2 天上午、晚上各一站，第 3 天上午一站
    private func trip() throws -> Trip {
        var d: TripDraft = TripDraft(start: "2026-12-04", days: 5, arrive: .am, leave: .eve, people: 2)
        d.city = "tokyo"
        d.cityInfo = CityInfo(key: "tokyo", name: "東京", country: "日本", lat: 35.68, lng: 139.76, cc: "JP")
        var t: Trip = blankTrip(d)
        let spots: [(day: Int, part: Part, id: String)] = [(2, .am, "a"), (2, .eve, "b"), (3, .am, "c")]
        for x in spots {
            t.slots[try XCTUnwrap(slotAt(t, x.day, x.part))].items = [stop(x.id)]
        }
        return t
    }

    /* ---------- 第幾天 ---------- */

    func test出發日凌晨還是出發前_倒數照真的日期() {
        XCTAssertEqual(now("2026-12-04", 1), .plan(daysToGo: 0))
        XCTAssertEqual(now("2026-12-04", 3), .plan(daysToGo: 0))
        XCTAssertEqual(now("2026-12-04", 4), .trip(day: 1))
        // 還沒到出發日的凌晨不往前推，不然會多一天
        XCTAssertEqual(now("2026-12-03", 1), .plan(daysToGo: 1))
        XCTAssertEqual(now("2026-12-03", 23), .plan(daysToGo: 1))
        XCTAssertEqual(now("2026-11-24", 2), .plan(daysToGo: 10))
        XCTAssertEqual(daysLeftText(0), "今天到")
        XCTAssertEqual(daysLeftText(1), "明天到")
        XCTAssertEqual(daysLeftText(2), "還有 2 天出發")
    }

    func test第二天凌晨算第一天晚上_四點換天() {
        XCTAssertEqual(now("2026-12-04", 23), .trip(day: 1))
        for hour in 0...3 {
            XCTAssertEqual(now("2026-12-05", hour), .trip(day: 1), "\(hour) 點")
        }
        for hour in [4, 9, 23] {
            XCTAssertEqual(now("2026-12-05", hour), .trip(day: 2), "\(hour) 點")
        }
    }

    func test走完隔天的凌晨還是最後一天晚上() {
        XCTAssertEqual(now("2026-12-08", 23), .trip(day: 5))
        XCTAssertEqual(now("2026-12-09", 1), .trip(day: 5))
        XCTAssertEqual(now("2026-12-09", 4), .done)
        XCTAssertEqual(now("2026-12-10", 1), .done)
    }

    func test只有一天的行程() {
        XCTAssertEqual(now("2026-12-04", 1, days: 1), .plan(daysToGo: 0))
        XCTAssertEqual(now("2026-12-04", 4, days: 1), .trip(day: 1))
        XCTAssertEqual(now("2026-12-05", 1, days: 1), .trip(day: 1))
        XCTAssertEqual(now("2026-12-05", 4, days: 1), .done)
    }

    func test假裝第幾天_不往前推() {
        XCTAssertEqual(now("2026-12-05", 1, debug: 2), .trip(day: 2))
        XCTAssertEqual(now("2026-11-01", 1, debug: 1), .trip(day: 1))
        XCTAssertEqual(now("2026-12-05", 1, debug: 6), .done)
        XCTAssertEqual(now("2026-12-05", 9, debug: 2), .trip(day: 2))
    }

    /// 3:59 和 4:00 用真的一刻走一遍，日期、幾點都從同一個 Date 拿
    func test三點五十九和四點() throws {
        func at(_ hour: Int, _ minute: Int) throws -> ChatClock {
            var cal: Calendar = Calendar(identifier: .gregorian)
            cal.timeZone = Calendar.current.timeZone
            var bits: DateComponents = DateComponents()
            bits.year = 2026
            bits.month = 12
            bits.day = 5
            bits.hour = hour
            bits.minute = minute
            let date: Date = try XCTUnwrap(cal.date(from: bits))
            return chatClock(phaseNow("2026-12-04", 5, todayISO(date), nil, hour: nowHour(date)), date)
        }
        XCTAssertEqual(try at(3, 59), ChatClock(phase: .trip(day: 1), hour: 27, minute: 59))
        XCTAssertEqual(try at(4, 0), ChatClock(phase: .trip(day: 2), hour: 4, minute: 0))
        XCTAssertEqual(try at(0, 0), ChatClock(phase: .trip(day: 1), hour: 24, minute: 0))
    }

    /* ---------- 幾點、哪個時段 ---------- */

    func test只有旅途中的凌晨才加二十四() {
        PINNED_HOUR = 1
        XCTAssertEqual(chatClock(.trip(day: 1)).hour, 25)
        XCTAssertEqual(chatClock(.plan(daysToGo: 0)).hour, 1)
        XCTAssertEqual(chatClock(.done).hour, 1)
        XCTAssertEqual(nowMinute() / 60, 1, "開賣、訂票看的還是真的時鐘")
        PINNED_HOUR = 4
        XCTAssertEqual(chatClock(.trip(day: 2)).hour, 4)
    }

    func test凌晨_上午下午過了_晚上還在() throws {
        let t: Trip = try trip()
        let late: TripNow? = tripNow(ChatClock(phase: .trip(day: 2), hour: 25, minute: 5))
        XCTAssertEqual(late, TripNow(day: 2, part: .eve, clock: "01:05"))
        XCTAssertTrue(slotPast(late, 2, .am))
        XCTAssertTrue(slotPast(late, 2, .pm))
        XCTAssertFalse(slotPast(late, 2, .eve))
        XCTAssertFalse(slotPast(late, 3, .am))
        XCTAssertEqual(nextStopId(t, late), "b", "下一站還是前一晚的，不跳到隔天")
        XCTAssertEqual(pastStops(t, late).map { (x: Found) -> String in x.it.id }, ["a"])
        let morning: TripNow? = tripNow(ChatClock(phase: .trip(day: 3), hour: 4, minute: 0))
        XCTAssertEqual(nextStopId(t, morning), "c", "4 點換天")
        XCTAssertTrue(slotPast(morning, 2, .eve))
    }

    func test過了半夜_回住的地方放最上面_四點前都是() throws {
        let t: Trip = try trip()
        func top(_ phase: Phase, _ hour: Int) -> Bool {
            return homeOnTop(t, ChatClock(phase: phase, hour: hour, minute: 0))
        }
        for hour in 24...27 {
            XCTAssertTrue(top(.trip(day: 1), hour), "第 1 天晚上也要，\(hour)")
            XCTAssertTrue(top(.trip(day: 4), hour), "\(hour)")
        }
        XCTAssertFalse(top(.trip(day: 2), 23), "0 點前照原本的順序")
        XCTAssertFalse(top(.trip(day: 2), 4), "4 點換天")
        XCTAssertFalse(top(.trip(day: 5), 25), "最後一天已經退房")
        XCTAssertFalse(top(.plan(daysToGo: 0), 1))
        XCTAssertFalse(top(.done, 1))
    }

    /* ---------- 講給 AI 聽的 ---------- */

    func test送後端的小時不超過二十三_還是前一天() throws {
        let late: [String: Any] = try XCTUnwrap(serverNow(ChatClock(phase: .trip(day: 2), hour: 25, minute: 5)))
        XCTAssertEqual(late["day"] as? Int, 2)
        XCTAssertEqual(late["hour"] as? Int, 23)
        XCTAssertEqual(late["minute"] as? Int, 59)
        let day: [String: Any] = try XCTUnwrap(serverNow(ChatClock(phase: .trip(day: 3), hour: 4, minute: 5)))
        XCTAssertEqual(day["hour"] as? Int, 4)
        XCTAssertEqual(day["minute"] as? Int, 5)
        let eve: [String: Any] = try XCTUnwrap(serverNow(ChatClock(phase: .plan(daysToGo: 0), hour: 1, minute: 0)))
        XCTAssertEqual(eve["days_to_go"] as? Int, 0)
    }

    func test提示詞講明過了半夜還算哪一天() throws {
        let t: Trip = try trip()
        let late: String = nowLine(t, ChatClock(phase: .trip(day: 2), hour: 25, minute: 5))
        for word in ["第 2 天 12/5（六）", "剛過半夜", "01:05", "還算第 2 天晚上"] {
            XCTAssertTrue(late.contains(word), "\(word)：\(late)")
        }
        XCTAssertFalse(late.contains("25"), late)
        let evening: String = nowLine(t, ChatClock(phase: .trip(day: 2), hour: 23, minute: 5))
        XCTAssertFalse(evening.contains("半夜"), evening)
        XCTAssertFalse(nowLine(t, ChatClock(phase: .plan(daysToGo: 0), hour: 1, minute: 0)).contains("0 天"))
    }
}
