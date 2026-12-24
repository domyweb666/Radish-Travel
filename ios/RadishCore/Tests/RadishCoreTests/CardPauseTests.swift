// 電子入境卡官網停用那段時間（2026-12-14 到 2027-01-06）：清單的字、件數、今日那句、提醒、抵達那天的卡。
// 對的是真的資料（seoul-checked.json 的 pause），日期寫死。平常的樣子在 JourneyPrepTests、BookTests。
import XCTest

@testable import RadishCore

private func pTrip(_ start: String) -> Trip {
    var slots: [Slot] = []
    for day in 1...3 {
        slots.append(Slot(day: day, part: .am, items: []))
    }
    return Trip(start: start, days: 3, arrive: .am, leave: .eve, people: 2, slots: slots)
}

final class CardPauseTests: XCTestCase {
    /// 停用前、停用第一天、最後一天、剛恢復的第一天和最後一天、之後
    private let edges: [(start: String, mode: CardMode)] = [
        (start: "2026-12-13", mode: .online),
        (start: "2026-12-14", mode: .paper),
        (start: "2027-01-06", mode: .paper),
        (start: "2027-01-07", mode: .retry),
        (start: "2027-01-09", mode: .retry),
        (start: "2027-01-10", mode: .online),
    ]

    private let paperText: String = "電子入境卡官網在維修，官方說到 2027/1/6，時間可能會改。在飛機上或到了再填紙本就好"
    private let retryText: String = "電子入境卡官網說維修到 2027/1/6，之後再試線上填（免費）。還不能填，就在飛機上或到了再填紙本"

    private func cardReminder(_ start: String, _ today: String, now: Date? = nil) throws -> Reminder? {
        let zone: TimeZone = try XCTUnwrap(TimeZone(identifier: "Asia/Taipei"))
        var d: AppState = AppState()
        d.trip = pTrip(start)
        return remindersOf(d, today, now: now, zone: zone).first { (r: Reminder) -> Bool in r.id == "0-check-c1" }
    }

    private func cardStep(_ start: String, _ today: String) -> PrepStep? {
        return prepSteps(pTrip(start), [:], today).first { (x: PrepStep) -> Bool in x.id == CARD_ID }
    }

    func test哪一種_邊界() {
        for x in edges {
            XCTAssertEqual(cardMode(x.start), x.mode, x.start)
        }
        XCTAssertEqual(cardMode(nil), .online, "沒有這趟")
        XCTAssertEqual(cardMode(""), .online)
    }

    func test清單的字和連結() {
        for x in edges {
            let text: String = datedText(CARD_ID, "原本", x.start)
            let url: String? = datedURL(CARD_ID, x.start)
            switch x.mode {
            case .online:
                XCTAssertTrue(text.contains("抵達前 72 小時內可以線上填"), text)
                XCTAssertEqual(url, "https://www.e-arrivalcard.go.kr")
            case .paper:
                XCTAssertEqual(text, paperText)
                XCTAssertEqual(url, "https://www.e-arrivalcard.go.kr/err/503_eac.html", "連維護公告")
            case .retry:
                XCTAssertEqual(text, retryText)
                XCTAssertEqual(url, "https://www.e-arrivalcard.go.kr")
            }
        }
    }

    /// 填紙本的出發前沒有事要辦：不算件數、不進先辦這幾件
    func test件數_先辦這幾件() {
        for x in edges {
            let paper: Bool = x.mode == .paper
            let t: Trip = pTrip(x.start)
            XCTAssertEqual(checkInfoOnly(CARD_ID, x.start), paper, x.start)
            let open: Int = checkLeft(t, [:]).todo
            let ticked: Int = checkLeft(t, [CARD_ID: true]).todo
            XCTAssertEqual(open - ticked, paper ? 0 : 1, x.start)
            XCTAssertEqual(cardStep(x.start, "2026-12-01") == nil, paper, x.start)
        }
    }

    func test先辦這幾件_剛恢復那幾天到的() {
        XCTAssertEqual(
            cardStep("2027-01-09", "2026-12-23"),
            PrepStep(id: CARD_ID, title: "填電子入境卡", when: "1/7（四）再上網試一次，還不能填就填紙本", on: "2027-01-07"))
        XCTAssertEqual(
            cardStep("2027-01-09", "2027-01-07"),
            PrepStep(id: CARD_ID, title: "填電子入境卡", when: "現在再上網試一次，還不能填就填紙本", on: "2027-01-07"))
        XCTAssertEqual(cardStep("2027-01-10", "2026-12-23")?.when, "1/8（五）填就來得及")
        XCTAssertEqual(cardStep("2026-12-13", "2026-12-01")?.when, "12/11（五）填就來得及")
    }

    func test前一天今日那句() {
        let retry: String = "電子入境卡 1/6（三）後再上網試一次。還不能填，就在飛機上或到了之後填紙本。"
        for x in edges {
            let t: Trip = pTrip(x.start)
            let eve: String = addDays(x.start, -1)
            let line: String? = cardDueLine(t, [:], eve)
            let ticked: String? = cardDueLine(t, [CARD_ID: true], eve)
            switch x.mode {
            case .online:
                XCTAssertEqual(line, "電子入境卡還沒打勾，到韓國之前要上網填好。")
                XCTAssertNil(ticked)
            case .paper:
                XCTAssertEqual(line, "電子入境卡的官網說維修到 1/6（三）。在飛機上或到了之後，填紙本就好。")
                XCTAssertEqual(ticked, line, "停用前打的勾用不到")
            case .retry:
                XCTAssertEqual(line, retry)
                XCTAssertNil(ticked)
            }
            XCTAssertNil(cardDueLine(t, [:], addDays(x.start, -2)))
            XCTAssertNil(cardDueLine(t, [:], x.start))
        }
    }

    func test提醒_哪天發() throws {
        let days: [(start: String, on: String?)] = [
            (start: "2026-12-13", on: "2026-12-11"),
            (start: "2026-12-14", on: nil),
            (start: "2027-01-06", on: nil),
            (start: "2027-01-07", on: "2027-01-07"),
            (start: "2027-01-08", on: "2027-01-07"),
            (start: "2027-01-09", on: "2027-01-07"),
            (start: "2027-01-10", on: "2027-01-08"),
        ]
        for x in days {
            XCTAssertEqual(try cardReminder(x.start, "2026-12-01")?.on, x.on, x.start)
        }
        let plain: Reminder = try XCTUnwrap(cardReminder("2027-01-10", "2026-12-23"))
        XCTAssertEqual(plain.title, "首爾 3 天・1/10（日）出發，電子入境卡可以填了")
        let again: Reminder = try XCTUnwrap(cardReminder("2027-01-09", "2026-12-23"))
        XCTAssertEqual(again.title, "首爾 3 天・1/9（六）出發，電子入境卡再上網試填一次")
        XCTAssertEqual(again.body, retryText + "。官網 e-arrivalcard.go.kr。")
    }

    /// 1/7 就到：那天早上打開 app 重排，九點前那一則還在，九點後沒有
    func test提醒_抵達當天早上() throws {
        let iso: ISO8601DateFormatter = ISO8601DateFormatter()
        let early: Date = try XCTUnwrap(iso.date(from: "2027-01-07T08:00:00+08:00"))
        let late: Date = try XCTUnwrap(iso.date(from: "2027-01-07T09:01:00+08:00"))
        XCTAssertEqual(try cardReminder("2027-01-07", "2027-01-07", now: early)?.on, "2027-01-07")
        XCTAssertNil(try cardReminder("2027-01-07", "2027-01-07", now: late))
    }

    /// 以前打過勾的，填紙本那段時間不列在抵達那天的卡、也不在行李箱裡
    func test抵達那天的卡_舊的勾() {
        let checks: [String: Bool] = [CARD_ID: true, "c5": true]
        for x in edges {
            let t: Trip = pTrip(x.start)
            let want: [String] = x.mode == .paper ? ["c5"] : [CARD_ID, "c5"]
            let ready: [ReadyItem] = arrivalReady(t, checks, Phase.trip(day: 1), hour: 9)
            XCTAssertEqual(ready.map { (r: ReadyItem) -> String in r.id }, want, x.start)
            let box: Suitcase = suitcaseOf(t, checks)
            XCTAssertEqual(box.items.map { (i: SuitcaseItem) -> String in i.id }, want, x.start)
        }
    }

    func test給AI的_碰到停用才講入境卡() {
        for x in edges {
            let p: String = aiPrompt("入境卡怎麼填", pTrip(x.start), defaultSettings(), [])
            XCTAssertEqual(p.contains("使用者問到入境卡，照這句講"), x.mode != .online, x.start)
        }
    }

    /// 沒有 pause 的舊資料讀得進來，照平常線上填
    func test舊資料沒有停用那一段() throws {
        let json: String = "{\"id\":\"c1\",\"until\":\"9999-12-31\",\"before\":\"線上填\",\"after\":\"\"}"
        let old: DatedText = try JSONDecoder().decode(DatedText.self, from: Data(json.utf8))
        XCTAssertNil(old.pause)
        let c: SeoulChecked = SeoulChecked(
            checked: "2026-12-16", facts: [:], drop: [], add: [], lunar: [:], holidays: [], dated: [old])
        XCTAssertEqual(cardMode("2026-12-28", c), .online)
        XCTAssertEqual(datedText(CARD_ID, "原本", "2026-12-28", c), "線上填")
        XCTAssertNil(cardPauseText("2026-12-28", c))
    }
}
