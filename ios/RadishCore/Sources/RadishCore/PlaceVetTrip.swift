// AI 一次排整趟之後，每一站拿去 Apple 地圖查的規則（.vibe/排整趟規格.md 第 7 節）。這裡不連網，真的去查在 app 的 IO/PlaceVet.swift。
// 跟聊天那條路（PlaceVetRules.swift 的 vetPlan／vetApply，一句話最多 6 個、等 8 秒）是兩回事：
//   整趟沒有總數上限，排好先顯示，背景一站一站查，查完一站改一站。
//   查得到：位置換成地圖上的，seen = true，小標「AI 加的・位置查得到」
//   查不到：seen = false，站留著，小標換成「AI 加的・地圖沒找到」，卡片多一句 VET_LOST_NOTE
//   說不準、逾時：不動，維持「未核對」
//   沒網路：停下來，剩下的是「還沒查」，不能標成查不到
// 「查地圖中」不存進行程：它只在查的那段時間是真的，存了下次開 app 會卡在那裡。畫面拿 VetRun 來看。
import Foundation

/// 整趟查地圖，一站最多等幾秒。超過當說不準
let VET_STOP_SECONDS: Double = 6
/// 查完一站隔多久再查下一站（秒）。一站一站來，不同時打一堆
let VET_STOP_GAP: Double = 0.3
/// 查不了（逾時、被限流）的站，全部查過一輪之後再試幾輪
let VET_TRIP_RETRY: Int = 1

/// 查不到的站，卡片上寫的那句
let VET_LOST_NOTE: String = "地圖上找不到這個名字，去之前自己查"
/// 還在查的站掛的小標
let VET_CHECKING_TAG: String = "AI 加的・查地圖中"

/// 要查的一站
struct VetStop: Hashable, Sendable {
    var id: String
    var ask: VetAsk

    init(id: String, n: String, kr: String = "", lat: Double? = nil, lng: Double? = nil) {
        self.id = id
        self.ask = VetAsk(n: n, kr: kr, lat: lat, lng: lng)
    }
}

/// 查完的一站記成哪一種
enum VetMark: String, Codable, Hashable, Sendable {
    case found, missing, unsure
}

/// 一站現在查到哪裡，畫面照這個顯示
enum VetStopState: Equatable, Sendable {
    /// 查地圖中
    case checking
    case found, missing, unsure
    /// 這一輪停了，這站還沒查到（沒網路）
    case notYet
}

/// 這一輪查地圖的進度。AppStore 拿著，畫面看它；要留到下次開 app 也可以存（Codable）
struct VetRun: Codable, Equatable, Sendable {
    /// 這一輪要查的站，照查的順序
    var ids: [String] = []
    /// 查完的
    var marks: [String: VetMark] = [:]
    /// 不再查了：全部查完，或沒網路停下來
    var over: Bool = false

    /// 這一站查到哪裡。不在這一輪裡的是 nil
    func state(_ id: String) -> VetStopState? {
        if !ids.contains(id) { return nil }
        switch marks[id] {
        case .some(.found): return .found
        case .some(.missing): return .missing
        case .some(.unsure): return .unsure
        case .none: return over ? .notYet : .checking
        }
    }

    /// 記一站的結果。不在這一輪裡的不收
    mutating func put(_ id: String, _ answer: VetAnswer) {
        if !ids.contains(id) { return }
        switch answer {
        case .found: marks[id] = .found
        case .missing: marks[id] = .missing
        case .unsure: marks[id] = .unsure
        }
        if marks.count >= ids.count { over = true }
    }
}

/// 查詢的順序：照給的順序（行程從第一天排下來，上面的先有結果），同一站只留第一次，沒名字的不查
func vetTripOrder(_ stops: [VetStop]) -> [VetStop] {
    var seen: Set<String> = []
    var out: [VetStop] = []
    for stop in stops {
        if stop.ask.n.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { continue }
        if seen.contains(stop.id) { continue }
        seen.insert(stop.id)
        out.append(stop)
    }
    return out
}

/// 開始一輪。沒有要查的站就直接是查完的
func vetRunStart(_ stops: [VetStop]) -> VetRun {
    let ids: [String] = vetTripOrder(stops).map { (s: VetStop) -> String in s.id }
    return VetRun(ids: ids, marks: [:], over: ids.isEmpty)
}

/// 行程裡哪幾站要查：AI 加的、還沒查過的（seen 是 nil）。查得到、查不到的都不再查
func vetStops(_ stops: [Stop]) -> [VetStop] {
    var out: [VetStop] = []
    for s in stops where s.ai == true && s.seen == nil {
        var lat: Double? = nil
        var lng: Double? = nil
        if let a = s.lat, let b = s.lng {
            lat = a
            lng = b
        }
        // AI 會在站名後用括號寫去做什麼（看演唱會），查地圖時拿掉
        out.append(VetStop(id: s.id, n: stopBareName(s.n), kr: s.kr, lat: lat, lng: lng))
    }
    return vetTripOrder(out)
}

/* ---------- 查完改那一站 ---------- */

/// Chat.swift 的 chatMkPlace 給 AI 的站寫的兩句「為什麼排這一站」。那邊是寫死的字，這裡要跟著一樣
private let VET_WHY_OPEN: String = "AI 提的，還沒核對過"
private let VET_WHY_SEEN: String = "AI 提的，位置在 Apple 地圖查得到"
/// 站的當地名稱最多留幾個字（跟 chatMkPlace 一樣）
private let VET_KR_MAX: Int = 60

/// 地圖上的名字是不是當地的文字（韓文、日文假名）
private func vetLocalName(_ s: String) -> Bool {
    return vetHasKana(s)
        || s.unicodeScalars.contains { (u: Unicode.Scalar) -> Bool in
            (0xAC00...0xD7A3).contains(u.value) || (0x1100...0x11FF).contains(u.value)
                || (0x3130...0x318F).contains(u.value)
        }
}

/// 照查到的結果改這一站。不是 AI 加的站不動。
/// 查得到：位置換成地圖上的；AI 沒給當地名稱才補（地圖上的名字是當地文字就用它，不是就用地址）
/// 查不到：只記 seen = false，位置和名字都不動
/// 說不準：不動
func vetStopApply(_ stop: inout Stop, _ answer: VetAnswer) {
    if stop.ai != true { return }
    switch answer {
    case .unsure:
        return
    case .missing:
        stop.seen = false
    case .found(let name, let kr, let lat, let lng):
        stop.lat = lat
        stop.lng = lng
        stop.seen = true
        if stop.kr.isEmpty { stop.kr = String((vetLocalName(name) ? name : kr).prefix(VET_KR_MAX)) }
        if stop.why == VET_WHY_OPEN { stop.why = VET_WHY_SEEN }
    }
}

/* ---------- 畫面要的字 ---------- */

/// 這一站的小標。還在查的是「AI 加的・查地圖中」，其他照 aiTag。不是 AI 加的回 nil
func vetStopTag(_ stop: Stop, _ run: VetRun?) -> String? {
    guard let tag = aiTag(stop) else { return nil }
    if stop.seen == nil, run?.state(stop.id) == VetStopState.checking { return VET_CHECKING_TAG }
    return tag
}

/// 查不到的站，卡片上多寫的那句。其他的回 nil
func vetStopNote(_ stop: Stop) -> String? {
    return stop.ai == true && stop.seen == false ? VET_LOST_NOTE : nil
}

/// 整趟查到哪裡的數字
struct VetTally: Equatable, Sendable {
    var total: Int = 0
    var found: Int = 0
    /// 查了但沒查到：地圖上沒有，或說不準
    var lost: Int = 0
    /// 還沒查
    var open: Int = 0
    /// 還在查
    var running: Bool = false
}

func vetTally(_ run: VetRun) -> VetTally {
    var out: VetTally = VetTally(total: run.ids.count, running: !run.over)
    for id in run.ids {
        switch run.marks[id] {
        case .some(.found): out.found += 1
        case .some(.missing), .some(.unsure): out.lost += 1
        case .none: out.open += 1
        }
    }
    return out
}

/// 最上面那一行：「20 站裡 17 站地圖查得到，3 站沒查到」。沒有要查的站回 nil。
/// 說不準的也算沒查到（沒辦法說它查得到）；沒網路沒查的寫「還沒查」，不寫沒查到
func vetTallyLine(_ t: VetTally) -> String? {
    if t.total <= 0 { return nil }
    if t.running {
        let done: Int = t.found + t.lost
        return done == 0 ? "正在查地圖，一共 \(t.total) 站" : "正在查地圖，\(t.total) 站查好了 \(done) 站"
    }
    if t.total == 1 {
        if t.found == 1 { return "這一站地圖查得到" }
        return t.open == 1 ? "這一站還沒查地圖" : "這一站地圖沒查到"
    }
    if t.found == t.total { return "\(t.total) 站地圖都查得到" }
    if t.open == t.total { return "\(t.total) 站都還沒查地圖" }
    if t.lost == t.total { return "\(t.total) 站地圖都沒查到" }
    var parts: [String] = []
    if t.found > 0 { parts.append("\(t.found) 站地圖查得到") }
    if t.lost > 0 { parts.append(t.found > 0 ? "\(t.lost) 站沒查到" : "\(t.lost) 站地圖沒查到") }
    if t.open > 0 { parts.append("\(t.open) 站還沒查") }
    return "\(t.total) 站裡 " + parts.joined(separator: "，")
}

/// 這一輪的那一行。沒有在查、也沒查過回 nil
func vetRunLine(_ run: VetRun?) -> String? {
    guard let run else { return nil }
    return vetTallyLine(vetTally(run))
}
