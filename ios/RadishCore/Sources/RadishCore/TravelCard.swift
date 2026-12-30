// 旅行牌：第一趟之前問的五題加一句（.vibe/每個城市拉齊-施工規格.md 第 0 節）。
// 答案寫進平常的我（Settings）。跟誰去那一題決定寫進四套裡的哪一套，其他三套不動。
// 這裡也管「哪幾項是使用者自己答過的」（Settings.told）：沒答過的值還是拿來排，但送給 AI 時不能講成他的習慣。
// 畫面在 Radish/TravelCard/，第一趟之前要不要自動開看 needsTravelCard。純函式，不碰畫面。
import Foundation

/* ---------- 哪幾項是他答過的 ---------- */

/// 平常的我的每一項。存進 Settings.told 的是這裡的字，改了舊存檔會認不出來
enum ToldKey: String, CaseIterable, Sendable {
    case stay, base, food, allergy, avoid, meh, walk, body, queue, mealMax, budget, play, purposes, tags, wish, pace
    case wake, move
}

/// 兩份平常的我差在哪幾項。從行程學到的、tuned、told、牌的名字（cardName）不算
func toldDiff(_ a: Settings, _ b: Settings) -> Set<ToldKey> {
    var out: Set<ToldKey> = []
    if a.stay != b.stay { out.insert(.stay) }
    if a.base != b.base { out.insert(.base) }
    if a.food != b.food { out.insert(.food) }
    if a.allergy != b.allergy { out.insert(.allergy) }
    if a.avoid != b.avoid { out.insert(.avoid) }
    if a.meh != b.meh { out.insert(.meh) }
    if a.walk != b.walk { out.insert(.walk) }
    if a.body != b.body { out.insert(.body) }
    if a.queue != b.queue { out.insert(.queue) }
    if a.mealMax != b.mealMax { out.insert(.mealMax) }
    if a.budget != b.budget { out.insert(.budget) }
    if a.play != b.play { out.insert(.play) }
    if a.purposes != b.purposes { out.insert(.purposes) }
    if a.tags != b.tags { out.insert(.tags) }
    if a.wish != b.wish { out.insert(.wish) }
    if a.pace != b.pace { out.insert(.pace) }
    if a.wake != b.wake { out.insert(.wake) }
    if a.move != b.move { out.insert(.move) }
    return out
}

/// 他答過哪幾項。舊存檔沒記（told 是 nil），分不出跟預設一樣的是他選的還是沒動過，
/// 保守做法：只有跟預設不同的才算他答過
func toldOf(_ st: Settings) -> Set<ToldKey> {
    guard let list = st.told else { return toldDiff(st, defaultSettings()) }
    return Set<ToldKey>(list.compactMap { (x: String) -> ToldKey? in ToldKey(rawValue: x) })
}

/// 記下這幾項是他答的。was 是改之前的那一份：舊存檔第一次記的時候，原本就跟預設不同的一起記，不會因為開始記就掉了
func tell(_ st: inout Settings, _ keys: Set<ToldKey>, was: Settings) {
    let all: Set<ToldKey> = toldOf(was).union(keys)
    st.told = all.map { (k: ToldKey) -> String in k.rawValue }.sorted()
}

/// 改完平常的我叫一次：改到的那幾項算他答過。also 是他點了、但值剛好跟原本一樣的（例：點了本來就選著的那一個）
func noteTold(_ st: inout Settings, was: Settings, also: Set<ToldKey> = []) {
    tell(&st, toldDiff(was, st).union(also), was: was)
}

/* ---------- 牌上的東西 ---------- */

/// 五題，照問的順序
enum TravelQ: String, CaseIterable, Codable, Sendable {
    case who, why, food, stay, pace
}

/// 最後一頁可以點的幾個
enum TravelTag: String, CaseIterable, Codable, Sendable {
    case noBeef, noSpicy, seafood, lessWalk, lateWake
    // 2026-12-29 加的。懷孕只算下一趟（AppState.nextTweaks），不寫進平常的我
    case wheelchair, pregnant
}

func travelTagText(_ k: TravelTag) -> String {
    switch k {
    case .noBeef: return "不吃牛"
    case .noSpicy: return "不吃辣"
    case .seafood: return "海鮮過敏"
    case .lessWalk: return "不想走太多路"
    case .lateWake: return "早上爬不起來"
    case .wheelchair: return "坐輪椅"
    case .pregnant: return "這趟有人懷孕"
    }
}

/// 牌上選的。nil 是那一題還沒答
struct TravelPicks: Codable, Hashable, Sendable {
    var who: TripKind?
    var why: Purpose?
    var food: FoodKind?
    var stay: StayKind?
    var pace: Pace?
    var tags: Set<TravelTag> = []
    var said: String = ""
    /// 他自己取的牌名。nil 是用自動組的那個
    var name: String? = nil
    /// 過敏的，記 ALLERGENS 的名字。三種海鮮都有的寫在 tags 的 seafood，不寫這裡。
    /// nil 是這次沒動過過敏，存的時候一種都不拿掉；點掉到一種不剩是空的陣列。2026-12-29 加的，做到一半的舊檔沒有
    var allergy: [String]? = nil

    /// 五題都答了
    var done: Bool {
        return who != nil && why != nil && food != nil && stay != nil && pace != nil
    }
}

/// 自己打的那一句最多幾個字。平常的我的「其他想做的」是同一格，上限也用這個
let TRAVEL_SAID_MAX: Int = 200

/// 牌名最多幾個字。一個表情符號算一個字
let TRAVEL_NAME_MAX: Int = 12

/// 牌名存之前整理：換行變空白、去頭尾空白、截到上限。空的是 nil，就是用自動組的
func cleanCardName(_ raw: String) -> String? {
    let text: String = oneLine(raw).trimmingCharacters(in: .whitespacesAndNewlines)
    // 截斷的地方剛好是空白的話，尾巴再去一次
    let cut: String = String(text.prefix(TRAVEL_NAME_MAX)).trimmingCharacters(in: .whitespacesAndNewlines)
    return cut.isEmpty ? nil : cut
}

/// 牌上選一種吃的，平常的我四種各多常吃
private let TRAVEL_FOOD: [FoodKind: [FoodKind: Int]] = [
    .street: [.street: 3, .local: 2, .famous: 0, .fine: 0],
    .local: [.street: 1, .local: 3, .famous: 1, .fine: 0],
    .famous: [.street: 1, .local: 2, .famous: 3, .fine: 1],
    .fine: [.street: 1, .local: 2, .famous: 1, .fine: 3],
]

private let NO_BEEF: String = "牛肉"
private let NO_SPICY: String = "辣"
/// 「海鮮過敏」是哪幾種過敏原（ALLERGENS 的名字）。他沒分是哪一種，三種都記，寧可多避
private let SEAFOOD: [String] = ["蝦蟹", "貝類", "魚"]
/// 最後一頁除了海鮮過敏，直接點得到的幾種。其他的在「平常的我」，或打在那一句裡
private let TRAVEL_ALLERGY: [String] = ["花生", "堅果", "蛋", "牛奶", "小麥"]

/// 最後一頁要畫哪幾顆過敏：常見的幾種，加上已經記著的
func travelAllergyChips(_ p: TravelPicks) -> [String] {
    let sea: Bool = p.tags.contains(.seafood)
    let on: [String] = (p.allergy ?? []).filter { (x: String) -> Bool in !(sea && SEAFOOD.contains(x)) }
    return TRAVEL_ALLERGY + on.filter { (x: String) -> Bool in !TRAVEL_ALLERGY.contains(x) }
}

/// 這一種在牌上算記著了嗎。海鮮過敏點了，蝦蟹、貝類、魚就都算
func travelAllergyOn(_ p: TravelPicks, _ name: String) -> Bool {
    if p.tags.contains(.seafood) && SEAFOOD.contains(name) { return true }
    return (p.allergy ?? []).contains(name)
}

/// 點一下一種過敏：沒記的記上，記著的拿掉
func toggleTravelAllergy(_ p: inout TravelPicks, _ name: String) {
    var list: [String] = p.allergy ?? []
    if let i = list.firstIndex(of: name) {
        list.remove(at: i)
    } else {
        list.append(name)
    }
    p.allergy = list
}

/// 那一句改了：新認出來的過敏直接記上，回記了哪幾種；字刪掉了、之前是照那句記的（heard）就一起拿掉。
/// 早就點著的、他自己點掉的不碰
func hearTravelAllergy(_ p: inout TravelPicks, was: String, now: String, heard: [String]) -> [String] {
    let old: [String] = allergyWords(in: was)
    let new: [String] = allergyWords(in: now)
    var left: [String] = heard.filter { (x: String) -> Bool in new.contains(x) && travelAllergyOn(p, x) }
    var list: [String] = p.allergy ?? []
    for x in heard where !new.contains(x) { list.removeAll { (y: String) -> Bool in y == x } }
    for x in new where !old.contains(x) && !travelAllergyOn(p, x) {
        list.append(x)
        left.append(x)
    }
    if list != (p.allergy ?? []) { p.allergy = list }
    return left
}

/// 四種裡最常吃的那一種
private func topFood(_ st: Settings) -> FoodKind? {
    var top: FoodKind? = nil
    var best: Int = 0
    for k in FoodKind.allCases {
        let v: Int = st.food[k] ?? 0
        if v > best {
            top = k
            best = v
        }
    }
    return top
}

private func travelTags(_ st: Settings) -> Set<TravelTag> {
    var out: Set<TravelTag> = []
    if st.avoid.contains(NO_BEEF) { out.insert(.noBeef) }
    if st.avoid.contains(NO_SPICY) { out.insert(.noSpicy) }
    if SEAFOOD.allSatisfy({ (x: String) -> Bool in st.allergy.contains(x) }) { out.insert(.seafood) }
    if st.walk == .less { out.insert(.lessWalk) }
    if st.wake == .late { out.insert(.lateWake) }
    if st.body.contains(.wheelchair) { out.insert(.wheelchair) }
    return out
}

/// 從平常的我變成牌上選的，只帶他答過的，預設值不算。kind 是他說過平常跟誰去才給（kindSaid）。
/// 「旅行回來想怎樣」可以好幾個，牌上只放第一個
func travelPicks(from st: Settings, kind: TripKind?) -> TravelPicks {
    let told: Set<ToldKey> = toldOf(st)
    var out: TravelPicks = TravelPicks()
    out.who = kind
    if told.contains(.purposes) { out.why = st.purposes.first }
    if told.contains(.food) { out.food = topFood(st) }
    if told.contains(.stay) { out.stay = st.stay }
    if told.contains(.pace) { out.pace = st.pace }
    out.tags = travelTags(st)
    let sea: Bool = out.tags.contains(.seafood)
    let allergy: [String] = st.allergy.filter { (x: String) -> Bool in !(sea && SEAFOOD.contains(x)) }
    out.allergy = allergy.isEmpty ? nil : allergy
    out.said = st.wish
    out.name = st.cardName
    return out
}

/// 他自己選過平常跟誰去嗎。沒記的舊存檔：換過種類、或有別套的，一定是自己選過
func kindSaid(_ d: AppState) -> Bool {
    return d.kindTold == true || d.kind != .solo || !d.kindSettings.isEmpty
}

/// 現在這一套平常的我，變成牌上選的
func travelPicks(_ d: AppState) -> TravelPicks {
    var out: TravelPicks = travelPicks(from: d.settings, kind: kindSaid(d) ? d.kind : nil)
    if (d.nextTweaks ?? []).contains(.pregnant) { out.tags.insert(.pregnant) }
    return out
}

/// 把牌上選的寫進一套平常的我。shown 是牌打開時的樣子。
/// - 跟這一套現在的值一樣的題目不動，所以四種各多常吃、好幾個「想怎樣」不會被牌壓成一個；重新點過的照樣算答過
/// - 不吃的、過敏的只加不刪。打開時就點著、被他取消的那一個才拿掉
/// - 那一句他改過才蓋過去；沒改過，而這一套自己有寫的，留這一套的
func applyTravelPicks(_ p: TravelPicks, to st: inout Settings, shown: TravelPicks = TravelPicks()) {
    let was: Settings = st
    let now: TravelPicks = travelPicks(from: st, kind: nil)
    var also: Set<ToldKey> = []
    if let v = p.why {
        if now.why != v { st.purposes = [v] }
        also.insert(.purposes)
    }
    if let v = p.food {
        if now.food != v, let mix = TRAVEL_FOOD[v] { st.food = mix }
        also.insert(.food)
    }
    if let v = p.stay {
        st.stay = v
        also.insert(.stay)
    }
    if let v = p.pace {
        st.pace = v
        also.insert(.pace)
    }
    for k in TravelTag.allCases where p.tags.contains(k) { addTag(&st, k) }
    let off: Set<TravelTag> = shown.tags.subtracting(p.tags)
    for k in TravelTag.allCases where off.contains(k) { dropTag(&st, k) }
    if let list = p.allergy {
        let sea: Bool = p.tags.contains(.seafood)
        for x in shown.allergy ?? [] where !list.contains(x) && !(sea && SEAFOOD.contains(x)) {
            st.allergy.removeAll { (y: String) -> Bool in y == x }
        }
        for x in list where !st.allergy.contains(x) { st.allergy.append(x) }
    }
    let said: String = String(p.said.trimmingCharacters(in: .whitespacesAndNewlines).prefix(TRAVEL_SAID_MAX))
    if p.said != shown.said || st.wish.isEmpty { st.wish = said }
    var keys: Set<ToldKey> = toldDiff(was, st).union(also)
    // 取消「不想走太多路」「早上爬不起來」只是收回那句話，不是說他要普通，所以回到沒答過
    var gone: Set<ToldKey> = []
    if off.contains(.lessWalk) { gone.insert(.walk) }
    if off.contains(.lateWake) { gone.insert(.wake) }
    keys.subtract(gone)
    if keys.isEmpty && gone.isEmpty { return }
    tell(&st, keys, was: was)
    st.told = (st.told ?? []).filter { (x: String) -> Bool in
        guard let k = ToldKey(rawValue: x) else { return true }
        return !gone.contains(k)
    }
    st.tuned = true
}

private func addTag(_ st: inout Settings, _ k: TravelTag) {
    switch k {
    case .noBeef: avoidFood(&st, NO_BEEF)
    case .noSpicy: avoidFood(&st, NO_SPICY)
    case .seafood:
        for x in SEAFOOD where !st.allergy.contains(x) { st.allergy.append(x) }
    case .lessWalk: st.walk = .less
    case .lateWake: st.wake = .late
    case .wheelchair:
        if !st.body.contains(.wheelchair) { st.body.append(.wheelchair) }
    case .pregnant: break  // 只算下一趟，putTravelCard 記
    }
}

/// 同一樣不會又是不愛、又是絕對不吃（跟「過敏和不吃的」那張一樣）
private func avoidFood(_ st: inout Settings, _ name: String) {
    if !st.avoid.contains(name) { st.avoid.append(name) }
    st.meh.removeAll { (x: String) -> Bool in x == name }
}

private func dropTag(_ st: inout Settings, _ k: TravelTag) {
    switch k {
    case .noBeef: st.avoid.removeAll { (x: String) -> Bool in x == NO_BEEF }
    case .noSpicy: st.avoid.removeAll { (x: String) -> Bool in x == NO_SPICY }
    case .seafood: st.allergy.removeAll { (x: String) -> Bool in SEAFOOD.contains(x) }
    case .lessWalk: st.walk = .normal
    case .lateWake: st.wake = .normal
    case .wheelchair: st.body.removeAll { (x: BodyLimit) -> Bool in x == .wheelchair }
    case .pregnant: break
    }
}

/* ---------- 整個 app 的狀態 ---------- */

/// 第一趟之前要不要先問。已經有行程、去過哪裡、設過平常的我、問過（做完或跳過）的都不問
func needsTravelCard(_ d: AppState) -> Bool {
    if d.travelAsked == true { return false }
    if d.trip != nil || !d.shelf.isEmpty || !d.baskets.isEmpty { return false }
    let sets: [Settings] = [d.settings] + Array(d.kindSettings.values)
    return sets.allSatisfy { (st: Settings) -> Bool in !st.tuned && toldOf(st).isEmpty }
}

/// 牌打開時放什麼：做到一半的接著做，沒有就是現在這一套
func travelOpening(_ d: AppState) -> TravelPicks {
    let now: TravelPicks = travelPicks(d)
    guard var half = d.travelHalf else { return now }
    // 做到一半離開之後，可能又去平常的我加了過敏、不吃的或寫了一句。那些要一起點著，不然存的時候會被當成他取消了
    half.tags.formUnion(now.tags)
    if let more = now.allergy {
        let had: [String] = half.allergy ?? []
        half.allergy = had + more.filter { (x: String) -> Bool in !had.contains(x) }
    }
    if half.said.isEmpty { half.said = now.said }
    return half
}

/// 四套各自取的牌名。沒取的不在裡面
func travelNames(_ d: AppState) -> [TripKind: String] {
    var out: [TripKind: String] = [:]
    for k in TripKind.allCases {
        if let name = settingsOf(d, k)?.cardName { out[k] = name }
    }
    return out
}

/// 換了「跟誰去」之後牌名放什麼。這次自己改過的留著；沒改過的，那一套有自己的名字就換成它的，
/// 回到打開時那一套就回到它原本的樣子，都不是就留著現在的。
/// loaded 是上一次自動放上去的名字，跟 name 一樣就是這次沒改過。opened 是牌打開時是哪一套
func travelNameAfter(
    _ name: String?, loaded: String?, who: TripKind, opened: TripKind?, names: [TripKind: String]
) -> String? {
    if name != loaded { return name }
    if let own = names[who] { return own }
    return who == opened ? nil : name
}

/// 只改了牌名，五題、標籤、那一句都沒動
func travelRenamed(_ p: TravelPicks, shown: TravelPicks) -> Bool {
    var same: TravelPicks = p
    same.name = shown.name
    return shown.done && same == shown && p.name != shown.name
}

/// 做好的牌改到一半按了先離開：改掉的答案不要了，但取好的名字要存。回只改名字的那一份，沒改名是 nil。
/// 換過跟誰去的不存，那時牌上的名字可能是別套的
func travelNameOnly(_ half: TravelPicks?, shown: TravelPicks) -> TravelPicks? {
    guard let half, shown.done, half.who == shown.who, half.name != shown.name else { return nil }
    var out: TravelPicks = shown
    out.name = half.name
    return out
}

/// 按了「用這張開一趟」：先換到跟誰去的那一套，再把答案寫進去。shown 是牌打開時、照平常的我算的樣子（travelPicks），
/// 不是做到一半的那一份：取消了哪個標籤要跟存著的比
func putTravelCard(_ d: inout AppState, _ p: TravelPicks, shown: TravelPicks) {
    d.travelAsked = true
    d.travelHalf = nil
    let name: String? = cleanCardName(p.name ?? "")
    if travelRenamed(p, shown: shown) {
        // 只改名字：偏好、答過哪幾項、這趟要不要重排都不碰
        d.settings.cardName = name
        return
    }
    if let k = p.who {
        _ = switchKind(&d, k)
        d.kindTold = true
    }
    d.nextTweaks = p.tags.contains(.pregnant) ? [.pregnant] : nil
    let was: Settings = d.settings
    applyTravelPicks(p, to: &d.settings, shown: shown)
    d.settings.cardName = name
    if d.trip != nil && !toldDiff(was, d.settings).isEmpty { d.settingsDirty = true }
}

/// 開好新的一趟：旅行牌上只算這一趟的（懷孕）搬過來，之後的下一趟就沒有了
func takeNextTweaks(_ d: inout AppState, _ t: inout Trip) {
    guard let next = d.nextTweaks, !next.isEmpty else { return }
    var list: [Tweak] = t.tweaks ?? []
    for k in next where !list.contains(k) { list.append(k) }
    t.tweaks = list
    t.planTweaks = list
    d.nextTweaks = nil
}

/* ---------- 復原 ---------- */

/// 改旅行牌那一步，改之前和改之後的平常的我。留在復原紀錄裡（UndoSnap.travel）
struct TravelWas: Codable, Sendable {
    var before: AppState
    var after: AppState
}

/// 退回改牌之前。改「平常的我」的其他地方不留復原，所以之後又改過的那幾項留著，只退還是牌寫的那幾項。
/// 回 true 是之後平常的我都沒再動過、整個退乾淨
@discardableResult
func undoTravel(_ d: inout AppState, _ x: TravelWas) -> Bool {
    if d.nextTweaks == x.after.nextTweaks { d.nextTweaks = x.before.nextTweaks }
    let to: TripKind = x.after.kind
    guard let now = settingsOf(d, to) else { return false }
    let old: Settings? = settingsOf(x.before, to)
    // 那一種本來沒有自己的一套，是從那時的那一套抄的
    let from: Settings = old ?? copiedSettings(x.before)
    let after: Settings = x.after.settings
    let clean: Bool = toldDiff(now, after).isEmpty && now.told == after.told && now.cardName == after.cardName
    let back: Settings = clean ? sameLearned(from, now) : rollBack(now, after, from)
    let here: Bool = d.kind == to
    if here && x.before.kind != to {
        // 牌換過哪一套，換回去。別套沒有被牌動過，照現在的
        _ = switchKind(&d, x.before.kind)
        d.kindTold = x.before.kindTold
    }
    if d.kind == to {
        d.settings = back
        if here { d.kindTold = x.before.kindTold }
    } else {
        d.kindSettings[to] = old == nil && clean ? nil : back
    }
    // 過敏和絕對不吃的四種共用：牌加的、拿掉的，不管現在看哪一套都要退
    d.settings = sharingEats(d.settings, back)
    return clean && here
}

private func sameLearned(_ st: Settings, _ now: Settings) -> Settings {
    var out: Settings = st
    out.learned = now.learned
    return out
}

/// 清單一樣一樣退：牌加的拿掉、牌拿掉的放回來，之後他自己加的、刪的照他的
private func backList(_ now: [String], _ after: [String], _ from: [String]) -> [String] {
    if now == after { return from }
    var out: [String] = now.filter { (x: String) -> Bool in from.contains(x) || !after.contains(x) }
    for x in from where !after.contains(x) && !out.contains(x) { out.append(x) }
    return out
}

/// 一項一項退：現在還是 after 那個值的退成 from，之後改過的留著
private func rollBack(_ now: Settings, _ after: Settings, _ from: Settings) -> Settings {
    let changed: Set<ToldKey> = toldDiff(now, after)
    var out: Settings = now
    if !changed.contains(.stay) { out.stay = from.stay }
    if !changed.contains(.food) { out.food = from.food }
    out.allergy = backList(now.allergy, after.allergy, from.allergy)
    out.avoid = backList(now.avoid, after.avoid, from.avoid)
    if !changed.contains(.meh) { out.meh = from.meh }
    if !changed.contains(.walk) { out.walk = from.walk }
    if !changed.contains(.body) { out.body = from.body }
    if !changed.contains(.purposes) { out.purposes = from.purposes }
    if !changed.contains(.wish) { out.wish = from.wish }
    if !changed.contains(.pace) { out.pace = from.pace }
    if !changed.contains(.wake) { out.wake = from.wake }
    if now.cardName == after.cardName { out.cardName = from.cardName }
    // 牌之後他又答過的：值改了的，和 after 還沒記、現在記了的
    let later: Set<ToldKey> = changed.union(toldOf(now).subtracting(toldOf(after)))
    tell(&out, later, was: from)
    out.tuned = true
    return out
}

/* ---------- 字 ---------- */

func travelWord(_ k: TripKind) -> String {
    switch k {
    case .solo: return "一個人"
    case .couple: return "兩個人"
    case .family: return "帶小孩"
    case .friends: return "跟朋友"
    }
}

/// 小牌旁邊那兩行：上面是跟誰、想做什麼，下面是其他的。只寫他答過的，一樣都沒有是 nil。
/// 自己取了名字的，上面換成那個名字，跟誰、想做什麼移到下面那行的最前面。
/// 五題沒有全答（TravelPicks.done）就講還沒做完；最後一頁的標籤和那一句可以不填，不算沒做完
func travelLines(_ p: TravelPicks) -> (head: String, more: String)? {
    var head: [String] = []
    if let v = p.who { head.append(travelWord(v)) }
    if let v = p.why { head.append(PURPOSE[need: v]) }
    var more: [String] = []
    if let v = p.food { more.append("愛吃" + FOOD[need: v].name) }
    if let v = p.stay { more.append("住宿" + STAY[need: v].name) }
    if let v = p.pace { more.append("步調" + PACE_TEXT[need: v].name) }
    more += TravelTag.allCases.filter { (k: TravelTag) -> Bool in p.tags.contains(k) }
        .map { (k: TravelTag) -> String in travelTagText(k) }
    if let list = p.allergy, !list.isEmpty { more.append(allergyList(list) + "過敏") }
    let said: String = oneLine(p.said)
    if !said.isEmpty { more.append(said) }
    if head.isEmpty && more.isEmpty { return nil }
    let rest: String = more.joined(separator: "、")
    if p.done {
        let auto: String = head.joined(separator: "・")
        guard let name = p.name else { return (head: auto, more: rest) }
        return (head: name, more: auto + "、" + rest)
    }
    let undone: String = "旅行牌還沒做完"
    if head.isEmpty { return (head: undone, more: rest) }
    let next: String = rest.isEmpty ? "，點這裡接著選。" : "。" + rest
    return (head: head.joined(separator: "・"), more: undone + next)
}

/* ---------- 排好之後，為什麼排這幾站 ---------- */

/// AI 排的那一版，每一站它說為什麼。沒說的（手機補的「AI 提的…」）、自己加的不列；不是 AI 排的是空的
func wholeWhyLines(_ t: Trip) -> [String] {
    guard t.planNotes != nil else { return [] }
    var out: [String] = []
    for x in allItems(t) {
        let why: String = oneLine(x.it.why)
        if x.it.mine == true || why.isEmpty { continue }
        if why.hasPrefix("AI 提的") || why == WHOLE_PACK_WHY { continue }
        out.append("\(x.it.n)：\(why)")
    }
    return out
}
