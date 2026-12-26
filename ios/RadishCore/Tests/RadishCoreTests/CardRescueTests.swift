// 選牌退場（2026-12-26）：舊存檔選到一半的，留下的牌進「下次再來」，按復原也不能掉（CardDeal.swift 的 rescueCards、rescueBefore）。
import XCTest

@testable import RadishCore

final class CardRescueTests: XCTestCase {
    /// 選到一半、已經留了 keep 張的那一份
    private func half(_ keep: Int = 2, start: String = "2026-12-04") -> StartCards {
        let terms: CardTerms = CardTerms(start: start, days: 5, arrive: .am, leave: .pm, base: .C)
        let rules: CardRules = CardRules(settings: defaultSettings())
        let same: () -> Double = { () -> Double in 0 }
        var deal: CardDeal = cardStart(terms, rules, same)
        for _ in 0..<keep { cardKeep(&deal, rules, same) }
        return StartCards(draft: draft(start), wish: "想逛街", deal: deal)
    }

    private func draft(_ start: String = "2026-12-04") -> TripDraft {
        return TripDraft(city: "seoul", base: .C, start: start, days: 5, arrive: .am, leave: .pm, people: 2)
    }

    private func seedStops(_ seeds: [Seed]) -> [String] {
        return seeds.compactMap { (x: Seed) -> String? in x.stop?.id }
    }

    /// AppStore.act 那一段：改、補代號、救牌、留復原
    private func step(_ d: inout AppState, _ stack: inout [UndoSnap], _ change: (inout AppState) -> Void) {
        var prev: AppState = d
        change(&d)
        syncAIUsed(&d)
        dropStartCards(&d)
        rescueBefore(&prev, &stack, after: d)
        stack.append(undoSnap(prev, swap: tripSwapped(prev, d)))
    }

    /// AppStore.undo 那一段
    private func back(_ d: inout AppState, _ stack: inout [UndoSnap]) throws {
        let snap: UndoSnap = try XCTUnwrap(stack.popLast())
        var was: AppState = d
        applyUndo(&d, snap)
        rescueBefore(&was, &stack, after: d)
    }

    func test留下的牌照順序進下次再來_城市記首爾_那一份清掉() throws {
        let saved: StartCards = half()
        XCTAssertEqual(saved.deal.kept.count, 2)
        var d: AppState = AppState()
        d.seeds = [Seed(id: "mine", n: "巷口那家", a: "自己加的", why: "想去")]
        d.startCards = saved
        XCTAssertEqual(rescueCards(&d), 2)
        XCTAssertNil(d.startCards)
        XCTAssertEqual(seedStops(d.seeds), saved.deal.kept)
        XCTAssertEqual(d.seeds.last?.id, "mine", "原本的還在")
        for x in d.seeds.dropLast() {
            XCTAssertEqual(x.city, SEOUL_CITY.key)
            XCTAssertEqual(x.why, CARD_WHY)
        }
        XCTAssertEqual(Set<String>(d.seeds.map { (x: Seed) -> String in x.id }).count, d.seeds.count, "代號不能重複")
        XCTAssertEqual(rescueCards(&d), 0, "再叫一次不會多放")
        XCTAssertEqual(d.seeds.count, 3)
    }

    func test下次再來已經有的不放第二份() throws {
        let saved: StartCards = half()
        let first: String = try XCTUnwrap(saved.deal.kept.first)
        let p: Place = try XCTUnwrap(PLACES.first { (x: Place) -> Bool in x.id == first })
        let it: Stop = planToStop(p, "測試")
        var d: AppState = AppState()
        d.seeds = [Seed(id: "had", n: it.n, a: areaOf(it), why: "想去", stop: it)]
        d.startCards = saved
        rescueCards(&d)
        XCTAssertEqual(d.seeds.count, 2)
        XCTAssertEqual(Set<String>(seedStops(d.seeds)), Set<String>(saved.deal.kept))
        XCTAssertTrue(d.seeds.contains { (x: Seed) -> Bool in x.id == "had" })
    }

    func test出發日過了_舊存檔讀進來_牌照樣救() throws {
        var d: AppState = AppState()
        d.startCards = half(start: "2025-01-10")
        var back: AppState = try XCTUnwrap(AppState.hydrate(try JSONEncoder().encode(d)))
        let kept: [String] = try XCTUnwrap(back.startCards).deal.kept
        XCTAssertEqual(rescueCards(&back), 2)
        XCTAssertEqual(seedStops(back.seeds), kept)
    }

    func test還沒有這趟_留給開一趟那一頁接() {
        var d: AppState = AppState()
        d.startCards = half()
        dropStartCards(&d)
        XCTAssertNotNil(d.startCards)
        XCTAssertTrue(d.seeds.isEmpty)
    }

    func test備份裡已經有這趟_牌也救() {
        let saved: StartCards = half()
        var d: AppState = AppState()
        d.trip = generate(draft(), d.settings)
        d.startCards = saved
        dropStartCards(&d)
        XCTAssertNil(d.startCards)
        XCTAssertEqual(seedStops(d.seeds), saved.deal.kept)
    }

    func test有了這趟的那一步救牌_按復原牌還在() throws {
        let saved: StartCards = half()
        var d: AppState = AppState()
        d.startCards = saved
        var stack: [UndoSnap] = []
        step(&d, &stack) { (x: inout AppState) -> Void in
            x.trip = generate(self.draft(), x.settings)
        }
        XCTAssertEqual(seedStops(d.seeds), saved.deal.kept)
        try back(&d, &stack)
        XCTAssertNil(d.trip)
        XCTAssertEqual(seedStops(d.seeds), saved.deal.kept, "復原把牌弄掉了")
    }

    func test救牌之前還有別的步_一路復原到底牌都在() throws {
        let saved: StartCards = half()
        var d: AppState = AppState()
        d.startCards = saved
        var stack: [UndoSnap] = []
        // 還沒有這趟的時候先動過一次下次再來
        step(&d, &stack) { (x: inout AppState) -> Void in
            x.seeds.append(Seed(id: "mine", n: "巷口那家", a: "自己加的", why: "想去"))
        }
        XCTAssertNotNil(d.startCards)
        step(&d, &stack) { (x: inout AppState) -> Void in
            x.trip = generate(self.draft(), x.settings)
        }
        try back(&d, &stack)
        try back(&d, &stack)
        XCTAssertEqual(seedStops(d.seeds), saved.deal.kept)
        XCTAssertFalse(d.seeds.contains { (x: Seed) -> Bool in x.id == "mine" }, "復原本來要退的還是要退")
    }

    func test復原拿回上一趟時才救的_再往回按牌也在() throws {
        let saved: StartCards = half()
        var d: AppState = AppState()
        d.trip = generate(draft(), d.settings)
        syncAIUsed(&d)
        var stack: [UndoSnap] = []
        step(&d, &stack) { (x: inout AppState) -> Void in x.trip?.people = 3 }
        step(&d, &stack) { (x: inout AppState) -> Void in shelveCurrent(&x) }
        XCTAssertNil(d.trip)
        d.startCards = saved
        try back(&d, &stack)
        XCTAssertNotNil(d.trip)
        XCTAssertNil(d.startCards)
        XCTAssertEqual(seedStops(d.seeds), saved.deal.kept)
        try back(&d, &stack)
        XCTAssertEqual(d.trip?.people, 2)
        XCTAssertEqual(seedStops(d.seeds), saved.deal.kept)
    }

    func test救起來的牌_開一趟會先排進去_復原又回到下次再來() throws {
        let saved: StartCards = half()
        var d: AppState = AppState()
        d.startCards = saved
        rescueCards(&d)
        var stack: [UndoSnap] = []
        step(&d, &stack) { (x: inout AppState) -> Void in
            var t: Trip = blankTrip(self.draft())
            t.wants = wantedSeeds(x, t, sameTrip: false).map { (s: Seed) -> String in s.id }
            x.trip = t
            _ = phonePlan(&x)
        }
        let t: Trip = try XCTUnwrap(d.trip)
        for id in saved.deal.kept {
            let placed: Bool = findItem(t, id) != nil
            XCTAssertTrue(placed || seedStops(d.seeds).contains(id), "\(id) 不見了")
        }
        XCTAssertTrue(saved.deal.kept.contains { (id: String) -> Bool in findItem(t, id) != nil })
        try back(&d, &stack)
        XCTAssertEqual(Set<String>(seedStops(d.seeds)), Set<String>(saved.deal.kept))
    }
}
