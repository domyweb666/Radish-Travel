// 真的那份核對資料（seoul-checked.json）有沒有填錯格式。內容對不對要靠人和 AI 讀官方頁，這裡驗不到。
import XCTest

@testable import RadishCore

final class FactsDataTests: XCTestCase {
    private let file: SeoulChecked = SeoulChecked.shared

    private func isDate(_ s: String) -> Bool {
        return s.count == 10 && addDays(s, 0) == s
    }

    func test地點不重複_都有韓文名_座標在首爾一帶_都有一筆核對結果() {
        var seen: Set<String> = []
        for p in PLACES {
            XCTAssertTrue(seen.insert(p.id).inserted, "重複：\(p.id)")
            XCTAssertFalse(p.kr.isEmpty, "\(p.id) 沒有韓文名")
            XCTAssertTrue(p.lat > 37.1 && p.lat < 38.0, "\(p.id) 緯度 \(p.lat)")
            XCTAssertTrue(p.lng > 126.6 && p.lng < 127.8, "\(p.id) 經度 \(p.lng)")
            XCTAssertNotNil(factOf(p.id), "\(p.id) 沒有核對結果")
            XCTAssertFalse(p.n.contains("挑一間"), p.n)
        }
        for id in file.facts.keys {
            XCTAssertTrue(seen.contains(id), "核對結果對不到地點：\(id)")
        }
    }

    func test每一筆的格式() {
        for (id, f) in file.facts {
            XCTAssertTrue(isDate(f.checked), "\(id) 核對日期 \(f.checked)")
            if f.status != FactStatus.none { XCTAssertFalse(f.src.isEmpty, "\(id) 沒有來源") }
            for s in f.src {
                XCTAssertTrue(s.url.hasPrefix("http"), "\(id) \(s.url)")
                // 來源名是給人看的，不帶日期。哪天寫的放 date
                XCTAssertNil(s.name.range(of: "(19|20)[0-9]{2}", options: .regularExpression), "\(id) 來源名帶了日期：\(s.name)")
                if let d = s.date { XCTAssertNotNil(d.range(of: "^20[0-9]{2}-[0-9]{2}(-[0-9]{2})?$", options: .regularExpression), "\(id) \(d)") }
            }
            for d in f.closed ?? [] { XCTAssertTrue(d >= 0 && d <= 6, "\(id) 星期 \(d)") }
            for key in f.closedOn ?? [] {
                let known: Bool = file.lunar[key] != nil || isDate(key) || isDate("2027-" + key)
                XCTAssertTrue(known, "\(id) closedOn \(key)")
            }
            for o in f.off ?? [] {
                XCTAssertTrue(isDate(o.from), "\(id) off \(o.from)")
                if let to = o.to { XCTAssertTrue(isDate(to) && to >= o.from, "\(id) off \(to)") }
                XCTAssertFalse(o.why.hasSuffix("。"), "\(id) \(o.why)")
            }
            if let b = f.book {
                XCTAssertFalse(b.how.isEmpty, id)
                if let u = b.url { XCTAssertTrue(u.hasPrefix("http"), "\(id) \(u)") }
                if let at = b.opensAt { XCTAssertNotNil(bookMinutes(at), "\(id) \(at)") }
            }
        }
        for d in file.holidays { XCTAssertTrue(isDate(d), d) }
    }

    func test景福宮週二休_昌德宮週一休_國定假日換到隔天() {
        XCTAssertEqual(closedWhy("p0", "2026-12-01"), "每週二休")
        XCTAssertNil(closedWhy("p0", "2026-12-02"))
        XCTAssertEqual(closedWhy("p6", "2026-12-07"), "每週一休")
        // 2027-03-01 是週一也是三一節：照開，改休 3/2
        XCTAssertNil(closedWhy("p6", "2027-03-01"))
        XCTAssertNotNil(closedWhy("p6", "2027-03-02"))
    }

    func test後苑_台灣時間九點開賣() throws {
        let b: BookInfo = try XCTUnwrap(factOf("p6")?.book)
        let open: (on: String, at: String?) = try XCTUnwrap(bookOpen(b, "2026-12-08"))
        XCTAssertEqual(open.on, "2026-12-02")
        XCTAssertEqual(open.at, "10:00")
    }

    func test真的資料排出來_沒有一站排在休館日() {
        for offset in 0..<21 {
            var d: TripDraft = TripDraft(start: addDays("2026-11-26", offset * 5), days: 6, arrive: .am, leave: .eve, people: 2)
            d.city = "seoul"
            let t: Trip = generate(d, defaultSettings())
            // 只提醒不擋的（N 首爾塔 2027 年 1 到 3 月）不算
            XCTAssertEqual(closedNotes(t, caution: { (_: String, _: String) -> String? in nil }), [], d.start)
            XCTAssertFalse(allItems(t).isEmpty, d.start)
        }
    }

    /// 2026-12-16 查到韓國外交部 2026-11-24 的公告：暫時免申請延長到 2027/12/31
    func testKETA跟著出發日() {
        XCTAssertTrue(datedText("c2", "x", "2026-12-31").contains("不用辦"))
        XCTAssertTrue(datedText("c2", "x", "2027-12-31").contains("不用辦"))
        XCTAssertTrue(datedText("c2", "x", "2028-01-01").contains("再查一次"))
        XCTAssertEqual(lateCheckLines("2027-06-01", [:]), [], "2027 年到的不用再查")
        let late: [LateCheck] = lateChecks("2028-01-05", [:])
        XCTAssertEqual(late.map { (x: LateCheck) -> String in x.id }, ["c2"])
        XCTAssertEqual(bookHost(late.first?.url), "k-eta.go.kr")
        XCTAssertEqual(lateCheckLines("2028-01-05", ["c2": true]), [])
    }

    /// 免申請 K-ETA 的人還是要填入境卡
    func testKETA不用辦_也講入境卡要填() {
        for start in ["2026-12-07", "2026-12-28", "2027-12-20"] {
            XCTAssertTrue(datedText("c2", "x", start).contains("入境卡要填"), datedText("c2", "x", start))
        }
        for r in CHECKLIST {
            XCTAssertFalse(r.text.contains("S.e.S"), r.text)
        }
    }

    func test入境卡_不寫從哪天起_有官方頁() {
        let text: String = datedText("c1", "x", "2026-12-07")
        XCTAssertTrue(text.contains("抵達前 72 小時內"), text)
        XCTAssertFalse(text.contains("起可以"), "幾點到不一定，不寫從某天起：\(text)")
        XCTAssertFalse(text.contains("{"), text)
        XCTAssertEqual(bookHost(datedURL("c1")), "e-arrivalcard.go.kr")
        XCTAssertEqual(bookHost(datedURL("c2")), "k-eta.go.kr")
        XCTAssertNil(datedURL("c9"))
        for d in file.dated {
            if let u = d.url { XCTAssertTrue(u.hasPrefix("https://"), "\(d.id) \(u)") }
        }
    }

    func test檢查表的代號沒變_每一條都是一句要做的事() {
        let ids: [String] = CHECKLIST.map { (r: CheckItem) -> String in r.id }
        XCTAssertEqual(ids, (1...14).map { (n: Int) -> String in "c\(n)" }, "勾是照代號存的，不能改")
        func text(_ id: String) -> String {
            return CHECKLIST.first { (r: CheckItem) -> Bool in r.id == id }?.text ?? ""
        }
        XCTAssertEqual(text("c5"), "買好上網用的 eSIM 或網卡")
        XCTAssertEqual(text("c6"), "買好旅遊險")
        for word in ["氣候同行卡", "T-money", "現金"] {
            XCTAssertTrue(text("c8").contains(word), "交通卡那條沒講\(word)：\(text("c8"))")
        }
        for word in ["在台灣先註冊", "KakaoTalk"] {
            XCTAssertTrue(text("c14").contains(word), "Kakao T 那條沒講\(word)：\(text("c14"))")
        }
        XCTAssertTrue(text("c3").hasPrefix("看護照哪天到期"), text("c3"))
    }

    func test緊急電話_每一條都拆得出號碼() {
        XCTAssertEqual(sosCall("報案打 112（警察）"), SosCall(label: "報案", number: "112", note: "警察"))
        XCTAssertEqual(sosCall("火災、叫救護車打 119"), SosCall(label: "火災、叫救護車", number: "119", note: nil))
        XCTAssertEqual(
            sosCall("觀光警察 02-700-6277，可以講中文"),
            SosCall(label: "觀光警察", number: "02-700-6277", note: "可以講中文"))
        XCTAssertEqual(
            sosCall("旅遊諮詢打 +82-2-1330：有中文。"), SosCall(label: "旅遊諮詢", number: "+82-2-1330", note: "有中文"))
        XCTAssertNil(sosCall("沒有號碼的一句"))
        let numbers: [String] = SOS.compactMap { (f: Fact) -> String? in sosCall(f.text)?.number }
        XCTAssertEqual(numbers, ["112", "119", "+82-2-1330", "02-700-6277"])
        for f in SOS {
            XCTAssertFalse(sosCall(f.text)?.label.isEmpty ?? true, f.text)
        }
    }
}
