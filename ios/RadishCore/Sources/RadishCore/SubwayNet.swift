// 首爾地鐵離線路網：兩個座標加出發時間，算搭哪條線、轉幾次、大概多久、末班幾點。不連網。
// 資料是 Resources/subway.json，由 ios/tools/subway/build_subway.py 產生（來源、日期、授權寫在那支開頭）。
// 同一套算法在 ios/tools/subway/check_subway.py 用 Python 再寫了一次，改這裡的算法或參數，那邊要一起改。
// 走路、等車、轉乘都是估的，車在站與站之間開多久照公告的班表。公車、誤點、停駛不算在內。
import Foundation

/// 班表分這三種
enum SubwayDay: Int, Codable, Hashable, Sendable, CaseIterable {
    case weekday = 0
    case saturday = 1
    case holiday = 2  // 週日和國定假日
}

/// 這一天看哪一種班表
func subwayDay(_ iso: String, holidays: [String] = SeoulChecked.shared.holidays) -> SubwayDay {
    if holidays.contains(iso) { return .holiday }
    let dow: Int = dowOf(iso)
    if dow == 0 { return .holiday }
    return dow == 6 ? .saturday : .weekday
}

struct SubwayStop: Hashable, Sendable {
    var kr: String
    var zh: String?  // 官方中文。沒有就是 nil，不自己翻
    var en: String
    var converted: Bool  // 官方只有簡體，逐字轉成繁體的

    /// 畫面上寫的站名。沒有官方中文的退回韓文加英文
    var name: String {
        guard let z = zh else { return en.isEmpty ? kr : "\(kr)（\(en)）" }
        return z.hasSuffix("站") || z.hasSuffix("航站樓") ? z : z + "站"
    }
}

struct SubwayLine: Hashable, Sendable {
    var zh: String
    var kr: String
    var en: String
    var fast: Bool  // 快車，不是每一站都停
    var asOf: String  // 這條線的班表是哪天的

    var name: String { return fast ? zh + "快車" : zh }
}

/// 坐一段車
struct SubwayLeg: Hashable, Sendable {
    var line: SubwayLine
    var toward: SubwayStop  // 月台上找「往這一站」。2 號線環線是下一站，其他線是終點站
    var from: SubwayStop
    var to: SubwayStop
    var stops: Int  // 坐幾站
    var change: Int  // 從上一段走過來幾分鐘。第一段是 0
    var wait: Int  // 等車幾分鐘
    var ride: Int  // 車上幾分鐘
}

/// 照同一條路線走，最晚哪一班還到得了
struct SubwayLast: Hashable, Sendable {
    var minute: Int  // 從這天 0 點起第幾分鐘，過了半夜會超過 1440
    var line: SubwayLine
    var from: SubwayStop
    var toward: SubwayStop  // 那一班開到哪
}

struct SubwayRoute: Hashable, Sendable {
    var legs: [SubwayLeg]
    var walkFrom: Int  // 走到車站、進到月台（估）
    var walkTo: Int  // 出站走到目的地（估）
    var change: Int  // 轉乘走路加起來
    var wait: Int  // 等車加起來
    var ride: Int  // 車上加起來
    var last: SubwayLast?
    var running: Bool  // false：這個時間沒有車，上面的分鐘是照晚上 8 點算的，只能當參考
    var day: SubwayDay
    var dayGuessed: Bool  // true：不知道哪一天，照平日算的

    var transfers: Int { return max(legs.count - 1, 0) }
    var stops: Int { return legs.reduce(0) { (n: Int, x: SubwayLeg) -> Int in n + x.stops } }
    var total: Int { return walkFrom + walkTo + change + wait + ride }
}

/* ---------- 給畫面用的字 ---------- */

/// 接在中文字後面的線名：數字開頭的前面空一格（「轉 4 號線」），中文開頭的不空（「轉水仁盆唐線」）
private func lineAfter(_ line: SubwayLine) -> String {
    let name: String = line.name
    return name.first?.isASCII == true ? " " + name : name
}

/// 一行：「2 號線 7 站，轉 4 號線 2 站，約 35 分（估）」
func subwayText(_ r: SubwayRoute) -> String {
    let parts: [String] = r.legs.enumerated().map { (i: Int, x: SubwayLeg) -> String in
        let name: String = i == 0 ? x.line.name : "轉" + lineAfter(x.line)
        return "\(name) \(x.stops) 站"
    }
    let way: String = parts.joined(separator: "，")
    if !r.running { return "\(way)，這個時間沒有車" }
    return "\(way)，約 \(r.total) 分（估）"
}

/// 清單上只放一行的短寫。不用轉的跟 subwayText 一樣；要轉的只寫線，坐幾站點進一站頁看。
/// 「2 號線轉 4 號線，約 35 分（估）」；轉兩次以上寫「4 號線，轉 2 次，約 50 分（估）」
func subwayShort(_ r: SubwayRoute) -> String {
    guard r.running, let first = r.legs.first, let end = r.legs.last, r.transfers > 0 else { return subwayText(r) }
    let way: String =
        r.transfers == 1 ? "\(first.line.name)轉\(lineAfter(end.line))" : "\(first.line.name)，轉 \(r.transfers) 次"
    return "\(way)，約 \(r.total) 分（估）"
}

/// 從仁川機場出來
func subwayFromAir(_ r: SubwayRoute) -> Bool {
    return r.legs.first?.from.kr.hasPrefix(AIRPORT_KR) == true
}

/// 去仁川機場
func subwayToAir(_ r: SubwayRoute) -> Bool {
    return r.legs.last?.to.kr.hasPrefix(AIRPORT_KR) == true
}

private let AIRPORT_KR: String = "인천공항"

/// 起點或終點是仁川機場。班表算出來的比官網短 6 到 11 分鐘（08-交通路線資料來源.md 第八節），要另外提醒
func subwayAirport(_ r: SubwayRoute) -> Bool {
    return subwayFromAir(r) || subwayToAir(r)
}

/// 出口那句裡的站名：「2、8 號線蠶室站 2 號出口」是蠶室，「弘大入口站 9 號出口」是弘大入口。沒寫是 nil
func exitStation(_ text: String) -> String? {
    guard let end = text.range(of: "站") else { return nil }
    let head: String = String(text[..<end.lowerBound])
    let name: String = head.components(separatedBy: CharacterSet(charactersIn: "線、 ")).last ?? ""
    return name.isEmpty ? nil : name
}

/// 出口那句寫的中文站名，班表檔沒有官方中文的
private let STATION_KR: [String: String] = ["首爾林": "서울숲", "狎鷗亭羅德奧": "압구정로데오"]

/// 這一站是不是 name（exitStation 拿出來的那種中文站名）
func subwayNamed(_ s: SubwayStop, _ name: String) -> Bool {
    if let z = s.zh { return z == name }
    return STATION_KR[name] == s.kr
}

/// 一步一步：走到哪一站、搭什麼往哪邊、哪裡轉、出站走幾分
func subwaySteps(_ r: SubwayRoute) -> [String] {
    guard let first = r.legs.first, let end = r.legs.last else { return [] }
    var out: [String] = ["走到\(first.from.name)，約 \(r.walkFrom) 分（估）"]
    for (i, x) in r.legs.enumerated() {
        let head: String = i == 0 ? "搭" : "在\(x.from.name)轉"
        out.append("\(head)\(lineAfter(x.line))，往\(x.toward.name)方向，坐 \(x.stops) 站到\(x.to.name)")
    }
    out.append("從\(end.to.name)走過去，約 \(r.walkTo) 分（估）")
    return out
}

/// 23:41、凌晨 0:31
func subwayClock(_ minute: Int) -> String {
    let m: Int = ((minute % 1440) + 1440) % 1440
    let two: String = m % 60 < 10 ? "0\(m % 60)" : "\(m % 60)"
    return minute >= 1440 ? "凌晨 \(m / 60):\(two)" : "\(m / 60):\(two)"
}

/// 「末班大概 23:41 從弘大入口站開（平日班表），出發前再查一次。」回住處的那段前面加「回去的」。
/// 一站頁和今日頁都用這一句。機場線最晚的幾班坐不到底，跟在後面講
func subwayLastText(_ r: SubwayRoute, home: Bool = false) -> String? {
    guard let x = r.last else { return nil }
    let kind: String
    switch r.day {
    case .weekday: kind = "平日班表"
    case .saturday: kind = "週六班表"
    case .holiday: kind = "假日班表"
    }
    let head: String = home ? "回去的末班" : "末班"
    let gap: String = x.minute >= 1440 ? "" : " "  // 「凌晨 0:31」是中文開頭，前面不空格
    let main: String = "\(head)大概\(gap)\(subwayClock(x.minute)) 從\(x.from.name)開（\(kind)），出發前再查一次。"
    // 這兩句的來源跟 seoul-checked.json 的 night 一樣，是二手的
    if subwayFromAir(r) && !subwayToAir(r) {
        return main + "機場線再晚的車只到數位媒體城，到不了弘大和首爾站（二手資料）。"
    }
    if subwayToAir(r) && !subwayFromAir(r) {
        return main + "機場線再晚的車只到黔岩，到不了機場（二手資料）。"
    }
    return main
}

/* ---------- 算路用的數字，跟 check_subway.py 一樣 ---------- */
private let ENTER_SEC: Int = 120  // 進站走到月台
private let EXIT_SEC: Int = 60  // 出站走到地面
private let PENALTY_SEC: Int = 300  // 挑路線時一次轉乘多算這麼多，不算進總時間
private let XFER_SEC: Int = 240  // 查不到轉乘要走多久時用的
private let XFER_SAME_SEC: Int = 60  // 同一條線換車（快車換普通車、支線）
private let XFER_SPARE_SEC: Int = 300  // 算末班時每次轉乘多留的。轉乘是估的，錯過末班代價大，寧可報早
private let PIN_MAX_MIN: Int = 5  // 指定的下車站最多可以多花幾分鐘，再多就照最省的走
private let PIN_REACH_KM: Double = 2.5  // 指定的下車站離目的地最多這麼遠
private let REACH_KM: Double = 2  // 走到站最多這麼遠（km() 算的，直線加三成）
private let WALK_SEC_KM: Double = 780  // 一公里走 13 分鐘，跟 leg() 一樣
private let NEAR_STOPS: Int = 8  // 起點、終點各看最近幾站
private let EVENING_SEC: Int = 20 * 3600  // 沒車的時間改拿這時候的班算
private let DAY_HOURS: Int = 24
private let HUGE_COST: Int = Int.max / 4

/* ---------- subway.json 的樣子 ---------- */
private struct SubwayFile: Decodable {
    var hour0: Int
    var checked: String
    var sources: [String]
    var lines: [SubwayFileLine]
    var stops: [SubwayFileStop]
    var dirs: [SubwayFileDir]
    var pats: [SubwayFilePat]
    var xfer: [[Int]]
    var thru: [[Int]]
}

private struct SubwayFileLine: Decodable {
    var zh: String
    var kr: String
    var en: String
    var fast: Bool
    var asof: String
}

private struct SubwayFileStop: Decodable {
    var kr: String
    var zh: String
    var src: String
    var en: String
    var lat: Double
    var lng: Double
}

private struct SubwayFileDir: Decodable {
    var l: Int
    var s: [Int]
    var e: [[Int]]
    var f: [String]
}

private struct SubwayFilePat: Decodable {
    var d: Int
    var s: String
    var o: String
    var t: [String]
}

/// 36 進位、固定寬度的一串數字。長度不對、有怪字就回 nil
private func subwayDigits(_ text: String, _ width: Int) -> [Int]? {
    var out: [Int] = []
    var value: Int = 0
    var seen: Int = 0
    for b in text.utf8 {
        let code: Int = Int(b)
        let digit: Int
        if code >= 48 && code <= 57 {
            digit = code - 48
        } else if code >= 97 && code <= 122 {
            digit = code - 87
        } else {
            return nil
        }
        value = value * 36 + digit
        seen += 1
        if seen == width {
            out.append(value)
            value = 0
            seen = 0
        }
    }
    return seen == 0 ? out : nil
}

/* ---------- 路網 ---------- */

/// 停一樣的站、每站隔一樣久的一種班
private struct SubwayPattern {
    var seq: [Int]  // 停哪幾站，這個方向的第幾站
    var off: [Int]  // 比起站晚幾秒
    var starts: [[Int]]  // 平日、週六、假日，起站幾點開（秒）
}

private struct SubwayEdge {
    var to: Int
    var sec: Int
}

/// 直達車的一班
private struct SubwayRun {
    var dep: Int
    var arr: Int
    var end: Int  // 終點站
}

/// 起點或終點附近的一站
private struct SubwayNear {
    var stop: Int
    var sec: Int
}

/// 一段坐得到底的車
private struct SubwayPiece {
    var dir: Int
    var nodes: [Int]
    var change: Int  // 轉過來走幾秒
    var stay: Bool  // 車換班號而已，坐著不用動
}

private struct SubwayDraftLeg {
    var line: Int
    var toward: Int
    var nodes: [Int]
    var ride: Int
    var wait: Int
    var change: Int
}

private struct SubwayPlan {
    var ok: Bool
    var walkFrom: Int
    var walkTo: Int
    var legs: [SubwayDraftLeg]
    var lastRun: SubwayRun?
}

private struct SubwayXferKey: Hashable {
    var stop: Int
    var a: Int
    var b: Int
}

private struct SubwayAsk: Hashable {
    var from: GeoPt
    var to: GeoPt
    var minute: Int
    var day: SubwayDay?
    var exit: String?  // 指定的下車站
}

/// 最便宜的先拿出來。一樣便宜時號碼小的先，結果才固定
private struct SubwayQueue {
    private var items: [(cost: Int, node: Int)] = []

    private func before(_ a: Int, _ b: Int) -> Bool {
        if items[a].cost != items[b].cost { return items[a].cost < items[b].cost }
        return items[a].node < items[b].node
    }

    mutating func push(_ cost: Int, _ node: Int) {
        items.append((cost: cost, node: node))
        var i: Int = items.count - 1
        while i > 0 {
            let up: Int = (i - 1) / 2
            if !before(i, up) { break }
            items.swapAt(i, up)
            i = up
        }
    }

    mutating func pop() -> (cost: Int, node: Int)? {
        guard let top = items.first else { return nil }
        items.swapAt(0, items.count - 1)
        items.removeLast()
        var i: Int = 0
        while true {
            let left: Int = i * 2 + 1
            let right: Int = left + 1
            var low: Int = i
            if left < items.count && before(left, low) { low = left }
            if right < items.count && before(right, low) { low = right }
            if low == i { break }
            items.swapAt(i, low)
            i = low
        }
        return top
    }
}

/// 開 app 時讀檔要一點時間，不能讓第一個畫面等。RadishApp 一開始先 hold()，背景讀好了再 open()，
/// 中間問到的是 nil，leg() 就照直線估。沒有人 hold() 的時候（測試）直接就是 SubwayNet.shared
enum SubwayGate {
    private static let lock: NSLock = NSLock()
    private static var held: Bool = false

    static func hold() {
        lock.lock()
        held = true
        lock.unlock()
    }

    static func open() {
        lock.lock()
        held = false
        lock.unlock()
    }

    static var net: SubwayNet? {
        lock.lock()
        let wait: Bool = held
        lock.unlock()
        return wait ? nil : SubwayNet.shared
    }
}

/// 讀進來之後都不會變，只有 memo 會寫，寫的時候上鎖
final class SubwayNet: @unchecked Sendable {
    /// 全 app 共用一份，第一次用到才讀。檔案不見或壞掉是 nil，呼叫的人退回原本的估法
    static let shared: SubwayNet? = load()

    let checked: String  // 資料是哪天整理的
    let sources: [String]  // 出處，「關於」要列
    let stopCount: Int

    private let hour0: Int
    private let lines: [SubwayLine]
    private let stops: [SubwayStop]
    private let points: [GeoPt]
    private let dirLine: [Int]
    private let dirStops: [[Int]]
    // 節點：一條線、一個方向、一站
    private let nodeStop: [Int]
    private let nodeDir: [Int]
    private let nodePos: [Int]
    private let freq: [[Int]]
    private let edges: [[SubwayEdge]]
    private let nodesAt: [[Int]]
    private let patterns: [[SubwayPattern]]
    private let xfer: [SubwayXferKey: Int]
    private let thru: [Int: Set<Int>]  // 線 → 車會換班號、人不用下車的站

    private let lock: NSLock = NSLock()
    private var memo: [SubwayAsk: [SubwayRoute]] = [:]  // 空陣列是「不用搭地鐵」

    private static func load() -> SubwayNet? {
        #if SWIFT_PACKAGE
            let bundle = Bundle.module
        #else
            let bundle = Bundle.main
        #endif
        guard let url = bundle.url(forResource: "subway", withExtension: "json"),
            let data = try? Data(contentsOf: url)
        else { return nil }
        return SubwayNet(data: data)
    }

    /// 每個號碼都先核對過範圍，後面才不會越界閃退。有一個不對就整份不用
    init?(data: Data) {
        guard let file = try? JSONDecoder().decode(SubwayFile.self, from: data) else { return nil }
        let lineCount: Int = file.lines.count
        let total: Int = file.stops.count
        guard lineCount > 0, total > 0, file.hour0 >= 0, file.hour0 < DAY_HOURS else { return nil }

        var nodeStop: [Int] = []
        var nodeDir: [Int] = []
        var nodePos: [Int] = []
        var freq: [[Int]] = []
        var edges: [[SubwayEdge]] = []
        var nodesAt: [[Int]] = Array(repeating: [], count: total)
        for (di, d) in file.dirs.enumerated() {
            guard d.l >= 0, d.l < lineCount, d.f.count == d.s.count else { return nil }
            let base: Int = nodeStop.count
            for (i, s) in d.s.enumerated() {
                guard s >= 0, s < total, let f = subwayDigits(d.f[i], 1), f.count == DAY_HOURS * 3 else { return nil }
                nodesAt[s].append(nodeStop.count)
                nodeStop.append(s)
                nodeDir.append(di)
                nodePos.append(i)
                freq.append(f)
                edges.append([])
            }
            for e in d.e {
                guard e.count == 3, e[0] >= 0, e[0] < d.s.count, e[1] >= 0, e[1] < d.s.count, e[2] >= 0, e[2] < 10000
                else { return nil }
                edges[base + e[0]].append(SubwayEdge(to: base + e[1], sec: e[2] * 30))
            }
        }

        var patterns: [[SubwayPattern]] = Array(repeating: [], count: file.dirs.count)
        for p in file.pats {
            guard p.d >= 0, p.d < file.dirs.count, p.t.count == 3,
                let seq = subwayDigits(p.s, 2), let off = subwayDigits(p.o, 2), seq.count >= 2, seq.count == off.count
            else { return nil }
            let size: Int = file.dirs[p.d].s.count
            for x in seq where x >= size { return nil }
            var starts: [[Int]] = []
            for t in p.t {
                guard let one = subwayDigits(t, 3) else { return nil }
                starts.append(one.map { (x: Int) -> Int in x * 30 })
            }
            patterns[p.d].append(
                SubwayPattern(seq: seq, off: off.map { (x: Int) -> Int in x * 30 }, starts: starts))
        }

        var xfer: [SubwayXferKey: Int] = [:]
        for x in file.xfer {
            guard x.count == 4, x[0] >= 0, x[0] < total, x[1] >= 0, x[1] < lineCount, x[2] >= 0, x[2] < lineCount,
                x[3] >= 0, x[3] < 7200
            else { return nil }
            xfer[SubwayXferKey(stop: x[0], a: x[1], b: x[2])] = x[3]
            xfer[SubwayXferKey(stop: x[0], a: x[2], b: x[1])] = x[3]
        }
        var thru: [Int: Set<Int>] = [:]
        for x in file.thru {
            guard x.count == 2, x[0] >= 0, x[0] < lineCount, x[1] >= 0, x[1] < total else { return nil }
            thru[x[0], default: Set<Int>()].insert(x[1])
        }

        self.checked = file.checked
        self.sources = file.sources
        self.stopCount = total
        self.hour0 = file.hour0
        self.lines = file.lines.map { (x: SubwayFileLine) -> SubwayLine in
            SubwayLine(zh: x.zh, kr: x.kr, en: x.en, fast: x.fast, asOf: x.asof)
        }
        self.stops = file.stops.map { (x: SubwayFileStop) -> SubwayStop in
            SubwayStop(kr: x.kr, zh: x.zh.isEmpty ? nil : x.zh, en: x.en, converted: x.src == "c")
        }
        self.points = file.stops.map { (x: SubwayFileStop) -> GeoPt in GeoPt(lat: x.lat, lng: x.lng) }
        self.dirLine = file.dirs.map { (x: SubwayFileDir) -> Int in x.l }
        self.dirStops = file.dirs.map { (x: SubwayFileDir) -> [Int] in x.s }
        self.nodeStop = nodeStop
        self.nodeDir = nodeDir
        self.nodePos = nodePos
        self.freq = freq
        self.edges = edges
        self.nodesAt = nodesAt
        self.patterns = patterns
        self.xfer = xfer
        self.thru = thru
    }

    /* ---------- 對外 ---------- */

    /// 從這裡到那裡搭地鐵怎麼走。走路更快、附近 2 公里內沒有站、沒有座標，都回 nil。跟走路一樣久的照寫地鐵。
    /// minute 是當地幾點幾分（0 到 1439），凌晨 3 點前算前一天的末班車，day 也要給前一天的。
    /// day 不知道就給 nil，照平日算，結果的 dayGuessed 會是 true。
    /// exit 是核對過的出口那句（PlaceFact.exit），有給就盡量在那一站下車；到不了、多花太多時間就照最省的走
    func route(from: GeoPt, to: GeoPt, minute: Int, day: SubwayDay?, exit: String? = nil) -> SubwayRoute? {
        let ask: SubwayAsk = SubwayAsk(
            from: from, to: to, minute: ((minute % 1440) + 1440) % 1440, day: day,
            exit: exit.flatMap { (x: String) -> String? in exitStation(x) })
        lock.lock()
        let kept: [SubwayRoute]? = memo[ask]
        lock.unlock()
        if let hit = kept { return hit.first }
        let fresh: SubwayRoute? = work(ask)
        lock.lock()
        if memo.count >= 600 { memo.removeAll() }
        if let r = fresh {
            memo[ask] = [r]
        } else {
            memo[ask] = []
        }
        lock.unlock()
        return fresh
    }

    /// 最晚幾點還搭得到。路線照晚上 8 點的走法。不用搭地鐵就回 nil
    func lastTrain(from: GeoPt, to: GeoPt, day: SubwayDay?) -> SubwayLast? {
        return route(from: from, to: to, minute: EVENING_SEC / 60, day: day)?.last
    }

    /* ---------- 算路 ---------- */

    private func work(_ ask: SubwayAsk) -> SubwayRoute? {
        guard let straight = km(ask.from, ask.to), straight.isFinite else { return nil }
        let src: [SubwayNear] = near(ask.from, ENTER_SEC)
        let dst: [SubwayNear] = near(ask.to, EXIT_SEC)
        if src.isEmpty || dst.isEmpty { return nil }
        let onFoot: Int = SubwayNet.minutes(Int(straight * WALK_SEC_KM))
        guard let best = solve(ask, src, dst), best.total <= onFoot else { return nil }
        guard let name = ask.exit, let end = best.legs.last?.to, !subwayNamed(end, name),
            let pin = pinned(ask.to, name), let other = solve(ask, src, [pin])
        else { return best }
        let fine: Bool =
            other.running == best.running && other.total <= onFoot && other.total <= best.total + PIN_MAX_MIN
        return fine ? other : best
    }

    /// 指定的下車站和從那裡走過去多久。找不到、太遠是 nil。同名的拿近的
    private func pinned(_ p: GeoPt, _ name: String) -> SubwayNear? {
        var hit: SubwayNear? = nil
        var least: Double = PIN_REACH_KM
        for (i, s) in stops.enumerated() where subwayNamed(s, name) {
            guard let k = km(p, points[i]), k <= least else { continue }
            least = k
            hit = SubwayNear(stop: i, sec: Int(k * WALK_SEC_KM) + EXIT_SEC)
        }
        return hit
    }

    /// 從這幾站到那幾站最省的一條。這個時間沒車就照晚上 8 點的班算
    private func solve(_ ask: SubwayAsk, _ src: [SubwayNear], _ dst: [SubwayNear]) -> SubwayRoute? {
        let day: SubwayDay = ask.day ?? .weekday
        let dep: Int = (ask.minute < 180 ? ask.minute + 1440 : ask.minute) * 60
        var got: SubwayPlan? = plan(src, dst, day.rawValue, dep)
        let running: Bool = got?.ok ?? false
        if !running { got = plan(src, dst, day.rawValue, EVENING_SEC) }
        guard let p = got, let first = p.legs.first else { return nil }

        let legs: [SubwayLeg] = p.legs.map { (x: SubwayDraftLeg) -> SubwayLeg in
            SubwayLeg(
                line: lines[x.line], toward: stops[x.toward],
                from: stops[nodeStop[x.nodes[0]]], to: stops[nodeStop[x.nodes[x.nodes.count - 1]]],
                stops: x.nodes.count - 1, change: SubwayNet.minutes(x.change), wait: SubwayNet.minutes(x.wait),
                ride: SubwayNet.minutes(x.ride))
        }
        var last: SubwayLast? = nil
        if let run = p.lastRun {
            last = SubwayLast(
                minute: run.dep / 60, line: lines[first.line], from: stops[nodeStop[first.nodes[0]]],
                toward: stops[run.end])
        }
        // 加總用秒加完再取整，不用每一段的分鐘加
        let change: Int = p.legs.reduce(0) { (n: Int, x: SubwayDraftLeg) -> Int in n + x.change }
        let wait: Int = p.legs.reduce(0) { (n: Int, x: SubwayDraftLeg) -> Int in n + x.wait }
        let ride: Int = p.legs.reduce(0) { (n: Int, x: SubwayDraftLeg) -> Int in n + x.ride }
        return SubwayRoute(
            legs: legs, walkFrom: SubwayNet.minutes(p.walkFrom), walkTo: SubwayNet.minutes(p.walkTo),
            change: SubwayNet.minutes(change), wait: SubwayNet.minutes(wait), ride: SubwayNet.minutes(ride),
            last: last, running: running, day: day, dayGuessed: ask.day == nil)
    }

    private static func minutes(_ sec: Int) -> Int {
        return (sec + 30) / 60
    }

    /// 走得到的站，近的先
    private func near(_ p: GeoPt, _ extra: Int) -> [SubwayNear] {
        var rows: [(km: Double, stop: Int)] = []
        for (i, s) in points.enumerated() {
            guard let k = km(p, s), k <= REACH_KM else { continue }
            rows.append((km: k, stop: i))
        }
        rows.sort { (a: (km: Double, stop: Int), b: (km: Double, stop: Int)) -> Bool in
            if a.km != b.km { return a.km < b.km }
            return a.stop < b.stop
        }
        return rows.prefix(NEAR_STOPS).map { (x: (km: Double, stop: Int)) -> SubwayNear in
            SubwayNear(stop: x.stop, sec: Int(x.km * WALK_SEC_KM) + extra)
        }
    }

    private func lineOf(_ node: Int) -> Int {
        return dirLine[nodeDir[node]]
    }

    /// 平均等幾秒：那個鐘頭開幾班，等一半。沒車回 nil
    private func waitSec(_ node: Int, _ day: Int, _ t: Int) -> Int? {
        let h: Int = t / 3600 - hour0
        if h < 0 || h >= DAY_HOURS { return nil }
        let n: Int = freq[node][day * DAY_HOURS + h]
        return n > 0 ? 1800 / n : nil
    }

    private func changeSec(_ stop: Int, _ a: Int, _ b: Int) -> Int {
        if lines[a].kr == lines[b].kr { return XFER_SAME_SEC }
        return xfer[SubwayXferKey(stop: stop, a: a, b: b)] ?? XFER_SEC
    }

    /// 這個方向從第 b 站直達第 e 站的班，早的先
    private func runs(_ dir: Int, _ b: Int, _ e: Int, _ day: Int) -> [SubwayRun] {
        var out: [SubwayRun] = []
        for p in patterns[dir] {
            guard let i = p.seq.firstIndex(of: b) else { continue }
            guard let j = p.seq[(i + 1)...].firstIndex(of: e) else { continue }
            let end: Int = dirStops[dir][p.seq[p.seq.count - 1]]
            for t in p.starts[day] {
                out.append(SubwayRun(dep: t + p.off[i], arr: t + p.off[j], end: end))
            }
        }
        out.sort { (x: SubwayRun, y: SubwayRun) -> Bool in
            if x.dep != y.dep { return x.dep < y.dep }
            if x.arr != y.arr { return x.arr < y.arr }
            return x.end < y.end
        }
        return out
    }

    /// 最省的一條路，經過哪些節點。轉乘另外罰 PENALTY_SEC，差不多快的時候少轉的贏
    private func search(_ src: [SubwayNear], _ dst: [Int: Int], _ day: Int, _ dep: Int) -> [Int]? {
        let count: Int = nodeStop.count
        var cost: [Int] = Array(repeating: HUGE_COST, count: count)
        var clock: [Int] = Array(repeating: 0, count: count)
        var prev: [Int] = Array(repeating: -1, count: count)
        var done: [Bool] = Array(repeating: false, count: count)
        var queue: SubwayQueue = SubwayQueue()

        for s in src {
            for v in nodesAt[s.stop] {
                guard let w = waitSec(v, day, dep + s.sec) else { continue }
                let c: Int = s.sec + w
                if c < cost[v] {
                    cost[v] = c
                    clock[v] = dep + c
                    queue.push(c, v)
                }
            }
        }
        var best: Int = HUGE_COST
        var goal: Int = -1
        while let top = queue.pop() {
            let u: Int = top.node
            let c: Int = top.cost
            if done[u] { continue }
            done[u] = true
            if c >= best { break }
            let s: Int = nodeStop[u]
            // 坐車到這裡的才能出站或轉車，剛走進站的不算
            let rode: Bool = prev[u] >= 0 && nodeDir[prev[u]] == nodeDir[u]
            if rode, let out = dst[s], c + out < best {
                best = c + out
                goal = u
            }
            for e in edges[u] {
                let next: Int = c + e.sec
                if next < cost[e.to] {
                    cost[e.to] = next
                    clock[e.to] = clock[u] + e.sec
                    prev[e.to] = u
                    queue.push(next, e.to)
                }
            }
            if !rode { continue }
            let here: Int = lineOf(u)
            for v in nodesAt[s] {
                let there: Int = lineOf(v)
                if there == here { continue }
                let walk: Int = changeSec(s, here, there)
                guard let w = waitSec(v, day, clock[u] + walk) else { continue }
                let next: Int = c + walk + w + PENALTY_SEC
                if next < cost[v] {
                    cost[v] = next
                    clock[v] = clock[u] + walk + w
                    prev[v] = u
                    queue.push(next, v)
                }
            }
        }
        if goal < 0 { return nil }
        var path: [Int] = [goal]
        var at: Int = goal
        while prev[at] >= 0 {
            at = prev[at]
            path.append(at)
        }
        return Array(path.reversed())
    }

    /// 拆成一段一段坐得到底的車。同一條線也可能要換車（支線、中途收班的），沒有直達的就在最遠到得了的站換
    private func pieces(_ path: [Int], _ day: Int) -> [SubwayPiece]? {
        var groups: [[Int]] = []
        for v in path {
            if let tail = groups.last, nodeDir[tail[0]] == nodeDir[v] {
                groups[groups.count - 1].append(v)
            } else {
                groups.append([v])
            }
        }
        var out: [SubwayPiece] = []
        var before: Int = -1
        for g in groups {
            if g.count < 2 { return nil }
            let line: Int = lineOf(g[0])
            let dir: Int = nodeDir[g[0]]
            var change: Int = before < 0 ? 0 : changeSec(nodeStop[g[0]], lineOf(before), line)
            var stay: Bool = false
            var i: Int = 0
            while i < g.count - 1 {
                var k: Int = g.count - 1
                while k > i && runs(dir, nodePos[g[i]], nodePos[g[k]], day).isEmpty { k -= 1 }
                if k == i { return nil }
                out.append(SubwayPiece(dir: dir, nodes: Array(g[i...k]), change: change, stay: stay))
                i = k
                stay = thru[line]?.contains(nodeStop[g[k]]) ?? false
                change = stay ? 0 : XFER_SAME_SEC
            }
            before = g[g.count - 1]
        }
        return out
    }

    private func rideSec(_ nodes: [Int]) -> Int {
        var sum: Int = 0
        for i in 1..<nodes.count {
            for e in edges[nodes[i - 1]] where e.to == nodes[i] {
                sum += e.sec
                break
            }
        }
        return sum
    }

    /// 月台上要找往哪裡的牌子：最多班車開到的那一站
    private func commonEnd(_ list: [SubwayRun]) -> Int {
        var count: [Int: Int] = [:]
        for x in list { count[x.end, default: 0] += 1 }
        var best: Int = -1
        for (stop, n) in count {
            if best < 0 {
                best = stop
                continue
            }
            let most: Int = count[best] ?? 0
            if n > most || (n == most && stop < best) { best = stop }
        }
        return best
    }

    private func plan(_ src: [SubwayNear], _ dst: [SubwayNear], _ day: Int, _ dep: Int) -> SubwayPlan? {
        var goals: [Int: Int] = [:]
        for x in dst { goals[x.stop] = x.sec }
        guard let path = search(src, goals, day, dep), let cut = pieces(path, day), !cut.isEmpty else { return nil }
        let startStop: Int = nodeStop[path[0]]
        let endStop: Int = nodeStop[path[path.count - 1]]
        guard let walkFrom = src.first(where: { (x: SubwayNear) -> Bool in x.stop == startStop })?.sec,
            let walkTo = goals[endStop]
        else { return nil }

        var t: Int = dep + walkFrom
        var legs: [SubwayDraftLeg] = []
        var ok: Bool = true
        for p in cut {
            let ride: Int = rideSec(p.nodes)
            if p.stay && !legs.isEmpty {
                let at: Int = legs.count - 1
                legs[at].ride += ride
                legs[at].nodes.append(contentsOf: p.nodes.dropFirst())
                t += ride
                continue
            }
            t += p.change
            let list: [SubwayRun] = runs(p.dir, nodePos[p.nodes[0]], nodePos[p.nodes[p.nodes.count - 1]], day)
            // 前後半小時有幾班，等一半。只剩一班就等到它來。一小時內都沒車就算沒車
            var around: Int = 0
            for x in list where x.dep >= t - 1800 && x.dep < t + 1800 { around += 1 }
            var wait: Int = 600
            if let next = list.first(where: { (x: SubwayRun) -> Bool in x.dep >= t }), next.dep - t <= 3600 {
                wait = around >= 2 ? 1800 / around : next.dep - t
            } else {
                ok = false
            }
            let line: Int = dirLine[p.dir]
            let toward: Int = thru[line] != nil ? nodeStop[p.nodes[1]] : commonEnd(list)
            legs.append(
                SubwayDraftLeg(line: line, toward: toward, nodes: p.nodes, ride: ride, wait: wait, change: p.change))
            t += wait + ride
        }
        return SubwayPlan(
            ok: ok, walkFrom: walkFrom, walkTo: walkTo, legs: legs, lastRun: lastRun(cut, day))
    }

    /// 從最後一段往回推：每一段都搭趕得上下一段的最晚一班，每次轉乘多留 XFER_SPARE_SEC。回第一段那一班
    private func lastRun(_ cut: [SubwayPiece], _ day: Int) -> SubwayRun? {
        var limit: Int = HUGE_COST
        var out: SubwayRun? = nil
        for p in cut.reversed() {
            var best: SubwayRun? = nil
            for x in runs(p.dir, nodePos[p.nodes[0]], nodePos[p.nodes[p.nodes.count - 1]], day) where x.arr <= limit {
                if let b = best, x.dep < b.dep || (x.dep == b.dep && x.end >= b.end) { continue }
                best = x
            }
            guard let hit = best else { return nil }
            limit = hit.dep - p.change - (p.stay ? 0 : XFER_SPARE_SEC)
            out = hit
        }
        return out
    }
}
