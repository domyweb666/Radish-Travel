// 「重排這一天」請 AI 換個排法（2026-12-26，.vibe/每個城市拉齊-施工規格.md 第 3 節）。每個城市同一套。
// 走聊天那條路：送一句 app 組好的話，AI 用 move（留下的站）和 add（新的站）回，這裡在複本上排好，
// 先列給使用者看，按確定才換上去。訊息試排過，字照 .vibe/重排一天-試排.md 的定稿，不要隨手改。
// 訊息裡不能寫「重排」：後端的規則是聽到重排就不給動作。
// 純函式，不連網；叫 AI 在 app 的 AppStore+DayAsk.swift，畫面在 Components/ReplanDayRow.swift。
import Foundation

/// 一次最多換上幾站新的
let DAY_NEW_MAX: Int = 6

/* ---------- 這一天的狀況 ---------- */

/// 這一天哪些站不動、哪些可以動、每一段還能放幾站
struct DayAsk {
    let day: Int
    /// 不動的站：dayHeldAI 的、住的地方、沒空的時段裡的、去過的。
    /// 已經過了的時段裡還沒去的站不算（2026-12-30）：睡過頭那天，它們可以重新排到還沒過的時段
    let held: Set<String>
    /// 寫進訊息的那幾個不動的站，照行程順序。去過的不寫
    let heldShown: [String]
    /// 可以動的站，照行程順序
    let free: [String]
    /// 能排的時段各還能放幾站（不動的已經扣掉）。在路上、沒空、已經過了、留白又沒有站的時段不在裡面
    let room: [Part: Int]
    let pack: Bool
    /// 「週二」。還沒選日期是 nil
    let week: String?
    /// 可以動的站裡，排的時段已經過了、還沒去的。AI 沒寫到的留在原位，不拿掉
    var late: [String] = []

    /// 一共還能放幾站。0 就不用問 AI，手機排順序就好
    var total: Int {
        return room.values.reduce(0, +)
    }
}

/// st 是這趟自己的平常的我（tripOwnSettings）
func dayAskOf(_ t: Trip, _ day: Int, _ checks: [String: Bool], _ now: TripNow?, _ st: Settings) -> DayAsk {
    let cap: Int = wholePartMax(tripSettings(st, t.tweaks))
    var held: Set<String> = dayHeldAI(t, day, checks)
    for x in dayStops(t, day) {
        // 過了的時段：去過的不動；還沒去的可以搬到後面（原本就不動的照舊不動）
        let gone: Bool = slotPast(now, day, x.s.part) && x.it.status == .pulled
        if gone || partBusy(t, day, x.s.part) || stopIsStay(t, x.it) { held.insert(x.it.id) }
    }
    var shown: [String] = []
    var free: [String] = []
    for x in dayStops(t, day) {
        if !held.contains(x.it.id) {
            free.append(x.it.id)
        } else if x.it.status != .pulled {
            shown.append(x.it.id)
        }
    }
    var room: [Part: Int] = [:]
    for si in replanOpen(t, day, now) {
        let slot: Slot = t.slots[si]
        if slot.restKept && slot.items.isEmpty { continue }
        let here: Int = slot.items.filter { (it: Stop) -> Bool in held.contains(it.id) }.count
        room[slot.part] = max(0, cap - here)
    }
    let week: String? = t.start.isEmpty ? nil : "週" + weekday(addDays(t.start, day - 1))
    let late: [String] = dayStops(t, day).filter { (x: Found) -> Bool in
        return slotPast(now, day, x.s.part) && free.contains(x.it.id)
    }.map { (x: Found) -> String in x.it.id }
    return DayAsk(
        day: day, held: held, heldShown: shown, free: free, room: room, pack: t.hasPack, week: week, late: late)
}

/* ---------- 送出去的 ---------- */

/// 送給 AI 看的複本：不動的站都標鎖住，AI 才知道訂好的、自己加的也不能動
func dayAskTrip(_ t: Trip, _ ask: DayAsk) -> Trip {
    var out: Trip = t
    for si in out.slots.indices where out.slots[si].day == ask.day {
        for ii in out.slots[si].items.indices where ask.held.contains(out.slots[si].items[ii].id) {
            out.slots[si].items[ii].lock = true
        }
    }
    return out
}

/// 送給 AI 的那一句。codes 是 AskCodes(dayAskTrip(…))
func dayAskText(_ ask: DayAsk, _ codes: AskCodes) -> String {
    let n: Int = ask.day
    let most: Int = min(DAY_NEW_MAX, ask.total)
    var out: String = "我想把第 \(n) 天換個排法，只動第 \(n) 天，別天都不要動。這不是整趟重來，請直接給 ops。"
    if !ask.heldShown.isEmpty {
        out += "\n不動的站：\(askCodeList(ask.heldShown, codes))，不要寫進 ops。"
    }
    if !ask.free.isEmpty {
        out += "\n可以動的站：\(askCodeList(ask.free, codes))。"
        out += "要留的每一站寫一個 move，時段沒變也要寫；沒寫到的 app 會拿掉，不用寫 remove。"
        if !ask.late.isEmpty {
            out += "其中\(askCodeList(ask.late, codes))排的時段已經過了、還沒去，我說可以動：要去就 move 到還沒過的時段。"
        }
    }
    out += "\n新的站用 add，" + (most > 1 ? "最少 1 個、最多 \(most) 個" : "1 個") + "，可以動的站不用全部留"
    if ask.pack { out += "，<candidates> 裡有的寫 id" }
    out += "，place 每一欄都要填，n 寫中文名，不確定怎麼翻就照抄當地名稱，不要套別的地方的名字；當地文字寫在 kr；"
    out += "lat、lng 寫大概的位置就好，app 會再查地圖。"
    out += "\nop 只能是 move 和 add，day 都寫 \(n)。照走的順序寫。"
    var parts: [String] = []
    for part in PARTS {
        guard let left = ask.room[part], left > 0 else { continue }
        parts.append("\(PART[need: part]) \(part.rawValue) 最多 \(left) 站")
    }
    out += "\n還能放幾站（不動的已經扣掉，move 和 add 合起來算）：\(parts.joined(separator: "、"))。沒列到的時段不要放。"
    out += "\n同一段的站要在同一帶，也要離不動的站近，不要來回跑。"
    if (ask.room[.eve] ?? 0) > 0 {
        out += "晚上只放晚上還開著的：吃的、夜景、夜市、酒吧、開到晚上的商店街；寺廟、神社、博物館、公園放白天。"
    }
    out += "\n新的站要真的有、有自己的名字，不要行程裡已經有的，也不要同一個地方裡面的一部分。"
    if let week = ask.week { out += "那天是\(week)，\(week)固定休館的不要排。" }
    out += "\ntip 一句，30 字以內。reply 一句話就好。tip 和 reply 都不要寫到代號、座標、ops。"
    return out
}

/* ---------- 收回來的 ---------- */

/// 排好、還沒換上去的那一天
struct DayAskPlan {
    let next: Trip
    /// 會拿掉的，在原本行程裡的位置
    let gone: [Found]
    /// 換上的，在新行程裡的位置
    let fresh: [Found]
    /// 留著、換了時段的
    let moved: [ReplanMove]
    /// AI 提了、手機沒排的，和為什麼
    let cut: [String]
}

/// 照走的順序的一站：原本就有的（id），或新的（idea）
private struct DayPut {
    let part: Part
    var id: String? = nil
    var idea: SwapIdea? = nil
}

private func dayNum(_ v: Any?) -> Double? {
    if let d = v as? Double { return d }
    if let i = v as? Int { return Double(i) }
    if let s = v as? String { return Double(s.trimmingCharacters(in: .whitespacesAndNewlines)) }
    return nil
}

/// AI 給的位置不能信：不在這個城市的拿掉位置、站留著，換上去之後照名字查地圖。留著的話 askIdeas 會把整站丟掉
private func dayDropFar(_ op: [String: Any], _ city: CityInfo) -> [String: Any] {
    var out: [String: Any] = op
    for key in ["id", "place"] {
        guard var place = out[key] as? [String: Any], let lat = dayNum(place["lat"]), let lng = dayNum(place["lng"]),
            !aiSpotFits(city, lat, lng)
        else { continue }
        place.removeValue(forKey: "lat")
        place.removeValue(forKey: "lng")
        out[key] = place
    }
    return out
}

/// 這個 add 其實是哪一個可以動的站：寫了它的代號，或名字、當地名稱一樣。中文名會翻錯，所以兩個都比
private func daySame(_ op: [String: Any], _ free: [Found]) -> String? {
    if let id = op["id"] as? String { return free.first { (x: Found) -> Bool in x.it.id == id }?.it.id }
    guard let place = (op["id"] as? [String: Any]) ?? (op["place"] as? [String: Any]) else { return nil }
    let names: [String] = [place["n"] as? String ?? "", place["kr"] as? String ?? ""]
    let keys: Set<String> = Set<String>(names.flatMap { (n: String) -> [String] in askKeys(n) })
    return free.first { (x: Found) -> Bool in
        return (askKeys(x.it.n) + askKeys(x.it.kr)).contains { (k: String) -> Bool in keys.contains(k) }
    }?.it.id
}

/// 名字裡寫的時刻，換成那天第幾分鐘。「SHIBUYA SKY 18:30」是 1110。沒寫是 nil
func dayNameClock(_ name: String) -> Int? {
    guard let r = name.range(of: "([01]?[0-9]|2[0-3])[:：][0-5][0-9]", options: .regularExpression) else { return nil }
    let bits: [String] = name[r].components(separatedBy: CharacterSet(charactersIn: ":："))
    guard bits.count == 2, let h = Int(bits[0]), let m = Int(bits[1]) else { return nil }
    return h * 60 + m
}

/// 一段的順序：不動的站留在原本的位置，空出來的照 AI 的順序放 picks。不動的站裡名字有時刻的，彼此照時刻排
private func dayLine(_ old: [Stop], _ held: Set<String>, _ part: Part, _ picks: [DayPut]) -> [DayPut] {
    let timed: [String] = old.filter { (it: Stop) -> Bool in
        return held.contains(it.id) && dayNameClock(it.n) != nil
    }.sorted { (a: Stop, b: Stop) -> Bool in
        return (dayNameClock(a.n) ?? 0) < (dayNameClock(b.n) ?? 0)
    }.map { (it: Stop) -> String in it.id }
    var clocks: [String] = timed
    var left: [DayPut] = picks
    var out: [DayPut] = []
    for it in old {
        if held.contains(it.id) {
            let id: String = timed.contains(it.id) && !clocks.isEmpty ? clocks.removeFirst() : it.id
            out.append(DayPut(part: part, id: id))
        } else if !left.isEmpty {
            out.append(left.removeFirst())
        }
    }
    return out + left
}

/// AI 回的 ops（代號已經換回真的）→ 排好的那一天。別天、已經過了的時段、不動的站一個字不變。
/// 不是這一天的、move 和 add 以外的都丟掉。一站都沒收到、或排出來跟現在一樣是 nil，行程不動。
/// 每段上限、一天幾個主要景點、放不下移到隔壁，用排整趟那一套檢查（buildWholeTrip）
func dayAskBuild(
    _ ops: [Any], _ old: Trip, _ ask: DayAsk, _ st: Settings, closed: ClosedCheck = closedByFacts,
    parts: PartCheck = partClosedByFacts
) -> DayAskPlan? {
    let city: CityInfo = old.cityNow
    let free: [Found] = dayStops(old, ask.day).filter { (x: Found) -> Bool in ask.free.contains(x.it.id) }
    var cut: [String] = []
    var puts: [DayPut] = []
    var placed: Set<String> = []
    var used: [Part: Int] = [:]
    var seen: [String] = []
    var news: Int = 0
    let most: Int = min(DAY_NEW_MAX, ask.total)

    func fits(_ part: Part) -> Bool {
        return (used[part] ?? 0) < (ask.room[part] ?? 0)
    }
    /// 留下的站：先放 AI 說的時段，那裡沒位子或不開就放原本的，再不行放有位子的
    func keep(_ id: String, _ want: Part?) {
        guard !placed.contains(id), let x = free.first(where: { (f: Found) -> Bool in f.it.id == id }) else { return }
        placed.insert(id)
        var order: [Part] = [x.s.part] + PARTS
        if let want, want == x.s.part || closedAtTripPart(old.start, ask.day, want, id, parts) == nil {
            order.insert(want, at: 0)
        }
        guard let to = order.first(where: { (p: Part) -> Bool in fits(p) }) else {
            cut.append("「\(x.it.n)」：第 \(ask.day) 天排太滿，放不下，沒有排。")
            return
        }
        used[to] = (used[to] ?? 0) + 1
        puts.append(DayPut(part: to, id: id))
    }

    for raw in ops {
        guard let o = raw as? [String: Any], let day = dayNum(o["day"]), day == Double(ask.day) else { continue }
        let want: Part? = (o["part"] as? String).flatMap { (p: String) -> Part? in Part(rawValue: p) }
        switch o["op"] as? String {
        case "move"?:
            if let id = o["id"] as? String { keep(id, want) }
        case "add"?:
            if let id = daySame(o, free) {
                keep(id, want)
                continue
            }
            guard news < most, let part = want, ask.room[part] != nil else { continue }
            let rule: AskIdeaRule = AskIdeaRule(
                op: "add", from: GeoPt(lat: nil, lng: nil), km: WHOLE_REACH_KM, seen: seen, max: 1, settings: st)
            guard let idea = askIdeas([dayDropFar(o, city)], old, rule).first else { continue }
            seen += [idea.place.n, idea.place.kr ?? ""]
            if let id = idea.packId, let why = wholeShut(old.start, ask.day, part, id, closed, parts) {
                cut.append(wholeShutText(idea.place.n, ask.day, part, why))
                continue
            }
            news += 1
            puts.append(DayPut(part: part, idea: idea))
        default:
            continue
        }
    }
    if puts.isEmpty { return nil }

    /* 不動的和留下的先放好；別天和這天不能排的時段標成在路上，buildWholeTrip 會原樣留著，也拿來比重複 */
    let keptIds: Set<String> = ask.held.union(placed)
    var base: Trip = old
    var lines: [Int: [DayPut]] = [:]
    for si in old.slots.indices {
        let slot: Slot = old.slots[si]
        guard slot.day == ask.day, slot.off != true, ask.room[slot.part] != nil else {
            base.slots[si].off = true
            // 過了的時段裡、這次搬到後面的站：先從原本那一格拿掉，不然檢查會當成重複
            if slot.day == ask.day {
                base.slots[si].items.removeAll { (it: Stop) -> Bool in
                    return puts.contains { (p: DayPut) -> Bool in p.id == it.id }
                }
            }
            continue
        }
        let picks: [DayPut] = puts.filter { (p: DayPut) -> Bool in p.part == slot.part }
        let line: [DayPut] = dayLine(slot.items, ask.held, slot.part, picks)
        lines[si] = line
        // 裡面原本有站、標了留白的，這次算可以排（真的要留白的不在 ask.room）
        base.slots[si].clearRest()
        base.slots[si].items = line.compactMap { (p: DayPut) -> Stop? in
            return p.id.flatMap { (id: String) -> Stop? in findItem(old, id)?.it }
        }
    }
    var made: Trip = base
    if news > 0 {
        var day: WholeDay = WholeDay(day: ask.day)
        for (si, line) in lines {
            day.parts[old.slots[si].part] = WholePart(
                off: false, stops: line.compactMap { (p: DayPut) -> WholeStop? in dayWholeStop(p, old) })
        }
        let out: WholePlanOut = WholePlanOut(reply: "", warn: [], days: [day], left: [])
        switch buildWholeTrip(out, base, st, held: keptIds, repeats: false, closed: closed, parts: parts) {
        case .ok(let trip, let notes):
            made = trip
            cut += notes.cut
        case .redo:
            return nil
        case .fail:
            // 新的全被拿掉：有留下的站才照新順序套，不然這天會被清空
            if !puts.contains(where: { (p: DayPut) -> Bool in p.id != nil }) { return nil }
        }
    }

    var next: Trip = old
    for si in lines.keys {
        let slot: Slot = old.slots[si]
        let at: Slot? = made.slots.first { (s: Slot) -> Bool in s.day == slot.day && s.part == slot.part }
        // 原本就有的站用原本那一份，檢查的時候清掉的欄位不帶過來
        let items: [Stop] = (at?.items ?? []).map { (it: Stop) -> Stop in findItem(old, it.id)?.it ?? it }
        if items == slot.items { continue }
        next.slots[si].items = items
        next.slots[si].clearRest()
        if items.isEmpty { next.slots[si].leftEmpty() }
    }
    // 過了的時段裡還沒去的站：真的排到後面了才從原本那一格拿掉；AI 沒寫到、放不下的留在原位
    var landed: Set<String> = []
    for si in lines.keys {
        for it in next.slots[si].items { landed.insert(it.id) }
    }
    for si in next.slots.indices where next.slots[si].day == ask.day && lines[si] == nil {
        let before: Int = next.slots[si].items.count
        next.slots[si].items.removeAll { (it: Stop) -> Bool in
            return ask.late.contains(it.id) && landed.contains(it.id)
        }
        if next.slots[si].items.count != before && next.slots[si].items.isEmpty { next.slots[si].leftEmpty() }
    }
    if next.slots == old.slots { return nil }

    let after: Set<String> = usedIds(next)
    let gone: [Found] = free.filter { (x: Found) -> Bool in !after.contains(x.it.id) }
    var moved: [ReplanMove] = []
    for x in free {
        guard let now = findItem(next, x.it.id), now.s.part != x.s.part else { continue }
        moved.append(ReplanMove(id: x.it.id, n: x.it.n, from: x.s.part, to: now.s.part))
    }
    return DayAskPlan(next: next, gone: gone, fresh: replanFresh(old, next), moved: moved, cut: cut)
}

/// 排整趟的檢查吃的那種一站。原本就有的只要代號對得上
private func dayWholeStop(_ p: DayPut, _ old: Trip) -> WholeStop? {
    if let id = p.id {
        guard let it = findItem(old, id)?.it else { return nil }
        return WholeStop(
            id: id, n: it.n, local: it.kr, c: it.c, s: it.s, lat: it.lat, lng: it.lng, go: "", tip: "", why: "")
    }
    guard let idea = p.idea else { return nil }
    let x: AiPlace = idea.place
    // 資料包的須知照查過的那一份，不另外寫成 AI 講的
    return WholeStop(
        id: idea.packId, n: x.n, local: x.kr ?? "", c: Cat(rawValue: x.c ?? "") ?? .sight,
        s: StopSize(rawValue: x.s ?? "") ?? .S, lat: x.lat, lng: x.lng, go: "",
        tip: idea.packId == nil ? x.tip ?? "" : "", why: "")
}

/* ---------- 畫面上的字 ---------- */

/// AI 有回，但沒有能用的
let DAY_ASK_NONE: String = "AI 這次沒有排出別的，這天沒有動。可以再試一次。"

/// 問之前的說明。講的是請 AI 排的時候；手機排的另外寫在那一顆下面（dayPhoneNote）
let DAY_ASK_WHEN: String = "請 AI 換掉這天的幾站，排好先給你看，按確定才換。別天、鎖住、訂好、自己加的站，AI 都不會動。"

/// 「用手機排」那一顆下面的說明。首爾（pack）自己加的也不動，跟上面講的一樣，不用寫；
/// 別的城市手機只換順序，自己加的站也會換時段（dayHeld）
func dayPhoneNote(pack: Bool) -> String? {
    return pack ? nil : "手機只換順序，自己加的站也可能換時段。鎖住、訂好的不會動。"
}

/// 確認那張的標題
func dayAskTitle(_ day: Int, gone: Int, fresh: Int) -> String {
    if gone > 0 { return "第 \(day) 天會換掉 \(gone) 站" }
    return fresh > 0 ? "第 \(day) 天會多 \(fresh) 站" : "第 \(day) 天換個順序"
}

/// 確認那張的說明。只講這一次真的會發生的
func dayAskNote(gone: [Found], fresh: [Found]) -> String {
    var out: String = ""
    if !gone.isEmpty { out += "拿掉的不會放進下次再來。" }
    if fresh.contains(where: { (x: Found) -> Bool in x.it.ai == true }) {
        out += "標未核對的是 AI 找的，換上去之後會查地圖。"
    }
    return out + "按確定才換，換了可以復原。"
}

/// 換好之後提示條那一句
func dayAskSaid(_ day: Int, _ plan: DayAskPlan) -> String {
    var bits: [String] = []
    if !plan.fresh.isEmpty { bits.append("換上 \(plan.fresh.count) 站") }
    if !plan.gone.isEmpty { bits.append("拿掉 \(plan.gone.count) 站") }
    if bits.isEmpty { bits.append("只換了順序") }
    return "第 \(day) 天重排好了，" + bits.joined(separator: "、")
}

/// 換上的有吃的、他又有過敏或不吃的：提醒由 app 寫，AI 的 reply 不顯示。沒有就是 nil
func dayAskEatNote(_ st: Settings, _ fresh: [Found]) -> String? {
    let veg: Bool = st.avoid.contains(AVOID_VEG)
    let bad: [String] = st.allergy + st.avoid.filter { (a: String) -> Bool in a != AVOID_VEG }
    if bad.isEmpty && !veg { return nil }
    let eats: Bool = fresh.contains { (x: Found) -> Bool in [Cat.eat, .cafe, .night].contains(x.it.c) }
    if !eats { return nil }
    var head: String = veg ? "你吃素。" : ""
    if !bad.isEmpty { head += "你有不能吃的：\(bad.joined(separator: "、"))。" }
    return head + "新換上的吃的沒有核對過菜單，點之前先問店家。"
}

/// 手機排的那一句後面要講清楚：沒有問 AI。別的城市只換得了順序
func dayPhoneSaid(_ said: String, pack: Bool) -> String {
    let head: String = said.hasSuffix("。") ? String(said.dropLast()) : said
    return head + "。" + ASK_PHONE_NOTE + (pack ? "" : "，只換順序")
}
