// 開一趟第三步的選牌（介面重新規劃片 12，.uiux/13-介面重新規劃-2026-12-23/實作分工.md）：五輪，每輪發三張留一張。
// 規則從試玩稿（.uiux/10-選牌排行程-2026-12-23/template.html）搬：每輪的牌池、三張不同區不同圖、放掉的不再發、落點怎麼挑。
// 試玩稿自己的補位不搬：留下來的牌照這裡算的那一格交給 generate（CardPicks），剩下的空格由 generate 照原本的規則補，
// 平常的我、以後不排的、怕爬坡、國定假日、到離時段都在那裡守。
// 排序沒有私心：發牌的權重只有四樣，觀光熱門的星級、亂數、同類留過幾張、跟已留的站順不順路。別的都不准加。
// 落點不用亂數：同樣的條件、同樣的牌，算幾次都落在同一格，畫面先畫出來的那一格才等於真的排進去的那一格。
// 2026-12-26 選牌那一步退場：generate 還收 CardPicks，StartCards 要拿來讀舊檔，所以這個檔留著，畫面不再發牌。
// 純函式，不碰畫面。SwiftUI 版才有，mobile/ 沒有對應的 TS。
import Foundation

/// 為什麼排這一站。ReplanDay.swift 的 dayHeld 靠這一句認出是使用者自己挑的，換一版、重排都不動它
let CARD_WHY: String = "你選牌留下來的"

/// 晚上適合去的地方（scenes.json 的 evening）
let CARD_EVENING: Set<String> = Set<String>(CardScenes.bundled.evening ?? [])

/// 五輪的題目，照順序
enum CardRound: Int, CaseIterable, Sendable {
    /// 主要景點
    case big
    /// 想吃的
    case eat
    /// 白天想去哪裡晃
    case day
    /// 晚上想做什麼
    case eve
    /// 最後一張，什麼都可以
    case last
}

/// 哪一天的哪個時段
struct CardCell: Hashable, Sendable {
    var day: Int
    var part: Part
}

/// 一張牌排在哪一格。近郊的寫上午，那天下午一起用掉
struct CardSpot: Codable, Hashable, Sendable {
    var id: String
    var day: Int
    var part: Part
}

/// 影響落點的條件。回前兩步改了，落點要重算
struct CardTerms: Codable, Hashable, Sendable {
    var start: String
    var days: Int
    var arrive: Part
    var leave: Part
    var base: BaseKey
}

/// 發牌時要守的。settings 是套過這趟調整的平常的我（tripSettings）
struct CardRules: Hashable, Sendable {
    var settings: Settings
    /// 以前去過的，排在最後面才發
    var visited: Set<String> = []
    /// 下次再來、這趟本來就會先排的（wantedIds）。不拿來發，不然沒留它會跟「這趟會先排」講的相反
    var wanted: Set<String> = []
}

/// 留下來的牌現在的排法
struct CardBoard: Hashable, Sendable {
    var spots: [CardSpot] = []
    /// 現在的條件排不進去的（留了之後回去改日期、到離時間才會有）
    var out: [String] = []

    func spot(_ id: String) -> CardSpot? {
        return spots.first { (x: CardSpot) -> Bool in x.id == id }
    }
}

/// 交給 generate 的：留下來的排在哪一格、沒留的這趟先不排。空的就跟沒有選牌一樣
struct CardPicks: Hashable, Sendable {
    var fixed: [CardSpot] = []
    var skip: Set<String> = []
}

/// 按「留這張」之前那一輪的樣子，返回退一輪時照這個還原。留的那一張就是 picked
struct CardPast: Codable, Hashable, Sendable {
    var round: Int
    var hand: [String]
    var picked: String?
    var redealt: Bool
    var more: Int
    /// 那時候已經放掉幾張。dropped 只會往後加，退回去就是只留前面這幾張
    var dropped: Int
}

/// 選到哪了
struct CardDeal: Codable, Hashable, Sendable {
    /// 這一手是照哪些條件發的
    var terms: CardTerms
    /// 第幾輪，從 0 算，見 CardRound
    var round: Int = 0
    /// 留下來的，照留的順序
    var kept: [String] = []
    /// 放掉的，不再發，這趟先不排
    var dropped: [String] = []
    /// 手上這幾張。空的就是選完了，或時段都排滿了
    var hand: [String] = []
    /// 手上選中的那一張
    var picked: String?
    /// 這一輪換過三張了。一輪只能換一次
    var redealt: Bool = false
    /// 這一輪手上以外大約還有幾張可以換
    var more: Int = 0
    /// 沒選滿五輪就發不出牌的話，停在哪一輪。回去加了天數，從這一輪接著發
    var stuck: Int?
    /// 前面留過的每一輪，照順序，一輪一份。選到一半的舊存檔沒有這一欄，是 nil，那幾輪退不回去
    var past: [CardPast]?

    init(terms: CardTerms) {
        self.terms = terms
    }

    /// 沒有牌要選了
    var done: Bool {
        return hand.isEmpty
    }

    var now: CardRound? {
        return done ? nil : CardRound(rawValue: round)
    }

    /// 可不可以按「都不要，換三張」
    var canRedeal: Bool {
        return !done && !redealt && more > 0
    }

    /// 有沒有上一輪可以退
    var canBack: Bool {
        return !kept.isEmpty && !(past ?? []).isEmpty
    }
}

/// 選到一半離開 app，回來接得上：存進 AppState 的那一份，連前兩步填的一起
struct StartCards: Codable, Hashable, Sendable {
    var draft: TripDraft
    /// 還有想去的、不想去的那一句
    var wish: String = ""
    /// 前兩步先幫忙選的，回去看的時候旁邊還要寫
    var arriveGuess: Bool = false
    var leaveGuess: Bool = false
    var peopleGuess: Bool = false
    var deal: CardDeal
}

/// 選牌退場了（2026-12-26）：舊存檔裡選到一半、已經留下的牌放進下次再來，放好才清掉那一份。
/// 只有首爾有過牌，所以城市一定記首爾。下次再來已經有的不放第二份。回留下的有幾站
@discardableResult
func rescueCards(_ d: inout AppState) -> Int {
    guard let half = d.startCards else { return 0 }
    let kept: [Place] = cardPlaces(half.deal.kept)
    for p in kept.reversed() {
        if d.seeds.contains(where: { (x: Seed) -> Bool in x.stop?.id == p.id }) { continue }
        let it: Stop = planToStop(p, CARD_WHY)
        d.seeds.insert(
            Seed(id: newId("s"), n: it.n, a: areaOf(it), why: CARD_WHY, stop: it, city: SEOUL_CITY.key), at: 0)
    }
    d.startCards = nil
    return kept.count
}

/// 有了現在這趟（貼進來、切到別趟、復原拿回來）就不用再帶進開一趟的表單，但留下的牌一樣先救起來再清。
/// 還沒有這趟就不動，等開一趟那一頁來接（StartTrip.swift）。AppStore 每改一次都叫
func dropStartCards(_ d: inout AppState) {
    if d.trip != nil && d.startCards != nil { rescueCards(&d) }
}

/// 這一步把選到一半的牌救進下次再來了：復原會把整份下次再來換回那一步之前的樣子，牌就跟著不見。
/// 所以這一步之前的那一份（prev）、更早的每一步（stack）都放一份。after 是這一步改完的樣子；牌還沒救就不動
func rescueBefore(_ prev: inout AppState, _ stack: inout [UndoSnap], after: AppState) {
    guard let half = prev.startCards, after.startCards == nil else { return }
    for i in stack.indices {
        var was: AppState = AppState()
        was.seeds = stack[i].seeds
        was.startCards = half
        rescueCards(&was)
        stack[i].seeds = was.seeds
    }
    rescueCards(&prev)
}

/* ---------- 落點 ---------- */

/// 比這個還不順就算不順，整副重排一次看看
private let CARD_ROUGH: Double = -4

private struct CardPut {
    let place: Place
    let cell: CardCell
}

/// 照某個順序一張一張放的結果
private struct CardTry {
    var puts: [CardPut] = []
    var out: [String] = []
    var total: Double = 0
    var worst: Double = 0
}

private func cardPlace(_ id: String) -> Place? {
    return PLACES.first { (p: Place) -> Bool in p.id == id }
}

private func cardPlaces(_ ids: [String]) -> [Place] {
    return ids.compactMap { (id: String) -> Place? in cardPlace(id) }
}

/// 平常的我說不排的、怕爬坡的、吃的裡面說不要的那幾種。跟 generate 同一套
private func cardAllowed(_ p: Place, _ st: Settings) -> Bool {
    if banned(p, st) { return false }
    if st.body.contains(.stairs) && p.up == true { return false }
    if p.c == .eat {
        guard let f = p.f else { return false }
        return (foodLv(st)[f] ?? 0) > 0
    }
    return true
}

/// 同一帶 2、隔壁 1、都不是 0
private func cardNear(_ a: AreaKey, _ b: AreaKey) -> Int {
    if a == b { return 2 }
    if (ADJ[a] ?? []).contains(b) || (ADJ[b] ?? []).contains(a) { return 1 }
    return 0
}

/// 0 到 n-1 的每一種順序。最多五張，120 種
private func cardOrders(_ n: Int) -> [[Int]] {
    if n <= 0 { return [[]] }
    var out: [[Int]] = []
    for rest in cardOrders(n - 1) {
        for at in 0...rest.count {
            var one: [Int] = rest
            one.insert(n - 1, at: at)
            out.append(one)
        }
    }
    return out
}

/// 這趟的格子和每張牌哪幾格有開。同一次發牌會問很多遍，問過的記著
private final class CardTable {
    let terms: CardTerms
    let cells: [CardCell]
    private let closed: ClosedCheck
    private let partCheck: PartCheck
    private var opened: [String: Set<CardCell>] = [:]

    init(_ terms: CardTerms, _ closed: @escaping ClosedCheck, _ partCheck: @escaping PartCheck) {
        self.terms = terms
        self.closed = closed
        self.partCheck = partCheck
        var all: [CardCell] = []
        for day in stride(from: 1, through: terms.days, by: 1) {
            for part in tripParts(day, days: terms.days, arrive: terms.arrive, leave: terms.leave) {
                all.append(CardCell(day: day, part: part))
            }
        }
        cells = all
    }

    /// 沒有查到哪幾個時段有開的，照種類估：吃的和逛街整天、晚上適合的整天、其他白天。
    /// 晚上去的那一類 generate 白天不排，這裡也只放晚上
    private func usual(_ p: Place, _ part: Part) -> Bool {
        if p.c == .night { return part == .eve }
        let fact: PlaceFact? = factOf(p.id)
        if fact?.parts != nil || fact?.partsOn != nil { return true }
        if p.c == .eat || p.c == .shop || CARD_EVENING.contains(p.id) { return true }
        return part != .eve
    }

    private func openCells(_ p: Place) -> Set<CardCell> {
        if let hit = opened[p.id] { return hit }
        var out: Set<CardCell> = []
        for cell in cells where usual(p, cell.part) {
            if closedOnTripDay(terms.start, cell.day, p.id, closed) != nil { continue }
            if closedAtTripPart(terms.start, cell.day, cell.part, p.id, partCheck) != nil { continue }
            out.insert(cell)
        }
        opened[p.id] = out
        return out
    }

    /// 這張放這一格順不順，越大越順。放不進去是 nil。分數照試玩稿的 fit
    private func fit(_ p: Place, _ cell: CardCell, _ on: [CardPut]) -> Double? {
        let here: [CardPut] = on.filter { (x: CardPut) -> Bool in x.cell.day == cell.day }
        if here.contains(where: { (x: CardPut) -> Bool in x.cell.part == cell.part }) { return nil }
        let edge: Bool = cell.day == 1 || cell.day == terms.days
        let far: Bool = p.a == .J
        if far {
            // 近郊用掉整個白天，第一天和最後一天放不下
            if edge || cell.part != .am { return nil }
            if here.contains(where: { (x: CardPut) -> Bool in x.cell.part == .pm }) { return nil }
        } else if cell.part == .pm && here.contains(where: { (x: CardPut) -> Bool in x.place.a == .J }) {
            return nil
        }
        // 白天一天最多一站吃的，跟 generate 一樣
        if p.c == .eat && cell.part != .eve
            && here.contains(where: { (x: CardPut) -> Bool in x.place.c == .eat && x.cell.part != .eve })
        {
            return nil
        }
        if !openCells(p).contains(cell) { return nil }

        var v: Double = here.isEmpty ? 1 : 0
        for x in here {
            if far || x.place.a == .J {
                v -= 7
            } else {
                switch cardNear(x.place.a, p.a) {
                case 2: v += 4
                case 1: v += 2
                default: v -= 12
                }
            }
            if x.place.s == .L && p.s == .L { v -= 3 }
        }
        switch cell.part {
        case .am:
            if p.c == .eat { v -= 3 }
            if p.c == .shop { v -= 1 }
            if p.s == .L { v += 1 }
        case .pm:
            if p.c == .eat { v += 1 }
            if p.c == .cafe { v += 1 }
        case .eve:
            if p.c == .eat { v += 1 }
            // 晚上那一輪留的要留在晚上，之後又留別張也不要被擠到白天
            if CARD_EVENING.contains(p.id) { v += 6 }
        }
        if edge {
            // 到的那天和回家那天排輕的
            if p.s == .L { v -= 4 }
            if cardNear(p.a, areaKey(terms.base)) > 0 { v += 1 }
        }
        return v
    }

    /// 最順的那一格。一樣順的取前面的
    private func best(_ p: Place, _ on: [CardPut], _ allow: (Part) -> Bool) -> (cell: CardCell, score: Double)? {
        var hit: (cell: CardCell, score: Double)? = nil
        for cell in cells where allow(cell.part) {
            guard let v = fit(p, cell, on) else { continue }
            if let old = hit, v <= old.score { continue }
            hit = (cell: cell, score: v)
        }
        return hit
    }

    /// 現在這樣再放一張，那幾個時段有沒有空的格子。只拿來先篩一次
    func hasRoom(_ p: Place, _ on: CardTry, _ allow: (Part) -> Bool) -> Bool {
        return best(p, on.puts, allow) != nil
    }

    private func lay(_ places: [Place]) -> CardTry {
        var out: CardTry = CardTry()
        for p in places {
            guard let hit = best(p, out.puts, { (_: Part) -> Bool in true }) else {
                out.out.append(p.id)
                continue
            }
            out.puts.append(CardPut(place: p, cell: hit.cell))
            out.total += hit.score
            out.worst = min(out.worst, hit.score)
        }
        return out
    }

    /// 先照留的順序放，有放不下的或不順的，才把每一種順序都試一次，取放得最多、最順的
    func arrange(_ places: [Place]) -> CardTry {
        var top: CardTry = lay(places)
        if places.count < 2 || places.count > CardRound.allCases.count { return top }
        if top.out.isEmpty && top.worst >= CARD_ROUGH { return top }
        for order in cardOrders(places.count) {
            let one: CardTry = lay(order.map { (i: Int) -> Place in places[i] })
            let fewer: Bool = one.out.count < top.out.count
            let better: Bool = one.out.count == top.out.count && one.total > top.total + 0.001
            if fewer || better { top = one }
        }
        return top
    }
}

/// 這幾張留下來的牌各排在哪一格。平常的我後來說不排的，算排不進去
func cardBoard(
    _ ids: [String], _ terms: CardTerms, _ st: Settings,
    closed: @escaping ClosedCheck = closedByFacts, parts: @escaping PartCheck = partClosedByFacts
) -> CardBoard {
    let table: CardTable = CardTable(terms, closed, parts)
    let ok: [Place] = cardPlaces(ids).filter { (p: Place) -> Bool in cardAllowed(p, st) }
    let hit: CardTry = table.arrange(ok)
    var out: CardBoard = CardBoard()
    for id in ids {
        if let x = hit.puts.first(where: { (x: CardPut) -> Bool in x.place.id == id }) {
            out.spots.append(CardSpot(id: id, day: x.cell.day, part: x.cell.part))
        } else {
            out.out.append(id)
        }
    }
    return out
}

/// 留了手上選中的這張之後，這趟還剩幾格可以放。近郊的用掉兩格
func cardRoom(_ deal: CardDeal) -> Int {
    let t: CardTerms = deal.terms
    var out: Int = 0
    for day in stride(from: 1, through: t.days, by: 1) {
        out += tripParts(day, days: t.days, arrive: t.arrive, leave: t.leave).count
    }
    let ids: [String] = deal.kept + [deal.picked].compactMap { (id: String?) -> String? in id }
    for p in cardPlaces(ids) { out -= p.a == .J ? 2 : 1 }
    return max(0, out)
}

/* ---------- 發牌 ---------- */

/// 這一輪可以發哪些
private func cardInRound(_ p: Place, _ round: CardRound) -> Bool {
    switch round {
    case .big: return p.s == .L
    case .eat: return p.c == .eat
    case .day: return p.s == .S && p.c != .eat && p.c != .night
    case .eve: return CARD_EVENING.contains(p.id)
    case .last: return true
    }
}

/// 這一輪的牌要落在哪些時段：問晚上的就真的排在晚上，問白天的排在白天
private func cardPartOK(_ part: Part, _ round: CardRound) -> Bool {
    switch round {
    case .day: return part != .eve
    case .eve: return part == .eve
    case .big, .eat, .last: return true
    }
}

/// 三張之間要多不一樣。先照最嚴的挑，湊不到三張才放寬：不同區不同圖、不同圖、都可以
private func cardApart(_ a: Place, _ b: Place, _ round: CardRound, _ loose: Int) -> Bool {
    if loose >= 2 { return true }
    let sceneA: String = sceneOf(a.id) ?? a.id
    let sceneB: String = sceneOf(b.id) ?? b.id
    if sceneA == sceneB { return false }
    if loose == 1 { return true }
    if a.a == b.a { return false }
    switch round {
    case .day, .last: return a.c != b.c
    case .big, .eat, .eve: return true
    }
}

/// 發這一輪的一手。more 是手上以外大約還有幾張
private func cardHand(
    _ deal: CardDeal, _ round: CardRound, _ rules: CardRules, _ rnd: () -> Double, _ table: CardTable
) -> (hand: [String], more: Int) {
    let kept: [Place] = cardPlaces(deal.kept).filter { (p: Place) -> Bool in cardAllowed(p, rules.settings) }
    let base: CardTry = table.arrange(kept)
    let gone: Set<String> = Set<String>(deal.kept).union(deal.dropped).union(rules.wanted)
    // 「挑一間」拆成的那幾間，一趟只排一間
    let groups: Set<String> = Set<String>(
        (deal.kept + Array(rules.wanted)).map { (id: String) -> String in placeGroup(id) })

    var ranked: [(place: Place, score: Double)] = []
    for p in PLACES {
        if gone.contains(p.id) || groups.contains(placeGroup(p.id)) { continue }
        if !cardInRound(p, round) || !cardAllowed(p, rules.settings) { continue }
        if !table.hasRoom(p, base, { (part: Part) -> Bool in cardPartOK(part, round) }) { continue }
        let taste: Int = kept.filter { (x: Place) -> Bool in x.c == p.c }.count
        let onWay: Bool = kept.contains { (x: Place) -> Bool in cardNear(x.a, p.a) > 0 }
        // 只有這四樣：星級、亂數、同類留過幾張、順不順路
        var v: Double = Double(starOf(p)) * 0.8
        v += rnd() * 3
        v += Double(taste) * (round == .last ? 2 : 0.6)
        v += onWay ? 1 : 0
        ranked.append((place: p, score: v))
    }
    ranked = planStableSorted(ranked) { (x: (place: Place, score: Double), y: (place: Place, score: Double)) -> Bool in
        let oldX: Bool = rules.visited.contains(x.place.id)
        let oldY: Bool = rules.visited.contains(y.place.id)
        // 去過的排在最後
        if oldX != oldY { return oldY }
        return x.score > y.score
    }

    // 真的把它跟留下來的一起排一次，落在這一輪問的時段才發
    var checked: [String: Bool] = [:]
    func lands(_ p: Place) -> Bool {
        if let hit = checked[p.id] { return hit }
        let one: CardTry = table.arrange(kept + [p])
        let spot: CardPut? = one.puts.first { (x: CardPut) -> Bool in x.place.id == p.id }
        var ok: Bool = one.out.count <= base.out.count
        if let spot {
            if !cardPartOK(spot.cell.part, round) { ok = false }
        } else {
            ok = false
        }
        checked[p.id] = ok
        return ok
    }

    var hand: [Place] = []
    for loose in 0...2 {
        for x in ranked {
            if hand.count >= SWAP_HAND { break }
            let p: Place = x.place
            if hand.contains(where: { (k: Place) -> Bool in k.id == p.id }) { continue }
            if !hand.allSatisfy({ (k: Place) -> Bool in cardApart(p, k, round, loose) }) { continue }
            if lands(p) { hand.append(p) }
        }
    }
    // 分數高的不要每次都擺最左邊
    var mixed: [(id: String, at: Double)] = []
    for p in hand { mixed.append((id: p.id, at: rnd())) }
    mixed = planStableSorted(mixed) { (x: (id: String, at: Double), y: (id: String, at: Double)) -> Bool in
        return x.at < y.at
    }
    let ids: [String] = mixed.map { (x: (id: String, at: Double)) -> String in x.id }
    return (hand: ids, more: max(0, ranked.count - ids.count))
}

/// 從 deal.round 開始發。那一輪一張都發不出來（時段滿了）就換下一輪，都發不出來就是選完了
private func cardNext(_ deal: inout CardDeal, _ rules: CardRules, _ rnd: () -> Double, _ table: CardTable) {
    let from: Int = deal.round
    deal.hand = []
    deal.picked = nil
    deal.more = 0
    deal.stuck = nil
    while let round = CardRound(rawValue: deal.round) {
        let got: (hand: [String], more: Int) = cardHand(deal, round, rules, rnd, table)
        if !got.hand.isEmpty {
            deal.hand = got.hand
            deal.picked = got.hand.first
            deal.more = got.more
            return
        }
        deal.round += 1
    }
    if from < CardRound.allCases.count { deal.stuck = from }
}

/// 從第一輪發
func cardStart(
    _ terms: CardTerms, _ rules: CardRules, _ rnd: () -> Double = { Double.random(in: 0..<1) },
    closed: @escaping ClosedCheck = closedByFacts, parts: @escaping PartCheck = partClosedByFacts
) -> CardDeal {
    var out: CardDeal = CardDeal(terms: terms)
    cardNext(&out, rules, rnd, CardTable(terms, closed, parts))
    return out
}

/// 留選中的那一張，另外兩張放掉，發下一輪
func cardKeep(
    _ deal: inout CardDeal, _ rules: CardRules, _ rnd: () -> Double = { Double.random(in: 0..<1) },
    closed: @escaping ClosedCheck = closedByFacts, parts: @escaping PartCheck = partClosedByFacts
) {
    guard let id = deal.picked, deal.hand.contains(id) else { return }
    let now: CardPast = CardPast(
        round: deal.round, hand: deal.hand, picked: id, redealt: deal.redealt, more: deal.more,
        dropped: deal.dropped.count)
    deal.past = (deal.past ?? []) + [now]
    deal.kept.append(id)
    deal.dropped += deal.hand.filter { (x: String) -> Bool in x != id }
    deal.round += 1
    deal.redealt = false
    cardNext(&deal, rules, rnd, CardTable(deal.terms, closed, parts))
}

/// 退回上一輪：那一輪的三張和留的那一張照原樣回來，之後選的、放掉的都不算了。沒有上一輪可以退就不動，回 false。
/// 留了之後條件改過（去平常的我改了設定），那一手有排不進去的才照現在的條件重發
@discardableResult
func cardBack(
    _ deal: inout CardDeal, _ rules: CardRules, _ rnd: () -> Double = { Double.random(in: 0..<1) },
    closed: @escaping ClosedCheck = closedByFacts, parts: @escaping PartCheck = partClosedByFacts
) -> Bool {
    guard deal.canBack, let last = deal.past?.last else { return false }
    deal.past?.removeLast()
    deal.kept.removeLast()
    deal.dropped = Array(deal.dropped.prefix(last.dropped))
    deal.round = last.round
    deal.hand = last.hand
    deal.picked = last.picked
    deal.redealt = last.redealt
    deal.more = last.more
    deal.stuck = nil
    let terms: CardTerms = deal.terms
    cardRefresh(&deal, terms, rules, rnd, closed: closed, parts: parts)
    return true
}

/// 都不要，換三張：這三張放掉，同一輪再發一手，一輪一次。發不出別的就不動，回 false
@discardableResult
func cardRedeal(
    _ deal: inout CardDeal, _ rules: CardRules, _ rnd: () -> Double = { Double.random(in: 0..<1) },
    closed: @escaping ClosedCheck = closedByFacts, parts: @escaping PartCheck = partClosedByFacts
) -> Bool {
    guard deal.canRedeal, let round = deal.now else { return false }
    var next: CardDeal = deal
    next.dropped += deal.hand
    let got: (hand: [String], more: Int) = cardHand(
        next, round, rules, rnd, CardTable(deal.terms, closed, parts))
    if got.hand.isEmpty {
        // 篩的時候以為還有，排過才知道放不下：手上這三張留著，那顆按鈕收掉
        deal.more = 0
        return false
    }
    next.hand = got.hand
    next.picked = got.hand.first
    next.more = got.more
    next.redealt = true
    deal = next
    return true
}

/// 回前兩步改了條件、去平常的我改了設定再回來：留下來的都留著，手上這幾張有排不進去的才重發這一手。
/// 重發不算換過，也不算放掉。之前時段滿了提早結束、現在有空的，從那一輪接著發
func cardRefresh(
    _ deal: inout CardDeal, _ terms: CardTerms, _ rules: CardRules,
    _ rnd: () -> Double = { Double.random(in: 0..<1) },
    closed: @escaping ClosedCheck = closedByFacts, parts: @escaping PartCheck = partClosedByFacts
) {
    let changed: Bool = deal.terms != terms
    deal.terms = terms
    let table: CardTable = CardTable(terms, closed, parts)
    guard let round = deal.now else {
        if changed, let from = deal.stuck {
            deal.round = from
            cardNext(&deal, rules, rnd, table)
        }
        return
    }
    let kept: [Place] = cardPlaces(deal.kept).filter { (p: Place) -> Bool in cardAllowed(p, rules.settings) }
    let was: Int = table.arrange(kept).out.count
    let fine: Bool = deal.hand.allSatisfy { (id: String) -> Bool in
        guard let p = cardPlace(id), cardAllowed(p, rules.settings), !rules.wanted.contains(id) else { return false }
        let one: CardTry = table.arrange(kept + [p])
        guard let spot = one.puts.first(where: { (x: CardPut) -> Bool in x.place.id == id }) else { return false }
        return one.out.count <= was && cardPartOK(spot.cell.part, round)
    }
    if !fine { cardNext(&deal, rules, rnd, table) }
}

/* ---------- 交給 generate、排完照實講 ---------- */

/// 留下來的和放掉的，交給 generate。還沒選過就是空的
func cardPicks(
    _ deal: CardDeal?, _ terms: CardTerms, _ st: Settings,
    closed: @escaping ClosedCheck = closedByFacts, parts: @escaping PartCheck = partClosedByFacts
) -> CardPicks {
    guard let deal else { return CardPicks() }
    let board: CardBoard = cardBoard(deal.kept, terms, st, closed: closed, parts: parts)
    return CardPicks(fixed: board.spots, skip: Set<String>(deal.dropped))
}

/// 排好之後：留了但沒排進去的放進下次再來，回接在「排好了。」後面的那一句。都排進去了是空字串
func settleCards(_ d: inout AppState, _ trip: Trip, _ kept: [String]) -> String {
    let left: [Place] = cardPlaces(kept).filter { (p: Place) -> Bool in findItem(trip, p.id) == nil }
    if left.isEmpty { return "" }
    let stops: [Stop] = left.map { (p: Place) -> Stop in planToStop(p, CARD_WHY) }
    for it in stops.reversed() {
        if d.seeds.contains(where: { (x: Seed) -> Bool in x.stop?.id == it.id }) { continue }
        d.seeds.insert(
            Seed(id: newId("s"), n: it.n, a: areaOf(it), why: WANT_LEFT_WHY, stop: it, city: trip.cityNow.key), at: 0)
    }
    let what: String = stops.count <= 2 ? leftNames(stops) : " \(stops.count) 站"
    return "你留的\(what)這趟排不進去，放進「下次再來」了。"
}
