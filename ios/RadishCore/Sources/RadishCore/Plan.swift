// 排行程的本機規則，從原型第三版搬過來。純函式，不碰畫面，Tests/ 可以直接跑。
// 接上 AI 之後，第一版行程改由後端產生，這裡留著當離線與測試用的底。
// 照 mobile/src/domain/plan.ts 搬。generate 和它的私有幫手在 PlanGenerate.swift。
import Foundation

let PARTS: [Part] = [.am, .pm, .eve]
private let FOOD_KINDS: [FoodKind] = [.street, .local, .famous, .fine]
private let CATS: [Cat] = [.eat, .shop, .fun, .sight, .art, .nature, .cafe, .night, .kpop]

func defaultSettings() -> Settings {
    return Settings(
        stay: .cheap,
        base: .C,
        food: [.street: 2, .local: 3, .famous: 1, .fine: 0],
        allergy: [],
        avoid: [],
        meh: [],
        walk: .normal,
        body: [],
        learned: [],
        queue: .few,
        mealMax: 1500,
        budget: 1500,
        play: [.eat: 2],
        purposes: [],
        tags: [],
        wish: "",
        pace: .mid,
        wake: .normal,
        move: .transit,
        tuned: false
    )
}

/* ---------- 小工具（Swift 這邊才需要的） ---------- */

/// TS 的 Math.round：剛好 .5 的往正的方向進位
func planRound(_ x: Double) -> Int {
    guard x.isFinite else { return 0 }
    let r: Double = (x + 0.5).rounded(.down)
    if r > 9.0e18 { return Int.max }
    if r < -9.0e18 { return Int.min }
    return Int(r)
}

/// 千分位（TS 的 toLocaleString('en-US')）
private func grouped(_ n: Int) -> String {
    let digits: [Character] = Array(String(n.magnitude))
    var out: String = ""
    var i: Int = 0
    for ch in digits {
        let left: Int = digits.count - i
        if i > 0 && left % 3 == 0 { out.append(",") }
        out.append(ch)
        i += 1
    }
    return n < 0 ? "-" + out : out
}

/// 穩定排序：less 分不出前後的，照原本的位置排（TS 的 sort 是穩定的，Swift 的不保證）
func planStableSorted<T>(_ xs: [T], _ less: (T, T) -> Bool) -> [T] {
    var boxed: [(offset: Int, element: T)] = []
    var i: Int = 0
    for x in xs {
        boxed.append((offset: i, element: x))
        i += 1
    }
    let sorted: [(offset: Int, element: T)] = boxed.sorted { (x: (offset: Int, element: T), y: (offset: Int, element: T)) -> Bool in
        if less(x.element, y.element) { return true }
        if less(y.element, x.element) { return false }
        return x.offset < y.offset
    }
    return sorted.map { (x: (offset: Int, element: T)) -> T in x.element }
}

func money(_ n: Double) -> String {
    return "NT$ " + grouped(planRound(n))
}

func foodLv(_ st: Settings) -> [FoodKind: Int] {
    // 說過「以後都不排」的那幾種，當成不要
    let no: Set<FoodKind> = bannedFood(st)
    var f: [FoodKind: Int] = [:]
    var any: Bool = false
    for k in FOOD_KINDS {
        let v: Int = no.contains(k) ? 0 : (st.food[k] ?? 0)
        f[k] = v
        if v > 0 { any = true }
    }
    if any { return f }
    return [.street: 0, .local: 1, .famous: 0, .fine: 0]
}

func foodPct(_ st: Settings) -> [FoodKind: Int] {
    let f: [FoodKind: Int] = foodLv(st)
    var t: Int = 0
    for k in FOOD_KINDS { t += f[k] ?? 0 }
    var out: [FoodKind: Int] = [:]
    for k in FOOD_KINDS {
        let v: Int = f[k] ?? 0
        out[k] = t == 0 ? 0 : planRound(Double(v) / Double(t) * 100)
    }
    return out
}

/// 每一類的分數。generate 和 alternatives 都用
func planWeights(_ st: Settings) -> [Cat: Int] {
    var w: [Cat: Int] = [:]
    for k in CATS { w[k] = 1 + 2 * (st.play[k] ?? 0) }
    for purpose in st.purposes {
        switch purpose {
        case .rest:
            w[.nature] = (w[.nature] ?? 0) + 2
            w[.cafe] = (w[.cafe] ?? 0) + 1
        case .eat:
            w[.eat] = (w[.eat] ?? 0) + 2
        case .fun:
            w[.fun] = (w[.fun] ?? 0) + 2
        case .see:
            w[.sight] = (w[.sight] ?? 0) + 2
            w[.art] = (w[.art] ?? 0) + 1
        }
    }
    return w
}

/// TS 的 toStop：候選地點變成行程裡的一站
func planToStop(_ p: Place, _ why: String) -> Stop {
    return Stop(
        id: p.id, n: p.n, kr: p.kr, a: p.a, s: p.s, c: p.c, lat: p.lat, lng: p.lng,
        b: p.b, fee: p.fee, tip: p.tip, l: p.l, up: p.up, f: p.f, ic: p.ic,
        status: .kept, swaps: 0, why: why
    )
}

/* ---------- 那一天休不休館 ---------- */

/// 休館判斷：地點代號、YYYY-MM-DD → 不開的原因，有開或沒資料是 nil
typealias ClosedCheck = (String, String) -> String?

/// 平常用的那一個：照核對資料（SeoulFacts.swift）
func closedByFacts(_ id: String, _ iso: String) -> String? {
    return closedWhy(id, iso)
}

/// start 出發的第 day 天，這個地方不開的原因。沒有出發日就不知道，是 nil
func closedOnTripDay(_ start: String, _ day: Int, _ id: String, _ closed: ClosedCheck) -> String? {
    if start.isEmpty { return nil }
    return closed(id, addDays(start, day - 1))
}

/// 時段判斷：地點代號、YYYY-MM-DD、時段 → 那個時段不開的原因，有開或沒資料是 nil
typealias PartCheck = (String, String, Part) -> String?

func partClosedByFacts(_ id: String, _ iso: String, _ part: Part) -> String? {
    return partClosedWhy(id, iso, part)
}

func cautionByFacts(_ id: String, _ iso: String) -> String? {
    return cautionWhy(id, iso)
}

/// start 出發的第 day 天的 part，這個地方不開的原因
func closedAtTripPart(_ start: String, _ day: Int, _ part: Part, _ id: String, _ parts: PartCheck) -> String? {
    if start.isEmpty { return nil }
    return parts(id, addDays(start, day - 1), part)
}

/// 不開要怎麼講：看的地方說休館，吃的喝的說公休，其他說不開
func closedWord(_ c: Cat) -> String {
    switch c {
    case .sight, .art: return "休館"
    case .eat, .cafe: return "公休"
    default: return "不開"
    }
}

/// 這趟排到不開的那天、那個時段的站，和要提醒的事，一站一句，照天數排：
/// 「第 2 天 12/1（二）「景福宮」休館：每週二休。」「第 2 天 12/2（三）上午「古都食」還沒開，16:00 才開。」已經拔起來的不講
func closedNotes(
    _ t: Trip, closed: ClosedCheck = closedByFacts, parts: PartCheck = partClosedByFacts,
    caution: ClosedCheck = cautionByFacts
) -> [String] {
    var out: [String] = []
    for d in stride(from: 1, through: t.days, by: 1) {
        for x in dayStops(t, d) where x.it.status != .pulled {
            let head: String = "第 \(d) 天 \(tripDayLabel(t, d))"
            if let why = closedOnTripDay(t.start, d, x.it.id, closed) {
                out.append("\(head)「\(x.it.n)」\(closedWord(x.it.c))：\(why)。")
            } else if let why = closedAtTripPart(t.start, d, x.s.part, x.it.id, parts) {
                out.append("\(head)\(PART[need: x.s.part])「\(x.it.n)」\(why)。")
            }
            if let why = closedOnTripDay(t.start, d, x.it.id, caution) {
                out.append("\(head)「\(x.it.n)」：\(why)。")
            }
        }
    }
    return out
}

private let CLOSED_DOW: [String] = ["日", "一", "二", "三", "四", "五", "六"]

private func closedDow(_ d: Int) -> String {
    return d >= 0 && d < CLOSED_DOW.count ? CLOSED_DOW[d] : ""
}

/// 給 AI 看的固定休，短的：「週二休」「週日、一休」「每月第 2 個週日休」「沒有固定休」。沒查到是 nil
func closedShort(_ f: PlaceFact) -> String? {
    if f.gone != nil { return "已經不開了" }
    var bits: [String] = []
    let weekly: [Int] = f.closed ?? []
    if !weekly.isEmpty {
        let names: [String] = weekly.map { (d: Int) -> String in closedDow(d) }
        bits.append("週" + names.joined(separator: "、") + "休")
    }
    let nth: [NthDay] = f.closedNth ?? []
    if !nth.isEmpty {
        bits.append(nthText(nth) + "休")
    }
    if !bits.isEmpty { return bits.joined(separator: "、") }
    return f.closed == nil ? nil : "沒有固定休"
}

/// 提示詞裡一個地方後面的休館：「,週二休,第 2、9 天不開,上午、下午不開」。國定假日、節日、整修都算在第幾天裡。沒有資料是空字串
func closedTag(
    _ t: Trip, _ id: String, closed: ClosedCheck = closedByFacts, parts: PartCheck = partClosedByFacts
) -> String {
    let fact: PlaceFact? = factOf(id)
    var out: String = ""
    if let f = fact, let s = closedShort(f) { out += "," + s }
    if fact?.gone != nil { return out }
    var days: [String] = []
    for d in stride(from: 1, through: t.days, by: 1) {
        if closedOnTripDay(t.start, d, id, closed) != nil { days.append(String(d)) }
    }
    if !days.isEmpty && days.count == t.days { return out + ",這趟每天都不開" }
    if !days.isEmpty { out += ",第 " + days.joined(separator: "、") + " 天不開" }
    // 有開的那幾天，哪個時段每天都還沒開或已經關了（只有晚上開的）
    let on: [Int] = (1...max(1, t.days)).filter { (d: Int) -> Bool in !days.contains(String(d)) }
    let off: [Part] = PARTS.filter { (p: Part) -> Bool in
        return on.allSatisfy { (d: Int) -> Bool in closedAtTripPart(t.start, d, p, id, parts) != nil }
    }
    if off.isEmpty { return out }
    return out + "," + off.map { (p: Part) -> String in PART[need: p] }.joined(separator: "、") + "不開"
}

/// 須知那句核對到哪裡：「看過官方頁 2026/11/25」「二手資料 2026/11/25」「未核對」。資料包的那句一律未核對。
/// on 是去的那天，跟 tipOf 傳同一天，標的才是畫面上那一句
func tipSourceLabel(_ it: Stop, on: String = todayISO()) -> String {
    guard let tip = tipOf(it, on: on), tip.status != FactStatus.none else { return factLabel(nil) }
    return factLabel(factOf(it.id))
}

/* ---------- 查詢 ---------- */

/// TS 的 { it, s }：一站和它所在的時段。si、ii 是在 t.slots 和 slots[si].items 裡的位置，要改就用位置去改
struct Found {
    let it: Stop
    let s: Slot
    let si: Int
    let ii: Int
}

func allItems(_ t: Trip) -> [Found] {
    var out: [Found] = []
    var si: Int = 0
    for s in t.slots {
        var ii: Int = 0
        for it in s.items {
            out.append(Found(it: it, s: s, si: si, ii: ii))
            ii += 1
        }
        si += 1
    }
    return out
}

func usedIds(_ t: Trip) -> Set<String> {
    var out: Set<String> = []
    for s in t.slots {
        for it in s.items { out.insert(it.id) }
    }
    return out
}

func halfDays(_ t: Trip) -> Int {
    var n: Int = 0
    for s in t.slots where s.off != true && s.part != .eve { n += 1 }
    return n
}

func findItem(_ t: Trip, _ id: String) -> Found? {
    let all: [Found] = allItems(t)
    return all.first { (x: Found) -> Bool in x.it.id == id }
}

/// 回 t.slots 的位置
func slotAt(_ t: Trip, _ day: Int, _ part: Part) -> Int? {
    return t.slots.firstIndex { (s: Slot) -> Bool in
        return s.day == day && s.part == part && s.off != true
    }
}

func bigCount(_ t: Trip, _ day: Int) -> Int {
    var n: Int = 0
    for s in t.slots where s.day == day {
        for it in s.items where isBig(it) { n += 1 }
    }
    return n
}

/// 主要景點：大站（.L），而且不是自己加的（mine）。舊存檔裡自己加的站存成 .L，照這個判斷就不算。
/// bigCount、StopFix.swift、RouteSuggest.swift、給 AI 看的行程都照這個算；
/// 其他包要改的地方在 .uiux/07-實用與體驗-2026-12-15/介面約定.md 2-6
func isBig(_ it: Stop) -> Bool {
    return it.s == .L && it.mine != true
}

func areaOf(_ it: Stop) -> String {
    if let a = it.a { return AREA[need: a] }
    return it.mine == true ? "自己加的" : "AI 加的"
}

func dayStops(_ t: Trip, _ day: Int) -> [Found] {
    var out: [Found] = []
    var si: Int = 0
    for s in t.slots {
        if s.day == day && s.off != true {
            var ii: Int = 0
            for it in s.items {
                out.append(Found(it: it, s: s, si: si, ii: ii))
                ii += 1
            }
        }
        si += 1
    }
    return out
}

/// 這趟一天最多幾個主要景點：這趟選了輕鬆一點、帶長輩這類會變慢的是 1 個，其他 2 個。
/// base 是平常的我，沒給就只看這趟的調整
func tripBigMax(_ t: Trip, _ base: Settings? = nil) -> Int {
    return wholeBigMax(tripSettings(base ?? defaultSettings(), t.tweaks))
}

/// 那天排太滿的一句，放在那天最上面。跟 warnings 同一條規則：主要景點超過 2 個。沒有太滿回 nil。
/// 只是說明：已經回來、旅途中已經過去的天不講
func dayFullLine(_ t: Trip, _ day: Int, _ phase: Phase?, _ base: Settings? = nil) -> String? {
    if phase == Phase.done { return nil }
    if case .trip(let today)? = phase, day < today { return nil }
    let n: Int = bigCount(t, day)
    if n <= tripBigMax(t, base) { return nil }
    return "這天有 \(n) 個主要景點，會很累。"
}

/// 這趟要提醒的：一天太多主要景點、排到休館那天
func warnings(_ t: Trip, _ base: Settings? = nil, closed: ClosedCheck = closedByFacts) -> [String] {
    var w: [String] = []
    for d in stride(from: 1, through: t.days, by: 1) {
        let n: Int = bigCount(t, d)
        if n > tripBigMax(t, base) { w.append("第 \(d) 天現在有 \(n) 個主要景點，會很累。") }
    }
    w.append(contentsOf: closedNotes(t, closed: closed))
    return w
}

/* ---------- 改行程（直接改傳進來的那一份；呼叫端負責先複製） ---------- */
private var planSeq: Int = 0

func newId(_ prefix: String) -> String {
    let ms: Int = Int(Date().timeIntervalSince1970 * 1000)
    let id: String = prefix + String(ms, radix: 36) + String(planSeq, radix: 36)
    planSeq += 1
    return id
}

/// 把一站移到第 day 天的 part。now 有給（旅途中）時，已經過了的時段移不進去（跟用講的同一句，見 slotPastWhy）
func moveItem(_ t: inout Trip, _ id: String, _ day: Int, _ part: Part, _ now: TripNow? = nil) -> String? {
    let found: Found? = findItem(t, id)
    let toIndex: Int? = slotAt(t, day, part)
    guard let x = found else { return "找不到那一站" }
    guard let to = toIndex else { return "第 \(day) 天\(PART[part] ?? "")你在路上，放不進去" }
    if to == x.si { return nil }
    if let why = slotPastWhy(now, day, part) { return why }
    t.slots[x.si].items.remove(at: x.ii)
    if t.slots[x.si].items.isEmpty { t.slots[x.si].leftEmpty() }
    t.slots[to].items.append(withoutClock(x.it))
    t.slots[to].gotStop()
    return nil
}

/// 兩個時段的站和留白整個對調
private func swapSlots(_ t: inout Trip, _ a: Int, _ b: Int) {
    if a == b { return }
    let itemsA: [Stop] = t.slots[a].items
    let restA: (on: Bool, said: Bool?) = (on: t.slots[a].rest, said: t.slots[a].restSaid)
    let itemsB: [Stop] = t.slots[b].items
    let restB: (on: Bool, said: Bool?) = (on: t.slots[b].rest, said: t.slots[b].restSaid)
    t.slots[a].items = itemsB.map(withoutClock)
    t.slots[a].rest = restB.on
    t.slots[a].restSaid = restB.said
    t.slots[b].items = itemsA.map(withoutClock)
    t.slots[b].rest = restA.on
    t.slots[b].restSaid = restA.said
}

func swapParts(_ t: inout Trip, _ day: Int, _ a: Part, _ b: Part) -> String? {
    let ia: Int? = slotAt(t, day, a)
    let ib: Int? = slotAt(t, day, b)
    guard let A = ia, let B = ib else { return "第 \(day) 天沒有兩個時段可以對調" }
    swapSlots(&t, A, B)
    return nil
}

func swapDays(_ t: inout Trip, _ a: Int, _ b: Int) -> String? {
    var moved: Int = 0
    for p in PARTS {
        let ia: Int? = slotAt(t, a, p)
        let ib: Int? = slotAt(t, b, p)
        if let A = ia, let B = ib {
            swapSlots(&t, A, B)
            moved += 1
        }
    }
    return moved > 0 ? nil : "這兩天沒有對得上的時段"
}

/// 拿掉一站，放進「下次再來」。整站留著，之後可以排回這趟
func seedOut(_ t: inout Trip, _ seeds: inout [Seed], _ id: String, _ why: String) -> Stop? {
    guard let x = findItem(t, id) else { return nil }
    let seed: Seed = Seed(
        id: newId("s"), n: x.it.n, a: areaOf(x.it), why: why, stop: x.it,
        from: SeedFrom(day: x.s.day, part: x.s.part), city: t.cityNow.key
    )
    seeds.insert(seed, at: 0)
    t.slots[x.si].items.remove(at: x.ii)
    if t.slots[x.si].items.isEmpty { t.slots[x.si].leftEmpty() }
    return x.it
}

/// 把「下次再來」的一站排回這趟：先放回原本的時段，不行就找最空的白天。
/// 這趟已經有同一站就不加。now 有給（旅途中）時，過了的時段不放。沒排成的，那一站留在下次再來。
/// 有別天可以放，就不放它休館的那天；能放的日子全都休才照放，並且講出來
func restoreSeed(
    _ t: inout Trip, _ seeds: inout [Seed], _ seedId: String, _ now: TripNow? = nil,
    closed: ClosedCheck = closedByFacts, parts: PartCheck = partClosedByFacts
) -> String {
    let found: Int? = seeds.firstIndex { (s: Seed) -> Bool in s.id == seedId }
    guard let i = found else { return "找不到那一站" }
    let seed: Seed = seeds[i]
    // 別的城市的站不排進來
    if !t.hasPack, let from = seed.city, from != t.cityNow.key {
        return "「\(seed.n)」是別的城市那趟的，先留在下次再來"
    }
    if !seedFits(seed, t) { return "「\(seed.n)」不在\(t.cityNow.name)附近，先留在下次再來" }
    // 下次再來是每一趟共用的，這趟可能早就排了同一站
    if let kept = seed.stop, let dup = findItem(t, kept.id) {
        return "「\(dup.it.n)」已經排在這趟第 \(dup.s.day) 天\(PART[need: dup.s.part])，沒有再排一次，先留在下次再來"
    }
    var stop: Stop
    if let kept = seed.stop {
        stop = kept
    } else {
        stop = Stop(
            id: newId("m"), n: seed.n, kr: "", a: nil, s: .S, c: .sight, lat: nil, lng: nil,
            status: .kept, swaps: 0, why: "你從「下次再來」排回來的", mine: true
        )
    }
    // 這一站哪幾天休館
    var shut: [Int: String] = [:]
    for d in stride(from: 1, through: t.days, by: 1) {
        if let why = closedOnTripDay(t.start, d, stop.id, closed) { shut[d] = why }
    }
    let word: String = closedWord(stop.c)
    // 那天有開，但這些時段不開
    var partShut: [Int: String] = [:]
    for si in t.slots.indices {
        let s: Slot = t.slots[si]
        if shut[s.day] != nil { continue }
        if let why = closedAtTripPart(t.start, s.day, s.part, stop.id, parts) { partShut[si] = why }
    }
    var toIndex: Int? = nil
    var passed: String = ""
    // 原本的時段還能放，只是那天或那個時段不開
    var shutHome: Int? = nil
    if let from = seed.from, let home = slotAt(t, from.day, from.part) {
        if slotPast(now, from.day, from.part) {
            passed = "第 \(from.day) 天\(PART[need: from.part])已經過了，"
        } else if shut[from.day] != nil || partShut[home] != nil {
            shutHome = home
        } else {
            toIndex = home
        }
    }
    let shutDays: Set<Int> = Set<Int>(shut.keys)
    if toIndex == nil { toIndex = emptiestSlot(t, now, shutDays, Set<Int>(partShut.keys)) }
    // 沒有一個時段是開的：照放，後面會講
    if toIndex == nil, let home = shutHome, partShut[home] != nil { toIndex = home }
    if toIndex == nil { toIndex = emptiestSlot(t, now, shutDays) }
    if toIndex == nil { toIndex = shutHome ?? emptiestSlot(t, now) }
    guard let to = toIndex else {
        if hasAnySlot(t) { return "這趟能排的時段都過了，「\(stop.n)」先留在下次再來" }
        return "這趟每個時段都在路上，排不進去"
    }
    stop.status = .kept
    stop.clock = nil  // 排回來不一定是原本那天，自己寫的幾點到不留
    t.slots[to].items.append(stop)
    let toDay: Int = t.slots[to].day
    let toPart: Part = t.slots[to].part
    t.slots[to].gotStop()
    seeds.remove(at: i)
    let at: String = "第 \(toDay) 天\(PART[need: toPart])"
    if let why = shut[toDay] {
        let placed: String = passed.isEmpty ? "「\(stop.n)」排回\(at)了" : "\(passed)「\(stop.n)」改排在\(at)"
        let others: Bool = openSlots(t, now).contains { (si: Int) -> Bool in t.slots[si].day != toDay }
        return "\(placed)，但那天它\(word)（\(why)）" + (others ? "，能排的別天也都休" : "")
    }
    if let why = partShut[to] {
        let placed: String = passed.isEmpty ? "「\(stop.n)」排回\(at)了" : "\(passed)「\(stop.n)」改排在\(at)"
        return "\(placed)，但那時候它不開（\(why)）"
    }
    if !passed.isEmpty { return "\(passed)「\(stop.n)」改排在\(at)" }
    if let home = shutHome, let from = seed.from {
        if let why = shut[from.day] {
            return "第 \(from.day) 天「\(stop.n)」\(word)（\(why)），改排在\(at)"
        }
        if let why = partShut[home] {
            return "第 \(from.day) 天\(PART[need: from.part])「\(stop.n)」不開（\(why)），改排在\(at)"
        }
    }
    return "「\(stop.n)」排回\(at)了"
}

/// 這趟有沒有不在路上的時段（不管過了沒）
private func hasAnySlot(_ t: Trip) -> Bool {
    return t.slots.contains { (s: Slot) -> Bool in s.off != true }
}

/// 還能排東西的時段：不在路上、還沒過。回 t.slots 的位置，照行程順序
private func openSlots(_ t: Trip, _ now: TripNow?) -> [Int] {
    var out: [Int] = []
    var si: Int = 0
    for s in t.slots {
        if s.off != true && !slotPast(now, s.day, s.part) { out.append(si) }
        si += 1
    }
    return out
}

/// 站最少的那個時段；一樣少就取前面的（TS 是穩定排序後拿第一個）
private func fewestSlot(_ t: Trip, _ pool: [Int]) -> Int? {
    var best: Int? = nil
    var bestCount: Int = 0
    for i in pool {
        let n: Int = t.slots[i].items.count
        if best == nil || n < bestCount {
            best = i
            bestCount = n
        }
    }
    return best
}

/// 第 day 天最空的時段：先看白天，白天沒有才是晚上。這天沒有能排的就回 nil
private func emptiestOnDay(_ t: Trip, _ day: Int, _ now: TripNow?) -> Int? {
    let open: [Int] = openSlots(t, now).filter { (i: Int) -> Bool in t.slots[i].day == day }
    let light: [Int] = open.filter { (i: Int) -> Bool in t.slots[i].part != .eve }
    return fewestSlot(t, light.isEmpty ? open : light)
}

/// 最空的白天時段，回 t.slots 的位置。now 有給（旅途中）時，過了的時段不算。
/// shut 是要跳過的那幾天（要放的那一站那天不開），skip 是要跳過的時段（t.slots 的位置）
private func emptiestSlot(_ t: Trip, _ now: TripNow?, _ shut: Set<Int> = [], _ skip: Set<Int> = []) -> Int? {
    let open: [Int] = openSlots(t, now).filter { (i: Int) -> Bool in
        return !shut.contains(t.slots[i].day) && !skip.contains(i)
    }
    let day: [Int] = open.filter { (i: Int) -> Bool in t.slots[i].part != .eve }
    let mid: [Int] = day.filter { (i: Int) -> Bool in
        let s: Slot = t.slots[i]
        return s.day > 1 && s.day < t.days && bigCount(t, s.day) < 2
    }
    // 沒有資料的城市從空白開始，頭尾兩天也沒有排東西，一起分
    let pool: [Int] = mid.isEmpty || !t.hasPack ? day : mid
    if let hit = fewestSlot(t, pool) { return hit }
    return open.first
}

/* ---------- 自己加一站（2026-12-15 加一站查得到） ---------- */

/// 自己加一站時，第 day 天的這個時段能不能排。能排回 nil；不能排回原因：「在路上」「過了」
func ownPartBlock(_ t: Trip, _ day: Int, _ part: Part, _ now: TripNow?) -> String? {
    if slotAt(t, day, part) == nil { return "在路上" }
    if slotPast(now, day, part) { return "過了" }
    return nil
}

/// 自己加一站預設選哪個時段：want（點進來的那一格）能排就用它；不然這天最空的（先看白天）。這天都不能排回 nil
func ownDefaultPart(_ t: Trip, _ day: Int, _ now: TripNow?, want: Part? = nil) -> Part? {
    if let p = want, ownPartBlock(t, day, p, now) == nil { return p }
    guard let si = emptiestOnDay(t, day, now) else { return nil }
    return t.slots[si].part
}

/// 自己加的站要放哪個時段（t.slots 的位置）。day、part 都有給而且那一格能排，就放那一格；
/// 不然 day 有給就那天最空的，再不然整趟最空的白天。miss 是原本想排、結果排不進去要講的那半句（照想的排了是空字串）
private func ownSlot(_ t: Trip, _ day: Int?, _ part: Part?, _ now: TripNow?) -> (slot: Int?, miss: String) {
    var miss: String = ""
    if let d = day, let p = part {
        guard let why = ownPartBlock(t, d, p, now) else { return (slot: slotAt(t, d, p), miss: "") }
        let word: String = why == "在路上" ? "你在路上" : "已經過了"
        miss = "第 \(d) 天\(PART[need: p])\(word)，"
    }
    if let d = day {
        if let si = emptiestOnDay(t, d, now) { return (slot: si, miss: miss) }
        miss = "第 \(d) 天沒有能排的時段了，"
    }
    return (slot: emptiestSlot(t, now), miss: miss)
}

/// 把一站放進 ownSlot 挑的那一格；整趟都排不進去就整站放到下次再來。回提示條那一句
private func ownPut(
    _ t: inout Trip, _ seeds: inout [Seed], _ it: Stop, _ day: Int?, _ now: TripNow?, _ part: Part?
) -> String {
    let name: String = it.n
    let spot: (slot: Int?, miss: String) = ownSlot(t, day, part, now)
    guard let to = spot.slot else {
        let seed: Seed = Seed(id: newId("s"), n: name, a: areaOf(it), why: "這趟排不進去", stop: it, from: nil, city: t.cityNow.key)
        seeds.insert(seed, at: 0)
        if hasAnySlot(t) { return "這趟能排的時段都過了，「\(name)」先放到下次再來" }
        return "這趟排不進去，「\(name)」先放到下次再來"
    }
    t.slots[to].items.append(it)
    let toDay: Int = t.slots[to].day
    let toPart: Part = t.slots[to].part
    t.slots[to].gotStop()
    return "\(spot.miss)「\(name)」排在第 \(toDay) 天\(PART[need: toPart])"
}

/// 自己加一站，只有名字、沒有位置。day 有給就先排那一天，那天沒有能排的時段才排別天（會講清楚）。
/// part 有給（上午、下午、晚上）而且那一格能排，就排那一格；在路上、已經過了就照舊找那天最空的，並講清楚。
/// now 有給（旅途中）時，過了的時段不放；都不行就放到下次再來。
/// 自己加的站算小站（.S），不算主要景點：「輕鬆一點」不會先拿它，一天兩個主要景點的上限也不算它。
/// link 是使用者貼的連結，記在那一站上（addPlaced、addKnown 一樣）。
func addOwn(
    _ t: inout Trip, _ seeds: inout [Seed], _ name: String, _ day: Int? = nil, _ now: TripNow? = nil,
    part: Part? = nil, link: String? = nil
) -> String {
    let it: Stop = Stop(
        id: newId("m"), n: name, kr: "", a: nil, s: .S, c: .shop, lat: nil, lng: nil,
        status: .kept, swaps: 0, why: "你自己加的", mine: true, link: link
    )
    return ownPut(&t, &seeds, it, day, now, part)
}

/// 自己加的站，位置是 Apple 地圖查的：為什麼排這一站要照實寫
let OWN_PLACED_WHY: String = "你自己加的・位置是 Apple 地圖查的"
/// 自己加的站，補位置時選了資料包裡的地點
let OWN_PACK_WHY: String = "你自己加的・位置是 app 資料包的"
/// 自己加的站算哪一帶：直線這麼近（公里）以內、最近的資料包地點那一帶。再遠就不硬歸
let OWN_AREA_KM: Double = 2

/// 這個位置算哪一帶：直線 OWN_AREA_KM 公里內最近的資料包地點那一帶。附近沒有資料包地點回 nil
func nearestArea(_ lat: Double, _ lng: Double) -> AreaKey? {
    let here: GeoPt = GeoPt(lat: lat, lng: lng)
    var best: AreaKey? = nil
    var bestKm: Double = OWN_AREA_KM
    for p in PLACES {
        // km() 是直線加三成（當成實際要走的路），這裡要直線，除回去
        guard let walk = km(here, GeoPt(p)) else { continue }
        let straight: Double = walk / 1.3
        // 一樣近的留先找到的
        if straight < bestKm {
            best = p.a
            bestKm = straight
        }
    }
    return best
}

/// 自己加、查得到位置的一站。kr 放韓文地址（查不到是空字串），c 是呼叫端照地圖的類別對好的。
/// 沒有核對資料：開放時間、要不要先訂，一站頁照沒有資料的站寫要自己查
func placedStop(_ name: String, kr: String, lat: Double, lng: Double, c: Cat) -> Stop {
    return Stop(
        id: newId("m"), n: name, kr: kr, a: nearestArea(lat, lng), s: .S, c: c, lat: lat, lng: lng,
        status: .kept, swaps: 0, why: OWN_PLACED_WHY, mine: true
    )
}

/// 自己加一站，帶位置（Apple 地圖查的）：上得了地圖、算得出前後的交通。排哪一格跟 addOwn 同一套
func addPlaced(
    _ t: inout Trip, _ seeds: inout [Seed], _ name: String, kr: String, lat: Double, lng: Double, c: Cat,
    _ day: Int? = nil, _ now: TripNow? = nil, part: Part? = nil, link: String? = nil
) -> String {
    var it: Stop = placedStop(name, kr: kr, lat: lat, lng: lng, c: c)
    it.link = link
    // 分區是首爾的，別的城市不歸
    if !t.hasPack { it.a = nil }
    return ownPut(&t, &seeds, it, day, now, part)
}

/// 自己加一站，選到的是 app 資料包裡的地點：整份資料（開放、要先訂、須知）帶著排進去，不當成自己加的站。
/// 這趟已經有同一站就不加（連結也不記）。排哪一格跟 addOwn 同一套；排進去的那天、那個時段它不開，照排並且講出來
func addKnown(
    _ t: inout Trip, _ seeds: inout [Seed], _ p: Place, _ day: Int? = nil, _ now: TripNow? = nil,
    part: Part? = nil, closed: ClosedCheck = closedByFacts, parts: PartCheck = partClosedByFacts,
    link: String? = nil
) -> String {
    if let why = placeBlock(t, p) { return why }
    if let dup = findItem(t, p.id) {
        return "「\(dup.it.n)」已經排在第 \(dup.s.day) 天\(PART[need: dup.s.part])，沒有再加一次"
    }
    var it: Stop = planToStop(p, "你自己加進來的")
    it.link = link
    let message: String = ownPut(&t, &seeds, it, day, now, part)
    guard let x = findItem(t, p.id) else { return message }
    if let why = closedOnTripDay(t.start, x.s.day, p.id, closed) {
        return "\(message)，但那天它\(closedWord(p.c))（\(why)）"
    }
    if let why = closedAtTripPart(t.start, x.s.day, x.s.part, p.id, parts) {
        return "\(message)，但那時候它不開（\(why)）"
    }
    let big: Int = bigCount(t, x.s.day)
    if isBig(it) && big > 2 { return "\(message)。那天現在有 \(big) 個主要景點，會很累" }
    return message
}

/// 替沒有位置的站補位置（查它在哪）：只補座標、韓文、哪一帶，原本有的不蓋掉，其他都不動。
/// why 有給、而且是自己加的站，就換掉「為什麼排這一站」那句（照實寫位置是哪裡查的）。找不到那一站回 nil
func locateStop(
    _ t: inout Trip, _ id: String, kr: String, lat: Double, lng: Double, why: String? = nil
) -> String? {
    guard let x = findItem(t, id) else { return nil }
    var it: Stop = x.it
    it.lat = lat
    it.lng = lng
    if it.kr.isEmpty { it.kr = kr }
    if it.a == nil && t.hasPack { it.a = nearestArea(lat, lng) }
    if let why = why, it.mine == true { it.why = why }
    t.slots[x.si].items[x.ii] = it
    return "「\(it.n)」的位置補上了，地圖上看得到，前後的交通也算得出來（估）"
}

/// 自己加一站選了有位置的地方、但這趟先不排：整站放進下次再來，位置留著，之後排回這趟還在。
/// 下次再來已經有同一站（同代號，或同名）就不重複放，seeds 不動。
/// city 是這趟的城市代號；兩邊都記了、又是不同城市的，同名不算同一站
func keepForLater(_ seeds: inout [Seed], _ it: Stop, city: String? = nil) -> String {
    let dup: Bool = seeds.contains { (s: Seed) -> Bool in
        if let kept = s.stop, kept.id == it.id { return true }
        if let a = s.city, let b = city, a != b { return false }
        return s.n == it.n
    }
    if dup { return "「\(it.n)」已經在下次再來裡，沒有再放一次" }
    let seed: Seed = Seed(id: newId("s"), n: it.n, a: areaOf(it), why: "你說有空再去", stop: it, from: nil, city: city)
    seeds.insert(seed, at: 0)
    return "「\(it.n)」放進下次再來，位置留著，之後可以排回這趟"
}

/// 比對用：去掉空白、英文不分大小寫
private func matchKey(_ s: String) -> String {
    return s.lowercased().filter { (ch: Character) -> Bool in !ch.isWhitespace }
}

/// 打的字比對 app 資料包的地點（中文名、韓文名）。一模一樣的在前，再來是開頭對上的、中間有的，最多 limit 個。
/// 只打一個字時只給一模一樣的，免得一個「宮」字跳出一排。city 是這趟的城市代號（Trip.city），沒有資料的城市回空的
func matchPlaces(_ query: String, limit: Int = 3, city: String? = nil) -> [Place] {
    let q: String = matchKey(query)
    if q.isEmpty { return [] }
    var exact: [Place] = []
    var head: [Place] = []
    var inside: [Place] = []
    for p in placesOf(city) {
        let n: String = matchKey(p.n)
        let kr: String = matchKey(p.kr)
        if n == q || kr == q {
            exact.append(p)
        } else if q.count < 2 {
            continue
        } else if n.hasPrefix(q) || kr.hasPrefix(q) {
            head.append(p)
        } else if n.contains(q) || kr.contains(q) {
            inside.append(p)
        }
    }
    return Array((exact + head + inside).prefix(max(0, limit)))
}

/// 換一個一次發幾張
let SWAP_HAND: Int = 3

/// 同一帶、同大小的替代選項，一次給三個。這一站排在哪天哪個時段，就跳過那時候不開的。
/// skip 是前面已經發過幾個（「都不要，再發三張」）：照同一個順序往下給，發完了回空的，不會繞回前面
func alternatives(
    _ t: Trip, _ base: Settings, _ it: Stop, closed: ClosedCheck = closedByFacts,
    parts: PartCheck = partClosedByFacts, skip: Int = 0
) -> [Place] {
    let all: [Place] = alternativesAll(t, base, it, closed: closed, parts: parts)
    return Array(all.dropFirst(max(0, skip)).prefix(SWAP_HAND))
}

/// 換一個全部的候選，照發的順序排好。順序只看平常的我對各種類的喜好，同分的照資料包原本的順序，
/// 沒有別的權重。畫面拿它算總共幾張、後面還有沒有
func alternativesAll(
    _ t: Trip, _ base: Settings, _ it: Stop, closed: ClosedCheck = closedByFacts,
    parts: PartCheck = partClosedByFacts
) -> [Place] {
    return swapPool(t, base, it, swapNearAreas(it), closed, parts)
}

/// 換一個的「看別帶的」：這一帶和隔壁都沒有可以換的時候，從其他區挑。除了哪一帶，條件和順序都跟 alternativesAll 一樣，
/// 不因為遠就收掉，遠近寫在牌上讓使用者自己看。沒有記在哪一帶的站本來就是從整個城市挑，沒有別帶，回空的
func alternativesElsewhere(
    _ t: Trip, _ base: Settings, _ it: Stop, closed: ClosedCheck = closedByFacts,
    parts: PartCheck = partClosedByFacts
) -> [Place] {
    if it.a == nil { return [] }
    let near: [AreaKey] = swapNearAreas(it)
    let far: [AreaKey] = AreaKey.allCases.filter { (k: AreaKey) -> Bool in !near.contains(k) }
    return swapPool(t, base, it, far, closed, parts)
}

/// 這一帶一張都發不出來時講的那句：是真的沒有，還是有、但這一站排的那個時段都不開。別帶也發不出來就一起講
func swapNoneText(
    _ t: Trip, _ base: Settings, _ it: Stop, closed: ClosedCheck = closedByFacts,
    parts: PartCheck = partClosedByFacts
) -> String {
    let anyDay: ClosedCheck = { (_: String, _: String) -> String? in nil }
    let anyPart: PartCheck = { (_: String, _: String, _: Part) -> String? in nil }
    let head: String = it.a == nil ? "" : "這一帶"
    let at: Slot? = findItem(t, it.id)?.s
    let when: String = at.map { (s: Slot) -> String in "第 \(s.day) 天\(PART[need: s.part])" } ?? "那個時段"
    let nearShut: Bool = !alternativesAll(t, base, it, closed: anyDay, parts: anyPart).isEmpty
    let out: String = nearShut ? "\(head)有別的可以換，但\(when)都不開。" : "\(head)沒有可以換的。"
    if it.a == nil || !alternativesElsewhere(t, base, it, closed: closed, parts: parts).isEmpty { return out }
    if alternativesElsewhere(t, base, it, closed: anyDay, parts: anyPart).isEmpty {
        return out + "別帶也沒有可以換的。"
    }
    return out + (nearShut ? "別帶的也都不開。" : "別帶有，但\(when)都不開。")
}

/// 換上去的候選離上一站（這天第一站是離住的地方）怎麼去、大概多久，手機算的，一律帶（估）。
/// stopId 是要換掉的那一站。算不出來（沒有位置）是 nil
func swapFromPrev(_ t: Trip, _ base: Settings, _ stopId: String, _ p: Place) -> String? {
    guard let at = findItem(t, stopId)?.s else { return nil }
    let all: [Found] = dayStops(t, at.day)
    guard let index = all.firstIndex(where: { (x: Found) -> Bool in x.it.id == stopId }) else { return nil }
    let st: Settings = tripSettings(base, t.tweaks)
    let from: GeoPt = index == 0 ? homePtAt(st, t, at.day, .start) : GeoPt(all[index - 1].it)
    guard let way = tripLeg(t, st, at.day, at.part, from, GeoPt(p)) else { return nil }
    let origin: String = index == 0 ? "住的地方" : "上一站"
    if way.mode == LEG_BESIDE { return "就在\(origin)旁邊（估）" }
    if way.mode == LEG_ROLL { return "離\(origin)\(rollText(way))" }
    // Leg.mode 走路、開車以外的（地鐵、計程車…）前面補「搭」
    let by: String = way.mode == "走路" || way.mode == LEG_DRIVE ? way.mode : "搭\(way.mode)"
    return "離\(origin)\(by)約 \(way.min) 分鐘（估）"
}

/// 換一個平常看哪幾帶：這一站那一帶和隔壁。沒有記在哪一帶的站看整個城市
private func swapNearAreas(_ it: Stop) -> [AreaKey] {
    guard let a = it.a else { return AreaKey.allCases }
    return [a] + (ADJ[a] ?? [])
}

/// 這幾帶裡可以拿來換掉這一站的，照發的順序排好
private func swapPool(
    _ t: Trip, _ base: Settings, _ it: Stop, _ ar: [AreaKey], _ closed: ClosedCheck, _ parts: PartCheck
) -> [Place] {
    let at: Slot? = findItem(t, it.id)?.s
    let st: Settings = tripSettings(base, t.tweaks)
    let noUp: Bool = st.body.contains(.stairs)
    let used: Set<String> = usedIds(t)
    let w: [Cat: Int] = planWeights(st)
    var pool: [Place] = []
    for p in placesOf(t) {
        if used.contains(p.id) { continue }
        if banned(p, st) { continue }
        if noUp && p.up == true { continue }
        if !ar.contains(p.a) { continue }
        if p.s != it.s { continue }
        if it.c == .eat && p.c != .eat { continue }
        if let s = at {
            if closedOnTripDay(t.start, s.day, p.id, closed) != nil { continue }
            if closedAtTripPart(t.start, s.day, s.part, p.id, parts) != nil { continue }
        }
        pool.append(p)
    }
    return planStableSorted(pool) { (x: Place, y: Place) -> Bool in
        return (w[x.c] ?? 0) > (w[y.c] ?? 0)
    }
}

func replaceWith(_ t: inout Trip, _ fromId: String, _ p: Place) -> String? {
    guard let x = findItem(t, fromId) else { return "找不到要換掉的那一站" }
    if let why = placeBlock(t, p) { return why }
    var next: Stop = planToStop(p, "你把「\(x.it.n)」換成這個")
    next.swaps = x.it.swaps + 1
    t.slots[x.si].items[x.ii] = next
    return nil
}

/// 順路可去：當天去的那幾帶裡，還沒排進來、那天沒休館的小站
func nearbyPool(
    _ t: Trip, _ day: Int, _ st: Settings? = nil, closed: ClosedCheck = closedByFacts
) -> [String] {
    let used: Set<String> = usedIds(t)
    var areas: Set<AreaKey> = []
    for x in dayStops(t, day) {
        if let a = x.it.a { areas.insert(a) }
    }
    var out: [String] = []
    for p in placesOf(t) {
        if out.count >= 3 { break }
        if !areas.contains(p.a) { continue }
        if used.contains(p.id) { continue }
        if p.s != .S { continue }
        if let s = st, banned(p, s) { continue }
        if closedOnTripDay(t.start, day, p.id, closed) != nil { continue }
        out.append(p.n)
    }
    return out
}

/* ---------- 附近還有什麼（S10，線框 A12）：iOS 版才有，mobile/ 沒有對應的 TS ---------- */

/// 附近只看這麼遠以內（公里，直線加三成之後）。再遠就不算附近了
let NEARBY_MAX_KM: Double = 3
/// 一次給幾個
let NEARBY_PAGE: Int = 3

/// 從哪裡算附近
enum NearbyFrom: Equatable, Sendable {
    /// 這一天還沒拔的下一站
    case next
    /// 這一天的站都拔完了：最後拔起來的那一站
    case pulled
    /// 這一天沒有排站：住的地方
    case home
}

struct NearbyOrigin: Equatable, Sendable {
    var from: NearbyFrom
    /// 給人看的名字：站名，或「住的地方（明洞）」
    var name: String
    /// 起點是一站時才有
    var stopId: String?
    /// 起點那一站在哪個時段；住的地方是 nil
    var part: Part?
    var pt: GeoPt

    /// 起點有沒有座標。自己加的、AI 加的站可能沒有，就算不出附近
    var known: Bool {
        return pt.lat != nil && pt.lng != nil
    }
}

/// 附近的一個地方，和從起點怎麼去（照直線估的，拿來排遠近；畫面上寫的用 nearbyWay）
struct NearbyPick: Hashable, Sendable {
    var place: Place
    var leg: Leg
}

/// 附近要從哪裡算：這一天還沒拔的下一站；都拔完了就是最後一站；這天沒排站就是住的地方。
/// now 有給、看的是今天：先用下一站卡那一站（nextStopId，時段過了還沒去的不算），人多半在那附近；
/// 沒有（剩下的時段都過了）才照上面的算（2026-12-30）
func nearbyOrigin(_ t: Trip, _ base: Settings, _ day: Int, _ now: TripNow? = nil) -> NearbyOrigin {
    let stops: [Found] = dayStops(t, day)
    var live: Found? = nil
    if let n = now, n.day == day, let id = nextStopId(t, n) {
        live = stops.first { (x: Found) -> Bool in x.it.id == id }
    }
    let kept: Found? = live ?? stops.first { (x: Found) -> Bool in x.it.status == .kept }
    if let x = kept {
        return NearbyOrigin(from: .next, name: x.it.n, stopId: x.it.id, part: x.s.part, pt: GeoPt(x.it))
    }
    if let x = stops.last {
        return NearbyOrigin(from: .pulled, name: x.it.n, stopId: x.it.id, part: x.s.part, pt: GeoPt(x.it))
    }
    let st: Settings = tripSettings(base, t.tweaks)
    return NearbyOrigin(from: .home, name: homeNameAt(st, t, day, .start), stopId: nil, part: nil, pt: homePtAt(st, t, day, .start))
}

/// 這趟還沒排的地方，照離起點的距離排（近的在前）。每一個都帶怎麼去：
/// 超過平常的我「一天能走多少」的走路上限，就是地鐵或公車（照 legRough()：這裡一百多個地方，不一個一個查班表）。
/// 跟 alternatives 一樣跳過不排的、要爬坡的、這天休館的；這天已經有 2 個大站就不給大站。起點沒有座標回空的
func nearbyRanked(
    _ t: Trip, _ base: Settings, _ day: Int, now: TripNow? = nil, closed: ClosedCheck = closedByFacts
) -> [NearbyPick] {
    let st: Settings = tripSettings(base, t.tweaks)
    let origin: NearbyOrigin = nearbyOrigin(t, base, day, now)
    if !origin.known { return [] }
    let used: Set<String> = usedIds(t)
    let noUp: Bool = st.body.contains(.stairs)
    let bigFull: Bool = bigCount(t, day) >= 2
    var picks: [NearbyPick] = []
    for p in placesOf(t) {
        if used.contains(p.id) { continue }
        if banned(p, st) { continue }
        if noUp && p.up == true { continue }
        if bigFull && p.s == .L { continue }
        if closedOnTripDay(t.start, day, p.id, closed) != nil { continue }
        guard let l = legRough(origin.pt, GeoPt(p), st, drive: t.drive == true) else { continue }
        if l.km > NEARBY_MAX_KM { continue }
        picks.append(NearbyPick(place: p, leg: l))
    }
    return planStableSorted(picks) { (a: NearbyPick, b: NearbyPick) -> Bool in
        return a.leg.km < b.leg.km
    }
}

/// 卡片上寫的怎麼去：只有畫出來的這幾個才查地鐵。順序還是照 nearbyRanked 的遠近
func nearbyWay(_ t: Trip, _ base: Settings, _ day: Int, _ origin: NearbyOrigin, _ pick: NearbyPick) -> Leg {
    let st: Settings = tripSettings(base, t.tweaks)
    return tripLeg(t, st, day, origin.part ?? .am, origin.pt, GeoPt(pick.place)) ?? pick.leg
}

/// 附近是照遠近排的，搭地鐵的也要寫幾公里：「約 2.4 公里・3 號線 2 站，約 20 分（估）」
func nearbyWayText(_ l: Leg) -> String {
    guard l.sub != nil else { return legText(l) }
    return "約 \(String(format: "%.1f", l.km)) 公里・\(legText(l))"
}

/// 第幾組三個（「再看三個」）。看完了從頭再來
func nearbyPage(_ ranked: [NearbyPick], _ page: Int) -> [NearbyPick] {
    if ranked.isEmpty { return [] }
    let pages: Int = (ranked.count + NEARBY_PAGE - 1) / NEARBY_PAGE
    let k: Int = ((page % pages) + pages) % pages
    let start: Int = k * NEARBY_PAGE
    let end: Int = min(start + NEARBY_PAGE, ranked.count)
    return Array(ranked[start..<end])
}

/// 排進這一天的哪個時段：起點那一站的時段；不行就現在這個時段；再不行就這天第一個還能排的。
/// 在路上的、已經過了的時段不排；有給 place 的話，它不開的時段也不排。都不行回 nil
func nearbyPart(
    _ t: Trip, _ day: Int, _ origin: NearbyOrigin, _ now: TripNow? = nil, place: Place? = nil,
    parts: PartCheck = partClosedByFacts
) -> Part? {
    let open: [Part] = PARTS.filter { (p: Part) -> Bool in
        if slotAt(t, day, p) == nil || slotPast(now, day, p) { return false }
        guard let x = place else { return true }
        return closedAtTripPart(t.start, day, p, x.id, parts) == nil
    }
    if let p = origin.part, open.contains(p) { return p }
    if let n = now, n.day == day, open.contains(n.part) { return n.part }
    return open.first
}

/// 把附近的一個地方排進第 day 天的 part。afterId 有給、而且在同一個時段，就排在它後面；不然排在最後。
/// 排好回 nil，排不進去回原因
func addNearby(_ t: inout Trip, _ p: Place, _ day: Int, _ part: Part, _ afterId: String? = nil) -> String? {
    if let why = placeBlock(t, p) { return why }
    if usedIds(t).contains(p.id) { return "「\(p.n)」已經排在這趟裡了" }
    guard let to = slotAt(t, day, part) else { return "第 \(day) 天\(PART[need: part])你在路上，放不進去" }
    let it: Stop = planToStop(p, "你從「附近還有什麼」排進來的")
    var at: Int = t.slots[to].items.count
    if let id = afterId {
        let hit: Int? = t.slots[to].items.firstIndex { (x: Stop) -> Bool in x.id == id }
        if let i = hit { at = i + 1 }
    }
    t.slots[to].items.insert(it, at: at)
    t.slots[to].gotStop()
    return nil
}

/* ---------- 怎麼去、多遠、多久（估算） ---------- */

/// 地圖上的一個點。住的地方、候選地點、行程裡的站都可以轉成它
struct GeoPt: Hashable, Sendable {
    var lat: Double?
    var lng: Double?
    var id: String? = nil  // 地點的代號。搭地鐵過去時拿來查核對過的出口（PlaceFact.exit），住的地方沒有

    init(lat: Double?, lng: Double?) {
        self.lat = lat
        self.lng = lng
    }

    init(_ s: Stop) {
        self.lat = s.lat
        self.lng = s.lng
        self.id = s.id
    }

    init(_ p: Place) {
        self.lat = p.lat
        self.lng = p.lng
        self.id = p.id
    }

    init(_ h: HotelPt) {
        self.lat = h.lat
        self.lng = h.lng
    }
}

struct Leg: Hashable, Sendable {
    var mode: String
    var km: Double
    var min: Int
    var cost: Double
    var sub: SubwayRoute? = nil  // 查得到班表的地鐵才有：哪條線、哪裡轉、末班
}

func km(_ a: GeoPt, _ b: GeoPt) -> Double? {
    guard let aLat = a.lat, let bLat = b.lat, let aLng = a.lng, let bLng = b.lng else { return nil }
    let R: Double = 6371
    let dLa: Double = (bLat - aLat) * Double.pi / 180
    let dLo: Double = (bLng - aLng) * Double.pi / 180
    let sLa: Double = sin(dLa / 2)
    let sLo: Double = sin(dLo / 2)
    let cosA: Double = cos(aLat * Double.pi / 180)
    let cosB: Double = cos(bLat * Double.pi / 180)
    let h: Double = sLa * sLa + cosA * cosB * sLo * sLo
    return 2 * R * asin(h.squareRoot()) * 1.3  // 直線距離加三成，當成實際要走的路
}

/// 近到不用寫怎麼去、幾公里的那一種
let LEG_BESIDE: String = "就在旁邊"
/// 坐輪椅、近到不用搭車的那一種。階梯和坡沒查過，不寫幾分鐘
let LEG_ROLL: String = "不搭車"

/// LEG_ROLL 那一段寫的字
func rollText(_ l: Leg) -> String {
    return "約 \(String(format: "%.1f", l.km)) 公里（估），階梯和坡沒查過"
}

/// 畫面上寫的一段路：搭地鐵的照班表算（SubwayNet.swift），走路、計程車、附近沒有站的照直線估。
/// minute 是幾點出發，day 是哪一種班表，不知道哪天給 nil。行程裡的站用 tripLeg，不用自己算這兩個。
/// 算過的 SubwayNet 會記著（起點、終點、時間、哪種班表），清單重畫不會重算
func leg(_ a: GeoPt, _ b: GeoPt, _ st: Settings, minute: Int = 840, day: SubwayDay? = nil) -> Leg? {
    return legBy(SubwayGate.net, a, b, st, minute, day)
}

/// 只照直線估，不查班表。拿來排行程、算花費、寫給 AI 看：同樣的行程每次都要一樣，
/// 不能因為班表讀好了沒、換了一份就排出別的
func legRough(_ a: GeoPt, _ b: GeoPt, _ st: Settings, drive: Bool = false) -> Leg? {
    return legBy(nil, a, b, st, 840, nil, drive: drive)
}

/// 自己開車幾分鐘：前 10 公里照計程車那條（市區），再遠的當成郊外的路，一公里 1.1 分
private func driveMinutes(_ d: Double) -> Int {
    let town: Double = min(d, 10)
    return planRound(town * 2.4 + 6 + (d - town) * 1.1)
}

/// pack 是 false（沒有整理好資料的城市）：不寫地鐵，時間照同一套直線估，車錢是首爾的價，不算。
/// drive 是這趟自己開車：走得到的照樣走，其他都寫開車。油錢、停車不知道，不算
private func legBy(
    _ net: SubwayNet?, _ a: GeoPt, _ b: GeoPt, _ st: Settings, _ minute: Int, _ day: SubwayDay?, pack: Bool = true,
    drive: Bool = false
) -> Leg? {
    guard let d = km(a, b) else { return nil }
    // 走路的上限（公里）：要少走的 0.5，能走的 2，其他 1
    var walkMax: Double = 1
    if st.walk == .less {
        walkMax = 0.5
    } else if st.move == .walk || st.walk == .lots {
        walkMax = 2
    }
    if d < 0.15 { return Leg(mode: LEG_BESIDE, km: d, min: 2, cost: 0) }
    // 坐輪椅的走多久說不準，只寫多遠（legText）
    if d <= walkMax && st.body.contains(.wheelchair) {
        return Leg(mode: LEG_ROLL, km: d, min: planRound(d * 13), cost: 0)
    }
    if d <= walkMax { return Leg(mode: "走路", km: d, min: planRound(d * 13), cost: 0) }
    if drive { return Leg(mode: LEG_DRIVE, km: d, min: driveMinutes(d), cost: 0) }
    var plain: Leg = Leg(mode: pack ? "地鐵或公車" : "大眾運輸", km: d, min: planRound(d * 2.6 + 10), cost: 35)
    if d >= 25 {
        plain = Leg(mode: "火車或巴士", km: d, min: planRound(d * 1.3 + 25), cost: 250)
    } else if st.move == .taxi {
        plain = Leg(mode: "計程車", km: d, min: planRound(d * 2.4 + 6), cost: d * 30 + 110)
    }
    if !pack {
        plain.cost = 0
        return plain
    }
    if st.move == .taxi { return plain }
    // 那個時間沒有車的不用：分鐘是照晚上 8 點算的，寫出來會騙人
    guard let net else { return plain }
    let exit: String? = b.id.flatMap { (x: String) -> String? in factOf(x)?.exit }
    guard let r = net.route(from: a, to: b, minute: minute, day: day, exit: exit), r.running else { return plain }
    return Leg(mode: "地鐵", km: d, min: r.total, cost: plain.cost, sub: r)
}

/// 查地鐵用的時間：上午 10 點、下午 2 點、晚上 7 點。app 不知道實際幾點出發，抓中間
func legMinute(_ part: Part) -> Int {
    switch part {
    case .am: return 600
    case .pm: return 840
    case .eve: return 1140
    }
}

/// 回住的地方抓晚上 9 點
private let LEG_HOME_MINUTE: Int = 1260

/// 這趟第 day 天看哪一種班表。還沒選出發日是 nil
func legDay(_ t: Trip, _ day: Int) -> SubwayDay? {
    return t.start.isEmpty ? nil : subwayDay(addDays(t.start, day - 1))
}

/// 這趟第 day 天、part 時段的一段路。跟 dayLegs 同一個算法，同一段在哪裡看都是同一個數字。st 是套過這趟調整的
func tripLeg(_ t: Trip, _ st: Settings, _ day: Int, _ part: Part, _ a: GeoPt, _ b: GeoPt) -> Leg? {
    let drive: Bool = t.drive == true
    if drive || !t.hasPack { return legBy(nil, a, b, st, legMinute(part), nil, pack: t.hasPack, drive: drive) }
    return leg(a, b, st, minute: legMinute(part), day: legDay(t, day))
}

func baseOf(_ t: Trip?, _ st: Settings) -> BaseKey {
    return t?.base ?? st.base
}

/// 每一天的起終點，全 app 只有這一個來源。住宿查到位置就從那裡算，沒有就照那一帶。
/// n 一律是「明洞」這種那一帶的名字：routePrompt 會把它送給 AI，不能換成飯店名。
/// 沒有資料的城市、又沒查到住宿位置時回的是市中心，不是住的地方：要算路程、畫在地圖上用 homeSpot、homePt（City.swift）
func hotelPt(_ st: Settings, _ t: Trip? = nil) -> HotelPt {
    if let t, !t.hasPack {
        let c: CityInfo = t.cityNow
        return HotelPt(
            lat: t.staySpot?.lat ?? c.lat, lng: t.staySpot?.lng ?? c.lng, n: c.name, kr: t.staySpot?.kr ?? "")
    }
    let area: HotelPt = HOTEL[need: baseOf(t, st)]
    guard let spot = t?.staySpot else { return area }
    return HotelPt(lat: spot.lat, lng: spot.lng, n: area.n, kr: spot.kr.isEmpty ? area.kr : spot.kr)
}

/// 重排時要帶回去的那幾項
func draftOf(_ t: Trip) -> TripDraft {
    return TripDraft(
        tweaks: t.tweaks, city: t.city, base: t.base, stayName: t.stayName, name: t.name, cover: t.cover,
        start: t.start, days: t.days, arrive: t.arrive, leave: t.leave, people: t.people, kind: t.kind,
        staySpot: t.staySpot, cityInfo: t.cityInfo, who: t.who, kidAge: t.kidAge, wish: t.wish,
        stays: t.stays, early: t.early, drive: t.drive, busy: t.busy, hired: t.hired, depart: t.depart,
        departWay: t.departWay
    )
}

/// 這一天每一段：住的地方 → 第 1 站 → … → 住的地方。長度是站數＋1。
/// 時間照要去的那一站排在哪個時段。rough 是只照直線估，什麼時候用見 legRough
func dayLegs(_ t: Trip, _ base: Settings, _ day: Int, rough: Bool = false) -> [Leg?] {
    return dayLegsBy(rough ? nil : SubwayGate.net, t, base, day)
}

/// 開 app 時在背景叫一次：讀班表，順便把這趟每一段先算好，換成地鐵的那一下畫面才不會頓
func subwayWarm(_ trip: Trip?, _ base: Settings) {
    guard let net = SubwayNet.shared, let t = trip, t.hasPack else { return }
    for day in stride(from: 1, through: t.days, by: 1) {
        _ = dayLegsBy(net, t, base, day)
    }
}

private func dayLegsBy(_ net: SubwayNet?, _ t: Trip, _ base: Settings, _ day: Int) -> [Leg?] {
    let st: Settings = tripSettings(base, t.tweaks)
    let stops: [Found] = dayStops(t, day)
    if stops.isEmpty { return [] }
    // 換住處那天早上從舊的出發，晚上回新的
    var pts: [GeoPt] = [homePtAt(st, t, day, .start)]
    for x in stops { pts.append(GeoPt(x.it)) }
    pts.append(homePtAt(st, t, day, .end))
    let kind: SubwayDay? = legDay(t, day)
    let pack: Bool = t.hasPack
    let drive: Bool = t.drive == true
    var out: [Leg?] = []
    for i in 0..<(pts.count - 1) {
        let minute: Int = i < stops.count ? legMinute(stops[i].s.part) : LEG_HOME_MINUTE
        out.append(legBy(pack ? net : nil, pts[i], pts[i + 1], st, minute, kind, pack: pack, drive: drive))
    }
    return out
}

func legText(_ l: Leg?) -> String {
    guard let x = l else { return "這一段距離不明，到時候查地圖" }
    if let r = x.sub { return subwayText(r) }
    let far: String = String(format: "%.1f", x.km)
    if x.mode == LEG_ROLL { return rollText(x) }
    // 就在旁邊、近到會印成 0.0 的，不寫公里
    if x.mode == LEG_BESIDE || far == "0.0" { return "\(x.mode)・\(x.min) 分鐘（估）" }
    return "\(x.mode)・約 \(far) 公里・\(x.min) 分鐘（估）"
}

/// 清單、下一站卡、一站頁上的一行，不寫幾公里。gap 是怎麼去和幾分鐘中間放什麼
func legBrief(_ l: Leg, _ gap: String = "・") -> String {
    if let r = l.sub { return subwayShort(r) }
    if l.mode == LEG_ROLL { return rollText(l) }
    return "\(l.mode)\(gap)\(l.min) 分鐘（估）"
}

/* ---------- 花費（粗估） ---------- */
struct CostRow: Hashable, Sendable {
    var name: String
    var amount: Double
    var note: String
}

/// 沒有資料的城市只算使用者自己填的：吃喝、機票。少算了哪些見 costGap（City.swift）
func cost(_ t: Trip, _ base: Settings) -> (rows: [CostRow], total: Double, people: Int) {
    if !t.hasPack { return costOwn(t, base) }
    let st: Settings = tripSettings(base, t.tweaks)
    let n: Int = t.people == 0 ? 1 : t.people
    let nights: Int = max(t.days - 1, 0)
    let perNight: Double = STAY[need: st.stay].perNight
    let stay: Double = Double(nights) * perNight / (n >= 2 ? 2.0 : 1.0)
    var fineExtra: Double = 0
    var ticket: Double = 0
    for x in allItems(t) {
        let fee: Double = x.it.fee ?? 0
        if x.it.c == .eat {
            fineExtra += fee
        } else {
            ticket += fee
        }
    }
    let food: Double = Double(t.days) * st.budget + fineExtra
    var move: Double = 600
    for d in stride(from: 1, through: t.days, by: 1) {
        // TS 這裡傳的是已經套過這趟調整的 st，照搬
        let legs: [Leg?] = dayLegs(t, st, d, rough: true)
        for one in legs {
            guard let l = one else { continue }
            move += l.mode == "計程車" ? l.cost / Double(n) : l.cost
        }
    }
    // 怎麼算的寫出來：一間的價錢，兩個人以上就算兩人住一間。青旅是一床一個價，照這樣算會不準
    let stayShare: String = n >= 2 ? "一間兩人分" : "一個人住一間"
    let stayNote: String = "\(nights) 晚 × \(money(perNight))，\(stayShare)（估）。住青旅按床算，會不一樣"
    let foodNote: String = "\(t.days) 天 × \(money(st.budget))" + (fineExtra != 0 ? "，名店另加 " + money(fineExtra) : "")
    let rows: [CostRow] = [
        CostRow(name: "住宿", amount: stay, note: stayNote),
        CostRow(name: "吃喝", amount: food, note: foodNote),
        CostRow(name: "門票與體驗", amount: ticket, note: "這趟要付費的站加總"),
        CostRow(name: "交通", amount: move, note: "市內移動＋機場來回"),
        CostRow(name: "行前", amount: 700, note: "網卡、旅遊險"),
        CostRow(name: "機票", amount: t.flight, note: t.flight != 0 ? "你自己填的" : "還沒填"),
    ]
    var total: Double = 0
    for r in rows { total += r.amount }
    return (rows: rows, total: total, people: n)
}

private func costOwn(_ t: Trip, _ base: Settings) -> (rows: [CostRow], total: Double, people: Int) {
    let st: Settings = tripSettings(base, t.tweaks)
    let food: Double = Double(t.days) * st.budget
    let rows: [CostRow] = [
        CostRow(name: "吃喝", amount: food, note: "\(t.days) 天 × \(money(st.budget))"),
        CostRow(name: "機票", amount: t.flight, note: t.flight != 0 ? "你自己填的" : "還沒填"),
    ]
    return (rows: rows, total: food + t.flight, people: t.people == 0 ? 1 : t.people)
}

/// 每人粗估，講成一個區間
func costRange(_ t: Trip, _ st: Settings) -> String {
    let c: (rows: [CostRow], total: Double, people: Int) = cost(t, st)
    return "\(money(c.total * 0.85))–\(money(c.total * 1.15))"
}

/* ---------- 給人看的文字 ---------- */

/// 幾點出門，送給 AI 的講法。「我」裡的選項是早起、普通、睡到自然醒，沒有記幾點，所以不寫時刻
private func wakeWord(_ k: Wake) -> String {
    switch k {
    case .early: return "習慣早起出門"
    case .normal: return "出門不特別早也不特別晚"
    case .late: return "睡到自然醒，上午不排主要景點"
    }
}

/// 習慣怎麼移動。別的城市不一定有地鐵，講大眾運輸
private func moveWord(_ k: Move, pack: Bool) -> String {
    switch k {
    case .transit: return pack ? "移動習慣搭地鐵公車" : "移動習慣搭大眾運輸"
    case .taxi: return "移動多搭計程車"
    case .walk: return "移動能走就走"
    }
}

/// 排隊能等多久。存的是三級，沒有記幾分鐘，所以不寫分鐘
private func queueWord(_ k: QueueKind) -> String {
    switch k {
    case .no: return "不想排隊"
    case .few: return "可以排一下隊，太久就換一家"
    case .all: return "排隊久一點沒關係"
    }
}

/// 沒答過的那幾樣送給 AI 時叫什麼。只有這七樣有預設值會讓 AI 誤會；其他的沒填就是空的，本來就不會寫
private let HABIT_NAMES: [(key: ToldKey, name: String)] = [
    (.stay, "住宿"), (.food, "吃哪一種"), (.budget, "一天吃喝多少錢"), (.play, "喜歡做什麼"),
    (.pace, "步調"), (.wake, "幾點出門"), (.move, "怎麼移動"),
]

/// 有預設值的那幾樣，照現在的值寫成一句
private func habitLine(_ k: ToldKey, _ st: Settings, pack: Bool) -> String {
    switch k {
    case .stay:
        return "住宿偏好：\(STAY[need: st.stay].label)"
    case .food:
        let fp: [FoodKind: Int] = foodPct(st)
        let kinds: [FoodKind] = FOOD_KINDS.filter { (f: FoodKind) -> Bool in (fp[f] ?? 0) != 0 }
        let bits: [String] = kinds.map { (f: FoodKind) -> String in "\(FOOD[need: f].name) \(fp[f] ?? 0)%" }
        return "吃的是" + bits.joined(separator: "、")
    case .budget:
        return "一天吃喝 \(money(st.budget))"
    case .play:
        let liked: [Cat] = CATS.filter { (c: Cat) -> Bool in (st.play[c] ?? 0) != 0 }
        let sorted: [Cat] = planStableSorted(liked) { (a: Cat, b: Cat) -> Bool in
            return (st.play[a] ?? 0) > (st.play[b] ?? 0)
        }
        let names: [String] = sorted.map { (c: Cat) -> String in CAT[need: c] + (st.play[c] == 2 ? "（最愛）" : "") }
        return "喜歡" + (names.isEmpty ? "什麼都可以" : names.joined(separator: "、"))
    case .pace:
        switch st.pace {
        case .slow: return "節奏輕鬆"
        case .mid: return "節奏剛好"
        case .fast: return "節奏排滿"
        }
    case .wake:
        return wakeWord(st.wake)
    case .move:
        return moveWord(st.move, pack: pack)
    default:
        return ""
    }
}

/// 「絕對不吃」清單裡的這一樣講的是他吃什麼，不是不吃什麼（seoul.json 的 avoid）
let AVOID_VEG: String = "吃素"

/// 「絕對不吃」那一格送給 AI 的講法。「吃素」要分開講，接在「絕對不吃」後面意思會反過來
/// eggs 是吃素的卡上選的蛋奶
func avoidLine(_ avoid: [String], eggs: VegEggs? = nil) -> String {
    let never: [String] = avoid.filter { (a: String) -> Bool in a != AVOID_VEG }
    var bits: [String] = []
    if !never.isEmpty { bits.append("絕對不吃" + never.joined(separator: "、")) }
    if avoid.contains(AVOID_VEG) {
        switch eggs ?? .unsaid {
        case .unsaid: bits.append("吃素，蛋奶可不可以沒說")
        case .yes: bits.append("吃素，蛋和奶可以")
        case .no: bits.append("吃素，蛋和奶也不吃")
        }
    }
    return bits.joined(separator: "；")
}

/// 喜好摘要，給 AI 看。排整趟、聊天、換一站、後端的 habit 欄位都用這一份。
/// 只送他自己答過的（toldOf）；沒答過的寫明沒填，不把 app 的預設值講成他的習慣（2026-12-26）：
/// - 一樣都沒答：寫沒填過
/// - 有記哪幾項（told）：只送答過的，最後寫哪幾樣沒填
/// - 舊存檔（tuned、沒有 told）：跟預設不同的當成他說的；跟預設一樣的分不出來，另外寫明是預設值
/// 過敏、不吃的、以後不排的、身體上要避開的、自己打的，有就一定送。
/// pack 是 false（沒有整理好資料的城市）不講住哪一帶。area 是這趟選過的那一帶（tripArea），沒給就看平常的我有沒有選過
func settingsSummary(_ st: Settings, pack: Bool = true, area: String? = nil) -> String {
    let told: Set<ToldKey> = toldOf(st)
    var out: [String] = []
    for x in HABIT_NAMES where told.contains(x.key) { out.append(habitLine(x.key, st, pack: pack)) }
    // 0 是不限，不講
    if st.mealMax > 0 && told.contains(.mealMax) { out.append("一餐最多 \(money(st.mealMax))") }
    if told.contains(.queue) { out.append(queueWord(st.queue)) }
    let answered: Bool = !out.isEmpty || !st.purposes.isEmpty

    // 「過敏：」後端會找這三個字（radish-ai 的 prompt.ts），不要改
    if !st.allergy.isEmpty { out.append("過敏：" + st.allergy.joined(separator: "、")) }
    if !st.avoid.isEmpty { out.append(avoidLine(st.avoid, eggs: st.vegEggs)) }
    // 清單是空的：他答過才講，沒答過的不講成沒有過敏
    if st.allergy.isEmpty && told.contains(.allergy) { out.append("過敏那一題他填過，現在一樣都沒有") }
    if st.avoid.isEmpty && told.contains(.avoid) { out.append("絕對不吃那一題他填過，現在一樣都沒有") }
    let meh: [String] = mehShown(st)
    if !meh.isEmpty { out.append("不愛吃" + meh.joined(separator: "、")) }
    var bodyBits: [String] = []
    if st.walk != .normal { bodyBits.append(WALK_TEXT[need: st.walk].name) }
    let chair: Bool = st.body.contains(.wheelchair)
    for k in st.body where !(chair && k == .stairs) { bodyBits.append(bodyAsk(k)) }
    bodyBits = bodyBits.filter { (s: String) -> Bool in !s.isEmpty }
    if !bodyBits.isEmpty { out.append("體力：" + bodyBits.joined(separator: "、")) }
    if !st.purposes.isEmpty {
        let wants: [String] = st.purposes.map { (k: Purpose) -> String in PURPOSE[need: k] }
        out.append("旅行想" + wants.joined(separator: "、"))
    }
    if !st.learned.isEmpty {
        let never: [String] = st.learned.map { (l: Learned) -> String in learnedText(l) }
        out.append("以後都" + never.joined(separator: "、"))
    }
    let tags: [String] = st.tags.filter { (s: String) -> Bool in !s.isEmpty }
    if !tags.isEmpty { out.append("還想：" + tags.joined(separator: "、")) }
    // 這一句可能是想做的，也可能是不吃的、怕累的，不替他分類
    let wish: String = oneLine(st.wish)
    if !wish.isEmpty { out.append("他自己寫的：" + wish) }

    let blank: [(key: ToldKey, name: String)] = HABIT_NAMES.filter { (x: (key: ToldKey, name: String)) -> Bool in
        return !told.contains(x.key)
    }
    if st.told == nil && st.tuned {
        let same: [String] = blank.map { (x: (key: ToldKey, name: String)) -> String in habitLine(x.key, st, pack: pack) }
        if !same.isEmpty {
            out.append("下面幾樣是 app 的預設值，他沒有特別改過，不要當成他說的（" + same.joined(separator: "、") + "）")
        }
    } else if !answered {
        out.insert("他沒填過平常的喜好，不要當成他有什麼習慣，照一般第一次去的人排", at: 0)
    } else if !blank.isEmpty {
        let names: [String] = blank.map { (x: (key: ToldKey, name: String)) -> String in x.name }
        out.append("其他沒填，不要當成他說的（" + names.joined(separator: "、") + "）")
    }

    if let from = homeAsk() { out.append(from) }
    if pack {
        if let area {
            out.insert("這趟住\(area)一帶", at: 0)
        } else if told.contains(.base) {
            out.insert("住\(HOTEL[need: st.base].n)一帶", at: 0)
        }
    }
    return out.joined(separator: "；")
}

/// 這趟自己選過住哪一帶、或查到住宿位置的，是哪一帶。都沒有是 nil：那時是拿平常的我的預設值算路程，不是他說的。
/// trip 要給原本那一份，藏過住處的（tripHidingStay）沒有位置
func tripArea(_ trip: Trip, _ st: Settings) -> String? {
    if !trip.hasPack || (trip.base == nil && trip.staySpot == nil) { return nil }
    let home: HotelPt = hotelPt(st, trip)
    // 查到的住處不在那一帶：不能寫成最近的那一帶（永登浦變弘大）
    if trip.staySpot != nil && !homeInArea(home) { return nil }
    return home.n
}

private func tweakLine(_ tweaks: [Tweak]?) -> String {
    let list: [Tweak] = tweaks ?? []
    let names: [String] = list.map { (k: Tweak) -> String in TWEAK_TEXT[need: k].name }
    return names.joined(separator: "、")
}

/// 這趟臨時調整，給人看的一行。沒有就是空字串
func tweakSummary(_ t: Trip) -> String {
    return tweakLine(t.tweaks)
}

func tweakSummary(_ t: TripDraft) -> String {
    return tweakLine(t.tweaks)
}

/// 整趟的純文字版，給 AI 看，也用來傳給旅伴
/// now 有給時（旅途中），過去的時段和拔起來的站會標出來，給 AI 看
func planText(_ t: Trip, _ withIds: Bool = false, _ fmtDate: ((Int) -> String)? = nil, _ now: TripNow? = nil) -> String {
    var s: String = ""
    for d in stride(from: 1, through: t.days, by: 1) {
        var head: String = "第 \(d) 天"
        if let fmt = fmtDate { head += " " + fmt(d) }
        if let n = now, n.day == d { head += "（今天）" }
        s += head + "\n"
        for p in PARTS {
            let found: Slot? = t.slots.first { (x: Slot) -> Bool in x.day == d && x.part == p }
            guard let sl = found else { continue }
            let partName: String = PART[need: p]
            if sl.off == true {
                s += "  \(partName)：在路上\n"
                continue
            }
            var items: [String] = []
            for i in sl.items {
                if withIds {
                    let size: String = isBig(i) ? "主要景點" : "小地方"
                    let pulled: String = i.status == .pulled ? ",去過了" : ""
                    let shut: String = closedTag(t, i.id)
                    let at: String = i.clock.map { (c: String) -> String in "," + c } ?? ""
                    items.append("[\(i.id)] \(i.n)(\(size),\(CAT[need: i.c]),\(areaOf(i))\(at)\(shut)\(pulled))")
                } else {
                    items.append(i.n + (i.clock.map { (c: String) -> String in " " + c } ?? "") + (needsBook(i) ? "（要先訂）" : ""))
                }
            }
            var line: String = items.joined(separator: "、")
            if line.isEmpty { line = busyAt(t.busy, d, p) ? "沒空" : (sl.restKept ? "留白" : "空的") }
            if withIds && sl.restKept { line += "；留白" }
            if slotPast(now, d, p) { line += "；已經過了" }
            s += "  \(partName)：\(line)\n"
        }
    }
    return s
}
