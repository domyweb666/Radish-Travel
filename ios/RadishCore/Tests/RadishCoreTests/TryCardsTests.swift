// 2026-12-24 介面重新規劃片 11：今天試試看（TryCards.swift）。牌庫 48 張、第一版出 28 張、帶韓文的不出、
// 抽牌（沒看過的先出、都看過就重洗、做了的今天不再出）、只記當天、舊檔讀得進來。
import XCTest

@testable import RadishCore

final class TryCardsTests: XCTestCase {
    /// 首爾，幾個人
    private func trip(_ people: Int = 2) -> Trip {
        var t: Trip = Trip(start: "2027-01-08", days: 3, arrive: .pm, leave: .pm, people: people)
        t.id = "t1"
        return t
    }

    /// 沒有整理好資料的城市（代號不在 CITY 裡）
    private func farTrip(_ people: Int = 2) -> Trip {
        var t: Trip = trip(people)
        t.city = "uitest-nowhere"
        return t
    }

    private func ids(_ cards: [TryCard]) -> [String] {
        return cards.map { (k: TryCard) -> String in k.id }
    }

    /// 固定出第一張
    private func pickFirst(_ n: Int) -> Int {
        return 0
    }

    /* ---------- 牌庫 ---------- */

    func test牌庫_48張_代號不重複() {
        let all: [TryCard] = TryDeck.all
        XCTAssertEqual(all.count, 48, "trycards.json 沒有跟著打包，或讀不出來")
        XCTAssertEqual(Set(ids(all)).count, 48)
        XCTAssertEqual(all.filter { (k: TryCard) -> Bool in k.seoul == true }.count, 7)
        XCTAssertEqual(all.filter { (k: TryCard) -> Bool in k.two == true }.count, 9)
        XCTAssertEqual(all.filter { (k: TryCard) -> Bool in k.kr != nil }.count, 9)
        for k in all {
            XCTAssertFalse(k.t.isEmpty, k.id)
            XCTAssertFalse(k.how.isEmpty, k.id)
        }
    }

    func test第一版_首爾兩個人出28張_帶韓文的和兩個場合不出() {
        XCTAssertTrue(trip().hasPack)
        let out: [TryCard] = tryCardsFor(trip())
        XCTAssertEqual(out.count, 28)
        for k in out {
            XCTAssertNil(k.kr, "\(k.id) 帶韓文，還沒核對不能出")
            XCTAssertTrue(TRY_PLACES.contains(k.at), "\(k.id) 不在六個場合裡")
            // 字裡也不能夾韓文（諺文音節 U+AC00 到 U+D7A3）
            for u in (k.t + k.how).unicodeScalars {
                XCTAssertFalse(u.value >= 0xAC00 && u.value <= 0xD7A3, "\(k.id) 的字裡有韓文")
            }
        }
        XCTAssertEqual(TRY_PLACES.count, 6)
        for at in TRY_PLACES {
            XCTAssertFalse(out.filter { (k: TryCard) -> Bool in k.at == at }.isEmpty, "\(at.rawValue) 沒有牌")
        }
    }

    func test一個人_沒有兩個人的牌() {
        let out: [TryCard] = tryCardsFor(trip(1))
        XCTAssertEqual(out.count, 22)
        XCTAssertTrue(out.allSatisfy { (k: TryCard) -> Bool in k.two != true })
        for at in TRY_PLACES {
            XCTAssertFalse(out.filter { (k: TryCard) -> Bool in k.at == at }.isEmpty, "\(at.rawValue) 一個人沒有牌")
        }
    }

    func test別的城市_只在首爾出的不出() {
        XCTAssertFalse(farTrip().hasPack)
        let out: [TryCard] = tryCardsFor(farTrip())
        XCTAssertEqual(out.count, 27)
        XCTAssertTrue(out.allSatisfy { (k: TryCard) -> Bool in k.seoul != true })
        XCTAssertFalse(ids(out).contains("r1"))
        XCTAssertTrue(ids(tryCardsFor(trip())).contains("r1"))
    }

    func test怎麼做_別的城市有另外寫的用那一句() {
        let k: TryCard = TryCard(id: "x", at: .queue, sc: "line", t: "標題", how: "首爾的", tw: "別處的")
        XCTAssertEqual(tryHow(k, trip()), "首爾的")
        XCTAssertEqual(tryHow(k, farTrip()), "別處的")
        let plain: TryCard = TryCard(id: "y", at: .queue, sc: "line", t: "標題", how: "都一樣")
        XCTAssertEqual(tryHow(plain, farTrip()), "都一樣")
    }

    /* ---------- 抽牌 ---------- */

    func test抽牌_沒看過的先出_都看過就重洗_不會抽到手上那張() throws {
        // 一個人的市場只有兩張：m4、m5
        let cards: [TryCard] = tryCardsFor(trip(1))
        var x: TryToday = TryToday(on: "2027-01-09", trip: "t1")
        let a: TryCard = try XCTUnwrap(tryDraw(cards, .market, &x, last: nil, people: 1, roll: pickFirst))
        XCTAssertEqual(a.id, "m4")
        trySeen(&x, a.id)
        let b: TryCard = try XCTUnwrap(tryDraw(cards, .market, &x, last: a.id, people: 1, roll: pickFirst))
        XCTAssertEqual(b.id, "m5")
        trySeen(&x, b.id)
        // 兩張都看過了：重洗，回到 m4，不是手上的 m5
        let c: TryCard = try XCTUnwrap(tryDraw(cards, .market, &x, last: b.id, people: 1, roll: pickFirst))
        XCTAssertEqual(c.id, "m4")
        XCTAssertFalse(x.seen.contains("m5"), "重洗要把這個場合看過的清掉")
    }

    func test抽牌_重洗只清這個場合的() throws {
        let cards: [TryCard] = tryCardsFor(trip(1))
        var x: TryToday = TryToday(on: "2027-01-09", trip: "t1")
        x.seen = ["m4", "m5", "q2"]
        _ = try XCTUnwrap(tryDraw(cards, .market, &x, last: "m5", people: 1, roll: pickFirst))
        XCTAssertEqual(x.seen, ["q2"])
    }

    func test做了_今天不再出_剩一張時換不了() throws {
        let cards: [TryCard] = tryCardsFor(trip(1))
        var x: TryToday = TryToday(on: "2027-01-09", trip: "t1")
        tryDone(&x, "m4")
        XCTAssertEqual(ids(tryPool(cards, .market, x)), ["m5"])
        let only: TryCard = try XCTUnwrap(tryDraw(cards, .market, &x, last: nil, people: 1, roll: pickFirst))
        XCTAssertEqual(only.id, "m5")
        XCTAssertNil(tryDraw(cards, .market, &x, last: "m5", people: 1, roll: pickFirst), "只剩手上這張，沒有別張可以換")
        tryDone(&x, "m5")
        XCTAssertNil(tryDraw(cards, .market, &x, last: nil, people: 1, roll: pickFirst), "這個場合今天的都做了")
        // 做了兩次也只記一次：不是在數張數
        tryDone(&x, "m5")
        XCTAssertEqual(x.done, ["m4", "m5"])
        // 別的場合不受影響
        XCTAssertNotNil(tryDraw(cards, .queue, &x, last: nil, people: 1, roll: pickFirst))
    }

    func test兩個人_兩個人的牌多出一點_亂數超出範圍也不會壞() throws {
        let cards: [TryCard] = tryCardsFor(trip(2))
        var x: TryToday = TryToday(on: "2027-01-09", trip: "t1")
        var seenCount: Int = 0
        // 市場：m4、m5、m6（兩個人的，放三份）
        let last: TryCard = try XCTUnwrap(
            tryDraw(cards, .market, &x, last: nil, people: 2) { (n: Int) -> Int in
                seenCount = n
                return n + 5
            })
        XCTAssertEqual(seenCount, 5)
        XCTAssertEqual(last.id, "m6")
        let low: TryCard = try XCTUnwrap(
            tryDraw(cards, .market, &x, last: nil, people: 2) { (_: Int) -> Int in -3 })
        XCTAssertEqual(low.id, "m4")
    }

    /* ---------- 今天的紀錄 ---------- */

    func test只記當天_隔天或換一趟就從頭來() {
        var d: AppState = AppState()
        let t: Trip = trip()
        var x: TryToday = tryTodayOf(d, t, "2027-01-09")
        XCTAssertEqual(x, TryToday(on: "2027-01-09", trip: "t1"))
        x.at = .cafe
        tryDone(&x, "c2")
        x.later = "c3"
        d.tryToday = x
        XCTAssertEqual(tryTodayOf(d, t, "2027-01-09"), x)
        XCTAssertEqual(tryTodayOf(d, t, "2027-01-10"), TryToday(on: "2027-01-10", trip: "t1"))
        var other: Trip = t
        other.id = "t2"
        XCTAssertEqual(tryTodayOf(d, other, "2027-01-09"), TryToday(on: "2027-01-09", trip: "t2"))
    }

    func test等一下再做_下次先出那張_做了或不出的牌就沒有() {
        let cards: [TryCard] = tryCardsFor(trip(1))
        var x: TryToday = TryToday(on: "2027-01-09", trip: "t1")
        XCTAssertNil(tryHeld(cards, x))
        x.later = "c3"
        XCTAssertEqual(tryHeld(cards, x)?.id, "c3")
        tryDone(&x, "c3")
        XCTAssertNil(x.later)
        XCTAssertNil(tryHeld(cards, x))
        // 留的是兩個人的牌，這趟改成一個人就不出了
        x.later = "c6"
        XCTAssertNil(tryHeld(cards, x))
        // 帶韓文的牌不會被留著的紀錄帶出來
        x.later = "m1"
        XCTAssertNil(tryHeld(tryCardsFor(trip(2)), x))
    }

    /* ---------- 存檔 ---------- */

    func test舊檔沒有今天試試看_讀得進來() throws {
        let old: String = """
            {"trip":{"start":"2027-01-08","days":3,"arrive":"pm","leave":"pm","people":2,"flight":0,"slots":[]},
            "checks":{"b_own1":true}}
            """
        let d: AppState = try JSONDecoder().decode(AppState.self, from: Data(old.utf8))
        XCTAssertNil(d.tryToday)
        XCTAssertEqual(d.checks["b_own1"], true)
        XCTAssertNotNil(d.trip)
    }

    func test今天的紀錄_存了再讀一樣() throws {
        var d: AppState = AppState()
        d.trip = trip()
        var x: TryToday = TryToday(on: "2027-01-09", trip: "t1")
        x.at = .ride
        x.seen = ["r2", "r3"]
        x.done = ["r2"]
        x.later = "r3"
        d.tryToday = x
        let back: AppState = try JSONDecoder().decode(AppState.self, from: JSONEncoder().encode(d))
        XCTAssertEqual(back.tryToday, x)
    }

    func test今天的紀錄讀不懂_當成沒有_其他照樣讀得出來() throws {
        let raw: String = """
            {"trip":{"start":"2027-01-08","days":3,"arrive":"pm","leave":"pm","people":2,"flight":0,"slots":[]},
            "remind":true,"tryToday":{"on":"2027-01-09","at":"moon","seen":"不是陣列"}}
            """
        let d: AppState = try JSONDecoder().decode(AppState.self, from: Data(raw.utf8))
        XCTAssertNil(d.tryToday)
        XCTAssertTrue(d.remind)
        XCTAssertNotNil(d.trip)
    }
}
