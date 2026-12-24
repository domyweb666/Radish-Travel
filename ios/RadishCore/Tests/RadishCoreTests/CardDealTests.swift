// 開一趟的選牌（介面重新規劃片 12）：每輪的牌池、三張不同區不同圖、放掉的不再發、落點，
// 帶著固定站的 generate（留的站都排進去、排不進去的照實回報）、舊檔讀得進來。
import XCTest

@testable import RadishCore

/// 固定亂數：同一個種子每次都一樣
private func cardSeeded(_ seed: UInt64) -> () -> Double {
    var x: UInt64 = seed
    return { () -> Double in
        x = x &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Double(x >> 11) / 9_007_199_254_740_992.0
    }
}

final class CardDealTests: XCTestCase {
    private func terms(_ days: Int = 5, arrive: Part = .pm, leave: Part = .pm) -> CardTerms {
        return CardTerms(start: "2026-12-04", days: days, arrive: arrive, leave: leave, base: .C)
    }

    private func draft(_ t: CardTerms) -> TripDraft {
        return TripDraft(
            city: "seoul", base: t.base, start: t.start, days: t.days, arrive: t.arrive, leave: t.leave, people: 2)
    }

    private func rules(_ st: Settings = defaultSettings(), wanted: Set<String> = []) -> CardRules {
        return CardRules(settings: st, visited: [], wanted: wanted)
    }

    private func place(_ id: String) throws -> Place {
        return try XCTUnwrap(PLACES.first { (p: Place) -> Bool in p.id == id }, id)
    }

    private func ids(_ t: Trip) -> [String] {
        return allItems(t).map { (x: Found) -> String in x.it.id }
    }

    /// 每輪都留第 at 張，走完
    private func finish(_ t: CardTerms, _ r: CardRules, seed: UInt64, at: Int = 0) -> CardDeal {
        let rnd: () -> Double = cardSeeded(seed)
        var deal: CardDeal = cardStart(t, r, rnd)
        var guardCount: Int = 0
        while !deal.done && guardCount < 10 {
            deal.picked = deal.hand[min(at, deal.hand.count - 1)]
            cardKeep(&deal, r, rnd)
            guardCount += 1
        }
        return deal
    }

    /* ---------- 發牌 ---------- */

    func test五輪的題目_發的牌都對題_落在問的時段() throws {
        for seed in 1...6 {
            let rnd: () -> Double = cardSeeded(UInt64(seed))
            let r: CardRules = rules()
            var deal: CardDeal = cardStart(terms(), r, rnd)
            var seen: [CardRound] = []
            while let round = deal.now, seen.count < 10 {
                seen.append(round)
                XCTAssertEqual(deal.hand.count, 3, "五天的行程每輪都湊得到三張")
                XCTAssertEqual(deal.picked, deal.hand.first)
                for id in deal.hand {
                    let p: Place = try place(id)
                    let board: CardBoard = cardBoard(deal.kept + [id], deal.terms, r.settings)
                    XCTAssertTrue(board.out.isEmpty, "\(p.n) 發出來卻排不進去")
                    let part: Part? = board.spot(id)?.part
                    switch round {
                    case .big: XCTAssertEqual(p.s, .L)
                    case .eat: XCTAssertEqual(p.c, .eat)
                    case .day:
                        XCTAssertTrue(p.s == .S && p.c != .eat && p.c != .night, p.n)
                        XCTAssertNotEqual(part, .eve, "\(p.n) 問的是白天")
                    case .eve:
                        XCTAssertTrue(CARD_EVENING.contains(id), p.n)
                        XCTAssertEqual(part, .eve, "\(p.n) 問的是晚上")
                    case .last: break
                    }
                }
                cardKeep(&deal, r, rnd)
            }
            XCTAssertEqual(seen, CardRound.allCases)
            XCTAssertEqual(deal.kept.count, 5)
            XCTAssertNil(deal.stuck)
        }
    }

    func test一手三張_不同圖() {
        for seed in 1...6 {
            let deal: CardDeal = cardStart(terms(), rules(), cardSeeded(UInt64(seed)))
            let scenes: [String] = deal.hand.map { (id: String) -> String in sceneOf(id) ?? id }
            XCTAssertEqual(Set<String>(scenes).count, scenes.count)
        }
    }

    func test放掉的和留下的都不再發() {
        let rnd: () -> Double = cardSeeded(7)
        let r: CardRules = rules()
        var deal: CardDeal = cardStart(terms(), r, rnd)
        var dealt: [String] = []
        while !deal.done && dealt.count < 60 {
            dealt += deal.hand
            if cardRedeal(&deal, r, rnd) {
                XCTAssertFalse(deal.canRedeal, "一輪只能換一次")
                dealt += deal.hand
            }
            cardKeep(&deal, r, rnd)
        }
        XCTAssertEqual(Set<String>(dealt).count, dealt.count, "同一張發了兩次")
        XCTAssertEqual(Set<String>(deal.kept + deal.dropped), Set<String>(dealt))
    }

    func test同樣的亂數發同樣的牌() {
        XCTAssertEqual(finish(terms(), rules(), seed: 3), finish(terms(), rules(), seed: 3))
        XCTAssertEqual(cardStart(terms(), rules(), { 0 }), cardStart(terms(), rules(), { 0 }))
    }

    func test平常的我說不排的_下次再來會先排的_都不發() throws {
        var st: Settings = defaultSettings()
        st.learned = [Learned(id: "l", kind: .place, key: "p0", n: "景福宮", source: "測試")]
        st.food = [.street: 0, .local: 3, .famous: 0, .fine: 0]
        let r: CardRules = rules(st, wanted: ["p44"])
        for seed in 1...8 {
            let deal: CardDeal = finish(terms(), r, seed: UInt64(seed))
            let all: [String] = deal.kept + deal.dropped
            XCTAssertFalse(all.contains("p0"))
            XCTAssertFalse(all.contains("p44"))
            for id in all {
                let p: Place = try place(id)
                if p.c == .eat { XCTAssertEqual(p.f, .local, p.n) }
            }
        }
    }

    func test時段不夠就提早結束_加了天數接著發() {
        // 三天、晚上到、上午走：只有第 2 天三格
        let short: CardTerms = terms(3, arrive: .eve, leave: .am)
        let rnd: () -> Double = cardSeeded(2)
        var deal: CardDeal = finish(short, rules(), seed: 2)
        XCTAssertTrue(deal.done)
        XCTAssertTrue(deal.kept.count <= 3)
        XCTAssertNotNil(deal.stuck)
        let kept: [String] = deal.kept
        cardRefresh(&deal, terms(), rules(), rnd)
        XCTAssertFalse(deal.done)
        XCTAssertEqual(deal.kept, kept, "留下來的不能掉")
    }

    func test條件沒變_手上的牌不動() {
        let r: CardRules = rules()
        var deal: CardDeal = cardStart(terms(), r, cardSeeded(4))
        let was: CardDeal = deal
        cardRefresh(&deal, terms(), r, cardSeeded(99))
        XCTAssertEqual(deal, was)
    }

    /* ---------- 落點和 generate ---------- */

    func test近郊用掉整個白天_不在第一天和最後一天() {
        let board: CardBoard = cardBoard(["p49", "p0", "p6", "p44", "p10"], terms(), defaultSettings())
        XCTAssertTrue(board.out.isEmpty)
        let far: CardSpot? = board.spot("p49")
        XCTAssertEqual(far?.part, .am)
        XCTAssertTrue([2, 3, 4].contains(far?.day ?? 0))
        XCTAssertFalse(
            board.spots.contains { (x: CardSpot) -> Bool in x.day == far?.day && x.part == .pm }, "那天下午也用掉了")
        let cells: [CardCell] = board.spots.map { (x: CardSpot) -> CardCell in CardCell(day: x.day, part: x.part) }
        XCTAssertEqual(Set<CardCell>(cells).count, cells.count, "一格只放一張")
    }

    func test留的都排在畫面講的那一格_放掉的不排_沒有重複() {
        for days in [3, 5, 9] {
            for seed in 1...5 {
                let t: CardTerms = terms(days)
                let deal: CardDeal = finish(t, rules(), seed: UInt64(seed), at: seed % 3)
                let picks: CardPicks = cardPicks(deal, t, defaultSettings())
                XCTAssertEqual(picks.fixed.count, deal.kept.count)
                let trip: Trip = generate(draft(t), defaultSettings(), cards: picks)
                for spot in picks.fixed {
                    let hit: Found? = findItem(trip, spot.id)
                    XCTAssertEqual(hit?.s.day, spot.day, "\(days) 天，\(spot.id)")
                    XCTAssertEqual(hit?.s.part, spot.part, "\(days) 天，\(spot.id)")
                    XCTAssertEqual(hit?.it.why, CARD_WHY)
                    // 自己挑的，換一版、重排都不動
                    XCTAssertTrue(tripHeld(trip, [:]).contains(spot.id))
                }
                let all: [String] = ids(trip)
                XCTAssertEqual(Set<String>(all).count, all.count, "同一站排了兩次")
                XCTAssertTrue(Set<String>(all).isDisjoint(with: picks.skip), "放掉的又排進來了")
            }
        }
    }

    func test留了去晚上的地方_那一晚還是有晚餐() {
        let picks: CardPicks = CardPicks(fixed: [CardSpot(id: "p11", day: 2, part: .eve)])
        let trip: Trip = generate(draft(terms()), defaultSettings(), cards: picks)
        let night: [Found] = dayStops(trip, 2).filter { (x: Found) -> Bool in x.s.part == .eve }
        XCTAssertTrue(night.contains { (x: Found) -> Bool in x.it.id == "p11" })
        XCTAssertTrue(night.contains { (x: Found) -> Bool in x.it.c == .eat })
    }

    func test沒有選牌_排出來跟以前一樣() {
        let plain: Trip = generate(draft(terms()), defaultSettings())
        XCTAssertEqual(ids(generate(draft(terms()), defaultSettings(), cards: CardPicks())), ids(plain))
        // 一張都沒留就按「不選了，直接排」：手上那三張還沒放掉，照樣可以排
        let deal: CardDeal = cardStart(terms(), rules(), cardSeeded(5))
        XCTAssertEqual(cardPicks(deal, terms(), defaultSettings()), CardPicks())
        XCTAssertEqual(cardPicks(nil, terms(), defaultSettings()), CardPicks())
    }

    func test跟下次再來先排的並存_同一站只排一次() {
        let picks: CardPicks = CardPicks(fixed: [CardSpot(id: "p44", day: 3, part: .am)], skip: ["p0"])
        let trip: Trip = generate(draft(terms()), defaultSettings(), want: ["p44", "p0"], cards: picks)
        let all: [String] = ids(trip)
        XCTAssertEqual(all.filter { (id: String) -> Bool in id == "p44" }.count, 1)
        XCTAssertTrue(all.contains("p0"), "放在下次再來的照舊先排")
    }

    func test排不進去的照實講_放進下次再來() {
        // 國立中央博物館那天不開：不硬塞
        let shut: ClosedCheck = { (id: String, _: String) -> String? in id == "p44" ? "休館" : nil }
        let picks: CardPicks = CardPicks(fixed: [CardSpot(id: "p44", day: 3, part: .am)])
        let trip: Trip = generate(draft(terms()), defaultSettings(), closed: shut, cards: picks)
        XCTAssertNil(findItem(trip, "p44"))
        var d: AppState = AppState()
        let said: String = settleCards(&d, trip, ["p44"])
        XCTAssertTrue(said.contains("國立中央博物館"), said)
        XCTAssertTrue(said.contains("排不進去"), said)
        XCTAssertEqual(d.seeds.first?.stop?.id, "p44")
        // 再講一次也不會放兩份；都排進去了就沒有話要講
        _ = settleCards(&d, trip, ["p44"])
        XCTAssertEqual(d.seeds.count, 1)
        XCTAssertEqual(settleCards(&d, trip, []), "")
    }

    /* ---------- 沒留的，之後重排也不排回來 ---------- */

    /// 選完牌排好的一趟，跟開一趟一樣
    private func dealt(_ seed: UInt64) throws -> (state: AppState, dropped: Set<String>) {
        let deal: CardDeal = finish(terms(), rules(), seed: seed)
        var d: AppState = AppState()
        d.trip = generate(draft(terms()), d.settings, cards: cardPicks(deal, terms(), d.settings))
        XCTAssertFalse(deal.dropped.isEmpty)
        return (state: d, dropped: Set<String>(deal.dropped))
    }

    private func put(_ t: inout Trip, _ it: Stop, _ day: Int, _ part: Part) throws {
        for i in t.slots.indices {
            t.slots[i].items.removeAll { (x: Stop) -> Bool in x.id == it.id }
        }
        let si: Int = try XCTUnwrap(slotAt(t, day, part))
        t.slots[si].items = [it]
        t.slots[si].rest = false
    }

    func test沒留的記在這一趟_換一版和照新設定重排都不排回來() throws {
        for seed in 1...4 {
            let made: (state: AppState, dropped: Set<String>) = try dealt(UInt64(seed))
            var d: AppState = made.state
            XCTAssertEqual(Set<String>(d.trip?.unpicked ?? []), made.dropped)
            for _ in 0..<6 {
                _ = reshuffleCurrent(&d)
                let now: Trip = try XCTUnwrap(d.trip)
                XCTAssertTrue(made.dropped.isDisjoint(with: ids(now)), "換一版把沒留的排回來了")
                XCTAssertEqual(Set<String>(now.unpicked ?? []), made.dropped, "再換一版還要記得")
            }
            _ = replanCurrent(&d)
            XCTAssertTrue(made.dropped.isDisjoint(with: ids(try XCTUnwrap(d.trip))))
        }
    }

    func test沒留的_重排這一天也不排回來() throws {
        var loosened: Int = 0
        for seed in 1...4 {
            let made: (state: AppState, dropped: Set<String>) = try dealt(UInt64(seed))
            for day in 2...4 {
                var d: AppState = made.state
                let said: String = try XCTUnwrap(replanDay(&d, day, nil, rnd: cardSeeded(UInt64(seed + day))))
                let now: Trip = try XCTUnwrap(d.trip)
                XCTAssertEqual(now.unpicked, made.state.trip?.unpicked)
                // 真的排回來的一定要講，沒講的就不准有
                if said.contains("沒留的") {
                    loosened += 1
                } else {
                    XCTAssertTrue(made.dropped.isDisjoint(with: ids(now)), "第 \(day) 天把沒留的排回來了：\(said)")
                }
            }
        }
        XCTAssertLessThan(loosened, 4, "五天的行程候選還夠，不該常常放寬")
    }

    func test重排這一天_避開就沒得排才放寬_而且講出來() throws {
        var d: AppState = AppState()
        var t: Trip = generate(draft(terms()), d.settings)
        let used: Set<String> = usedIds(t)
        t.unpicked = PLACES.map { (p: Place) -> String in p.id }.filter { (id: String) -> Bool in !used.contains(id) }
        d.trip = t
        let said: String = try XCTUnwrap(replanDay(&d, 3, nil, rnd: cardSeeded(1)))
        XCTAssertTrue(said.hasPrefix("第 3 天重排好了"), said)
        XCTAssertTrue(said.contains("你選牌時沒留的"), said)
        XCTAssertNotEqual(d.trip?.slots, t.slots)
    }

    func test沒留的後來自己加_自己換上去_重排都不動() throws {
        var d: AppState = AppState()
        var t: Trip = generate(draft(terms()), d.settings)
        t.unpicked = ["p10", "p44"]
        try put(&t, planToStop(try place("p10"), "你自己加進來的"), 3, .pm)
        var swapped: Stop = planToStop(try place("p44"), "測試")
        swapped.swaps = 1
        try put(&t, swapped, 4, .am)
        d.trip = t
        for seed in 1...5 {
            _ = reshuffleCurrent(&d)
            _ = replanDay(&d, 3, nil, rnd: cardSeeded(UInt64(seed)))
            _ = replanDay(&d, 4, nil, rnd: cardSeeded(UInt64(seed)))
            let now: Trip = try XCTUnwrap(d.trip)
            XCTAssertEqual(findItem(now, "p10")?.s.day, 3)
            XCTAssertEqual(findItem(now, "p10")?.s.part, .pm)
            XCTAssertEqual(findItem(now, "p44")?.s.day, 4)
            XCTAssertEqual(findItem(now, "p44")?.s.part, .am)
        }
    }

    func test沒留的存了讀得回來_舊檔沒有這一欄也讀得進來() throws {
        var d: AppState = AppState()
        d.trip = generate(draft(terms()), d.settings)
        XCTAssertNil(d.trip?.unpicked, "沒選牌就沒有")
        let old: Data = try JSONEncoder().encode(d)
        XCTAssertFalse(String(decoding: old, as: UTF8.self).contains("unpicked"))
        XCTAssertNil(try XCTUnwrap(AppState.hydrate(old)?.trip).unpicked)
        d.trip?.unpicked = ["p0", "p9"]
        let back: AppState = try XCTUnwrap(AppState.hydrate(try JSONEncoder().encode(d)))
        XCTAssertEqual(back.trip?.unpicked, ["p0", "p9"])
    }

    /* ---------- 退回上一輪（2026-12-25） ---------- */

    /// 選完五輪再一輪一輪退：每一輪都跟按「留這張」之前一模一樣，退到第一輪就不能再退
    func test退回上一輪_一路退到第一輪都照原樣() {
        for seed in 1...4 {
            let rnd: () -> Double = cardSeeded(UInt64(seed))
            let r: CardRules = rules()
            var deal: CardDeal = cardStart(terms(), r, rnd)
            XCTAssertFalse(deal.canBack, "第一輪沒有上一輪")
            var before: [CardDeal] = []
            while !deal.done && before.count < 10 {
                // 第二輪先換過三張：退回來還是換過的那一手，不能再換一次
                if deal.now == .eat { cardRedeal(&deal, r, rnd) }
                deal.picked = deal.hand.last
                before.append(deal)
                cardKeep(&deal, r, rnd)
            }
            XCTAssertEqual(before.count, 5)
            for old in before.reversed() {
                XCTAssertTrue(deal.canBack)
                XCTAssertTrue(cardBack(&deal, r, rnd))
                XCTAssertEqual(deal.round, old.round)
                XCTAssertEqual(deal.hand, old.hand)
                XCTAssertEqual(deal.picked, old.picked)
                XCTAssertEqual(deal.redealt, old.redealt)
                XCTAssertEqual(deal.more, old.more)
                XCTAssertEqual(deal.kept, old.kept)
                XCTAssertEqual(deal.dropped, old.dropped)
            }
            let first: CardDeal = deal
            XCTAssertFalse(deal.canBack)
            XCTAssertFalse(cardBack(&deal, r, rnd))
            XCTAssertEqual(deal, first, "不能退就不動")
        }
    }

    /// 退回去改留另一張：原本留的那張算放掉，後面沒有重複，排出來也沒有它
    func test退回上一輪_改留另一張_後面不殘留() throws {
        let rnd: () -> Double = cardSeeded(5)
        let r: CardRules = rules()
        var deal: CardDeal = cardStart(terms(), r, rnd)
        cardKeep(&deal, r, rnd)
        let wrong: String = try XCTUnwrap(deal.picked)
        cardKeep(&deal, r, rnd)
        cardKeep(&deal, r, rnd)
        XCTAssertTrue(cardBack(&deal, r, rnd))
        XCTAssertTrue(cardBack(&deal, r, rnd))
        XCTAssertEqual(deal.now, .eat)
        XCTAssertEqual(deal.picked, wrong)
        let right: String = try XCTUnwrap(deal.hand.first { (id: String) -> Bool in id != wrong })
        deal.picked = right
        while !deal.done { cardKeep(&deal, r, rnd) }

        XCTAssertEqual(deal.kept.count, 5)
        XCTAssertEqual(deal.kept[1], right)
        XCTAssertFalse(deal.kept.contains(wrong))
        XCTAssertTrue(deal.dropped.contains(wrong))
        let all: [String] = deal.kept + deal.dropped
        XCTAssertEqual(Set<String>(all).count, all.count, "同一張留了兩次，或留了又算放掉")
        let trip: Trip = generate(
            draft(terms()), r.settings, cards: cardPicks(deal, terms(), r.settings))
        for id in deal.kept { XCTAssertTrue(ids(trip).contains(id), id) }
        XCTAssertFalse(ids(trip).contains(wrong))
    }

    /// 留了之後去平常的我說不排其中一張：退回去那一手照現在的條件重發，不會看到不排的
    func test退回上一輪_條件改了才重發那一手() throws {
        let rnd: () -> Double = cardSeeded(2)
        var deal: CardDeal = cardStart(terms(), rules(), rnd)
        let out: String = try XCTUnwrap(deal.hand.last)
        cardKeep(&deal, rules(), rnd)
        var st: Settings = defaultSettings()
        st.learned = [Learned(id: "l", kind: .place, key: out, n: out, source: "測試")]
        XCTAssertTrue(cardBack(&deal, rules(st), rnd))
        XCTAssertEqual(deal.now, .big)
        XCTAssertFalse(deal.hand.isEmpty)
        XCTAssertFalse(deal.hand.contains(out))
        XCTAssertEqual(deal.kept, [])
    }

    /// 選到一半的存檔帶著前面幾輪；沒有這一欄的舊存檔讀得進來，只是退不回去，之後留的照樣退得回來
    func test退回上一輪_存檔讀回來還能退_舊存檔也讀得進來() throws {
        let rnd: () -> Double = cardSeeded(3)
        let r: CardRules = rules()
        var deal: CardDeal = cardStart(terms(), r, rnd)
        let hand: [String] = deal.hand
        cardKeep(&deal, r, rnd)
        let saved: Data = try JSONEncoder().encode(deal)
        var back: CardDeal = try JSONDecoder().decode(CardDeal.self, from: saved)
        XCTAssertEqual(back, deal)
        XCTAssertTrue(cardBack(&back, r, rnd))
        XCTAssertEqual(back.hand, hand)

        let raw: Any = try JSONSerialization.jsonObject(with: saved)
        var json: [String: Any] = try XCTUnwrap(raw as? [String: Any])
        XCTAssertNotNil(json.removeValue(forKey: "past"))
        let bare: Data = try JSONSerialization.data(withJSONObject: json)
        var old: CardDeal = try JSONDecoder().decode(CardDeal.self, from: bare)
        XCTAssertEqual(old.kept, deal.kept)
        XCTAssertFalse(old.canBack)
        XCTAssertFalse(cardBack(&old, r, rnd))
        cardKeep(&old, r, rnd)
        XCTAssertTrue(cardBack(&old, r, rnd))
        XCTAssertEqual(old.kept, deal.kept)
        XCTAssertEqual(old.dropped, deal.dropped)
        XCTAssertFalse(old.canBack)
    }

    /* ---------- 第三步有沒有問步調和吃 ---------- */

    func test選牌版沒問步調和吃_不算答過() {
        XCTAssertFalse(startAsksStyle(first: true, hasPack: true, cards: true))
        XCTAssertTrue(startAsksStyle(first: true, hasPack: true, cards: false))
        XCTAssertFalse(startAsksStyle(first: false, hasPack: true, cards: false), "第二趟起不問")
        XCTAssertFalse(startAsksStyle(first: true, hasPack: false, cards: false), "沒資料的城市沒有第三步")
    }

    /* ---------- 存檔 ---------- */

    func test選到一半_還沒有這趟就留著_有了這趟就清() throws {
        let half: StartCards = StartCards(draft: draft(terms()), deal: cardStart(terms(), rules(), cardSeeded(1)))
        var d: AppState = AppState()
        d.startCards = half
        dropStartCards(&d)
        XCTAssertEqual(d.startCards, half, "app 關掉再開要接得上")

        // 選到一半切到別趟：清掉，那趟收起來之後也不會跑回來
        d.trip = generate(draft(terms()), d.settings)
        syncAIUsed(&d)
        shelveCurrent(&d)
        dropStartCards(&d)
        XCTAssertEqual(d.startCards, half, "只是放到一邊，還沒有這趟")
        _ = openShelved(&d, try XCTUnwrap(d.shelf.first).id)
        dropStartCards(&d)
        XCTAssertNil(d.startCards)
        _ = archiveTrip(&d)
        XCTAssertNil(d.trip)
        XCTAssertNil(d.startCards)
    }

    func test選到一半_復原拿回上一趟也清() {
        var d: AppState = AppState()
        d.trip = generate(draft(terms()), d.settings)
        syncAIUsed(&d)
        let snap: UndoSnap = undoSnap(d, swap: true)
        shelveCurrent(&d)
        d.startCards = StartCards(draft: draft(terms()), deal: cardStart(terms(), rules(), cardSeeded(1)))
        applyUndo(&d, snap)
        XCTAssertNotNil(d.trip)
        XCTAssertNil(d.startCards)
    }

    func test選到一半存了讀得回來_舊檔沒有這一欄也讀得進來() throws {
        let deal: CardDeal = cardStart(terms(), rules(), cardSeeded(1))
        var d: AppState = AppState()
        let old: Data = try JSONEncoder().encode(d)
        let bare: AppState = try XCTUnwrap(AppState.hydrate(old))
        XCTAssertNil(bare.startCards)
        d.startCards = StartCards(draft: draft(terms()), wish: "想逛街", deal: deal)
        let back: AppState = try XCTUnwrap(AppState.hydrate(try JSONEncoder().encode(d)))
        XCTAssertEqual(back.startCards, d.startCards)
    }

    func test晚上適合的都是資料包裡的() {
        XCTAssertEqual(CARD_EVENING.count, 14)
        let known: Set<String> = Set<String>(PLACES.map { (p: Place) -> String in p.id })
        XCTAssertTrue(CARD_EVENING.isSubset(of: known))
    }
}
