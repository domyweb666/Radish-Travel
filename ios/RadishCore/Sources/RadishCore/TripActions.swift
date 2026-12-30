// 對整趟做的事：收起來、先放一邊去排另一趟、切回來、變成一段可以傳給旅伴的文字。
// 都是直接改傳進來那份狀態的純函式，由 store 呼叫。照 mobile/src/domain/tripActions.ts 搬。
import Foundation

func tripTitle(_ t: Trip) -> String {
    let name: String = (t.name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    return name.isEmpty ? "\(t.cityNow.name) \(t.days) 天" : name
}

/// 這趟去過的站，照行程順序。收起來和做地圖網頁都用這一份
func visitedOf(_ t: Trip) -> [BasketItem] {
    var out: [BasketItem] = []
    for x in allItems(t) {
        let it: Stop = x.it
        if it.status != .pulled { continue }
        out.append(
            BasketItem(
                id: it.id,
                n: it.n,
                s: it.s,
                c: it.c,
                ic: it.ic,
                say: it.say,
                kr: it.kr.isEmpty ? nil : it.kr,
                lat: it.lat,
                lng: it.lng,
                day: x.s.day,
                photos: it.photos,
                memo: it.memo,
                clock: it.clock,
                bookAt: it.bookAt
            ))
    }
    return out
}

/// 檢查表每一條的代號
private let CHECK_IDS: Set<String> = Set(CHECKLIST.map { (r: CheckItem) -> String in r.id })

/// 跟著一趟走的勾：要先訂的站（b_ 開頭），和檢查表的每一條（2026-12-21 起）。
/// 上一趟買過網卡、換過錢，不能說這一趟也辦好了。認不得的鍵換趟不動。
/// 舊存檔的檢查表勾不分趟，放在 AppState.checks，就當成現在這趟的
func checkFollowsTrip(_ key: String) -> Bool {
    return key.hasPrefix("b_") || key.hasPrefix("x_") || CHECK_IDS.contains(key)
}

private func tripChecks(_ checks: [String: Bool]) -> [String: Bool] {
    var out: [String: Bool] = [:]
    for (k, v) in checks where checkFollowsTrip(k) { out[k] = v }
    return out
}

private func otherChecks(_ checks: [String: Bool]) -> [String: Bool] {
    var out: [String: Bool] = [:]
    for (k, v) in checks where !checkFollowsTrip(k) { out[k] = v }
    return out
}

/// 舊存檔、沒有現在這趟：外面的檢查表勾不知道是哪一趟的，第一個開起來的那一趟接手，不能默默清掉。
/// 要先訂的站不接：在舊版就已經跟著一趟走，留在外面的一定是別趟的。
/// 電子入境卡也不接：每次入境都要重填，不知道是哪一趟的勾不能算這一趟填過了
private func orphanChecks(_ d: AppState) -> [String: Bool] {
    guard d.trip == nil, d.checksOf == nil else { return [:] }
    return tripChecks(d.checks).filter { (x: (key: String, value: Bool)) -> Bool in
        return !x.key.hasPrefix("b_") && x.key != CARD_ID
    }
}

/// 這趟每一站哪天去：「訂好了」存勾的鍵（b_p6）對日期，不用先訂的站也在裡面。同一站排了兩次記前面那一次。
/// 「回去改條件」時先記下來（StartDraft.fromVisits），再排的時候交給 giveChecks 比
func bookVisits(_ trip: Trip) -> [String: String] {
    var out: [String: String] = [:]
    for x in allItems(trip) {
        let key: String = bookKey(x.it.id)
        if out[key] == nil { out[key] = addDays(trip.start, x.s.day - 1) }
    }
    return out
}

/// 開一趟：決定這一趟一開始有哪些勾。要在 d.trip 換成 trip 之前叫。
/// from 是「回去改條件」原本那一趟的代號（StartDraft.from）：外面留著的就是那一趟的勾時，對使用者是同一趟，
/// 檢查表全部帶過來。要先訂的只帶新的一版還有、而且去的日期沒變的站：票和訂位是綁日期的，
/// 換了一天去就要重訂。visits 是原本那一趟每一站哪天去（bookVisits），沒給就一站都不帶。
/// 真的開新的一趟是空的（舊存檔沒有主人的勾例外，orphanChecks）
func giveChecks(_ d: inout AppState, to trip: Trip, from: String?, visits: [String: String] = [:]) {
    var out: [String: Bool] = otherChecks(d.checks)
    if d.trip == nil, let from, d.checksOf == from {
        let next: [String: String] = bookVisits(trip)
        for (k, v) in tripChecks(d.checks) {
            if k.hasPrefix("b_") {
                guard let was = visits[k], let now = next[k], was == now else { continue }
            }
            out[k] = v
        }
    } else {
        for (k, v) in orphanChecks(d) { out[k] = v }
    }
    d.checks = out
    d.checksOf = nil
}

private func clearCurrent(_ d: inout AppState, _ keepChecks: Bool = false) {
    // 勾留著的話，記下是哪一趟的。舊檔的趟可能還沒有代號，記空字串，不會被當成沒有主人
    d.checksOf = keepChecks ? (d.trip?.id ?? "") : nil
    d.trip = nil
    d.chat = []
    d.debugDay = nil
    d.settingsDirty = false
    if !keepChecks {
        let rest: [String: Bool] = otherChecks(d.checks)
        d.checks = rest
    }
}

/// 收進去過的旅行的那一份整趟。去過的站的那一句和照片已經在 items 裡，這裡拿掉，
/// 之後在去過的那一趟改那一句、拿掉照片，才不會還留著一份舊的
private func keptTrip(_ t: Trip) -> Trip {
    var out: Trip = t
    for i in out.slots.indices {
        for j in out.slots[i].items.indices where out.slots[i].items[j].status == .pulled {
            out.slots[i].items[j].say = nil
            out.slots[i].items[j].photos = nil
        }
    }
    return out
}

/// 把這趟收起來。有去過的站：收進「去過的旅行」，花費、匯率、沒去的站、對話一起留著。
/// 一站都沒去過：整趟放到「其他排好的」，什麼都不會不見，只是不再提醒訂位
@discardableResult
func archiveTrip(_ d: inout AppState) -> String? {
    guard let trip = d.trip else { return nil }
    let items: [BasketItem] = visitedOf(trip)
    if items.isEmpty {
        shelveCurrent(&d)
        if !d.shelf.isEmpty {
            d.shelf[0].shut = true
        }
        return "這趟收起來了，在「我」的我的旅行裡。"
    }
    var basket: Basket = Basket(
        id: newId("b"),
        title: "\(tripTitle(trip))・\(fmtDay(trip.start))出發",
        cover: trip.cover,
        items: items,
        start: trip.start,
        days: trip.days
    )
    basket.trip = keptTrip(trip)
    basket.chat = d.chat.isEmpty ? nil : d.chat
    d.baskets.insert(basket, at: 0)
    // 勾選先不動；排下一趟時才清
    clearCurrent(&d, true)
    return "這趟收進「我」的去過的地方了，去過的 \(items.count) 站、花費、沒去的站都在裡面。"
}

/// 把「其他排好的」裡的一趟收起來，不用先切過去（我的旅行那一頁每列的「收起來」）。跟 archiveTrip 同一套：
/// 有去過的站：收進「去過的旅行」，花費、匯率、沒去的站、對話一起留著。
/// 一站都沒去過：留在其他排好的，標成收起來了，不再提醒訂位；點它打開就又算在排。
/// 找不到那一趟、已經收起來的回 nil，什麼都不動。現在這趟不受影響
@discardableResult
func archiveShelved(_ d: inout AppState, _ id: String) -> String? {
    let found: Int? = d.shelf.firstIndex { (x: Shelved) -> Bool in x.id == id }
    guard let i = found else { return nil }
    let x: Shelved = d.shelf[i]
    let name: String = tripTitle(x.trip)
    let items: [BasketItem] = visitedOf(x.trip)
    if items.isEmpty {
        if x.shut == true { return nil }
        d.shelf[i].shut = true
        return "「\(name)」收起來了，在「我」的我的旅行裡。"
    }
    var basket: Basket = Basket(
        id: newId("b"),
        title: "\(name)・\(fmtDay(x.trip.start))出發",
        cover: x.trip.cover,
        items: items,
        start: x.trip.start,
        days: x.trip.days
    )
    basket.trip = keptTrip(x.trip)
    basket.chat = x.chat.isEmpty ? nil : x.chat
    d.baskets.insert(basket, at: 0)
    d.shelf.remove(at: i)
    return "「\(name)」收進「我」的去過的地方了，去過的 \(items.count) 站、花費、沒去的站都在裡面。"
}

/// 收進去過的旅行的那一趟裡，當時沒去的站，照行程順序。舊檔沒有留就是空的
func basketLeft(_ b: Basket) -> [Found] {
    guard let trip = b.trip else { return [] }
    return allItems(trip).filter { (x: Found) -> Bool in x.it.status != .pulled }
}

/// 排訂位提醒要看的那一份：按過「不排了，收起來」的那幾趟不提醒
func remindState(_ s: AppState) -> AppState {
    var out: AppState = s
    out.shelf = s.shelf.filter { (x: Shelved) -> Bool in x.shut != true }
    return out
}

/* ---------- 整趟重排 ---------- */

/// 有去過的站：整趟重排會把去過的紀錄洗掉，所以不重排
func tripVisited(_ t: Trip) -> Bool {
    return allItems(t).contains { (x: Found) -> Bool in x.it.status == .pulled }
}

/// 有去過的站、說要整趟重排時回的話（旅途中的那一句在 Chat.swift 的 NO_REGEN_ON_TRIP）
let NO_REGEN_VISITED: String = "這趟已經有去過的站，整趟重排會把去過的紀錄洗掉，所以沒有重排。想改哪一天，到「問 AI 旅程」說哪一段。"

/// 照現在的設定整趟重排。有去過的站就不動，回講清楚的那一句
func replanCurrent(_ d: inout AppState) -> String? {
    guard let old = d.trip else { return nil }
    if tripVisited(old) { return NO_REGEN_VISITED }
    // 照現在那一種旅行的平常的我排，這趟就算那一種
    var draft: TripDraft = draftOf(old)
    draft.kind = d.kind
    let next: Trip = replanTrip(old, draft, d.settings, visited: visitedOf(d.baskets), checks: d.checks)
    if !old.hasPack && sameSpots(old, next) { return ownRegenText(old) }
    let said: ReplanSaid = settleReplan(&d, old, next)
    d.settingsDirty = false
    return "照新的設定重排了。" + said.kept + said.lost
}

/// 這趟自己那一種旅行的平常的我：這趟是哪一種就拿那一套；舊檔沒記哪一種、或那一套找不到，才是現在這一套
func tripOwnSettings(_ d: AppState) -> Settings {
    guard let t = d.trip, let kind = t.kind else { return d.settings }
    return settingsOf(d, kind) ?? d.settings
}

/// 換一版最多試幾次。洗牌剛好洗出一模一樣的，就再洗；這麼多次都一樣，才講排不出別的
private let RESHUFFLE_TRIES: Int = 6

/// 試了 RESHUFFLE_TRIES 次都跟現在這一版一樣時講的那一句
let NO_OTHER_PLAN: String = "這個條件排不出別的版本。"

/// 剛排好那張卡的「換一版」：同樣的條件洗牌重排一版（replanTrip 的 shuffle）。可以復原。
/// 條件照這趟自己的（tripOwnSettings）：在「我」換去看別種旅行的那一套，這趟也不會照那一套重排。
/// 有去過的站就不動，回講清楚的那一句。洗不出別的版本，行程也不動。
/// 回的話講得出結果：拿掉幾站、換上幾站（跟確認那張同一套數法）；只有換時段的就講移了幾站
func reshuffleCurrent(_ d: inout AppState) -> String? {
    guard let old = d.trip else { return nil }
    if tripVisited(old) { return NO_REGEN_VISITED }
    let before: AppState = d
    let st: Settings = tripOwnSettings(d)
    let visited: [String: Int] = visitedOf(d.baskets)
    // 這趟就是現在這一種：新的一版已經照現在的平常的我排了，「設定改過、還沒套到這趟」不用再掛著。
    // 這趟是別種（在「我」換去看別套）的話，那個提醒照留
    if (old.kind ?? TripKind.solo) == d.kind {
        d.settingsDirty = false
    }
    for _ in 0..<RESHUFFLE_TRIES {
        let next: Trip = replanTrip(old, draftOf(old), st, true, visited: visited, checks: d.checks)
        let marks: [String: StopMark] = stopMarks(old, next)
        if marks.isEmpty { continue }
        let after: ReplanSaid = settleReplan(&d, old, next)
        let count: String = replanCountText(gone: replanGone(before, d).count, fresh: replanAdded(before, d).count)
        return (count.isEmpty ? "移了 \(marks.count) 站" : count) + "，條件一樣。" + after.lost
    }
    return NO_OTHER_PLAN
}

/// 整趟重排好、還沒換上去的一份。換一版有亂數：列給使用者看的、按確定換上去的都是 made 這一份，不再排一次
struct WholeReplan: Identifiable {
    let id: UUID = UUID()
    let from: AppState
    let made: AppState
    let said: String?
    /// 會從這趟拿掉的站（replanGone）。空的就不用先問
    let gone: [Found]
    /// 換上的站（replanAdded）
    let fresh: [Found]
    /// 換一版（reshuffleCurrent）是 true，照新的設定重排（replanCurrent）是 false
    let shuffled: Bool
}

/// 在複本上整趟重排，d 不動
func wholeReplan(_ d: AppState, shuffled: Bool) -> WholeReplan {
    var made: AppState = d
    let said: String? = shuffled ? reshuffleCurrent(&made) : replanCurrent(&made)
    return WholeReplan(
        from: d, made: made, said: said, gone: replanGone(d, made), fresh: replanAdded(d, made), shuffled: shuffled)
}

/// 列出來之後行程、下次再來、勾都沒變：那一份還能換上去
func wholeReplanStill(_ d: AppState, _ plan: WholeReplan) -> Bool {
    return d.trip == plan.from.trip && d.seeds == plan.from.seeds && d.checks == plan.from.checks
}

/// 把排好的那一份換上去，只換重排會動到的四樣
func putWholeReplan(_ d: inout AppState, _ plan: WholeReplan) {
    d.trip = plan.made.trip
    d.seeds = plan.made.seeds
    d.checks = plan.made.checks
    d.settingsDirty = plan.made.settingsDirty
}

/* ---------- 等 AI 回覆的時候換了一趟 ---------- */

/// 對話裡第 me 則是不是我說的那一句
func isSaid(_ chat: [ChatMsg], _ me: Int, _ said: String) -> Bool {
    guard me >= 0 && me < chat.count else { return false }
    return chat[me].r == .me && chat[me].t == said
}

/// 等回覆的時候換到別趟，改動沒套上去：對話裡記的那一行。wishPending 靠這一行認，字改了舊的存檔會認不出來
let AWAY_NOT_APPLIED: String = "等回覆的時候你換到別趟了，這次的改動沒有套上去。要的話再講一次。"

/// 這段對話最後一則是我說的、沒有人回（等回覆時 app 被結束、回的時候那一趟不在手上）：
/// 記成沒收到回覆，才有「再送一次」。只能在沒有句子在等回覆的時候叫。有補到回 true
@discardableResult
func markUnanswered(chat: inout [ChatMsg]) -> Bool {
    guard let last = chat.last, last.r == .me, last.failed == nil else { return false }
    chat[chat.count - 1].failed = ""
    return true
}

/// 現在這趟和其他排好的，每一段對話都補
@discardableResult
func markUnanswered(_ d: inout AppState) -> Bool {
    var hit: Bool = markUnanswered(chat: &d.chat)
    for i in d.shelf.indices {
        if markUnanswered(chat: &d.shelf[i].chat) { hit = true }
    }
    return hit
}

/// 送出那一句的那一趟現在放在一邊：回的話留在它的對話裡，改動不套。回那一趟的名字；找不到就回 nil、什麼都不動
@discardableResult
func leaveReply(
    _ d: inout AppState, _ tripId: String, _ me: Int, _ said: String, _ reply: ChatMsg, _ hadChanges: Bool
) -> String? {
    let found: Int? = d.shelf.firstIndex { (x: Shelved) -> Bool in x.trip.id == tripId }
    guard let i = found, isSaid(d.shelf[i].chat, me, said) else { return nil }
    d.shelf[i].chat.append(reply)
    if hadChanges {
        d.shelf[i].chat.append(ChatMsg(r: .sys, t: AWAY_NOT_APPLIED))
    }
    return tripTitle(d.shelf[i].trip)
}

/// 送出那一句的那一趟現在放在一邊：在它的對話裡記下沒收到回覆，切回去可以再送一次
func leaveFail(_ d: inout AppState, _ tripId: String, _ me: Int, _ said: String, _ code: String) {
    let found: Int? = d.shelf.firstIndex { (x: Shelved) -> Bool in x.trip.id == tripId }
    guard let i = found, isSaid(d.shelf[i].chat, me, said) else { return }
    d.shelf[i].chat[me].failed = code
}

/// 現在這趟先放到「其他排好的」，讓出位置排新的一趟。什麼都不會不見
func shelveCurrent(_ d: inout AppState) {
    guard let trip = d.trip else { return }
    let kept: Shelved = Shelved(
        id: newId("t"),
        trip: trip,
        chat: d.chat,
        checks: tripChecks(d.checks),
        debugDay: d.debugDay
    )
    d.shelf.insert(kept, at: 0)
    clearCurrent(&d)
}

/// 開新的一趟之前，把現在這趟讓出來。「我」、我的旅行、回來後的今日、這趟走完那張卡都走這裡（2026-12-30）。
/// done 是這趟已經走完（過了最後一天）：照收起來那一套（archiveTrip），有去過的站收進去過的地方，回提示條要講的字。
/// 還沒走完：原樣放到其他排好的，不講話（按之前已經問過了）。沒有這趟回 nil、什麼都不動
@discardableResult
func clearForNewTrip(_ d: inout AppState, done: Bool) -> String? {
    guard d.trip != nil else { return nil }
    if done { return archiveTrip(&d) }
    shelveCurrent(&d)
    return nil
}

/// 切到另一趟：現在這趟先放一邊，再把那一趟拿出來
@discardableResult
func openShelved(_ d: inout AppState, _ id: String) -> String? {
    let found: Int? = d.shelf.firstIndex { (x: Shelved) -> Bool in x.id == id }
    guard let i = found else { return nil }
    let x: Shelved = d.shelf.remove(at: i)
    let orphans: [String: Bool] = orphanChecks(d)
    shelveCurrent(&d)
    // 收起來、不要這一版之後，打的勾還留著（給復原用）。那是上一趟的，不能併進這一趟
    let rest: [String: Bool] = otherChecks(d.checks)
    d.checks = rest
    d.trip = x.trip
    d.chat = x.chat
    d.debugDay = x.debugDay
    var merged: [String: Bool] = d.checks
    for (k, v) in orphans { merged[k] = v }
    for (k, v) in x.checks { merged[k] = v }
    d.checks = merged
    d.checksOf = nil
    // 那一趟是哪一種旅行，平常的我就換成那一套：畫面上看的、重排、送給 AI 的都照它
    followKind(&d, x.trip.kind)
    return "切到「\(tripTitle(x.trip))・\(fmtDay(x.trip.start))出發」了。"
}

/// 「其他排好的」裡今天正在走的那一趟（今天落在它的日期內）：回它在架上的代號。
/// 點別趟來看之後忘了換回來，今日才不會一直停在那一趟（2026-12-30 客群模擬第三輪）。
/// 現在這趟自己就在日期內、沒有現在這趟（正在開新的一趟，不打斷）、收起來的趟，都不算，回 nil。
/// 兩趟以上都在日期內拿先出發的。幾點照 phaseNow：過了半夜到 4 點前還算前一天
func shelvedLive(_ d: AppState, today: String, hour: Int) -> String? {
    guard let cur = d.trip else { return nil }
    if case .trip = phaseNow(cur.start, cur.days, today, d.debugDay, hour: hour) { return nil }
    var found: Shelved? = nil
    for x in d.shelf where x.shut != true {
        guard case .trip = phaseNow(x.trip.start, x.trip.days, today, x.debugDay, hour: hour) else { continue }
        if let had = found, had.trip.start <= x.trip.start { continue }
        found = x
    }
    return found?.id
}

/// 換回今天正在走的那一趟（shelvedLive）：現在這趟原樣放到其他排好的，跟自己點那一列一樣，可以復原。
/// 沒有這種趟回 nil、什麼都不動
@discardableResult
func openLive(_ d: inout AppState, today: String, hour: Int) -> String? {
    guard let id = shelvedLive(d, today: today, hour: hour) else { return nil }
    guard let x = d.shelf.first(where: { (s: Shelved) -> Bool in s.id == id }) else { return nil }
    let name: String = tripTitle(x.trip)
    guard openShelved(&d, id) != nil else { return nil }
    return "今天在「\(name)」的日期裡，先換回這一趟了。"
}

/// 換到別趟之後，平常的我跟著換成那一趟的那一種。舊檔的行程沒記哪一種（nil）就不動。
/// 剛換過來的這趟本來就是那一種，不算「設定改過」
private func followKind(_ d: inout AppState, _ kind: TripKind?) {
    guard let k = kind, k != d.kind else { return }
    let dirty: Bool = d.settingsDirty
    switchKind(&d, k)
    if let t = d.trip, t.kind == k { d.settingsDirty = dirty }
}

/// 已經收起來的旅行裡的某一站。補一句、加照片時用。
/// 注意：Swift 拿到的是複製的一份，改了不會寫回去；要改請用 updateBasketItem
func basketItem(_ d: AppState, _ basketId: String, _ index: Int) -> BasketItem? {
    let found: Basket? = d.baskets.first { (b: Basket) -> Bool in b.id == basketId }
    guard let basket = found else { return nil }
    guard index >= 0 && index < basket.items.count else { return nil }
    return basket.items[index]
}

/// TS 是拿到 basketItem 回的那一站直接改。Swift 的 struct 是複製，所以多這一個：
/// 找到那一站、交給 change 改、寫回去，回改完的樣子。找不到就回 nil、什麼都不動
@discardableResult
func updateBasketItem(_ d: inout AppState, _ basketId: String, _ index: Int, _ change: (inout BasketItem) -> Void) -> BasketItem? {
    let found: Int? = d.baskets.firstIndex { (b: Basket) -> Bool in b.id == basketId }
    guard let bi = found else { return nil }
    guard index >= 0 && index < d.baskets[bi].items.count else { return nil }
    var item: BasketItem = d.baskets[bi].items[index]
    change(&item)
    d.baskets[bi].items[index] = item
    return item
}

/* ---------- 剛排好那張卡（S01 第一次，線框 A4） ---------- */

/// 這一版是誰排的。畫面上兩種講法不能一樣（.uiux/02-流程-暫定.md 9-6 第 7 條）
enum PlanBy: String, Codable, Sendable {
    /// AI 照他講的排的
    case ai
    /// app 內建的排法排的，沒有問 AI
    case app
}

/// 這一版的樣子，變成一小段字。站換了、移了、拔了、日期或住哪改了、這趟的調整改了，算出來就不一樣。
/// 調整要算：排好之後才說「想輕鬆一點」沒有重排，剛排好那張卡不能寫成照它調過。
/// 沒有調整時算法跟以前一樣，舊存檔記的還對得上
func planMarkOf(_ t: Trip) -> String {
    var text: String = "\(t.start)|\(t.days)|\(t.base?.rawValue ?? "")"
    for s in t.slots {
        text += "|\(s.day)\(s.part.rawValue)\(s.rest ? "r" : "")\(s.off == true ? "o" : "")"
        for it in s.items {
            text += "," + it.id + (it.status == .pulled ? "p" : "")
        }
    }
    let tweaks: [String] = (t.tweaks ?? []).map { (k: Tweak) -> String in k.rawValue }
    if !tweaks.isEmpty {
        // 排序過再接：順序不同不算改過
        let sorted: [String] = tweaks.sorted()
        text += "|tw:" + sorted.joined(separator: ",")
    }
    // djb2：每次開 app 都要算出一樣的字，不能用 Swift 的 hashValue（每次開都不一樣）
    var h: UInt64 = 5381
    for u in text.unicodeScalars {
        h = (h &* 33) &+ UInt64(u.value)
    }
    return String(h, radix: 36)
}

/// 看起來還沒動過：沒有自己加的、AI 加的、換過的、拔起來的站。
/// 給還沒記過 planMark 的行程用：動過的不再跳出剛排好那張卡。
/// 這趟的調整跟排的時候不一樣也算動過：在問 AI 重排完、還沒看這一頁就加了調整，卡上不能寫照它調過
func planUntouched(_ t: Trip) -> Bool {
    if let planned = t.planTweaks, tweakKeys(planned) != tweakKeys(t.tweaks) { return false }
    for x in allItems(t) {
        let it: Stop = x.it
        if it.mine == true || it.ai == true || it.swaps > 0 || it.status == .pulled { return false }
    }
    return true
}

/// 排序過再比：順序不同不算不一樣
private func tweakKeys(_ list: [Tweak]?) -> [String] {
    let keys: [String] = (list ?? []).map { (k: Tweak) -> String in k.rawValue }
    return keys.sorted()
}

/// 剛排好那張卡的字：一行誰排的。wish 是開一趟時寫的那句現在怎樣（沒寫就是 nil）。
/// 2026-12-15 拿掉下面那一段（住哪、各類排了幾個、一天最多幾個主要景點）：排好第一眼要看到行程，不是一段說明
struct PlanCardText: Hashable, Sendable {
    let head: String
    let wish: String?
}

/* ---------- 開一趟時寫的那句「想怎麼玩」現在怎樣 ---------- */

/// 那句還沒送，使用者自己動過講的那一列
enum WishOff: String, Codable, Sendable {
    /// 從那一列拿掉了
    case removed
    /// 改過字才講的，原本那句沒送
    case edited
}

enum WishStatus: Hashable, Sendable {
    /// 沒寫
    case empty
    /// 還沒送給 AI（沒網路、沒接 AI、句數用完、按了先不要）
    case held
    /// 還沒送，使用者自己從講的那一列拿掉了
    case removed
    /// 還沒送，使用者改過字才講。原本那句沒送
    case edited
    /// 送出去了，等 AI 回
    case waiting
    /// 送出去了，沒收到回覆
    case noReply
    /// 照它改了，改的就在這一版裡。local 是手機改的
    case changed(local: Bool)
    /// 回了，有要使用者按「套用」才改的
    case asking
    /// 回了，使用者按了「套用」
    case agreed
    /// 回了，沒有改行程
    case answered(local: Bool)
    /// 改過，後來復原或重排了，這一版沒有
    case gone
}

/// 對話裡那句在第幾則。還沒送過是 nil
private func wishSaid(_ chat: [ChatMsg]) -> Int? {
    return chat.lastIndex { (m: ChatMsg) -> Bool in m.r == .me && m.wish == true }
}

/// 回那句的那一則
private func wishReply(_ chat: [ChatMsg]) -> ChatMsg? {
    guard let i = wishSaid(chat) else { return nil }
    for m in chat.dropFirst(i + 1) {
        if m.r == .me { return nil }
        if m.r == .ai { return m }
    }
    return nil
}

/// 行程和對話對起來看，不另外記：這樣復原、重排、換趟之後講的都還是真的
func wishStatus(_ t: Trip, _ chat: [ChatMsg], _ busy: Bool) -> WishStatus {
    if (t.wish ?? "").isEmpty { return .empty }
    let reply: ChatMsg? = wishReply(chat)
    if !(t.wishChanges ?? []).isEmpty { return .changed(local: reply?.local == true) }
    guard let i = wishSaid(chat) else {
        guard let off = t.wishOff else { return .held }
        return off == WishOff.removed ? WishStatus.removed : WishStatus.edited
    }
    guard let r = reply else {
        let last: Int? = chat.lastIndex { (m: ChatMsg) -> Bool in m.r == .me }
        let waiting: Bool = busy && last == i && chat[i].failed == nil
        return waiting ? WishStatus.waiting : WishStatus.noReply
    }
    if r.askOps != nil { return .asking }
    if r.asked == true { return .agreed }
    if !(r.changes ?? []).isEmpty { return .gone }
    return .answered(local: r.local == true)
}

/// 去掉空白和換行再比：講的那一列只有一行，換行會變成空白
private func wishKey(_ s: String) -> String {
    return s.components(separatedBy: CharacterSet.whitespacesAndNewlines).joined()
}

/// 現在要送的這句，是不是開一趟時寫的那句，而且還沒照它改：還沒送成、改完又復原或重排了、回的改動沒套上去
func wishPending(_ t: Trip, _ chat: [ChatMsg], _ msg: String) -> Bool {
    guard let wish = t.wish else { return false }
    let key: String = wishKey(wish)
    if key.isEmpty || key != wishKey(msg) { return false }
    switch wishStatus(t, chat, true) {
    case .held, .removed, .edited, .noReply, .gone:
        return true
    case .agreed:
        // 按過「套用」，後來按了「復原這次」
        return wishReply(chat)?.undone == true
    case .answered:
        return wishMissed(chat)
    case .empty, .waiting, .changed, .asking:
        return false
    }
}

/// 那句回了，改動因為換到別趟沒套上去
private func wishMissed(_ chat: [ChatMsg]) -> Bool {
    guard let i = wishSaid(chat) else { return false }
    for m in chat.dropFirst(i + 1) {
        if m.r == .me { return false }
        if m.r == .sys && m.t == AWAY_NOT_APPLIED { return true }
    }
    return false
}

/// 在第 1 天那一列打字的結果：line 是從那句改出來、還沒講的字，off 是要記進行程的
struct WishTyped: Hashable, Sendable {
    var line: String?
    var off: WishOff?
}

/// 第 1 天那一列的字從 old 打成 next。那一列放著那句（或從它改出來的 line）時，清空了才算拿掉；打回一樣的字就不算。
/// 只給打字用：送出、換趟、放回那一列不會走這裡
func wishTyped(_ t: Trip, _ chat: [ChatMsg], _ old: String, _ next: String, _ line: String?) -> WishTyped {
    let key: String = wishKey(t.wish ?? "")
    if key.isEmpty || wishSaid(chat) != nil { return WishTyped(line: nil, off: t.wishOff) }
    let was: String = wishKey(old)
    let now: String = wishKey(next)
    if now == key {
        let back: WishOff? = t.wishOff == WishOff.removed ? nil : t.wishOff
        return WishTyped(line: nil, off: back)
    }
    let mine: Bool = !was.isEmpty && (was == key || wishFromLine(line, old))
    if !mine { return WishTyped(line: line, off: t.wishOff) }
    if now.isEmpty { return WishTyped(line: nil, off: t.wishOff ?? WishOff.removed) }
    return WishTyped(line: next, off: t.wishOff)
}

/// 這句是不是從那句改出來的
func wishFromLine(_ line: String?, _ msg: String) -> Bool {
    guard let line = line else { return false }
    return wishKey(line) == wishKey(msg)
}

/// 現在這趟的那句：記下使用者自己拿掉了、改過字才講（nil 是打回來了）
func setWishOff(_ d: inout AppState, _ off: WishOff?) {
    guard var trip = d.trip else { return }
    trip.wishOff = off
    d.trip = trip
}

/// 講的那一列只有一行：換行變成空白
func oneLine(_ s: String) -> String {
    let lines: [String] = s.components(separatedBy: CharacterSet.newlines)
    let kept: [String] = lines.filter { (x: String) -> Bool in !x.isEmpty }
    return kept.joined(separator: " ")
}

/// 開一趟時打的那一格：頭尾空白拿掉，沒打字是 nil
func cleanWish(_ raw: String) -> String? {
    let text: String = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    return text.isEmpty ? nil : text
}

/// 卡上引那句：太長就截
private func wishQuote(_ t: Trip) -> String {
    let text: String = oneLine(t.wish ?? "")
    let short: String = text.count > 40 ? String(text.prefix(39)) + "…" : text
    return "「\(short)」"
}

/// 照那句改了哪些：最多列三項
private func wishChangeLine(_ t: Trip, _ chat: [ChatMsg], _ local: Bool) -> String {
    let who: String = local ? "手機" : "AI "
    let list: [String] = t.wishChanges ?? []
    let shown: [String] = Array(list.prefix(3))
    var out: String = who + "照你寫的" + wishQuote(t) + "改了：" + shown.joined(separator: "；")
    out += list.count > 3 ? "；一共 \(list.count) 項，全部在「問 AI 旅程」看得到。" : "。"
    if wishReply(chat)?.askOps != nil { out += "還有要你點頭才改的，在「問 AI 旅程」。" }
    return out
}

/// 剛排好那張卡上，那句現在怎樣的一段。
/// canSend 是那句現在送了有沒有人處理（接了 AI，或手機聽得懂）；沒有就不叫他去送，只說先存著
func wishLine(_ t: Trip, _ chat: [ChatMsg], _ busy: Bool, canSend: Bool = true) -> String? {
    let q: String = wishQuote(t)
    switch wishStatus(t, chat, busy) {
    case .empty:
        return nil
    case .held:
        if !canSend { return "沒接 AI，你寫的\(q)先存著，這趟沒有照它改。" }
        return "你寫的\(q)還沒有送給 AI，這趟沒有照它改。那句在「問 AI 旅程」的輸入框，隨時可以送。"
    case .removed:
        return "你寫的\(q)，你從「問 AI 旅程」的輸入框拿掉了，沒有送給 AI，這趟沒有照它改。"
    case .edited:
        return "你寫的\(q)，你改過字才講，原本那句沒有送給 AI。講的那句在「問 AI 旅程」看得到。"
    case .waiting:
        return "你寫的\(q)正在問 AI，還沒有改。"
    case .noReply:
        return "你寫的\(q)沒有收到 AI 的回覆，這趟沒有照它改。要的話再講一次。"
    case .changed(let local):
        return wishChangeLine(t, chat, local)
    case .asking:
        return "AI 看了你寫的\(q)，有要你點頭才改的，在「問 AI 旅程」按「套用」才會改。"
    case .agreed:
        return "AI 看了你寫的\(q)，它提的改動你按了「套用」。"
    case .answered(let local):
        return local ? "你寫的\(q)是手機回的，沒有問 AI，這趟沒有改。" : "AI 回了你寫的\(q)，這趟沒有改。"
    case .gone:
        return "照你寫的\(q)改過，但這一版沒有那些改動。"
    }
}

/// 剛排好那張卡那一行：這一版是誰排的。底子一律是手機照他選的排，AI 改過才寫 AI 改過；問過 AI 的不寫「沒有問 AI」
private func planHead(_ t: Trip, _ status: WishStatus) -> String {
    if t.planBy == .ai { return "AI 照你說的排的" }
    let plain: String = "手機排的"
    switch status {
    case .empty, .held, .removed:
        return plain + "，沒有問 AI"
    case .changed(let local), .answered(let local):
        if local { return plain + "，沒有問 AI" }
        if status == WishStatus.answered(local: false) { return plain }
        return plain + "，AI 照你寫的那句改過"
    case .edited, .waiting, .noReply, .asking, .agreed, .gone:
        return plain
    }
}

/// 剛排好那張卡要寫的字：一行誰排的，加開一趟時寫的那句現在怎樣。
/// chat、busy 是用來講那句現在怎樣；canSend 看 wishLine。st 現在用不到，留著是呼叫的地方不用改
func planCardText(
    _ t: Trip, _ st: Settings, _ chat: [ChatMsg] = [], _ busy: Bool = false, canSend: Bool = true
) -> PlanCardText {
    let head: String = planHead(t, wishStatus(t, chat, busy))
    return PlanCardText(head: head, wish: wishLine(t, chat, busy, canSend: canSend))
}

/// 剛排好那張卡的「回去改條件」（原本叫不要這一版）：這一版拿掉，回到開一趟。復原拿得回行程和對話。
/// kept 是畫面有沒有把剛剛填的條件放回開一趟的表單（TripCards.swift 的 PlannedCard 有）：有就講「剛剛填的都留著」
/// 順路清單是使用者自己加的，不跟著不見：先留著，有了下一趟就放進去。
/// 代購清單也一樣：先留在 AppState.errands，有了下一趟就放進去（放一邊、收起來是整趟留著，代購清單在裡面）
@discardableResult
func dropPlan(_ d: inout AppState, kept: Bool = false) -> String? {
    guard let trip = d.trip else { return nil }
    let list: [String] = trip.pool ?? []
    let errands: Int = (trip.errands ?? []).count
    d.pool = mergePool(d.pool, list)
    d.errands = mergeErrands(d.errands, trip.errands ?? [])
    // 從下次再來排進這一版的站，退回下次再來，不會跟著這一版不見
    returnWanted(&d, trip)
    clearCurrent(&d, true)
    var text: String = kept ? "這一版拿掉了，剛剛填的都留著。" : "這一版拿掉了，可以重新開一趟。"
    if !list.isEmpty {
        text += "順路清單的 \(list.count) 個地方留著，會放進下一趟。"
    }
    if errands > 0 {
        text += "代購清單的 \(errands) 樣也留著，會放進下一趟。"
    }
    return text
}

/* ---------- 順路清單：自己加的、不排時間，每趟一份（2026-11-25 多米定） ---------- */

/// 同一個名字：頭尾的空白不算，其他照字比
private func poolKey(_ name: String) -> String {
    return name.trimmingCharacters(in: .whitespacesAndNewlines)
}

/// 接在後面，已經有的名字不重複加
private func mergePool(_ base: [String], _ more: [String]) -> [String] {
    var out: [String] = base
    for name in more {
        let key: String = poolKey(name)
        if key.isEmpty { continue }
        let has: Bool = out.contains { (x: String) -> Bool in poolKey(x) == key }
        if !has { out.append(name) }
    }
    return out
}

/// 這趟的順路清單裡已經有這個名字了嗎
func poolHas(_ t: Trip, _ name: String) -> Bool {
    let key: String = poolKey(name)
    return (t.pool ?? []).contains { (x: String) -> Bool in poolKey(x) == key }
}

/// 還沒放進哪一趟的（舊檔不分趟的、不要這一版拿下來的）搬進現在這趟。搬過就清空；沒有這趟就先留著
func movePool(_ d: inout AppState) {
    if d.pool.isEmpty { return }
    guard var trip = d.trip else { return }
    let list: [String] = mergePool(trip.pool ?? [], d.pool)
    trip.pool = list.isEmpty ? nil : list
    d.trip = trip
    d.pool = []
}

/* ---------- 代購清單：還沒放進哪一趟的那一份 ---------- */

/// 接在後面，同一列（同一個代號）不重複加
private func mergeErrands(_ base: [Errand], _ more: [Errand]) -> [Errand] {
    var out: [Errand] = base
    for e in more where !out.contains(where: { (x: Errand) -> Bool in x.id == e.id }) {
        out.append(e)
    }
    return out
}

/// 不要這一版拿下來的代購清單，搬進現在這趟。搬過就清空；沒有這趟就先留著
func moveErrands(_ d: inout AppState) {
    if d.errands.isEmpty { return }
    guard var trip = d.trip else { return }
    let list: [Errand] = mergeErrands(trip.errands ?? [], d.errands)
    trip.errands = list.isEmpty ? nil : list
    d.trip = trip
    d.errands = []
}

/// 復原之後，同一列代購不能同時在兩趟：退回去那一步之後才搬進別趟（現在放在其他排好的）的，從那一趟拿掉
private func keepErrandsOnce(_ d: inout AppState, _ snap: UndoSnap) {
    var back: Set<String> = Set(snap.errands.map { (x: Errand) -> String in x.id })
    for e in d.trip?.errands ?? [] { back.insert(e.id) }
    if back.isEmpty { return }
    for i in d.shelf.indices {
        guard let list = d.shelf[i].trip.errands else { continue }
        let id: String? = d.shelf[i].trip.id
        // 那一步之前這一趟自己就有的，不是搬進來的
        let old: Shelved? = snap.shelf.first(where: { (x: Shelved) -> Bool in x.trip.id == id })
        let had: Set<String> = Set((old?.trip.errands ?? []).map { (x: Errand) -> String in x.id })
        let left: [Errand] = list.filter { (x: Errand) -> Bool in !back.contains(x.id) || had.contains(x.id) }
        d.shelf[i].trip.errands = left.isEmpty ? nil : left
    }
}

/// 加進現在這趟的順路清單。沒有這趟、沒有名字回 nil；已經有了就不重複加。回提示條要講的那一句
@discardableResult
func addToPool(_ d: inout AppState, _ name: String) -> String? {
    guard var trip = d.trip else { return nil }
    let place: String = poolKey(name)
    if place.isEmpty { return nil }
    if poolHas(trip, place) { return "「\(place)」已經在這趟的順路清單裡，沒有再加一次。" }
    trip.pool = mergePool(trip.pool ?? [], [place])
    d.trip = trip
    return "「\(place)」放進這趟的順路清單，不排時間。"
}

/// 從現在這趟的順路清單拿掉。清單裡沒有就回 nil、什麼都不動
@discardableResult
func removeFromPool(_ d: inout AppState, _ name: String) -> String? {
    guard var trip = d.trip, poolHas(trip, name) else { return nil }
    let key: String = poolKey(name)
    let left: [String] = (trip.pool ?? []).filter { (x: String) -> Bool in poolKey(x) != key }
    trip.pool = left.isEmpty ? nil : left
    d.trip = trip
    return "「\(key)」從順路清單拿掉了。"
}

/* ---------- 復原 ---------- */

/// 改之前的樣子，復原用。會存到手機裡（UndoKeep.swift），所以要 Codable；加欄位用可以沒有的型別，舊的紀錄才讀得回來。
/// 只改這趟的那一步：還原行程（順路清單在裡面）、下次再來、去過的旅行、學到的；對話、打勾不動，
/// 只有這一步因為日期變了拿掉的「訂好了」（dropMovedBooks）會打回來。
/// 換掉現在這趟的那一步（切到別趟、開新的一趟、收起來、不要這一版）：連其他排好的、對話、打的勾一起還原
struct UndoSnap: Codable, Sendable {
    var trip: Trip?
    var seeds: [Seed]
    /// 還沒放進哪一趟的順路清單（AppState.pool）
    var pool: [String]
    /// 還沒放進哪一趟的代購清單（AppState.errands）
    var errands: [Errand] = []
    var baskets: [Basket]
    var settingsDirty: Bool
    /// 設定裡「從行程學到的」：拿掉一站順便記的，要能跟著那一步一起復原
    var learned: [Learned]
    var shelf: [Shelved]
    var chat: [ChatMsg]
    var checks: [String: Bool]
    /// 那時沒有這趟的話，留著的勾是哪一趟的（AppState.checksOf）
    var checksOf: String? = nil
    var debugDay: Int?
    /// 這一步換掉了現在這趟
    var swap: Bool
    /// 這一步的記號（跟 AI 講的那一輪才有），對話裡用它認「還是不是最後一步」
    var mark: String?
    /// 這一步只改了一個勾（要先訂的標訂好了）：復原只退這一個，別的勾不動。nil 是不是這種步
    var checkKey: String? = nil
    /// 那個勾改之前是什麼。nil 是本來沒有
    var checkWas: Bool? = nil
    /// 那一步之前，平常的我是哪一種旅行的那一套。換趟的那一步退回去時跟著換回來。nil 是沒記（照退回來的那一趟）
    var kind: TripKind? = nil
    /// 還沒答「下次要記得什麼」時，那一種旅行的平常的我。退掉答案時一起退（NextTime.swift）
    var nextWas: NextTimeWas? = nil
    /// 這一步改了旅行牌：改之前和之後的平常的我（TravelCard.swift 的 undoTravel）。nil 是不是這種步
    var travel: TravelWas? = nil
    /// 這一步只改了從哪裡出發：改之前選的。nil 是不是這種步
    var homeWas: HomeWas? = nil
    /// 那一步之前，旅行牌上只算下一趟的（懷孕）。開一趟會搬進那趟，退回去時要放回來
    var nextTweaks: [Tweak]? = nil
}

/// 改從哪裡出發之前選的國碼。code 是 nil 是那時還沒選過、照手機的地區
struct HomeWas: Codable, Hashable, Sendable {
    var code: String?
}

/// 這一步有沒有換掉現在這趟，或動到其他排好的。兩份都要先補好代號（syncAIUsed）。
/// 其他排好的某一趟標成收起來了（archiveShelved）也算：代號沒變，但復原要照換趟那一條把其他排好的整份還原，那個記號才退得掉
func tripSwapped(_ before: AppState, _ after: AppState) -> Bool {
    if before.trip?.id != after.trip?.id { return true }
    let a: [String] = before.shelf.map { (x: Shelved) -> String in shelfKey(x) }
    let b: [String] = after.shelf.map { (x: Shelved) -> String in shelfKey(x) }
    return a != b
}

/// tripSwapped 比其他排好的用的：代號，加上有沒有標成收起來了
private func shelfKey(_ x: Shelved) -> String {
    return x.shut == true ? x.id + "|shut" : x.id
}

func undoSnap(_ prev: AppState, swap: Bool, mark: String? = nil) -> UndoSnap {
    return UndoSnap(
        trip: prev.trip, seeds: prev.seeds, pool: prev.pool, errands: prev.errands, baskets: prev.baskets,
        settingsDirty: prev.settingsDirty, learned: prev.settings.learned,
        shelf: prev.shelf, chat: prev.chat, checks: prev.checks, checksOf: prev.checksOf,
        debugDay: prev.debugDay,
        swap: swap, mark: mark, kind: prev.kind, nextWas: nextTimeWas(prev), nextTweaks: prev.nextTweaks)
}

/// 退回那一步之前。句數不跟著退（Chat.swift 的 restoreTrip、syncAIUsed）。回提示條要講的那一句
@discardableResult
func applyUndo(_ d: inout AppState, _ snap: UndoSnap) -> String {
    // 那一步之後才改的「平常的我」還沒套到這趟，這件事不能跟著退掉
    var dirty: Bool = snap.settingsDirty || d.settingsDirty
    let open: String? = d.trip?.id
    // 講的那一列不在復原的範圍：那句拿掉了、改過才講，也不能跟著退掉
    let offs: [(id: String, off: WishOff?)] = wishOffs(d)
    var text: String = "復原了上一步。"
    // 照順序退，只改這趟的那一步退的時候一定還是那一趟；萬一不是，也照換了一趟的做法，不把現在這趟蓋掉
    if snap.swap || snap.trip?.id != d.trip?.id {
        unswap(&d, snap)
        // 剛剛開著的那趟，換趟之前還沒有：放到其他排好的了
        let known: Bool = open == snap.trip?.id || snap.shelf.contains { (x: Shelved) -> Bool in x.trip.id == open }
        if open != nil && !known {
            text = "復原了上一步。剛剛那一趟放在「其他排好的」，沒有不見。"
            // 開那一趟時搬走的（懷孕）放回來，再開一次還在
            if d.nextTweaks == nil { d.nextTweaks = snap.nextTweaks }
        }
        // 換回別趟：平常的我也換回那一步之前的那一種（開新的一趟、切到別趟時跟著換過）
        followKind(&d, snap.kind ?? d.trip?.kind)
    } else {
        // 這一步是答「下次要記得什麼」：改到的平常的我跟答案一起退
        if let pick = d.trip?.nextTime, let was = snap.nextWas { undoNextTime(&d, was, pick) }
        restoreTrip(&d, snap.trip)
        // 日期變了拿掉的「訂好了」打回來。dropMovedBooks 是整個拿掉（nil），使用者自己取消的記成 false，不動
        for (k, v) in snap.checks where v && k.hasPrefix("b_") && d.checks[k] == nil { d.checks[k] = true }
    }
    d.seeds = snap.seeds
    d.pool = snap.pool
    keepPoolOnce(&d, snap)
    d.errands = snap.errands
    keepErrandsOnce(&d, snap)
    d.baskets = snap.baskets
    if let x = snap.travel, undoTravel(&d, x) { dirty = snap.settingsDirty }
    d.settings.learned = snap.learned
    d.settingsDirty = dirty && d.trip != nil
    keepWishOffs(&d, offs)
    if let key = snap.checkKey {
        d.checks[key] = snap.checkWas
    }
    if let x = snap.homeWas { d.home = x.code }
    dropStartCards(&d)
    return text
}

/// 復原到搬移之前：那幾個回到還沒放進哪一趟的那一份，換趟時放到其他排好的那一趟就不能再留一份
private func keepPoolOnce(_ d: inout AppState, _ snap: UndoSnap) {
    if snap.pool.isEmpty { return }
    let back: Set<String> = Set(snap.pool.map { (x: String) -> String in poolKey(x) })
    for i in d.shelf.indices {
        guard let list = d.shelf[i].trip.pool else { continue }
        let id: String? = d.shelf[i].trip.id
        // 搬移之前那一趟自己就有的，不是搬進來的
        let old: Shelved? = snap.shelf.first(where: { (x: Shelved) -> Bool in x.trip.id == id })
        let left: [String] = list.filter { (x: String) -> Bool in
            if !back.contains(poolKey(x)) { return true }
            guard let was = old else { return false }
            return poolHas(was.trip, x)
        }
        d.shelf[i].trip.pool = left.isEmpty ? nil : left
    }
}

private func wishOffs(_ d: AppState) -> [(id: String, off: WishOff?)] {
    var trips: [Trip] = d.shelf.map { (x: Shelved) -> Trip in x.trip }
    if let t = d.trip { trips.append(t) }
    var out: [(id: String, off: WishOff?)] = []
    for t in trips {
        if let id = t.id { out.append((id: id, off: t.wishOff)) }
    }
    return out
}

private func keepWishOffs(_ d: inout AppState, _ offs: [(id: String, off: WishOff?)]) {
    for x in offs {
        if d.trip?.id == x.id { d.trip?.wishOff = x.off }
        for i in d.shelf.indices where d.shelf[i].trip.id == x.id {
            d.shelf[i].trip.wishOff = x.off
        }
    }
}

/// 從 list 拿出代號一樣的那一趟
private func takeTrip(_ list: inout [Shelved], _ id: String?) -> Shelved? {
    guard let id = id else { return nil }
    let found: Int? = list.firstIndex { (x: Shelved) -> Bool in x.trip.id == id }
    guard let i = found else { return nil }
    return list.remove(at: i)
}

/// 退回換趟之前。換過去之後講的話、打的勾（都不算一步）留著；換趟之後才有的那一趟放到其他排好的
private func unswap(_ d: inout AppState, _ snap: UndoSnap) {
    syncAIUsed(&d)
    // 現在手上的每一趟，開著的排最前面
    var now: [Shelved] = []
    if let t = d.trip {
        now.append(
            Shelved(id: newId("t"), trip: t, chat: d.chat, checks: tripChecks(d.checks), debugDay: d.debugDay))
    }
    now.append(contentsOf: d.shelf)

    var chat: [ChatMsg] = snap.chat
    var books: [String: Bool] = tripChecks(snap.checks)
    var debugDay: Int? = snap.debugDay
    if let x = takeTrip(&now, snap.trip?.id) {
        chat = x.chat
        books = x.checks
        debugDay = x.debugDay
    }
    var shelf: [Shelved] = []
    for old in snap.shelf {
        var kept: Shelved = old
        if let x = takeTrip(&now, old.trip.id) {
            kept.trip = x.trip
            kept.chat = x.chat
            kept.checks = x.checks
            kept.debugDay = x.debugDay
        }
        shelf.append(kept)
    }
    var checks: [String: Bool] = otherChecks(d.checks)
    for (k, v) in books { checks[k] = v }
    d.trip = snap.trip
    d.shelf = now + shelf
    d.chat = chat
    d.checks = checks
    d.checksOf = snap.checksOf
    d.debugDay = debugDay
    syncAIUsed(&d)
}

/// 這趟有幾站看過官方頁，照實寫。二手資料、沒查到的都算沒有
private func shareChecked(_ trip: Trip) -> String {
    let all: [Found] = allItems(trip)
    if all.isEmpty { return "黑桃旅行排的。" }
    var seen: Int = 0
    for x in all {
        guard let f = factOf(x.it.id) else { continue }
        if f.status == FactStatus.official { seen += 1 }
    }
    if seen == 0 { return "黑桃旅行排的。這 \(all.count) 站都還沒看過官方頁，" }
    if seen == all.count { return "黑桃旅行排的。這 \(all.count) 站都看過官方頁，" }
    return "黑桃旅行排的。這 \(all.count) 站裡有 \(seen) 站看過官方頁，\(all.count - seen) 站沒有，"
}

func shareText(_ trip: Trip) -> String {
    let start: String = trip.start
    let end: String = addDays(start, trip.days - 1)
    let body: String = planText(trip, false, { (d: Int) -> String in fmtDay(addDays(start, d - 1)) })
    return "\(trip.cityNow.name) \(trip.days) 天　\(fmtDay(start))到 \(fmtDay(end))\n\n\(body)\n（\(shareChecked(trip))看完跟我說哪天想改。）"
}
