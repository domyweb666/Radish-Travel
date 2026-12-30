// 排出第一版行程：generate 和它的私有幫手。照 mobile/src/domain/plan.ts 的 generate 逐行搬。
// 查詢、改行程、花費那些在 Plan.swift。
import Foundation

private let FOOD_KINDS: [FoodKind] = [.street, .local, .famous, .fine]

private let PURPOSE_CATS: [Purpose: [Cat]] = [
    .rest: [.nature, .cafe],
    .eat: [.eat],
    .fun: [.fun],
    .see: [.sight, .art],
]

/// 這一站為什麼被排進來：先講使用者自己說過的，再講第一次來多半會去（估的），都沒有才講位置
private func prefWhy(_ p: Place, _ st: Settings, _ firstTime: Bool) -> String {
    let like: Int = st.play[p.c] ?? 0
    if like == 2 { return "你最愛\(CAT[need: p.c])" }
    if like == 1 { return "你喜歡\(CAT[need: p.c])" }
    if st.walk == .less && p.l == true { return "你說要少走，這一站輕鬆" }
    let hit: Purpose? = st.purposes.first { (purpose: Purpose) -> Bool in
        let cats: [Cat] = PURPOSE_CATS[purpose] ?? []
        return cats.contains(p.c) || (purpose == .rest && p.l == true)
    }
    if let h = hit { return "你旅行想\(PURPOSE[need: h])" }
    if firstTime && starOf(p) >= 3 { return STAR_FIRST_WHY }
    let area: String = AREA[need: p.a]
    return p.s == .L ? "\(area)這一帶的主要景點" : "\(area)這一帶的小地方"
}

/// 住哪一帶（BaseKey）對到區域（AreaKey）。四個住宿區的字跟區域的字是同一個
func areaKey(_ b: BaseKey) -> AreaKey {
    switch b {
    case .C: return AreaKey.C
    case .D: return AreaKey.D
    case .G: return AreaKey.G
    case .I: return AreaKey.I
    }
}

/// 第一天：幾點到，決定剩下哪幾個時段。early 是一早就到，上午也能排
private func arriveParts(_ arrive: Part, early: Bool = false) -> [Part] {
    switch arrive {
    case .am: return early ? [.am, .pm, .eve] : [.pm, .eve]
    case .pm: return [.eve]
    case .eve: return []
    }
}

/// 最後一天：幾點走，決定前面還有哪幾個時段
private func leaveParts(_ leave: Part) -> [Part] {
    switch leave {
    case .am: return []
    case .pm: return [.am]
    case .eve: return [.am, .pm]
    }
}

/// 這趟第 day 天有哪幾個時段可以排，其他的在路上。選牌的落點（CardDeal.swift）也看這個
func tripParts(_ day: Int, days: Int, arrive: Part, leave: Part, early: Bool = false) -> [Part] {
    var parts: [Part] = [.am, .pm, .eve]
    if day == 1 { parts = arriveParts(arrive, early: early) }
    if day == days { parts = leaveParts(leave) }
    if days == 1 {
        let okParts: [Part] = arriveParts(arrive, early: early)
        parts = parts.filter { (p: Part) -> Bool in okParts.contains(p) }
    }
    return parts
}

private struct AreaScore {
    let a: AreaKey
    let v: Double
}

/// closed 是休館判斷、parts 是時段判斷，平常照核對資料；測試會換成假的。
/// visited 是以前去過的地點（代號 → 去過幾趟，visitedOf 從收起來的旅行算）。
/// 空的就是第一次來：三星的優先。去過的往後排，真的沒別的可排才排，而且那一站會講。
/// avoid 是一定不排的地點代號，跟它同一組的也不排（重排一天、整趟重排留著的站用，見 ReplanDay.swift）
/// want 是放在「下次再來」、這趟要先排的地點代號（WantedStops.swift 的 wantedIds）。休館、以後不排、身體狀況的規矩照舊，
/// 排不進去就不排，不會硬塞
/// cards 是開一趟選牌留下來的（CardDeal.swift）：先照它說的那一格放好，其他的再照原本的規則補，放掉的不排。
/// 那一格不開、以後不排的一樣不硬塞，由 settleCards 照實講。空的就跟沒有這個參數一樣
func generate(
    _ d: TripDraft, _ base0: Settings, _ shuffle: Bool = false,
    _ rnd: () -> Double = { Double.random(in: 0..<1) },
    closed: @escaping ClosedCheck = closedByFacts, parts partCheck: @escaping PartCheck = partClosedByFacts,
    visited: [String: Int] = [:], avoid: Set<String> = [], want: Set<String> = [],
    cards: CardPicks = CardPicks()
) -> Trip {
    // 沒有整理好資料的城市不挑地方，從空白開始（OwnPlan.swift）
    if !d.hasPack { return blankTrip(d) }
    // 裡面有好幾個小函式都要用到 rnd，所以先讓它在這個呼叫期間可以被帶著走
    let out: Trip = withoutActuallyEscaping(rnd) { r in
        generateBody(d, base0, shuffle, r, closed, partCheck, visited, avoid, want, cards)
    }
    return out
}

private func generateBody(
    _ d: TripDraft, _ base0: Settings, _ shuffle: Bool, _ rnd: @escaping () -> Double,
    _ closed: @escaping ClosedCheck, _ partCheck: @escaping PartCheck, _ visited: [String: Int],
    _ avoid: Set<String>, _ wantIds: Set<String>, _ cards: CardPicks
) -> Trip {
    let st: Settings = tripSettings(base0, d.tweaks)
    let w: [Cat: Int] = planWeights(st)
    let season: Season? = seasonOf(d.start)
    let hotBad: Bool = season == Season.hot && st.body.contains(.heat)
    let coldBad: Bool = season == Season.cold && st.body.contains(.cold)
    let weather: Bool = hotBad || coldBad
    let noUp: Bool = st.body.contains(.stairs)
    // 這趟有要慶祝的事：中間挑一天晚餐排精緻餐廳
    let hasTreat: Bool = d.tweaks?.contains(.treat) == true
    let treatDay: Int = hasTreat ? Int((Double(d.days) / 2).rounded(.up)) : 0
    var used: Set<String> = avoid
    // 一定不排的那幾組。晚餐、長行程放寬同一組的時候也不放寬這幾組
    let avoidGroup: Set<String> = Set<String>(avoid.map { (id: String) -> String in placeGroup(id) })
    let pace: Pace = st.pace
    let base: AreaKey = areaKey(d.base ?? st.base)
    let wantRest: Bool = st.purposes.contains(.rest)
    let lv: [FoodKind: Int] = foodLv(st)
    // 同一組（「挑一間」拆成的那幾間）一趟只排一間。只有晚餐、或長行程的白天沒別組可排了，才排同組的另一間
    var usedGroup: Set<String> = []
    var sameGroupOK: Bool = false
    // 現在排到第幾天的哪個時段，休館判斷用
    var today: Int = 1
    var nowPart: Part = .am
    // 這一天白天排了幾站吃的。白天最多一站，加上晚餐一天最多兩站
    var eatToday: Int = 0
    // 沒去過首爾任何一個資料包裡的地方，就是第一次來
    let firstTime: Bool = visited.isEmpty
    // 去過的地方平常不排。一個時段照順序都挑不到，才打開這個再挑一次（firstPick）
    var allowVisited: Bool = false

    func jit() -> Double {
        return shuffle ? rnd() * 2.5 : 0
    }
    func score(_ p: Place) -> Double {
        var v: Double = Double(w[p.c] ?? 0)
        if wantRest && p.l == true { v += 2 }
        if st.walk == .less && p.l == true { v += 2 }
        if weather && outdoor(p) { v -= 3 }
        // 星級比喜好小一階：喜歡一類 +2，第一次來的三星 +1.5（Stars.swift 的 starBonus）
        v += starBonus(starOf(p), firstTime: firstTime)
        // 使用者放在下次再來的，贏過所有喜好
        if wantIds.contains(p.id) { v += WANT_BONUS }
        return v
    }
    /// 以前去過、這一輪還不准排
    func skipVisited(_ p: Place) -> Bool {
        return !allowVisited && visited[p.id] != nil
    }
    func fits(_ p: Place) -> Bool {
        return !banned(p, st) && !(noUp && p.up == true)
    }
    /// 現在排的這一天、這個時段，這個地方不開
    func shut(_ p: Place) -> Bool {
        if closedOnTripDay(d.start, today, p.id, closed) != nil { return true }
        return closedAtTripPart(d.start, today, nowPart, p.id, partCheck) != nil
    }
    /// 下次再來的那一間還沒排到之前，同一組的另一間先不要佔走
    let wantGroups: Set<String> = Set<String>(wantIds.map { (id: String) -> String in placeGroup(id) })
    /// 這趟排過了，或排過同一組的另一間。同一間不管怎樣都不排第二次
    func taken(_ p: Place) -> Bool {
        if used.contains(p.id) { return true }
        if !avoidGroup.isEmpty && avoidGroup.contains(placeGroup(p.id)) { return true }
        if sameGroupOK { return false }
        let group: String = placeGroup(p.id)
        // 使用者兩間都放了下次再來，就兩間都可以排
        if wantIds.contains(p.id) { return false }
        return usedGroup.contains(group) || wantGroups.contains(group)
    }
    /// 這一帶這天還有沒有這種大小的地方可以排
    func anyOpen(_ a: AreaKey, _ size: StopSize) -> Bool {
        for p in PLACES where p.a == a && p.s == size {
            if taken(p) || !fits(p) || shut(p) || skipVisited(p) { continue }
            return true
        }
        return false
    }
    /// 從這幾帶裡挑分數最高、還沒用過、那天沒休館的一站。分數一樣就取資料裡排前面的（TS 是穩定排序後拿第一個）
    func take(_ areas: [AreaKey], _ size: StopSize?, _ want: ((Place) -> Bool)?, _ why: (Place) -> String) -> Stop? {
        var best: Place? = nil
        var bestScore: Double = 0
        for p in PLACES {
            if !areas.contains(p.a) { continue }
            if taken(p) { continue }
            if !fits(p) { continue }
            if let sz = size, p.s != sz { continue }
            if let wantFn = want, !wantFn(p) { continue }
            if skipVisited(p) { continue }
            if shut(p) { continue }
            let v: Double = score(p) + jit()
            if best == nil || v > bestScore {
                best = p
                bestScore = v
            }
        }
        guard let hit = best else { return nil }
        used.insert(hit.id)
        usedGroup.insert(placeGroup(hit.id))
        if hit.c == .eat && nowPart != .eve { eatToday += 1 }
        // 去過的只有在 firstPick 放寬那一輪才挑得到，講明為什麼又排它
        if let times = visited[hit.id] { return planToStop(hit, visitedWhy(times)) }
        if wantIds.contains(hit.id) { return planToStop(hit, WANT_WHY) }
        return planToStop(hit, why(hit))
    }
    /// 照順序試，去過的不排；一站都挑不到，again 是 true 才放寬去過的、再照順序試一次
    func firstPick(_ tries: [() -> Stop?], again: Bool = true) -> Stop? {
        for t in tries {
            if let x = t() { return x }
        }
        if !again || visited.isEmpty { return nil }
        allowVisited = true
        defer { allowVisited = false }
        for t in tries {
            if let x = t() { return x }
        }
        return nil
    }
    func near(_ a: AreaKey) -> [AreaKey] {
        return [a] + (ADJ[a] ?? [])
    }
    // 選牌留下來的先佔好位置，別的時段才不會又排到同一站、同一組。放掉的這趟不排；
    // 放在下次再來的照舊先排，不看有沒有放掉
    var cardAt: [CardCell: Place] = [:]
    for spot in cards.fixed {
        let hit: Place? = PLACES.first { (p: Place) -> Bool in p.id == spot.id }
        guard let p = hit, fits(p) else { continue }
        cardAt[CardCell(day: spot.day, part: spot.part)] = p
        used.insert(p.id)
        usedGroup.insert(placeGroup(p.id))
    }
    used.formUnion(cards.skip.subtracting(wantIds))
    /// 現在排的這個時段留的那一站。那天那個時段不開就是 nil
    func cardStop() -> Stop? {
        guard let p = cardAt[CardCell(day: today, part: nowPart)], !shut(p) else { return nil }
        return planToStop(p, CARD_WHY)
    }
    /// 白天有留牌的那幾天，不拿去排近郊
    var cardDays: Set<Int> = []
    for cell in cardAt.keys where cell.part != .eve { cardDays.insert(cell.day) }
    let cardFar: Bool = cardAt.values.contains { (p: Place) -> Bool in p.a == AreaKey.J }
    let ALL: [AreaKey] = AreaKey.allCases
    // 去過的不算進那一帶的平均：那一帶去過的越多，越晚輪到。
    // 再加上那一帶最值得去的主要景點（大站）的星級分：第一次來，有景福宮這種三星大站的那一帶先排。
    // 不加這個的話，吃的分數高，平均會被店多的那一帶拉走
    func areaScore(_ a: AreaKey) -> Double {
        var sum: Double = 0
        var count: Int = 0
        var mainStar: Double = 0
        var wanted: Double = 0
        for p in PLACES where p.a == a && fits(p) && visited[p.id] == nil && !used.contains(p.id) {
            sum += score(p)
            count += 1
            if wantIds.contains(p.id) { wanted = WANT_BONUS }
            if p.s == .L { mainStar = max(mainStar, starBonus(starOf(p), firstTime: firstTime)) }
        }
        let avg: Double = count > 0 ? sum / Double(count) : 0
        return avg + mainStar + wanted + jit()
    }
    var scored: [AreaScore] = []
    for a in ALL where a != .J {
        scored.append(AreaScore(a: a, v: areaScore(a)))
    }
    let scoredSorted: [AreaScore] = planStableSorted(scored) { (x: AreaScore, y: AreaScore) -> Bool in
        return x.v > y.v
    }
    let order: [AreaKey] = scoredSorted.map { (x: AreaScore) -> AreaKey in x.a }
    // 留的牌在哪一帶，別天就先去別的地方
    var usedArea: Set<AreaKey> = Set<AreaKey>(cardAt.values.map { (p: Place) -> AreaKey in p.a })
    var slots: [Slot] = []
    /// 那一帶有「下次再來」想去的站，可是今天全部不開，後面還有整天：先留著，不要今天就用掉那一帶
    func keepForLater(_ a: AreaKey) -> Bool {
        if today >= d.days - 1 { return false }
        let want: [Place] = PLACES.filter { (p: Place) -> Bool in
            return p.a == a && wantIds.contains(p.id) && !used.contains(p.id)
        }
        return !want.isEmpty && want.allSatisfy { (p: Place) -> Bool in
            return closedOnTripDay(d.start, today, p.id, closed) != nil
        }
    }
    func nextArea() -> AreaKey {
        let left: [AreaKey] = order.filter { (x: AreaKey) -> Bool in !usedArea.contains(x) }
        let free: AreaKey? = left.first { (x: AreaKey) -> Bool in !keepForLater(x) } ?? left.first
        if let a = free {
            usedArea.insert(a)
            return a
        }
        let first: AreaKey = order.first ?? base
        usedArea.removeAll()
        usedArea.insert(first)
        return first
    }
    /// 下午去哪：隔壁還沒去過的那一帶，分數高的先。都去過了就留在同一帶
    func nextDoor(_ a: AreaKey) -> AreaKey {
        let adj: [AreaKey] = ADJ[a] ?? []
        let free: [AreaKey] = adj.filter { (x: AreaKey) -> Bool in !usedArea.contains(x) && !keepForLater(x) }
        let freeSorted: [AreaKey] = planStableSorted(free) { (x: AreaKey, y: AreaKey) -> Bool in
            let ix: Int = order.firstIndex(of: x) ?? -1
            let iy: Int = order.firstIndex(of: y) ?? -1
            return ix < iy
        }
        return freeSorted.first ?? a
    }
    var full: [Int] = []
    for i in stride(from: 2, to: d.days, by: 1) { full.append(i) }
    // 超過七天的行程，白天挑不到時下面還會放寬同一組的另一間（fill），去過的等那裡才放寬
    let longTrip: Bool = d.days > 7
    var tripDays: Set<Int> = []
    let wSight: Int = w[.sight] ?? 0
    let wFun: Int = w[.fun] ?? 0
    let wNature: Int = w[.nature] ?? 0
    // 選牌留了近郊的，就去那一個，不再多排
    if !cardFar && d.days >= 5 && pace != .slow && (wSight >= 3 || wFun >= 3 || wNature >= 3) {
        var i: Int = min(2, full.count - 1)
        while i >= 0 && i < full.count && tripDays.count < 3 {
            tripDays.insert(full[i])
            i += 4
        }
    }
    tripDays.subtract(cardDays)
    // 下次再來有近郊的：四天以上、平常不會排近郊的行程，也留一整個白天給它。挑中段第一個有開的那天
    if d.days >= 4 && tripDays.isEmpty {
        let far: [Place] = PLACES.filter { (p: Place) -> Bool in
            return p.a == AreaKey.J && wantIds.contains(p.id) && fits(p) && !used.contains(p.id)
        }
        let days: [Int] = Array(full.dropFirst()) + Array(full.prefix(1))
        let open: Int? = days.first { (day: Int) -> Bool in
            return !cardDays.contains(day) && far.contains { (p: Place) -> Bool in
                return closedOnTripDay(d.start, day, p.id, closed) == nil
                    && closedAtTripPart(d.start, day, .am, p.id, partCheck) == nil
            }
        }
        if let day = open { tripDays.insert(day) }
    }
    func dayOK(_ p: Place) -> Bool {
        if p.c == .night { return false }
        if p.c != .eat { return true }
        if eatToday > 0 { return false }
        guard let f = p.f else { return false }
        return (f == .street || f == .local) && (lv[f] ?? 0) > 0
    }
    func pref(_ p: Place) -> String {
        return prefWhy(p, st, firstTime)
    }
    // 晚餐照吃的比例分
    var tot: Int = 0
    for k in FOOD_KINDS { tot += lv[k] ?? 0 }
    var cnt: [FoodKind: Int] = [.street: 0, .local: 0, .famous: 0, .fine: 0]
    var eveK: Int = 0
    func nextKind() -> FoodKind {
        eveK += 1
        var best: FoodKind = .local
        var bv: Double = -1e9
        for k in FOOD_KINDS {
            let level: Int = lv[k] ?? 0
            if level == 0 { continue }
            let share: Double = Double(level) / Double(tot)
            let v: Double = share * Double(eveK) - Double(cnt[k] ?? 0)
            if v > bv {
                bv = v
                best = k
            }
        }
        cnt[best] = (cnt[best] ?? 0) + 1
        return best
    }
    /// 這一晚吃的是選牌留的那一間：一樣算進比例，後面幾晚才會輪到別種
    func countDinner(_ kind: FoodKind?) {
        eveK += 1
        if let kind { cnt[kind] = (cnt[kind] ?? 0) + 1 }
    }
    func dinnerWhyOf(_ p: Place) -> String {
        guard let f = p.f else { return pref(p) }
        let text: String = "晚餐吃\(FOOD[need: f].name)"
        // 每一種都說不要的時候會拿小館來排，那不是使用者說的，不講
        switch base0.food[f] ?? 0 {
        case 3: return text + "，你說主要吃這種"
        case 2: return text + "，你說常常吃這種"
        case 1: return text + "，你說偶爾吃這種"
        default: return text
        }
    }
    /// 排到同一組的另一間
    func sameGroupWhy(_ p: Place) -> String {
        guard let f = p.f else { return pref(p) }
        return "晚餐吃\(FOOD[need: f].name)，這一晚沒有別類的店可以排"
    }
    func eatsNow(_ p: Place) -> Bool {
        guard let f = p.f else { return false }
        return p.c == .eat && (lv[f] ?? 0) > 0
    }

    for day in stride(from: 1, through: d.days, by: 1) {
        today = day
        nowPart = .am
        let cardAm: Place? = cardAt[CardCell(day: day, part: .am)]
        let cardPm: Place? = cardAt[CardCell(day: day, part: .pm)]
        let cardEve: Place? = cardAt[CardCell(day: day, part: .eve)]
        // 這天白天留了吃的，先算進去，別的時段才不會又排一站吃的
        eatToday = cardAm?.c == .eat || cardPm?.c == .eat ? 1 : 0
        let parts: [Part] = tripParts(day, days: d.days, arrive: d.arrive, leave: d.leaveNow, early: d.early == true)
        let edge: Bool = day == 1 || day == d.days
        let fi: Int = full.firstIndex(of: day) ?? -1
        let lightDay: Bool = !edge && (pace == .fast ? fi % 6 == 5 : fi % 3 == 2)
        var amA: AreaKey = base
        var pmA: AreaKey = base
        if edge {
            amA = base
            pmA = base
        } else if cardAm?.a == AreaKey.J {
            amA = AreaKey.J
            pmA = AreaKey.J
        } else if tripDays.contains(day) && anyOpen(AreaKey.J, StopSize.L) {
            // 近郊那天沒有能去的，就照平常的一天排，不要整個白天空著
            amA = AreaKey.J
            pmA = AreaKey.J
        } else if let mine = cardAm ?? cardPm ?? cardEve {
            // 這天有留牌：那天就走那一帶
            amA = mine.a
            pmA = amA
            if let p = cardPm {
                pmA = p.a
            } else if pace != .slow {
                pmA = nextDoor(amA)
            }
            usedArea.insert(amA)
            usedArea.insert(pmA)
        } else {
            amA = nextArea()
            pmA = amA
            if pace != .slow {
                pmA = nextDoor(amA)
                usedArea.insert(pmA)
            }
        }
        let edgeWhy: (Place) -> String = { (_: Place) -> String in
            return day == 1 ? "第一天剛到，排輕鬆的" : "最後一天要走，排輕鬆的"
        }
        for part in PARTS {
            if !parts.contains(part) {
                slots.append(Slot(day: day, part: part, off: true, rest: false, items: []))
                continue
            }
            // 使用者說這一段沒空：不排，記成留白
            if busyAt(d.busy, day, part) {
                slots.append(Slot(day: day, part: part, off: nil, rest: true, items: [], restSaid: false))
                continue
            }
            nowPart = part
            let a: AreaKey = part == .am ? amA : pmA
            var items: [Stop] = []
            var restFlag: Bool = false
            // 選牌留在這個時段的那一站
            let mine: Stop? = cardStop()
            var city: [AreaKey] = a == AreaKey.J ? [base] : near(a)
            if part == .eve {
                // 留的是吃的就是這一晚的晚餐；不是吃的，晚餐在它附近找，吃完再去
                let mineEat: Bool = mine?.c == .eat
                if let there = mine?.a { city = near(there) }
                let treat: Bool = day == treatDay
                var k: FoodKind = FoodKind.fine
                if mineEat {
                    countDinner(mine?.f)
                } else if !treat {
                    k = nextKind()
                }
                let kind: FoodKind = k
                let dinnerWhy: (Place) -> String
                if treat {
                    dinnerWhy = { (_: Place) -> String in "這趟有要慶祝的事，這一餐排好一點" }
                } else {
                    dinnerWhy = { (p: Place) -> String in dinnerWhyOf(p) }
                }
                let isKind: (Place) -> Bool = { (p: Place) -> Bool in
                    return p.c == .eat && p.f == kind
                }
                // 還開著的每一組都排過了：排同一組這趟還沒排的另一間，不要讓晚餐空著
                let sameGroup: () -> Stop? = { () -> Stop? in
                    sameGroupOK = true
                    defer { sameGroupOK = false }
                    if let x = take(city, StopSize.S, eatsNow, sameGroupWhy) { return x }
                    return take(ALL, StopSize.S, eatsNow, sameGroupWhy)
                }
                let wantDinner: (Place) -> Bool = { (p: Place) -> Bool in
                    return !treat && wantIds.contains(p.id) && eatsNow(p)
                }
                let dinnerTries: [() -> Stop?] = [
                    { () -> Stop? in take(city, StopSize.S, wantDinner, dinnerWhy) },
                    // 前半趟等走到那一帶再吃，後半趟還沒吃到就專程去
                    { () -> Stop? in day * 2 > d.days ? take(ALL, StopSize.S, wantDinner, dinnerWhy) : nil },
                    { () -> Stop? in take(city, StopSize.S, isKind, dinnerWhy) },
                    { () -> Stop? in take(ALL, StopSize.S, isKind, dinnerWhy) },
                    { () -> Stop? in take(city, StopSize.S, eatsNow, dinnerWhy) },
                    { () -> Stop? in take(ALL, StopSize.S, eatsNow, dinnerWhy) },
                    sameGroup,
                ]
                let dinner: Stop? = mineEat ? mine : firstPick(dinnerTries)
                if let x = dinner { items.append(x) }
                if let x = mine, !mineEat {
                    items.append(x)
                } else if pace == .fast && !edge {
                    let notEatNotEasy: (Place) -> Bool = { (p: Place) -> Bool in
                        return p.c != .eat && p.l != true
                    }
                    let fastWhy: (Place) -> String = { (_: Place) -> String in "節奏選「趕」，晚上多排一站" }
                    let extra: Stop? = take(city, StopSize.S, notEatNotEasy, fastWhy)
                    if let x = extra { items.append(x) }
                } else if pace != .slow && !edge {
                    // 平常晚上只排晚餐。下次再來有晚上去的地方，才多這一站
                    let wantNight: (Place) -> Bool = { (p: Place) -> Bool in
                        return p.c == .night && wantIds.contains(p.id)
                    }
                    if let x = take(city, StopSize.S, wantNight, pref) { items.append(x) }
                }
                if pace != .slow { restFlag = true }
            } else if edge {
                let easyOK: (Place) -> Bool = { (p: Place) -> Bool in
                    return dayOK(p) && (p.l == true || p.c == .shop || p.c == .cafe || p.c == .eat)
                }
                let noBookOK: (Place) -> Bool = { (p: Place) -> Bool in
                    return dayOK(p) && p.b != true
                }
                let edgeTries: [() -> Stop?] = [
                    { () -> Stop? in take(near(a), StopSize.S, easyOK, edgeWhy) },
                    { () -> Stop? in take(near(a), StopSize.S, noBookOK, edgeWhy) },
                ]
                let pick: Stop? = mine ?? firstPick(edgeTries, again: !longTrip)
                if let x = pick { items.append(x) }
            } else if a == AreaKey.J {
                if part == .am {
                    let farWhy: (Place) -> String = { (p: Place) -> String in
                        return "\(pref(p))；近郊來回要一整個白天，排在這趟中段"
                    }
                    let farTries: [() -> Stop?] = [{ () -> Stop? in take([AreaKey.J], StopSize.L, nil, farWhy) }]
                    let far: Stop? = mine ?? firstPick(farTries)
                    if let x = far { items.append(x) }
                } else {
                    restFlag = true
                }
            } else {
                var bigTime: Bool = false
                if part == .am {
                    bigTime = st.wake != .late
                } else {
                    bigTime = pace != .slow || st.wake == .late
                }
                let big: Bool = !lightDay && bigTime
                var tries: [() -> Stop?] = []
                // 下次再來的先試，不然小地方會被同一帶的主要景點擠掉
                let wantNow: (Place) -> Bool = { (p: Place) -> Bool in
                    if !wantIds.contains(p.id) { return false }
                    return p.s == .L ? big : dayOK(p)
                }
                // 有些地方下午才開，下午連隔壁帶一起找，不然上午走過那一帶就排不到了
                let wantAreas: [AreaKey] = part == .am ? [a] : near(a) + [amA]
                tries.append({ () -> Stop? in take(wantAreas, nil, wantNow, pref) })
                if big { tries.append({ () -> Stop? in take([a], StopSize.L, nil, pref) }) }
                tries.append({ () -> Stop? in take([a], StopSize.S, dayOK, pref) })
                tries.append({ () -> Stop? in take(near(a), StopSize.S, dayOK, pref) })
                // 順路的第二站（下面的 more）不放寬去過的：空著比排去過的好
                let pick: Stop? = mine ?? firstPick(tries, again: !longTrip)
                if let x = pick { items.append(x) }
                // 要少走的話，半天只排一站（選「排滿」的例外）
                let first: Stop? = items.first
                var firstSmallOrNone: Bool = true
                if let f = first { firstSmallOrNone = f.s == .S }
                let lessAndHas: Bool = st.walk == .less && first != nil
                if pace == .fast || (firstSmallOrNone && pace != .slow && !lessAndHas) {
                    let sameArea: (Place) -> String = { (_: Place) -> String in
                        if let f = first { return "跟「\(f.n)」同一帶" }
                        return "這一帶的小地方"
                    }
                    var more: Stop? = take([a], StopSize.S, dayOK, sameArea)
                    if more == nil { more = take(near(a), StopSize.S, dayOK, sameArea) }
                    if let x = more { items.append(x) }
                }
                if pace == .slow && part == .pm { restFlag = true }
            }
            // 超過七天的行程，白天照上面的規矩一站都挑不到：排同一組沒去過的另一間。吃的留給晚餐
            if d.days > 7 && part != .eve && a != AreaKey.J && items.isEmpty {
                let notEat: (Place) -> Bool = { (p: Place) -> Bool in
                    return p.c != .eat && dayOK(p)
                }
                var fillTries: [() -> Stop?] = []
                sameGroupOK = true
                if edge {
                    let easy: (Place) -> Bool = { (p: Place) -> Bool in
                        return notEat(p) && (p.l == true || p.c == .shop || p.c == .cafe)
                    }
                    let noBook: (Place) -> Bool = { (p: Place) -> Bool in
                        return notEat(p) && p.b != true
                    }
                    fillTries.append({ () -> Stop? in take(near(a), StopSize.S, easy, edgeWhy) })
                    fillTries.append({ () -> Stop? in take(near(a), StopSize.S, noBook, edgeWhy) })
                } else {
                    fillTries.append({ () -> Stop? in take([a], StopSize.S, notEat, pref) })
                    fillTries.append({ () -> Stop? in take(near(a), StopSize.S, notEat, pref) })
                }
                // 同一組的另一間也是「別的可排」，所以超過七天的行程，去過的等到這裡才放寬
                let fill: Stop? = firstPick(fillTries)
                sameGroupOK = false
                if let x = fill { items.append(x) }
            }
            if items.isEmpty { restFlag = true }
            slots.append(Slot(day: day, part: part, off: nil, rest: restFlag, items: items, restSaid: restFlag ? false : nil))
        }
    }
    // 放掉的記在這一趟上，之後重排才避得開
    let unpicked: [String] = cards.skip.subtracting(wantIds).sorted()
    return Trip(
        tweaks: d.tweaks, city: d.city, base: d.base, stayName: d.stayName, name: d.name, cover: d.cover,
        start: d.start, days: d.days, arrive: d.arrive, leave: d.leave, people: d.people,
        slots: slots, flight: 0, spend: nil, rate: nil, wish: d.wish, kind: d.kind, staySpot: d.staySpot,
        unpicked: unpicked.isEmpty ? nil : unpicked, who: d.who, kidAge: d.kidAge,
        stays: d.stays, early: d.early, drive: d.drive, busy: d.busy, hired: d.hired, depart: d.depart,
        departWay: d.departWay
    )
}
