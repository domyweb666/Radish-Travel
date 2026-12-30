// 排整趟：請 AI 一次把整趟排好的提示詞，和讀它回來的那一份（2026-12-25，.vibe/排整趟規格.md 第 4、5、9、11 節）。
// 提示詞照博多、首爾、東京、曼谷、高松實測過的那一版（.claude/tmp/hakata-test/whole2.py），再補規格第 5 節那三條。
// 這裡只組字、讀字，不連網。AI 回來的東西不直接信，收到之後的檢查在 WholePlanCheck.swift。
// 住哪一家不送：行程、使用者打的字裡的住宿名稱都換成「住的地方」（StayStop.swift）。
import Foundation

/* ---------- 上限 ---------- */

/// 一段最多幾站，吃飯也算。首爾實測一天排了 8 站太滿，所以寫死
let WHOLE_PART_MAX: Int = 3
/// 節奏選「輕鬆」的，一段最多幾站
let WHOLE_PART_MAX_SLOW: Int = 2
/// 一天最多幾個主要景點（跟 warnings、聊天的提示詞同一條）
let WHOLE_BIG_MAX: Int = 2
/// 節奏選「輕鬆」的，一天最多幾個主要景點（PACE_TEXT 寫的「一天只排一個主要景點」）
let WHOLE_BIG_MAX_SLOW: Int = 1
/// 送後端時住哪一帶最多幾個字（UTF-16），超過整包退回
let WHOLE_BASE_MAX: Int = 40
/// 「這趟要先知道的事」最多幾條
let WHOLE_WARN_MAX: Int = 8
/// 「排不進去的」最多幾條
let WHOLE_LEFT_MAX: Int = 20
/// 重排時附的那一句最多幾個字
let WHOLE_NOTE_MAX: Int = 200
/// 籃子（想去但還沒排）最多送幾個、每個最多幾個字
let WHOLE_BASKET_MAX: Int = 20
let WHOLE_BASKET_NAME_MAX: Int = 60
/// AI 寫的每一句最多留幾個字，免得一句話塞滿畫面
private let WHOLE_LINE_MAX: Int = 200
private let WHOLE_REPLY_MAX: Int = 600

/// 這趟一段最多幾站。st 是套過這趟調整的（tripSettings）
func wholePartMax(_ st: Settings) -> Int {
    return st.pace == .slow ? WHOLE_PART_MAX_SLOW : WHOLE_PART_MAX
}

/// 這趟一天最多幾個主要景點。st 是套過這趟調整的（tripSettings）
func wholeBigMax(_ st: Settings) -> Int {
    return st.pace == .slow ? WHOLE_BIG_MAX_SLOW : WHOLE_BIG_MAX
}

/* ---------- 請 AI 重排之前那一句：哪些站不會動 ---------- */

/// 有整理好資料的城市（首爾）：自己加的站也釘在原位（dayHeld）。畫面用 wholeRedoKeeps，會照城市挑對的那一句
let WHOLE_REDO_KEEPS: String = "鎖住、去過、訂好、自己加的站，還有你寫過時間、備註、標了要先訂的站，都不會動。排完可以復原。想讓自己加的站換天，先自己移過去。"
/// 其他城市：自己加的站沒有釘住（dayHeld），不能講成不會動
let WHOLE_REDO_KEEPS_CITY: String = "鎖住、去過、訂好的站，還有你寫過時間、備註、標了要先訂的站，都不會動。排完可以復原。其他自己加的站可能換掉，換掉的放進下次再來；想留著就先鎖住。"

func wholeRedoKeeps(_ t: Trip) -> String {
    return t.hasPack ? WHOLE_REDO_KEEPS : WHOLE_REDO_KEEPS_CITY
}

/* ---------- 這趟的條件：聊天、換一站、重排一天、附近、下雨、排整趟都帶（2026-12-29，客群模擬卡點 1、4、8、12） ---------- */

/// 第 day 天的 part 使用者說沒空
func partBusy(_ t: Trip, _ day: Int, _ part: Part) -> Bool {
    return (t.busy ?? []).contains { (x: TripBusy) -> Bool in x.day == day && x.part == part }
}

/// 沒空的那幾段：「第 2 天上午、第 3 天下午」。照順序、不重複，超出天數的不算。沒有是空字串
func tripBusyText(_ t: Trip) -> String {
    var bits: [String] = []
    for day in stride(from: 1, through: t.days, by: 1) {
        for part in PARTS where partBusy(t, day, part) { bits.append("第 \(day) 天\(PART[need: part])") }
    }
    return bits.joined(separator: "、")
}

/// 使用者留白、裡面沒有站的那幾段：「第 2 天上午」。wholeRests 同一條規則
func tripRestText(_ t: Trip, _ now: TripNow? = nil) -> String {
    let frame: [Slot] = wholeFrame(t)
    let at: [Int] = wholeRests(t, frame, now).sorted()
    return at.map { (i: Int) -> String in "第 \(frame[i].day) 天\(PART[need: frame[i].part])" }.joined(separator: "、")
}

/// 這一站自己記的時間，接在站名後面給 AI 看：「（19:30 訂好）」「（17:00）」。沒有是空字串
func stopTimeTag(_ it: Stop) -> String {
    let book: String = (it.bookAt ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    if !book.isEmpty { return "（訂 \(wholeClip(book, 20))）" }
    let clock: String = (it.clock ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    return clock.isEmpty ? "" : "（\(wholeClip(clock, 20))）"
}

/// 「這趟特別想要的」那句有沒有講到誰過敏。「沒有過敏」這種不算
func wishSaysAllergy(_ wish: String) -> Bool {
    // 跟吃的站提醒用同一份規則（AllergyTalk.swift）
    return saysAllergy(wish)
}

/// 「這趟特別想要的」送給 AI 的樣子：壓成一行、截到上限、住處的名字換掉。沒寫是空字串
func tripWishText(_ trip: Trip) -> String {
    return textHidingStay(wholeClip(oneLine(trip.wish ?? ""), TRIP_WISH_MAX), trip)
}

/// 中途換住的地方，講給 AI 聽：「第 4 天晚上起住緯度 34.67、經度 135.50 附近」。
/// 只有大概的位置，名字和地址不寫；沒查到位置的講不知道在哪。沒換過是空字串。trip 要給原本那一份
func tripStaysText(_ trip: Trip) -> String {
    guard let stays = staysClean(trip.stays, days: trip.days) else { return "" }
    let bits: [String] = stays.map { (x: TripStay) -> String in
        guard let spot = x.spot, let area = wholeSpotArea(spot) else {
            return "第 \(x.from) 天晚上起換到別的地方住，在哪還不知道"
        }
        return "第 \(x.from) 天晚上起住\(area)"
    }
    return bits.joined(separator: "、")
}

/// 頭尾兩天上午、下午都排得了，就跟中間的天一樣可以排主要景點。
/// now 有給（旅途中）時，上午或下午已經過了的不算：今天才出發、下午才按排的，不能再講上午下午都有空
func wholeEdgeFull(_ t: Trip, _ day: Int, now: TripNow? = nil) -> Bool {
    if day != 1 && day != t.days { return false }
    if slotPast(now, day, .am) || slotPast(now, day, .pm) { return false }
    let open: [Part] = endsOpenParts(t.days, t.arrive, t.leaveNow, day, early: t.early == true)
    return open.contains(.am) && open.contains(.pm) && !partBusy(t, day, .am) && !partBusy(t, day, .pm)
}

/// 這趟的條件整理成一段，接在送給 AI 的習慣後面（線上的後端會丟掉不認得的欄位，habit 本來就會送）。都沒有是空字串。
/// whole 是排整趟那條路：跟誰去、幾歲、想要的那句已經有自己的欄位，不重複；多講步調和頭尾兩天。
/// trip 要給原本那一份（藏過住處的沒有位置），st 是套過這趟調整的；now 有給（旅途中）時已經過了的時段不算在留白裡
func tripHabitText(_ trip: Trip, _ st: Settings, whole: Bool = false, now: TripNow? = nil) -> String {
    var out: [String] = []
    var head: [String] = []
    let who: String = whoText(trip.who, oneLine(trip.kidAge ?? ""))
    if !whole && !who.isEmpty { head.append(who) }
    if trip.hired == true {
        head.append("全程包車，有司機開（站和站之間的交通寫包車，不要寫大眾運輸，也不要叫他自己開車）")
    } else if trip.drive == true {
        head.append("全程自己開車（站和站之間的交通寫開車，不要寫大眾運輸）")
    }
    if !head.isEmpty { out.append("這趟：" + head.joined(separator: "、")) }
    let busy: String = tripBusyText(trip)
    if !busy.isEmpty { out.append("\(busy)他有事、沒空，不要排站") }
    let depart: String = departHabit(trip)
    if !depart.isEmpty { out.append(depart) }
    let stays: String = tripStaysText(trip)
    if !stays.isEmpty {
        var line: String = "住的地方中途會換："
        if !whole, let area = wholeHomeArea(trip, st) { line += "一開始住\(area)、" }
        line += stays + "。換的那天早上從舊的出發、晚上回新的。位置都是大概的，回覆裡不要寫座標"
        out.append(line)
    } else if !whole, let spot = trip.staySpot, let area = wholeSpotArea(spot) {
        out.append("住在\(area)。先想清楚這是城市的哪一帶，回覆講那一帶的名字，不要講成別的帶，也不要寫座標")
    }
    if whole {
        let rest: String = tripRestText(trip, now)
        if !rest.isEmpty { out.append("\(rest)他要留白，不要排站") }
        if wholeBigMax(st) == WHOLE_BIG_MAX_SLOW {
            out.append("他要輕鬆的步調：一天最多 \(WHOLE_BIG_MAX_SLOW) 個主要景點（s 是 L），其他都排小地方（S）")
        }
        if trip.depart == nil && wholeEdgeFull(trip, trip.days, now: now) {
            out.append("最後一天晚上才走，上午、下午都有空，可以排主要景點")
        }
        if trip.days > 1 && wholeEdgeFull(trip, 1, now: now) { out.append("第 1 天一早就到，上午、下午都有空，可以排主要景點") }
        return out.joined(separator: "；")
    }
    let wish: String = tripWishText(trip)
    if !wish.isEmpty {
        out.append("這趟特別想要的（他自己打的）：" + wish)
        // 後端看到「過敏：」這三個字，才會叫 AI 每次動到吃的都提醒（radish-ai 的 prompt.ts），不要改
        if wishSaysAllergy(wish) { out.append("這趟有人過敏：照上面那句，主打那些食材的店不要排") }
    }
    return out.joined(separator: "；")
}

/* ---------- 這趟的框：哪幾天、哪幾段、哪些不能動 ---------- */

/// 這趟每一天每個時段各一格，照第幾天、上午下午晚上排（第 d 天的 part 在 (d-1)*3 + 第幾段）。
/// 原本就有的那一格原樣拿來（在路上、留白、裡面的站都在）；沒有的照到離時間補（endsOpenParts）。
/// 不直接用 blankTrip 重做：有拔起來的站的時段，改過到離時間之後還開著（reslotEnds），重做會把去過的紀錄關掉
func wholeFrame(_ t: Trip) -> [Slot] {
    var out: [Slot] = []
    for day in stride(from: 1, through: t.days, by: 1) {
        let open: [Part] = endsOpenParts(t.days, t.arrive, t.leaveNow, day, early: t.early == true)
        for part in PARTS {
            let had: Slot? = t.slots.first { (s: Slot) -> Bool in s.day == day && s.part == part }
            if let slot = had {
                out.append(slot)
            } else {
                out.append(Slot(day: day, part: part, off: open.contains(part) ? nil : true, rest: false, items: []))
            }
        }
    }
    return out
}

/// 住哪一帶，排整趟送給 AI 的那幾個字。每個城市同一條規則：查到位置的送大概的座標；
/// 沒查到、但有選過哪一帶的（有資料包的城市）送那一帶的名字；都沒有是 nil，不送。
/// 座標只留小數兩位，前後差大約一公里。名字和地址不在裡面。trip 要給原本那一份，藏過住處的沒有位置
func wholeHomeArea(_ trip: Trip, _ st: Settings) -> String? {
    if let spot = trip.staySpot, let area = wholeSpotArea(spot) { return area }
    if !trip.hasPack { return nil }
    // 沒選過就不送：app 先當作住明洞是拿來算路程的，不是他說的
    if trip.base == nil && !toldOf(st).contains(.base) { return nil }
    let name: String = hotelPt(st, trip).n.trimmingCharacters(in: .whitespacesAndNewlines)
    return name.isEmpty ? nil : name
}

/// 查到的住處寫成大概的位置。座標怪怪的是 nil
private func wholeSpotArea(_ spot: StaySpot) -> String? {
    guard spot.lat.isFinite, spot.lng.isFinite, abs(spot.lat) <= 90, abs(spot.lng) <= 180 else { return nil }
    return "緯度 \(wholeRough(spot.lat))、經度 \(wholeRough(spot.lng)) 附近"
}

/// 送後端 base 那一欄：第一間在哪一帶，中途換過的多講一句第幾晚起換地方（住哪一帶寫在 tripHabitText）。
/// 加了會超過 WHOLE_BASE_MAX 就只寫第一間
func wholeBaseField(_ trip: Trip, _ st: Settings) -> String? {
    guard let area = wholeHomeArea(trip, st) else { return nil }
    guard let first = staysClean(trip.stays, days: trip.days)?.first else { return area }
    let long: String = area + "（第 \(first.from) 天晚上起換地方住）"
    return long.utf16.count <= WHOLE_BASE_MAX ? long : area
}

private func wholeRough(_ x: Double) -> String {
    return String(format: "%.2f", locale: Locale(identifier: "en_US_POSIX"), x)
}

/// 排整趟、重排時不動的站：鎖住的、去過（拔起來）的。
/// 要連訂好的、有照片或寫過一句的也留著，呼叫端自己傳 tripHeld(t, checks) 進 held
func wholeHeld(_ t: Trip) -> Set<String> {
    var out: Set<String> = []
    for x in allItems(t) where stopLocked(x.it) || x.it.status == .pulled { out.insert(x.it.id) }
    return out
}

/* ---------- 提示詞 ---------- */

/// 給人看的一句話最多留 n 個字：太長就在標點處收尾，前半段都沒有標點才切掉加「…」
func wholeCut(_ s: String, _ n: Int) -> String {
    let text: String = s.trimmingCharacters(in: .whitespacesAndNewlines)
    if text.count <= n || n < 2 { return text }
    let head: [Character] = Array(text.prefix(n))
    let half: Int = n / 2
    if let i = head.lastIndex(where: { (ch: Character) -> Bool in "。！？!?".contains(ch) }), i >= half {
        return String(head[...i])
    }
    if let i = head.lastIndex(where: { (ch: Character) -> Bool in "，；、,;".contains(ch) }), i >= half {
        return String(head[..<i])
    }
    return String(head.prefix(n - 1)) + "…"
}

/// 站名去掉後面括號裡的補充：「某某巨蛋（看演唱會）」是「某某巨蛋」。比對是不是同一個地方、查地圖用，畫面照原本的寫。
/// 去掉就沒有字的照原樣
func stopBareName(_ n: String) -> String {
    let bare: String = n.replacingOccurrences(of: "（[^（）]*）|\\([^()]*\\)", with: "", options: .regularExpression)
        .trimmingCharacters(in: .whitespacesAndNewlines)
    return bare.isEmpty ? n : bare
}

/// 幾個人以上要挑坐得下的店（跟後端 planPrompt.ts 的 MANY 一樣）
let WHOLE_MANY: Int = 8

/// 去頭尾空白，最多留 n 個字
func wholeClip(_ s: String, _ n: Int) -> String {
    return String(s.trimmingCharacters(in: .whitespacesAndNewlines).prefix(n))
}

/// 有資料包的城市附的候選清單，一行一個：
/// [p0] 景福宮(경복궁,大,古蹟與地標,鍾路・景福宮,週二休,第 2 天不開,讀過官方頁)
/// 歇業搬走的、使用者說過以後都不排的、開一趟選牌時沒留的、已經留在行程裡的不給
private func wholePackLines(_ t: Trip, _ st: Settings, _ skip: Set<String>) -> [String] {
    let unpicked: Set<String> = Set<String>(t.unpicked ?? [])
    var out: [String] = []
    for p in placesOf(t) {
        if skip.contains(p.id) || unpicked.contains(p.id) || banned(p, st) { continue }
        let fact: PlaceFact? = factOf(p.id)
        if fact?.gone != nil { continue }
        var bits: [String] = []
        if !p.kr.isEmpty { bits.append(p.kr) }
        bits.append(p.s == .L ? "大" : "小")
        bits.append(CAT[need: p.c])
        bits.append(AREA[need: p.a])
        var line: String = "[\(p.id)] \(p.n)(" + bits.joined(separator: ",") + closedTag(t, p.id)
        if p.b == true { line += ",要先訂" }
        // 只有讀過官方頁的才講讀過；二手來源、沒查到的都算沒核對
        line += fact?.status == FactStatus.official ? ",讀過官方頁" : ",沒核對"
        out.append(line + ")")
    }
    return out
}

/// 每一天哪幾段可以排，直接告訴 AI，不讓它自己從幾點到算
private func wholeDayLines(_ t: Trip, _ frame: [Slot], _ now: TripNow?) -> [String] {
    var out: [String] = []
    let rests: Set<Int> = wholeRests(t, frame, now)
    for day in stride(from: 1, through: t.days, by: 1) {
        var bits: [String] = []
        for part in PARTS {
            let slot: Slot? = frame.first { (s: Slot) -> Bool in s.day == day && s.part == part }
            if slot?.off == true {
                bits.append("\(part.rawValue) 在路上（標 off）")
            } else if partBusy(t, day, part) {
                bits.append("\(part.rawValue) 使用者沒空（標 off）")
            } else if slotPast(now, day, part) {
                bits.append("\(part.rawValue) 已經過了（標 off）")
            } else if rests.contains(where: { (i: Int) -> Bool in frame[i].day == day && frame[i].part == part }) {
                bits.append("\(part.rawValue) 使用者要留白（標 off）")
            } else {
                bits.append("\(part.rawValue) 可以排")
            }
        }
        let date: String = t.start.isEmpty ? "" : " " + tripDayLabel(t, day)
        out.append("  第 \(day) 天\(date)：" + bits.joined(separator: "、"))
    }
    return out
}

/// 留著不動的站，一行一個：「  第 2 天下午（pm）：[p9] 廣藏市場（去過了）」。在路上、沒空、已經過了的時段不列
private func wholeHeldLines(_ t: Trip, _ frame: [Slot], _ keep: Set<String>, _ now: TripNow?) -> [String] {
    var out: [String] = []
    for s in frame where s.off != true && !slotPast(now, s.day, s.part) && !partBusy(t, s.day, s.part) {
        for it in s.items where keep.contains(it.id) {
            let why: String = it.status == .pulled ? "去過了" : (stopLocked(it) ? "鎖住" : "使用者要留著")
            out.append("  第 \(s.day) 天\(PART[need: s.part])（\(s.part.rawValue)）：[\(it.id)] \(it.n)\(stopTimeTag(it))（\(why)）")
        }
    }
    return out
}

/// 排整趟的提示詞。trip 是要排的那一趟：新開的給 blankTrip(draft)（首爾也是），重排給現在這一趟。
/// 跟誰去、小孩幾歲、這趟特別想要的都從 trip 讀（who、kidAge、wish）。
/// basket 是「想去但還沒排」籃子裡的名字；held 是不能動的站（沒給就是鎖住的和去過的，wholeHeld）；
/// note 是重排時使用者附的一句；redo 是重排（會附上一版給 AI 參考）；now 有給（旅途中）時已經過了的時段不排
func wholePlanPrompt(
    _ trip: Trip, _ base: Settings, basket: [String] = [], held: Set<String>? = nil, note: String = "",
    redo: Bool = false, now: TripNow? = nil
) -> String {
    let t: Trip = tripHidingStay(trip, base)
    let st: Settings = tripSettings(base, t.tweaks)
    let pack: Bool = t.hasPack
    let city: CityInfo = t.cityNow
    let people: Int = t.people == 0 ? 1 : t.people
    let cap: Int = wholePartMax(st)
    let frame: [Slot] = wholeFrame(t)
    let keep: Set<String> = held ?? wholeHeld(t)

    /* 這趟 */
    var lines: [String] = ["- 城市：\(city.name)（\(city.country)）。"]
    if t.start.isEmpty {
        lines.append("- 共 \(t.days) 天，\(people) 個人。日期還沒定。")
    } else {
        let last: String = addDays(t.start, t.days - 1)
        lines.append(
            "- \(t.start)（\(weekday(t.start))）到 \(last)（\(weekday(last))），共 \(t.days) 天，\(people) 個人。")
    }
    lines.append("- 每天哪幾段可以排（am 上午、pm 下午、eve 晚上）：")
    lines.append(contentsOf: wholeDayLines(t, frame, now))
    let depart: String = departHabit(trip)
    if !depart.isEmpty { lines.append("- \(depart)。") }
    if let area = wholeHomeArea(trip, st) {
        lines.append("- 住\(area)一帶。先想清楚這是城市的哪一帶，不要當成他住在市中心或大車站旁邊。每天從這裡出發、回到這裡：最後一站（通常是晚餐）優先挑這一帶或回來路上的，不要離開了又繞回遠的地方；住處附近值得去的也排進去。使用者指定要去的地方照排，遠的集中在同一天。這是大概的位置，回覆裡不要寫座標。")
    }
    let stays: String = tripStaysText(trip)
    if !stays.isEmpty {
        lines.append("- 住的地方中途會換：\(stays)。換的那天早上從舊的出發、晚上回新的，之後每天從新的出發、回到新的。")
    }
    let who: String = whoText(t.who, t.kidAge)
    if !who.isEmpty {
        lines.append("- 跟誰去：\(who)。")
    } else {
        // 沒選跟誰去的舊行程，講他選過的那一種旅行
        let kind: String = kindLine(t)
        if !kind.isEmpty { lines.append("- " + kind) }
    }
    let tweak: String = tweakSummary(t)
    if !tweak.isEmpty { lines.append("- 這趟特別的地方：\(tweak)。") }

    /* 習慣、這趟想要的、籃子 */
    var told: Settings = habitHidingStay(st, trip)
    // 「以後都不排」的首爾地點，跟別的城市沒有關係，不送
    if !pack { told.learned.removeAll { (l: Learned) -> Bool in l.kind == .place } }
    var mid: String = "使用者的習慣：" + settingsSummary(told, pack: false) + "。"
    let wish: String = tripWishText(trip)
    if !wish.isEmpty { mid += "\n這趟想要的（使用者自己打的）：" + wish }
    var wanted: [String] = []
    for raw in basket {
        let name: String = textHidingStay(wholeClip(oneLine(raw), WHOLE_BASKET_NAME_MAX), trip)
        if !name.isEmpty && !wanted.contains(name) && wanted.count < WHOLE_BASKET_MAX { wanted.append(name) }
    }
    if !wanted.isEmpty {
        mid += "\n使用者存起來想去、還沒排的（優先排進去；排不進去的寫進 left，講原因）：" + wanted.joined(separator: "、")
    }

    /* 重排：不能動的站、附的那一句、上一版 */
    let heldLines: [String] = wholeHeldLines(t, frame, keep, now)
    if !heldLines.isEmpty {
        mid += "\n\n下面這幾站不能動。原封不動留在原本那一天那一段：stop 裡帶它的 id、名字照寫，不要移、不要換、不要拿掉。它們也算那一段的站數：\n"
        mid += heldLines.joined(separator: "\n")
    }
    if tripHasStayStop(trip) {
        mid += "\n寫「\(STAY_WORD)」的站是他的住處，叫什麼、確切在哪沒有給你，照樣叫它「\(STAY_WORD)」。"
    }
    let said: String = textHidingStay(wholeClip(oneLine(note), WHOLE_NOTE_MAX), trip)
    if redo {
        mid += "\n\n這是重排：使用者看過上一版，要你整趟重新排一次。"
        let before: String = allItems(t).isEmpty ? "" : planText(t)
        if !before.isEmpty { mid += "上一版給你參考，不用照它：\n" + before }
    }
    if !said.isEmpty { mid += "\n使用者另外說：" + said }

    /* 候選清單 */
    var idRule: String = ""
    if pack {
        let cand: [String] = wholePackLines(t, st, keep)
        if !cand.isEmpty {
            mid += "\n\napp 查過的地點（優先從這裡挑，挑了就在 stop 裡帶它的 id；清單外的真實地點也可以排，不帶 id）：\n"
            mid += cand.joined(separator: "\n")
            idRule = "\n- 清單裡寫了休館日、第幾天不開的，照日期對星期幾，不要排在不開的那天。"
        }
    }

    /* 規則 */
    var goRule: String = "- 站和站之間怎麼去，寫在 go：用什麼交通、大概幾分鐘，都標「估」。"
    if t.hired == true {
        goRule = "- 這趟全程包車，有司機開。站和站之間怎麼去，寫在 go：寫包車大概幾分鐘，標「估」，不要寫大眾運輸。"
    } else if t.drive == true {
        goRule = "- 這趟全程自己開車。站和站之間怎麼去，寫在 go：寫開車大概幾分鐘，標「估」，不要寫大眾運輸。"
    }
    var rules: [String] = [
        "- 每天分上午、下午、晚上三段。上面寫在路上、沒空、留白、已經過了的時段標 off，不要排東西。",
        "- 一天最多 \(wholeBigMax(st)) 個主要景點（s 是 L），其他是小地方（S）。到的那天和走的那天，上午、下午都可以排的話照一般的天排；不是的話只排小地方。",
        "- 一段最多 \(cap) 站，吃飯也算。寧可少排，不要排滿。",
        "- 午餐、晚餐都要排，寫真實存在、有店名的店，或一個有名字的市場、美食街。不要排「某某站附近的藥妝店」這種沒有名字的站，也不要把一樣東西（伴手禮、一道菜）當成一站。",
        "- 同一段的站要在同一帶。每一站都要是真實存在的地點，店名和分店名要對，不確定有沒有這家分店就寫總店或換一家。不確定有沒有這家店就不要排。",
        "- n 寫中文名，當地文字寫在 local；沒有中文名的店才照原名。n 裡只放這一個店名或地名，說明、比較寫在 tip。",
        "- 同一個地方整趟只排一次。真的要去兩次的（下午排隊買周邊、晚上看演唱會）可以排兩次，放在不同時段或不同天，n 在地名後面用括號寫這次去做什麼，例如「某某巨蛋（看演唱會）」。",
        "- 要先訂位、買票才進得去，或人多要包場的，那一站加 \"book\":true，其他不用寫。",
        "- 每一站給大概的經緯度（lat、lng），要在\(city.name)附近，不要排到 150 公里以外。",
        "- 你不知道即時資訊。營業時間、休館、票價、班次都沒有核對過，不要講成確定的事。",
        "- 照日期想：那幾天是不是假日、節慶、店會不會休、人會不會多、天氣怎樣，該提醒的寫進 warn。",
        "- 習慣裡寫的過敏、絕對不吃，講的是使用者自己：主打那些食材的店不要排。寫「以後都不排」的也不要排。",
        "- 同行的人裡有人不吃、過敏的，那一站要在 tip 講他可以吃什麼或怎麼避開；其他人想吃的照樣可以排。",
        "- 出國前要先辦的，例如那個國家要線上填的入境表、簽證或旅行許可、自己開車要的駕照譯本或國際駕照，你知道的就寫進 warn，並說要自己上官網確認。規定照他從哪裡出發看。在自己住的地方玩、或不確定有沒有這件事，就不要寫。",
        "- 點餐時要跟店員講的當地話（不吃什麼、不要辣），寫在那一站的 tip，後面附中文意思，不要只寫在 reply。",
        goRule,
    ]
    rules.append("- 有的日子整個地方會停下來：店不開、不能出門、機場也可能關，像峇里島的寧靜日。碰到或很靠近這種日子，寫進 warn；不確定是哪一天就說日期不確定，並叫他查那幾天機場和店家有沒有開。")
    rules.append("- 習慣裡寫了包車有司機、坐輪椅、有人懷孕的，照著排：包車的 go 寫包車；坐輪椅避開階梯、長坡、沒有電梯的樓層；懷孕不排生食、酒、刺激和顛簸的活動。有沒有階梯、電梯你沒核對過，在 tip 叫他先問。")
    if t.days > 1 {
        rules.append("- 第 \(t.days) 天要走：不要排離市區遠的一日遊，只排市區、住處附近或去機場、車站順路的。使用者指定那天要去的才照排，並在 warn 說時間很趕。")
    }
    if people >= WHOLE_MANY {
        rules.append("- 這趟有 \(people) 個人一起吃：挑坐得下的店（有大桌、包廂的，或美食街、市場），tip 寫要先問店家坐不坐得下 \(people) 個人、能不能訂。")
    }
    if (t.who ?? []).contains(TripWho.elders) {
        rules.append("- 這趟有長輩同行：少走路、少爬樓梯和坡，一站和一站之間留休息的時間。")
    }
    if (t.who ?? []).contains(TripWho.kids) {
        rules.append("- 這趟有小孩同行：照他的年紀挑去得了的地方，不要排太晚。")
    }
    rules.append("- reply、warn、tip、why、left 都用繁體字，不要出現簡體字，不要 markdown，不要表情符號。")

    /* 回的格式 */
    let idField: String = (pack || !heldLines.isEmpty) ? "\"id\":\"清單裡的 id，沒有就不寫\"," : ""
    let at: String = String(format: "\"lat\":%.1f,\"lng\":%.1f", city.lat, city.lng)
    let stop: String =
        "{" + idField
        + "\"n\":\"中文名\",\"local\":\"當地名稱\",\"c\":\"eat|shop|fun|sight|art|nature|cafe|night\",\"s\":\"L|S\","
        + at + ",\"go\":\"從上一站怎麼來（估）\",\"tip\":\"一句須知\",\"why\":\"對到使用者哪一條\",\"book\":true}"
    let format: String =
        "{\"reply\":\"給使用者看的話，五句內\",\n"
        + " \"warn\":[\"這趟要先知道的事，一句一條，最多 \(WHOLE_WARN_MAX) 條\"],\n"
        + " \"days\":[{\"day\":1,\"am\":{\"off\":true},\"pm\":{\"stops\":[" + stop + "]},\"eve\":{\"stops\":[]}}],\n"
        + " \"left\":[\"排不進去的、為什麼\"]}"

    var out: String = "你是旅遊行程 app「黑桃旅行」裡排行程的助手。照下面這位使用者的資料，把整趟排好。他從\(homeLand(HomeFrom.now))出發。\n\n"
    out += "這趟：\n" + lines.joined(separator: "\n") + "\n\n"
    out += mid + "\n\n"
    out += "規則：\n" + rules.joined(separator: "\n") + idRule + "\n\n"
    out += "只回一個 JSON 物件，不要有其他文字：\n" + format + "\n"
    return out
}

/* ---------- AI 回來的那一份 ---------- */

/// AI 排的一站。還沒對過資料包、還沒檢查，位置也只是它估的
struct WholeStop: Hashable, Sendable {
    var id: String?  // 資料包的代號，或要留著的那一站的代號。沒寫是 nil
    var n: String
    var local: String  // 當地名稱，沒寫是空字串
    var c: Cat
    var s: StopSize
    var lat: Double?  // 兩個都有、看起來像經緯度才留，不然兩個都是 nil
    var lng: Double?
    var go: String  // 從上一站怎麼來（估）
    var tip: String
    var why: String
    var book: Bool = false  // 要先訂位或買票。沒寫是 false
}

/// 一個時段。off 是 AI 說在路上；照不照它的看 app 自己算的（WholePlanCheck.swift）
struct WholePart: Hashable, Sendable {
    var off: Bool = false
    var stops: [WholeStop] = []
}

struct WholeDay: Hashable, Sendable {
    var day: Int
    var parts: [Part: WholePart] = [:]
}

struct WholePlanOut: Hashable, Sendable {
    var reply: String  // 給使用者看的話
    var warn: [String]  // 這趟要先知道的事
    var days: [WholeDay]
    var left: [String]  // AI 說排不進去的、為什麼
    var noSpot: [String] = []  // AI 沒給位置（或給的不像經緯度）的站名。站照樣留著

    /// 一共幾站
    var stopCount: Int {
        var n: Int = 0
        for d in days {
            for p in d.parts.values { n += p.stops.count }
        }
        return n
    }
}

private func wholeStr(_ v: Any?) -> String {
    guard let s = v as? String else { return "" }
    return s.trimmingCharacters(in: .whitespacesAndNewlines)
}

/// JSON 的數字，或寫成字的數字。true／false 不算（Apple 平台上 NSNumber 的布林也轉得成數字，要先看型別碼）
private func wholeNum(_ v: Any?) -> Double? {
    guard let v = v else { return nil }
    if let s = v as? String { return Double(s.trimmingCharacters(in: .whitespacesAndNewlines)) }
    if let n = v as? NSNumber {
        let code: String = String(cString: n.objCType)
        if code == "c" || code == "B" { return nil }
        return n.doubleValue
    }
    if v is Bool { return nil }
    if let i = v as? Int { return Double(i) }
    if let d = v as? Double { return d }
    return nil
}

private func wholeInt(_ v: Any?) -> Int? {
    guard let d = wholeNum(v), d.isFinite, d == d.rounded(), abs(d) < 1.0e6 else { return nil }
    return Int(d)
}

private func wholeFlag(_ v: Any?) -> Bool {
    if let b = v as? Bool { return b }
    if let s = v as? String { return s.lowercased() == "true" }
    return false
}

/// 一串字：不是字的、空的丟掉，每句截短，最多留 max 句
private func wholeTexts(_ v: Any?, _ max: Int) -> [String] {
    var list: [Any] = []
    if let many = v as? [Any] {
        list = many
    } else if let one = v as? String {
        list = [one]
    }
    var out: [String] = []
    for x in list {
        let s: String = wholeCut(wholeStr(x), WHOLE_LINE_MAX)
        if !s.isEmpty && out.count < max { out.append(s) }
    }
    return out
}

private func wholeReadStop(_ v: Any) -> WholeStop? {
    guard let obj = v as? [String: Any] else { return nil }
    let local: String = wholeStr(obj["local"])
    // 只寫了當地名稱的，拿它當名字，不整站丟掉
    let name: String = wholeStr(obj["n"]).isEmpty ? local : wholeStr(obj["n"])
    if name.isEmpty { return nil }
    var c: Cat = Cat.sight
    if let cat = Cat(rawValue: wholeStr(obj["c"])) { c = cat }
    let size: StopSize = wholeStr(obj["s"]).uppercased() == "L" ? StopSize.L : StopSize.S
    var lat: Double? = nil
    var lng: Double? = nil
    if let a = wholeNum(obj["lat"]), let b = wholeNum(obj["lng"]), a.isFinite, b.isFinite,
        abs(a) <= 90, abs(b) <= 180, !(a == 0 && b == 0)
    {
        lat = a
        lng = b
    }
    let id: String = wholeStr(obj["id"])
    return WholeStop(
        id: id.isEmpty ? nil : id, n: name, local: local, c: c, s: size, lat: lat, lng: lng,
        go: wholeStr(obj["go"]), tip: wholeStr(obj["tip"]), why: wholeStr(obj["why"]), book: wholeFlag(obj["book"]))
}

/// 一個時段：{"off":true}、{"stops":[...]}，或直接就是一串站
private func wholeReadPart(_ v: Any, _ noSpot: inout [String]) -> WholePart {
    var out: WholePart = WholePart()
    var raw: [Any] = []
    if let obj = v as? [String: Any] {
        out.off = wholeFlag(obj["off"])
        raw = (obj["stops"] as? [Any]) ?? []
    } else if let list = v as? [Any] {
        raw = list
    }
    for x in raw {
        guard let stop = wholeReadStop(x) else { continue }
        if stop.lat == nil { noSpot.append(stop.n) }
        out.stops.append(stop)
    }
    return out
}

/// 讀 AI 回來的那段字。前後多的字、```json 圍欄都不管，第一個 { 到最後一個 } 當成 JSON。
/// 不是 JSON 物件回 nil。欄位缺的不整份丟掉：少了 reply 是空字串，少了位置的站留著、名字記在 noSpot，
/// 沒有名字的站、看不懂的時段跳過。一站都沒有也照樣回，由 buildWholeTrip 報錯
func readWholePlan(_ text: String) -> WholePlanOut? {
    guard let from = text.firstIndex(of: "{"), let to = text.lastIndex(of: "}"), from < to else { return nil }
    let json: String = String(text[from...to])
    guard let parsed = try? JSONSerialization.jsonObject(with: Data(json.utf8), options: []),
        let dict = parsed as? [String: Any]
    else { return nil }
    return wholePlanFrom(dict)
}

/// 已經是 JSON 物件的那一份（後端 /v1/plan 回的 plan 就是物件，不用再從字裡找）。欄位缺的處理跟 readWholePlan 一樣
func wholePlanFrom(_ dict: [String: Any]) -> WholePlanOut {
    var noSpot: [String] = []
    var days: [WholeDay] = []
    let rawDays: [Any] = (dict["days"] as? [Any]) ?? []
    var at: Int = 0
    for raw in rawDays {
        at += 1
        guard let obj = raw as? [String: Any] else { continue }
        // 沒寫第幾天就照順序算
        var day: WholeDay = WholeDay(day: wholeInt(obj["day"]) ?? at)
        for part in PARTS {
            guard let got = obj[part.rawValue] else { continue }
            day.parts[part] = wholeReadPart(got, &noSpot)
        }
        days.append(day)
    }
    return WholePlanOut(
        reply: wholeCut(wholeStr(dict["reply"]), WHOLE_REPLY_MAX),
        warn: wholeTexts(dict["warn"], WHOLE_WARN_MAX),
        days: days,
        left: wholeTexts(dict["left"], WHOLE_LEFT_MAX),
        noSpot: noSpot)
}
