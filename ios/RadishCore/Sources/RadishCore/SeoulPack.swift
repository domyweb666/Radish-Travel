// 資料包：seoul.json 和 seoul-checked.json 包成一個檔，可以不出新版 app 就換掉景點資料。
// 這個檔只管「這一份能不能用」和「這次開 app 用哪一份」。去哪裡下載在 app 的 IO/PackUpdate.swift。
// 換上只在開 app 的時候：畫面用的表（PLACES、AREA…）都只讀一次，開到一半換會一半新一半舊。
// 排好的行程不受影響：每一站的名字、位置都存在行程裡（Stop），不是回頭查這裡的。
//
// 這裡的檢查會在 SeoulData.shared 第一次被讀的時候跑，所以不能碰 PLACES、factOf 這些會回頭讀 shared 的東西，
// 只能用打包的那一份（SeoulData.bundled、SeoulChecked.bundled）和純計算的函式。
import Foundation

/// 資料包的格式版本。欄位改到舊版 app 讀不懂，才加一
let PACK_SCHEMA: Int = 1
/// 資料包最大多少位元組
let PACK_MAX_BYTES: Int = 2 * 1024 * 1024
/// 地點和核對結果最少要有打包那份的幾成
private let PACK_KEEP: Double = 0.8
/// 其他清單最少要有打包那份的幾成
private let PACK_KEEP_LIST: Double = 0.5
/// 同一個代號的地點，位置最多差多少公里。再遠就是代號被拿去給別的地方用，排好的站會對到別人的休館日
private let PACK_SAME_KM: Double = 3

struct SeoulPack: Codable, Sendable {
    var schema: Int
    var made: String  // 這一份是哪天的，跟 checked.checked 同一天
    var seoul: SeoulData
    var checked: SeoulChecked
}

enum PackVerdict: Equatable, Sendable {
    case ok
    /// 沒有比打包的新
    case older
    /// 不能用，寫原因（只給測試和除錯看，不放畫面）
    case bad(String)
}

/// 現在用的這一份是哪天的
func packMade() -> String {
    return SeoulChecked.shared.checked
}

/// 跟著 app 打包的那一份
func builtInPack() -> SeoulPack {
    return SeoulPack(
        schema: PACK_SCHEMA, made: SeoulChecked.bundled.checked, seoul: SeoulData.bundled, checked: SeoulChecked.bundled)
}

private struct PackHead: Decodable {
    var schema: Int
}

/// 這一份能不能用。有一項不對就整份不要，不會只換一半。
/// base 是打包的那一份：要比它新才收，所以 app 更新之後打包的比較新，舊的下載檔會是 older
func checkPack(
    _ data: Data, _ base: SeoulPack = builtInPack(), today: String = todayISO()
) -> (pack: SeoulPack?, verdict: PackVerdict) {
    if data.count > PACK_MAX_BYTES { return (pack: nil, verdict: PackVerdict.bad("檔案太大")) }
    // 先只看版本：別版的格式整份解會失敗，講成「讀不出來」就看不出原因
    guard let head = try? JSONDecoder().decode(PackHead.self, from: data) else {
        return (pack: nil, verdict: PackVerdict.bad("讀不出來"))
    }
    if head.schema != PACK_SCHEMA { return (pack: nil, verdict: PackVerdict.bad("格式版本是 \(head.schema)")) }
    let pack: SeoulPack
    do {
        pack = try JSONDecoder().decode(SeoulPack.self, from: data)
    } catch {
        return (pack: nil, verdict: PackVerdict.bad("讀不出來：\(error)"))
    }
    if !packIsDay(pack.made) || pack.made != pack.checked.checked {
        return (pack: nil, verdict: PackVerdict.bad("日期不對：\(pack.made)、\(pack.checked.checked)"))
    }
    // ISO 日期照字排就是照時間排。寫成很久以後的日期會讓之後每一版都比它舊，不收；差一天是時區
    if pack.made > addDays(today, 1) { return (pack: nil, verdict: PackVerdict.bad("日期還沒到：\(pack.made)")) }
    if pack.made <= base.made { return (pack: nil, verdict: PackVerdict.older) }
    let checks: [() -> String?] = [
        { () -> String? in packTableFault(pack.seoul) },
        { () -> String? in packPlaceFault(pack, base) },
        { () -> String? in packCountFault(pack, base) },
        { () -> String? in packFactFault(pack.checked) },
        { () -> String? in packDateFault(pack.checked, base.checked) },
        { () -> String? in packLinkFault(pack, base, data) },
    ]
    for check in checks {
        if let why = check() { return (pack: nil, verdict: PackVerdict.bad(why)) }
    }
    return (pack: pack, verdict: PackVerdict.ok)
}

/* ---------- 每一項檢查：沒問題回 nil，有問題回原因 ---------- */

/// 「2026-12-23」，而且真的有這一天
private func packIsDay(_ s: String) -> Bool {
    let shape: String = "^[0-9]{4}-[0-9]{2}-[0-9]{2}$"
    if s.range(of: shape, options: .regularExpression) == nil { return false }
    return addDays(s, 0) == s
}

/// 每一個列舉值都有填嗎。程式用 subscript(need:) 讀這些表，缺一個就會閃退
private func packCovers<K: Hashable & CaseIterable, V>(_ table: [K: V]) -> Bool {
    return K.allCases.allSatisfy { (k: K) -> Bool in table[k] != nil }
}

private func packNamed<K: Hashable>(_ table: [K: String]) -> Bool {
    return table.values.allSatisfy { (s: String) -> Bool in !s.isEmpty }
}

private func packTableFault(_ s: SeoulData) -> String? {
    if !packCovers(s.area) || !packNamed(s.area) { return "area 缺了" }
    if !packCovers(s.adj) { return "adj 缺了" }
    if !packCovers(s.hotel) { return "hotel 缺了" }
    if !packCovers(s.cat) || !packNamed(s.cat) { return "cat 缺了" }
    if !packCovers(s.food) { return "food 缺了" }
    if !packCovers(s.purpose) || !packNamed(s.purpose) { return "purpose 缺了" }
    if !packCovers(s.part) || !packNamed(s.part) { return "part 缺了" }
    if !packCovers(s.stay) { return "stay 缺了" }
    // 鍵要剛好是這三個：「1」和「01」都轉成 1，做 TABOO_LEVEL 的時候會因為重複閃退
    if Set(s.tabooLevel.keys) != Set(["1", "2", "3"]) { return "tabooLevel 不對" }
    for t in s.taboo where t.level < 1 || t.level > 3 { return "taboo 的 level 是 \(t.level)" }
    for h in s.hotel.values {
        if h.n.isEmpty || !packInSeoul(h.lat, h.lng) { return "hotel 的 \(h.n) 不對" }
    }
    for x in s.stay.values {
        if x.name.isEmpty || x.perNight < 0 || x.perNight > 1_000_000 { return "stay 的 \(x.name) 不對" }
    }
    if !packIsDay(s.dataChecked) { return "dataChecked 不是日期" }
    return nil
}

/// 首爾一帶，連水原、南怡島、愛寶樂園
private func packInSeoul(_ lat: Double, _ lng: Double) -> Bool {
    return lat > 37.1 && lat < 38.0 && lng > 126.6 && lng < 127.8
}

private func packPlaceFault(_ p: SeoulPack, _ base: SeoulPack) -> String? {
    let now: [Place] = mergePlaces(p.seoul.places, p.checked)
    let old: [Place] = mergePlaces(base.seoul.places, base.checked)
    if packShrunk(now.count, old.count, PACK_KEEP) { return "地點只剩 \(now.count) 個" }
    var known: [String: Place] = [:]
    for x in old { known[x.id] = x }
    var seen: Set<String> = []
    for x in now {
        if x.id.isEmpty || !seen.insert(x.id).inserted { return "地點代號重複：\(x.id)" }
        if x.n.isEmpty { return "\(x.id) 沒有名字" }
        if !packInSeoul(x.lat, x.lng) { return "\(x.id) 不在首爾一帶" }
        if let fee = x.fee, fee < 0 || fee > 1_000_000 { return "\(x.id) 的花費是 \(fee)" }
        guard let was = known[x.id] else { continue }
        let far: Double = (km(GeoPt(was), GeoPt(x)) ?? 0) / 1.3  // km() 加了三成，除回直線
        if far > PACK_SAME_KM && was.kr != x.kr { return "\(x.id) 換成別的地方了" }
    }
    // 打包的那份哪一帶有大站、小站，新的也要有，不然那一帶排不出東西
    for area in AreaKey.allCases {
        for size in StopSize.allCases {
            let fits: (Place) -> Bool = { (x: Place) -> Bool in x.a == area && x.s == size }
            if old.contains(where: fits) && !now.contains(where: fits) {
                return "\(area.rawValue) 沒有 \(size.rawValue) 的地點了"
            }
        }
    }
    return nil
}

/// 少了一大截嗎
private func packShrunk(_ now: Int, _ was: Int, _ keep: Double) -> Bool {
    return Double(now) < Double(was) * keep
}

private func packCountFault(_ p: SeoulPack, _ base: SeoulPack) -> String? {
    if packShrunk(p.checked.facts.count, base.checked.facts.count, PACK_KEEP) {
        return "核對結果只剩 \(p.checked.facts.count) 筆"
    }
    let a: SeoulData = p.seoul
    let b: SeoulData = base.seoul
    let c: SeoulChecked = p.checked
    let d: SeoulChecked = base.checked
    let lists: [(name: String, now: Int, was: Int)] = [
        (name: "flv", now: a.flv.count, was: b.flv.count),
        (name: "avoid", now: a.avoid.count, was: b.avoid.count),
        (name: "meh", now: a.meh.count, was: b.meh.count),
        (name: "allergens", now: a.allergens.count, was: b.allergens.count),
        (name: "pullLines", now: a.pullLines.count, was: b.pullLines.count),
        (name: "taboo", now: a.taboo.count, was: b.taboo.count),
        (name: "diff", now: a.diff.count, was: b.diff.count),
        (name: "noBring", now: a.noBring.count, was: b.noBring.count),
        (name: "sos", now: a.sos.count, was: b.sos.count),
        (name: "eats", now: a.eats.count, was: b.eats.count),
        (name: "dishes", now: a.dishes.count, was: b.dishes.count),
        (name: "gifts", now: a.gifts.count, was: b.gifts.count),
        (name: "giftRules", now: a.giftRules.count, was: b.giftRules.count),
        (name: "holidays", now: c.holidays.count, was: d.holidays.count),
        (name: "night", now: c.night?.count ?? 0, was: d.night?.count ?? 0),
        (name: "refund", now: c.refund?.count ?? 0, was: d.refund?.count ?? 0),
        (name: "festival", now: c.festival?.count ?? 0, was: d.festival?.count ?? 0),
    ]
    for x in lists where packShrunk(x.now, x.was, PACK_KEEP_LIST) {
        return "\(x.name) 只剩 \(x.now) 條"
    }
    // 使用者打的勾照檢查表的代號存，少一個勾就不見了
    let ids: [String] = a.checklist.map { (r: CheckItem) -> String in r.id }
    if Set(ids).count != ids.count { return "檢查表代號重複" }
    for r in b.checklist where !ids.contains(r.id) { return "檢查表少了 \(r.id)" }
    // 入境卡、K-ETA 這種跟日期走的，少了會退回舊的講法
    let dated: [String] = c.dated.map { (x: DatedText) -> String in x.id }
    for x in d.dated where !dated.contains(x.id) { return "dated 少了 \(x.id)" }
    return nil
}

/// 有填的話要在範圍裡。太大的數字拿去算日期會溢位閃退
private func packWithin(_ n: Int?, _ range: ClosedRange<Int>) -> Bool {
    guard let n = n else { return true }
    return range.contains(n)
}

/// 「09:00-17:30」
private func packIsSpan(_ s: String) -> Bool {
    let shape: String = "^[0-9]{1,2}:[0-9]{2}-[0-9]{1,2}:[0-9]{2}$"
    return s.range(of: shape, options: .regularExpression) != nil
}

private func packFactFault(_ c: SeoulChecked) -> String? {
    let dayKeys: Set<String> = Set(["0", "1", "2", "3", "4", "5", "6", "h"])
    for (id, f) in c.facts {
        if !packIsDay(f.checked) { return "\(id) 的核對日期不對" }
        if let day = f.tipUntil, !packIsDay(day) { return "\(id) 的 tipUntil 不對" }
        for d in f.closed ?? [] where d < 0 || d > 6 { return "\(id) 的 closed 不對" }
        for n in f.closedNth ?? [] {
            if n.dow < 0 || n.dow > 6 || n.week < 1 || n.week > 5 { return "\(id) 的 closedNth 不對" }
        }
        for key in f.closedOn ?? [] {
            if c.lunar[key] == nil && !packIsDay(key) && !packIsDay("2028-" + key) { return "\(id) 的 closedOn 不對" }
        }
        for o in (f.off ?? []) + (f.caution ?? []) {
            if !packIsDay(o.from) { return "\(id) 的日期不對" }
            if let to = o.to, !packIsDay(to) || to < o.from { return "\(id) 的日期不對" }
        }
        var spans: [String] = f.times ?? []
        for (key, list) in f.timesOn ?? [:] {
            if !dayKeys.contains(key) { return "\(id) 的 timesOn 不對" }
            spans.append(contentsOf: list)
        }
        for s in f.season ?? [] { spans.append(contentsOf: s.times) }
        for key in (f.partsOn ?? [:]).keys where !dayKeys.contains(key) { return "\(id) 的 partsOn 不對" }
        for s in spans where !packIsSpan(s) { return "\(id) 的時間不對：\(s)" }
        if let b = f.book, !packBookFine(b) { return "\(id) 的訂票資料不對" }
    }
    return nil
}

private func packBookFine(_ b: BookInfo) -> Bool {
    if !packWithin(b.opensDays, 0...400) || !packWithin(b.decideDays, 0...400) { return false }
    if !packWithin(b.onlineUntilDays, 0...400) || !packWithin(b.opensMonths, 0...24) { return false }
    if !packWithin(b.opensDay, 1...31) { return false }
    if let at = b.opensAt, bookMinutes(at) == nil { return false }
    if let at = b.onsiteAt, bookMinutes(at) == nil { return false }
    return true
}

private func packDateFault(_ c: SeoulChecked, _ base: SeoulChecked) -> String? {
    for key in base.lunar.keys where c.lunar[key] == nil { return "lunar 少了 \(key)" }
    for (key, days) in c.lunar {
        for d in days where !packIsDay(d) { return "lunar 的 \(key) 不對" }
    }
    for d in c.holidays where !packIsDay(d) { return "holidays 的 \(d) 不對" }
    for x in c.dated {
        if !packIsDay(x.until) { return "dated 的 \(x.id) 日期不對" }
        if let p = x.pause {
            if !packIsDay(p.from) || !packIsDay(p.until) || p.until < p.from { return "dated 的 \(x.id) 停用日期不對" }
        }
    }
    return nil
}

/// 畫面上按得到的連結
private func packLinks(_ c: SeoulChecked) -> [String] {
    var out: [String] = []
    for f in c.facts.values {
        out.append(contentsOf: f.src.map { (s: FactSource) -> String in s.url })
        if let u = f.book?.url { out.append(u) }
    }
    for x in c.dated {
        if let u = x.url { out.append(u) }
        if let u = x.pause?.url { out.append(u) }
    }
    return out
}

/// JSON 裡所有的字，一層一層往下找
private func packStrings(_ v: Any) -> [String] {
    if let s = v as? String { return [s] }
    if let obj = v as? [String: Any] {
        return obj.values.flatMap { (x: Any) -> [String] in packStrings(x) }
    }
    if let list = v as? [Any] {
        return list.flatMap { (x: Any) -> [String] in packStrings(x) }
    }
    return []
}

/// 連結都要是 https。打包的那份裡本來就有的（兩個市場的官網只有 http）照收，新的 http 一律不收
private func packLinkFault(_ p: SeoulPack, _ base: SeoulPack, _ data: Data) -> String? {
    let old: Set<String> = Set(packLinks(base.checked))
    for u in packLinks(p.checked) where !old.contains(u) {
        if !u.hasPrefix("https://") || bookHost(u) == nil { return "連結不是 https：\(u)" }
    }
    guard let raw = try? JSONSerialization.jsonObject(with: data) else { return "讀不出來" }
    for s in packStrings(raw) where !old.contains(s) && s.lowercased().contains("http://") {
        return "連結不是 https：\(s)"
    }
    return nil
}

/* ---------- 這次開 app 用哪一份 ---------- */

/// 下載的資料包放在哪、這次開 app 用不用它。
/// 保險：換上之前先放一個「正在試」的記號，app 開好了（PackUpdate）才拿掉。
/// 下次開 app 看到記號還在，就是上次換上之後沒開成，把那一份刪掉用打包的
enum PackStore {
    /// 資料包、正在試的記號、ETag、上次去查是哪天。都在同一個資料夾
    static let fileName: String = "seoul-pack.json"
    static let trialName: String = "trying"
    static let tagName: String = "etag"
    static let dayName: String = "asked"

    /// 測試一律用打包的那一份
    static var testing: Bool {
        #if SWIFT_PACKAGE
            return true
        #else
            return ProcessInfo.processInfo.arguments.contains("-uitest")
        #endif
    }

    /// Application Support/pack
    static func folder() -> URL {
        let root: URL =
            FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return root.appendingPathComponent("pack", isDirectory: true)
    }

    /// 這次開 app 用的下載檔。nil 就是用打包的。
    /// static let 只會跑一次，好幾個執行緒同時讀也只跑一次，之後整個執行期間不會變
    static let current: SeoulPack? = testing ? nil : pick(folder())

    /// 讀下載的那一份。沒有、上次沒開成、驗不過、沒有比打包的新，都回 nil 並且把檔案刪掉
    static func pick(_ dir: URL, today: String = todayISO()) -> SeoulPack? {
        let files: FileManager = FileManager.default
        let file: URL = dir.appendingPathComponent(fileName)
        let trial: URL = dir.appendingPathComponent(trialName)
        guard files.fileExists(atPath: file.path) else {
            settle(dir)
            return nil
        }
        if files.fileExists(atPath: trial.path) {
            // ETag 留著：伺服器上還是同一份的話，不會又抓回來再壞一次
            try? files.removeItem(at: file)
            settle(dir)
            return nil
        }
        do {
            try Data(today.utf8).write(to: trial)
        } catch {
            // 記號放不下去就沒有保險，這次先用打包的，檔案留著
            return nil
        }
        if let data = try? Data(contentsOf: file), let pack = checkPack(data, today: today).pack { return pack }
        try? files.removeItem(at: file)
        try? files.removeItem(at: dir.appendingPathComponent(tagName))
        settle(dir)
        return nil
    }

    /// app 正常開起來了，拿掉記號
    static func settle(_ dir: URL = PackStore.folder()) {
        try? FileManager.default.removeItem(at: dir.appendingPathComponent(trialName))
    }
}
