// 排整趟收到之後的檢查（2026-12-25，.vibe/排整趟規格.md 第 6 節那張表）。
// AI 回來的東西不直接信：在路上的時段排了東西、一天太多主要景點、一段太多站、離太遠、排了兩次、
// 動到鎖住的站，手機先過一遍，改了什麼、拿掉什麼都記下來給使用者看。不分城市，同一套。
// 這裡只算出新的一趟，不換上去。換上去由呼叫端包在 act(undoable: true) 裡，放不下的舊站走 settleReplan。
// 純函式，不連網。
import Foundation

/// 離市中心直線這麼遠（公里）以內才收。選到一大區（沖繩、北海道）的照那一區的大小（cityReachKm），取大的
let WHOLE_REACH_KM: Double = 150

/// AI 沒寫為什麼排這一站時放的那一句（跟聊天加的站同一句）
let WHOLE_AI_WHY: String = "AI 提的，還沒核對過"
/// AI 從資料包挑的、沒說為什麼
let WHOLE_PACK_WHY: String = "AI 從查過的地點裡挑的"

/// 沒排成時畫面上講的那一句（規格第 8 節）。原本中間有「沒有扣次數」：新手沒聽過有次數，2026-12-25 拿掉
let WHOLE_FAIL_TEXT: String = "這次沒排成。再試一次"

private let WHOLE_NAME_MAX: Int = 40
private let WHOLE_LOCAL_MAX: Int = 60
private let WHOLE_TIP_MAX: Int = 80
private let WHOLE_WHY_MAX: Int = 60
private let WHOLE_GO_MAX: Int = 80

/// 排好之後要給使用者看的註記
struct WholeNotes: Codable, Hashable, Sendable {
    var reply: String = ""  // AI 講的話
    var warn: [String] = []  // 這趟要先知道的事（AI 照日期想的，沒核對）
    var left: [String] = []  // AI 說排不進去的、為什麼
    var cut: [String] = []  // 手機拿掉的：排在在路上的時段、那一段放不下、離太遠。畫面上跟 left 放同一塊
    var fixed: [String] = []  // 手機改過、站還在的：改成小地方、移到別段；還有排了兩次只留第一次的
    var noSpot: [String] = []  // 排進去了、但 AI 沒給位置的站名
}

/// 沒排成的原因
enum WholeFail: String, Equatable, Sendable {
    /// 一站都沒有（回來的是空的，或每一站都被檢查拿掉了）
    case empty
}

enum WholeBuilt: Equatable, Sendable {
    /// 排好的新一趟（還沒換上去）和註記
    case ok(Trip, WholeNotes)
    /// 鎖住、去過的站被動到：整份不用，再叫 AI 一次。第二次還是就報錯。字是哪一站，寫紀錄用
    case redo(String)
    /// 報錯，行程不動，這次不算額度
    case fail(WholeFail)
}

/// 比對是不是同一個地方：全形半形、大小寫、空白、標點都不算
func wholeKey(_ s: String) -> String {
    let flat: String = s.precomposedStringWithCompatibilityMapping.lowercased()
    let key: String = flat.filter { (ch: Character) -> Bool in ch.isLetter || ch.isNumber }
    return key.isEmpty ? flat : key
}

/// 第 day 天的 part 在 wholeFrame 裡的位置
private func wholeIndex(_ day: Int, _ part: Part) -> Int {
    return (day - 1) * PARTS.count + (PARTS.firstIndex(of: part) ?? 0)
}

/// AI 照順序寫的一站，和它寫在哪
private struct WholeEntry {
    let day: Int
    let part: Part
    let stop: WholeStop
    let tok: String  // 這一站在 AI 那份裡的記號，用來認「前一站還是不是原本那一站」
    let heldId: String?  // 它其實是要留著的哪一站
}

/// 資料包的地點：名字、位置、須知都用查過的那一份，AI 寫的須知另外放（沒核對）
private func wholePackStop(_ p: Place, _ s: WholeStop) -> Stop {
    var it: Stop = planToStop(p, s.why.isEmpty ? WHOLE_PACK_WHY : wholeClip(s.why, WHOLE_WHY_MAX))
    it.go = s.go.isEmpty ? nil : wholeClip(s.go, WHOLE_GO_MAX)
    it.aiTip = s.tip.isEmpty ? nil : wholeClip(s.tip, WHOLE_TIP_MAX)
    return it
}

/// AI 自己提的地點：跟聊天裡 add 進來的站同一種（ai 是 true）。seen 留 nil，就是還沒查過地圖，
/// 之後整趟對地圖（PlaceVetTrip.swift 的 vetStops、vetStopApply）會找到它、把結果寫回來
private func wholeAiStop(_ s: WholeStop) -> Stop {
    var it: Stop = Stop(
        id: newId("ai"),
        n: wholeClip(s.n, WHOLE_NAME_MAX),
        kr: wholeClip(s.local, WHOLE_LOCAL_MAX),
        a: nil,
        s: s.s,
        c: s.c,
        lat: s.lat,
        lng: s.lng,
        tip: s.tip.isEmpty ? nil : wholeClip(s.tip, WHOLE_TIP_MAX),
        status: .kept,
        swaps: 0,
        why: s.why.isEmpty ? WHOLE_AI_WHY : wholeClip(s.why, WHOLE_WHY_MAX),
        ai: true
    )
    it.go = s.go.isEmpty ? nil : wholeClip(s.go, WHOLE_GO_MAX)
    return it
}

/// 這個城市收多遠
private func wholeReach(_ c: CityInfo) -> Double {
    return max(WHOLE_REACH_KM, cityReachKm(c))
}

/// 資料包的地點那天那個時段不開的原因，有開、沒資料是 nil
func wholeShut(
    _ start: String, _ day: Int, _ part: Part, _ id: String, _ closed: ClosedCheck, _ parts: PartCheck
) -> String? {
    return closedOnTripDay(start, day, id, closed) ?? closedAtTripPart(start, day, part, id, parts)
}

func wholeShutText(_ name: String, _ day: Int, _ part: Part, _ why: String) -> String {
    return "「\(name)」：第 \(day) 天\(PART[need: part])不開（\(why)），沒有排。"
}

/// AI 排的那一份加原本的這一趟 → 排好的新一趟和註記。old 是原本的（新開的給 blankTrip(draft)）；
/// base 是平常的我；held 是不能動的站（沒給就是鎖住的和去過的，要跟叫 wholePlanPrompt 時給的一樣）；
/// now 有給（旅途中）時已經過了的時段整段不動；on 是今天，記在 planAt。
/// 規格第 6 節每一列：
/// - 在路上、使用者沒空（或已經過了）的時段排了東西：拿掉，記在 cut。沒空那段原本有的站原樣留著
/// - 一天超過 2 個主要景點（節奏輕鬆的 1 個）：多的改成小地方，站留著
/// - 一段超過上限：多的移到同一天還有位子的時段（先看隔壁，順序才不會亂），都滿了就拿掉記在 cut
/// - 離市中心超過 150 公里：拿掉
/// - 資料包的地點那天、那個時段不開：拿掉，記在 cut
/// - 同一個地方排了兩次：留第一次
/// - 鎖住、去過的站不在原本那一天那一段：回 .redo
/// - 一站都沒有：回 .fail(.empty)
/// 這趟的其他東西（花費、清單、代號、問了幾句）都照 old 留著
func buildWholeTrip(
    _ out: WholePlanOut, _ old: Trip, _ base: Settings, held: Set<String>? = nil, now: TripNow? = nil,
    on: String = todayISO(), closed: ClosedCheck = closedByFacts, parts: PartCheck = partClosedByFacts
) -> WholeBuilt {
    let st: Settings = tripSettings(base, old.tweaks)
    let cap: Int = wholePartMax(st)
    let bigMax: Int = wholeBigMax(st)
    let city: CityInfo = old.cityNow
    let reach: Double = wholeReach(city)
    let frame: [Slot] = wholeFrame(old)
    if frame.isEmpty { return .fail(.empty) }
    let wanted: Set<String> = held ?? wholeHeld(old)

    /* 每一格先看能不能排；不能排的原樣留著，能排的清空等 AI 那份放進來 */
    var grid: [[Stop]] = []
    var open: [Bool] = []
    var keptAt: [String: Int] = [:]  // 要留著的站 → 它在哪一格
    var keptByName: [String: String] = [:]  // 名字 → 要留著的那一站的代號（AI 忘了帶 id 時照名字認）
    var taken: Set<String> = []  // 已經在這趟裡的地方，排第二次的不收
    for i in frame.indices {
        let s: Slot = frame[i]
        let usable: Bool = s.off != true && !slotPast(now, s.day, s.part) && !partBusy(old, s.day, s.part)
        open.append(usable)
        if !usable {
            grid.append(s.items)
            for it in s.items {
                taken.insert("id:" + it.id)
                taken.insert("n:" + wholeKey(it.n))
            }
            continue
        }
        grid.append([])
        for it in s.items where wanted.contains(it.id) {
            keptAt[it.id] = i
            let key: String = wholeKey(it.n)
            if keptByName[key] == nil { keptByName[key] = it.id }
        }
    }

    /* AI 那份攤平，照它寫的順序 */
    var entries: [WholeEntry] = []
    for d in out.days {
        for part in PARTS {
            guard let got = d.parts[part] else { continue }
            for stop in got.stops {
                var heldId: String? = nil
                if let id = stop.id, keptAt[id] != nil {
                    heldId = id
                } else if let id = keptByName[wholeKey(stop.n)] {
                    heldId = id
                }
                let tok: String = "t\(entries.count)"
                entries.append(WholeEntry(day: d.day, part: part, stop: stop, tok: tok, heldId: heldId))
            }
        }
    }

    /* 鎖住、去過的站：AI 第一次寫到它的地方要是原本那一格，沒寫到也算動到 */
    var sawAt: [String: Int] = [:]
    for e in entries {
        guard let id = e.heldId, sawAt[id] == nil else { continue }
        let inTrip: Bool = e.day >= 1 && e.day <= old.days
        sawAt[id] = inTrip ? wholeIndex(e.day, e.part) : -1
    }
    for i in frame.indices where open[i] {
        for it in frame[i].items where keptAt[it.id] != nil {
            if sawAt[it.id] != i { return .redo(it.n) }
        }
    }

    /* 一站一站放進去 */
    var notes: WholeNotes = WholeNotes(reply: out.reply, warn: out.warn, left: out.left)
    var fresh: Set<String> = []  // 這次新排進來的站
    var placedHeld: Set<String> = []
    var tokOf: [String: String] = [:]  // 站的代號 → 它在 AI 那份裡的記號
    var prevTok: [String: String] = [:]  // 站的代號 → AI 那份裡它前面那一站的記號（同一天）。那天第一站沒有
    var lastTok: [Int: String] = [:]
    for e in entries {
        let before: String? = lastTok[e.day]
        lastTok[e.day] = e.tok
        let name: String = wholeClip(e.stop.n, WHOLE_NAME_MAX)
        if e.day < 1 || e.day > old.days {
            notes.cut.append("「\(name)」：這趟沒有第 \(e.day) 天，沒有排。")
            continue
        }
        let i: Int = wholeIndex(e.day, e.part)
        if let id = e.heldId {
            // 留著的站原樣放回去；AI 又寫了一次的不管
            guard !placedHeld.contains(id), let x = findItem(old, id) else { continue }
            var it: Stop = x.it
            // 前一站多半換了，舊的「從上一站怎麼來」不能留；AI 這次有寫就用這次的
            it.go = e.stop.go.isEmpty ? nil : wholeClip(e.stop.go, WHOLE_GO_MAX)
            grid[i].append(it)
            placedHeld.insert(id)
            taken.insert("id:" + id)
            taken.insert("n:" + wholeKey(it.n))
            tokOf[id] = e.tok
            if let b = before { prevTok[id] = b }
            continue
        }
        if !open[i] {
            var why: String = "已經過了"
            if frame[i].off == true {
                why = "在路上"
            } else if partBusy(old, e.day, e.part) {
                why = "你沒空"
            }
            notes.cut.append("「\(name)」：第 \(e.day) 天\(PART[need: e.part])\(why)，沒有排。")
            continue
        }
        // 帶 id 的對回資料包；這趟沒有這個 id、或那個地方已經不開了，就當一般 AI 加的站
        var place: Place? = nil
        if let id = e.stop.id, let p = placeOf(id, old), factOf(p.id)?.gone == nil { place = p }
        var keys: [String] = ["n:" + wholeKey(place?.n ?? e.stop.n)]
        if let p = place { keys.append("id:" + p.id) }
        if keys.contains(where: { (k: String) -> Bool in taken.contains(k) }) {
            notes.fixed.append("「\(name)」排了兩次，留第一次")
            continue
        }
        if let p = place, let why = wholeShut(old.start, e.day, e.part, p.id, closed, parts) {
            notes.cut.append(wholeShutText(p.n, e.day, e.part, why))
            continue
        }
        // 資料包的位置是查過的，不用看；AI 給的位置太遠就不收
        if place == nil, city.isLocated, let lat = e.stop.lat, let lng = e.stop.lng {
            let far: Double = linkKm((lat: city.lat, lng: city.lng), (lat: lat, lng: lng))
            if far > reach {
                notes.cut.append("「\(name)」：離\(city.name)超過 \(Int(reach)) 公里，沒有排。")
                continue
            }
        }
        var it: Stop = wholeAiStop(e.stop)
        if let p = place { it = wholePackStop(p, e.stop) }
        for k in keys { taken.insert(k) }
        grid[i].append(it)
        fresh.insert(it.id)
        tokOf[it.id] = e.tok
        if let b = before { prevTok[it.id] = b }
    }

    /* 一段超過上限：新排的站移到同一天還有位子的時段 */
    for day in stride(from: 1, through: old.days, by: 1) {
        for pi in PARTS.indices {
            let i: Int = wholeIndex(day, PARTS[pi])
            if !open[i] { continue }
            while grid[i].count > cap {
                let movable: [Int] = grid[i].indices.filter { (ii: Int) -> Bool in fresh.contains(grid[i][ii].id) }
                guard let firstAt = movable.first, let lastAt = movable.last else { break }
                // 隔壁的時段：下一段、上一段。再來才是隔一段的（上午和晚上）
                var toNext: Int? = nil
                var toPrev: Int? = nil
                var toSkip: Int? = nil
                if pi + 1 < PARTS.count, open[i + 1], grid[i + 1].count < cap { toNext = i + 1 }
                if pi > 0, open[i - 1], grid[i - 1].count < cap { toPrev = i - 1 }
                if pi == 0, PARTS.count > 2, open[i + 2], grid[i + 2].count < cap { toSkip = i + 2 }
                if pi == PARTS.count - 1, pi >= 2, open[i - 2], grid[i - 2].count < cap { toSkip = i - 2 }
                // 兩邊都有位子就放比較空的那邊，一樣空放後面
                if let a = toNext, let b = toPrev, grid[b].count < grid[a].count { toNext = nil }
                if let to = toNext {
                    // 這一段最後一站接到下一段最前面，走的順序不變
                    let it: Stop = grid[i].remove(at: lastAt)
                    grid[to].insert(it, at: 0)
                    notes.fixed.append(wholeMovedText(day, PARTS[pi], frame[to].part, cap, it.n))
                } else if let to = toPrev {
                    // 這一段第一站接到上一段最後面
                    let it: Stop = grid[i].remove(at: firstAt)
                    grid[to].append(it)
                    notes.fixed.append(wholeMovedText(day, PARTS[pi], frame[to].part, cap, it.n))
                } else if let to = toSkip {
                    let it: Stop = grid[i].remove(at: lastAt)
                    grid[to].append(it)
                    notes.fixed.append(wholeMovedText(day, PARTS[pi], frame[to].part, cap, it.n))
                } else {
                    let it: Stop = grid[i].remove(at: lastAt)
                    fresh.remove(it.id)
                    notes.cut.append("「\(it.n)」：第 \(day) 天排太滿，放不下，沒有排。")
                }
            }
        }
    }

    /* 移到別段之後才碰到不開的：拿掉 */
    for i in frame.indices where open[i] {
        for it in grid[i] where fresh.contains(it.id) && it.ai != true {
            guard let why = wholeShut(old.start, frame[i].day, frame[i].part, it.id, closed, parts) else { continue }
            grid[i].removeAll { (x: Stop) -> Bool in x.id == it.id }
            fresh.remove(it.id)
            notes.cut.append(wholeShutText(it.n, frame[i].day, frame[i].part, why))
        }
    }

    /* 一天超過 bigMax 個主要景點：留著的先算，新排的多出來的改成小地方 */
    for day in stride(from: 1, through: old.days, by: 1) {
        var bigs: Int = 0
        for part in PARTS {
            for it in grid[wholeIndex(day, part)] where !fresh.contains(it.id) && isBig(it) { bigs += 1 }
        }
        for part in PARTS {
            let i: Int = wholeIndex(day, part)
            for ii in grid[i].indices where fresh.contains(grid[i][ii].id) && isBig(grid[i][ii]) {
                if bigs < bigMax {
                    bigs += 1
                    continue
                }
                grid[i][ii].s = .S
                notes.fixed.append("第 \(day) 天大站超過 \(bigMax) 個，「\(grid[i][ii].n)」改成小站，還在行程裡")
            }
        }
    }

    if fresh.isEmpty { return .fail(.empty) }

    /* 「從上一站怎麼來」：前一站不是 AI 寫的時候那一站了，就清掉，不留過期的。
       留下來的記住是從哪一站過來寫的（goFrom）：之後使用者搬了站、拿掉前一站，畫面就不再顯示（WholeGo.swift） */
    for day in stride(from: 1, through: old.days, by: 1) {
        var before: String? = nil
        var prevId: String? = nil
        for part in PARTS {
            let i: Int = wholeIndex(day, part)
            for ii in grid[i].indices {
                let id: String = grid[i][ii].id
                // 沒有記號的是原樣留著的時段裡的站，不碰
                guard let tok = tokOf[id] else {
                    before = "x" + id
                    prevId = id
                    continue
                }
                if grid[i][ii].go != nil && prevTok[id] != before { grid[i][ii].go = nil }
                grid[i][ii].goFrom = grid[i][ii].go == nil ? nil : (prevId ?? WHOLE_GO_HOME)
                before = tok
                prevId = id
            }
        }
    }

    /* 換上新的站，其他照原本的 */
    var next: Trip = old
    var slots: [Slot] = frame
    for i in slots.indices {
        slots[i].items = grid[i]
        if open[i] { slots[i].rest = false }
        for it in grid[i] where fresh.contains(it.id) && it.lat == nil { notes.noSpot.append(it.n) }
    }
    next.slots = slots
    next.planBy = PlanBy.ai
    next.planAt = on
    // 剛排好那張卡要重新出現
    next.planMark = nil
    next.planTweaks = old.tweaks ?? []
    // 照那句改過的站被整趟換掉了，不帶
    next.wishChanges = nil
    // 註記跟著這一版存：關掉 app 再開、復原都還對得上
    next.planNotes = notes
    return .ok(next, notes)
}

private func wholeMovedText(_ day: Int, _ from: Part, _ to: Part, _ cap: Int, _ name: String) -> String {
    return "第 \(day) 天\(PART[need: from])超過 \(cap) 站，「\(name)」移到\(PART[need: to])"
}
