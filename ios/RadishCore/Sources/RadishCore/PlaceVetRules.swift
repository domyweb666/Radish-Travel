// AI 提的地點拿去 Apple 地圖查證的規則：要查哪幾個、查到的是不是同一家、查完怎麼改 AI 回的那幾步。
// 真的去查在 app 的 IO/PlaceVet.swift，這裡只有純規則，不連網。
//   查得到、也像同一家：用地圖的座標，掛 AI_SEEN_KEY，小標變「位置查得到」
//   查不到、或查到的是別家：那一步拿掉，回話後面講一句
//   說不準（斷線、逾時、名字的文字不同沒得比、同名但離得很遠）：照排，維持「未核對」
import Foundation

/// 一句回話最多查幾個地點，後面的當作沒查證
let VET_MAX: Int = 6
/// 全部加起來最多等幾秒
let VET_SECONDS: Double = 8
/// 查到的離 AI 講的位置直線超過幾公里，就可能是同名的另一家。AI 給的是大概的經緯度，所以放寬
let VET_FAR_KM: Double = 3

/// AI 提的一個地點，要拿去查的
struct VetAsk: Hashable, Sendable {
    var n: String
    var kr: String
    var lat: Double?
    var lng: Double?
    /// 沒有資料的城市：AI 給的位置離市中心太遠（位置當作沒給）。查不到時要說太遠，不說查不到
    var far: Bool = false
}

/// 查完的結果
enum VetAnswer: Equatable, Sendable {
    /// 有這個地方。name 是地圖上的名字，kr 是韓文地址（查不到是空字串）
    case found(name: String, kr: String, lat: Double, lng: Double)
    /// 地圖上沒有
    case missing
    /// 說不準，當作沒查證
    case unsure
}

/// 名字像不像同一家
enum VetMatch: Equatable, Sendable {
    case same, differ
    /// 兩邊的文字不同（地圖給英文、AI 給中文和韓文），沒得比
    case unsure
}

/* ---------- 名字像不像 ---------- */

private enum VetScript: CaseIterable {
    case hangul, han, latin
}

/// 只有種類或地名，不能拿來認一家店
private let VET_LOOSE: Set<String> = [
    "cafe", "coffee", "restaurant", "market", "shop", "store", "seoul", "korea", "bakery", "hotel",
    "카페", "커피", "식당", "맛집", "시장", "서울", "본점", "홍대", "이태원", "강남", "성수", "종로", "을지로", "잠실",
    "咖啡", "咖啡店", "咖啡廳", "餐廳", "餐館", "烤肉", "烤肉店", "炸雞", "炸雞店", "市場", "酒吧", "公園", "首爾",
    "弘大", "江南", "聖水", "梨泰院", "鍾路", "東大門", "南大門", "乙支路", "蠶室",
]

/// 地名的結尾：洞、區、市、站、路、街。查一家店卻只查到它在哪一區，不算查到
private let VET_AREA_END: Set<Character> = ["동", "구", "시", "역", "로", "길", "洞", "區", "市", "站", "路"]
/// 地名最長幾個字，再長就當成店名
private let VET_AREA_MAX: Int = 5

/// 比對用：只留字和數字，英文不分大小寫
func vetKey(_ s: String) -> String {
    let flat: String = s.precomposedStringWithCanonicalMapping.lowercased()
    return flat.filter { (ch: Character) -> Bool in ch.isLetter || ch.isNumber }
}

private func vetScriptOf(_ ch: Character) -> VetScript? {
    guard let u = ch.unicodeScalars.first?.value else { return nil }
    if (0xAC00...0xD7A3).contains(u) || (0x1100...0x11FF).contains(u) || (0x3130...0x318F).contains(u) {
        return .hangul
    }
    if (0x4E00...0x9FFF).contains(u) || (0x3400...0x4DBF).contains(u) { return .han }
    if (0x61...0x7A).contains(u) || (0xC0...0x24F).contains(u) { return .latin }
    return nil
}

/// 名字裡某一種文字的部分，數字留著（分店「2호점」要分得出來）。沒有那種文字是空字串
private func vetPart(_ key: String, _ script: VetScript) -> String {
    var out: String = ""
    var any: Bool = false
    for ch in key {
        if vetScriptOf(ch) == script {
            out.append(ch)
            any = true
        } else if ch.isNumber {
            out.append(ch)
        }
    }
    if !any { return "" }
    return script == .latin ? out.folding(options: .diacriticInsensitive, locale: nil) : out
}

func vetLoose(_ s: String) -> Bool {
    if VET_LOOSE.contains(s) { return true }
    guard s.count <= VET_AREA_MAX, let last = s.last else { return false }
    return VET_AREA_END.contains(last)
}

/// 拿掉頭尾的「카페」「cafe」和最後的「점」：「카페 어니언 성수」和「어니언 성수점」是同一家。拿完沒剩就照原本的
private func vetCore(_ part: String) -> String {
    var out: String = part
    for word in ["카페", "커피", "cafe", "coffee"] {
        if out.hasPrefix(word) { out = String(out.dropFirst(word.count)) }
        if out.hasSuffix(word) { out = String(out.dropLast(word.count)) }
    }
    if out.hasSuffix("점") { out = String(out.dropLast()) }
    return out.isEmpty ? part : out
}

/// 一樣，或短的那個整段在長的裡面（「某某」和「某某 聖水店」）。短的只是種類或地名就不算
private func vetHolds(_ mine: String, _ there: String, _ script: VetScript) -> Bool {
    let a: String = vetCore(mine)
    let b: String = vetCore(there)
    let short: String = a.count <= b.count ? a : b
    let long: String = a.count <= b.count ? b : a
    if short.count < 2 || vetLoose(short) { return false }
    if short == long { return true }
    let least: Int = script == .latin ? 4 : 2
    return short.count >= least && long.contains(short)
}

/// 地圖上的名字跟 AI 講的像不像同一家。
/// 中文名多半是 AI 自己翻的，中文對不上不代表是別家，算說不準；韓文、英文對不上才算別家。
/// 有假名的是日文，整個名字一起比（PlaceVetJa.swift）。兩邊寫的分店不一樣，最多只到說不準
func vetMatch(_ ask: VetAsk, _ found: String) -> VetMatch {
    let hit: String = vetKey(found)
    if hit.isEmpty { return .unsure }
    let names: [String] = [vetKey(ask.n), vetKey(ask.kr)].filter { (s: String) -> Bool in !s.isEmpty }
    if names.contains(hit) { return .same }
    let clash: Bool = vetBranchClash(ask, found)
    var differ: Bool = false
    let ja: Bool = vetHasKana(found) || vetHasKana(ask.n) || vetHasKana(ask.kr)
    if ja {
        let raws: [(text: String, local: Bool)] = [(text: ask.kr, local: true), (text: ask.n, local: false)]
        for raw in raws where !vetKey(raw.text).isEmpty {
            switch vetJaMatch(raw.text, found) {
            case .same: return clash ? .unsure : .same
            case .unsure: break
            case .apart: if vetJaCanDiffer(raw.text, local: raw.local, found) { differ = true }
            }
        }
    }
    for script in VetScript.allCases {
        // 日文名裡的漢字單獨抽出來是碎的（「さか枝うどん」只剩「枝」），上面已經整個比過
        if ja && script == .han { continue }
        let there: String = vetPart(hit, script)
        if there.isEmpty { continue }
        for name in names {
            let mine: String = vetPart(name, script)
            if mine.isEmpty { continue }
            if vetHolds(mine, there, script) { return clash ? .unsure : .same }
            if script != .han && !vetLoose(mine) { differ = true }
        }
    }
    return differ ? .differ : .unsure
}

/// 地圖查到一筆，算不算查到 AI 講的那個地方。AI 有給位置才看距離
func vetJudge(_ ask: VetAsk, name: String, kr: String, lat: Double, lng: Double) -> VetAnswer {
    switch vetMatch(ask, name) {
    case .differ: return .missing
    case .unsure: return .unsure
    case .same: break
    }
    // km() 是直線加三成，除回去。AI 沒給位置是 nil
    if let walk = km(GeoPt(lat: ask.lat, lng: ask.lng), GeoPt(lat: lat, lng: lng)), walk / 1.3 > VET_FAR_KM {
        return .unsure
    }
    return .found(name: name, kr: kr, lat: lat, lng: lng)
}

/* ---------- 要查哪幾個 ---------- */

/// AI 回的數字，可能是字串。不是數字回 nil
private func vetNumber(_ v: Any?) -> Double? {
    if let d = v as? Double { return d }
    if let i = v as? Int { return Double(i) }
    if let s = v as? String { return Double(s.trimmingCharacters(in: .whitespacesAndNewlines)) }
    return nil
}

private func vetWord(_ v: Any?) -> String {
    let text: String = (v as? String) ?? ""
    return text.trimmingCharacters(in: .whitespacesAndNewlines)
}

/// AI 給的位置收不收。首爾照舊收整個韓國（釜山、濟州也加得進來），其他城市只收附近的
func aiSpotFits(_ city: CityInfo, _ lat: Double, _ lng: Double) -> Bool {
    if cityHasPack(city.key) { return lat > 33 && lat < 39 && lng > 124 && lng < 131 }
    return linkInCity(city, lat, lng)
}

/// 地點物件要拿去查的那幾欄。沒有名字是 nil。位置不在這個城市的當作沒給
func vetAsk(_ place: [String: Any], city: CityInfo = SEOUL_CITY) -> VetAsk? {
    let n: String = vetWord(place["n"])
    if n.isEmpty { return nil }
    var out: VetAsk = VetAsk(n: n, kr: vetWord(place["kr"]), lat: nil, lng: nil)
    if let lat = vetNumber(place["lat"]), let lng = vetNumber(place["lng"]),
        aiSpotFits(city, lat, lng)
    {
        out.lat = lat
        out.lng = lng
    } else if !cityHasPack(city.key), let lat = vetNumber(place["lat"]), let lng = vetNumber(place["lng"]),
        lat != 0 || lng != 0, abs(lat) <= 90, abs(lng) <= 180
    {
        out.far = true
    }
    return out
}

/// 這一步的地點物件放在哪一格。跟 applyOps 讀的順序一樣：add 先看 id，沒有才看 place。
/// 字串代號是資料包裡的，不用查，回 nil
private func vetSlot(_ o: [String: Any]) -> String? {
    guard let op = o["op"] as? String else { return nil }
    if op == "replace" { return o["with"] is [String: Any] ? "with" : nil }
    if op != "add" { return nil }
    if let id = o["id"], !(id is NSNull) { return id is [String: Any] ? "id" : nil }
    return o["place"] is [String: Any] ? "place" : nil
}

/// AI 提的其實是資料包裡就有的地方：中文名一樣，或韓文名一樣（韓文只寫一個地名的不算）。沒有資料的城市一律 nil
func vetTwin(_ ask: VetAsk, city: CityInfo = SEOUL_CITY) -> Place? {
    if !cityHasPack(city.key) { return nil }
    let n: String = vetKey(ask.n)
    let kr: String = vetKey(ask.kr)
    if !n.isEmpty, let hit = matchPlaces(ask.n, city: city.key).first(where: { (p: Place) -> Bool in vetKey(p.n) == n }) {
        return hit
    }
    if kr.isEmpty || vetLoose(kr) { return nil }
    return matchPlaces(ask.kr, city: city.key).first { (p: Place) -> Bool in vetKey(p.kr) == kr }
}

/// 先整理 AI 回的每一步：AI 自己寫的 _seen 拿掉，資料包裡有的換成代號，剩下的列出要查哪幾個（不重複，最多 VET_MAX 個）
func vetPlan(_ ops: [Any], city: CityInfo = SEOUL_CITY) -> (ops: [Any], asks: [VetAsk]) {
    var out: [Any] = []
    var asks: [VetAsk] = []
    for raw in stripSeen(ops) {
        guard var o = raw as? [String: Any], let slot = vetSlot(o),
            let place = o[slot] as? [String: Any], let ask = vetAsk(place, city: city)
        else {
            out.append(raw)
            continue
        }
        if let twin = vetTwin(ask, city: city) {
            o[slot] = nil
            o[slot == "with" ? "with" : "id"] = twin.id
            out.append(o)
            continue
        }
        if !asks.contains(ask) && asks.count < VET_MAX { asks.append(ask) }
        out.append(raw)
    }
    return (ops: out, asks: asks)
}

/* ---------- 查完改那幾步 ---------- */

/// 查不到的那幾個，接在 AI 回話後面的那句
func vetMissingText(_ names: [String]) -> String {
    let list: String = names.map { (n: String) -> String in "「\(n.prefix(40))」" }.joined()
    let which: String = names.count == 1 ? "這站" : "這幾站"
    return "Apple 地圖查不到\(list)，\(which)沒有排進去。要去的話可以自己加。"
}

/// AI 給的位置離這個城市太遠、附近也查不到的那幾個
func vetFarText(_ names: [String], _ city: CityInfo) -> String {
    let list: String = names.map { (n: String) -> String in "「\(n.prefix(40))」" }.joined()
    return "\(list)看起來離\(city.name)超過 \(Int(cityReachKm(city))) 公里，太遠了，沒有排進去。"
}

private func vetHasHangul(_ s: String) -> Bool {
    return s.contains { (ch: Character) -> Bool in vetScriptOf(ch) == VetScript.hangul }
}

/// 照查到的結果改。out 的 ops 要是 vetPlan 整理過的。answers 裡沒有的（來不及查、超過 VET_MAX）照排、維持未核對。
/// city 要跟 vetPlan 給的一樣，才對得到同一個 VetAsk
func vetApply(
    _ out: BrainOut, _ answers: [VetAsk: VetAnswer], city: CityInfo = SEOUL_CITY
) -> BrainOut {
    var next: BrainOut = out
    var ops: [Any] = []
    var missing: [String] = []
    var far: [String] = []
    for raw in out.ops {
        guard var o = raw as? [String: Any], let slot = vetSlot(o),
            var place = o[slot] as? [String: Any], let ask = vetAsk(place, city: city), let answer = answers[ask]
        else {
            ops.append(raw)
            continue
        }
        switch answer {
        case .unsure:
            ops.append(raw)
        case .missing:
            if ask.far {
                if !far.contains(ask.n) { far.append(ask.n) }
            } else if !missing.contains(ask.n) {
                missing.append(ask.n)
            }
        case .found(let name, let kr, let lat, let lng):
            place["lat"] = lat
            place["lng"] = lng
            place[AI_SEEN_KEY] = true
            // AI 沒給韓文名才補：地圖上的名字是韓文就用它，不是就用韓文地址
            if ask.kr.isEmpty { place["kr"] = vetHasHangul(name) ? name : kr }
            o[slot] = place
            ops.append(o)
        }
    }
    next.ops = ops
    var lines: [String] = []
    if !missing.isEmpty { lines.append(vetMissingText(missing)) }
    if !far.isEmpty { lines.append(vetFarText(far, city)) }
    if !lines.isEmpty {
        let line: String = lines.joined(separator: "\n")
        next.reply = out.reply.isEmpty ? line : "\(out.reply)\n\(line)"
    }
    return next
}
