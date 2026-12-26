// AI 給的候選先查地圖、再列出來（重排一天、下雨、附近）。AI 給的座標不能信，差過 20 公里（.vibe/重排一天-試排.md）。
// 這裡是純規則：一步一步記號碼、查完對回來。真的去查在 App/AppStore+AskVet.swift。
import Foundation

/// 一步查完怎樣
enum AskLook: Equatable, Sendable {
    /// 查到了，op 裡的座標是地圖上的
    case found
    /// 不用查：資料包的地點（換成代號了），或這一步沒有地點（move）
    case skip
    /// 查不了、或說不準是不是同一家。op 裡的座標已經拿掉
    case unsure
    /// 地圖上沒有。op 裡的座標已經拿掉
    case missing
}

struct AskVetOp {
    /// 查過的那一步，可以直接給 askIdeas、applyOps
    var op: [String: Any]
    var look: AskLook
}

/// vetPlan 不會動到的一格，記這是第幾步
private let ASK_STEP_KEY: String = "_ask"

/// 這一步的地點物件在哪一格。跟 applyOps 讀的順序一樣：add 先看 id。沒有地點物件是 nil
private func askSlot(_ o: [String: Any]) -> String? {
    switch o["op"] as? String {
    case "replace"?:
        return o["with"] is [String: Any] ? "with" : nil
    case "add"?:
        if let id = o["id"], !(id is NSNull) { return id is [String: Any] ? "id" : nil }
        return o["place"] is [String: Any] ? "place" : nil
    default:
        return nil
    }
}

private func askNoSpot(_ op: [String: Any]) -> [String: Any] {
    guard let slot = askSlot(op), var place = op[slot] as? [String: Any] else { return op }
    place["lat"] = nil
    place["lng"] = nil
    var out: [String: Any] = op
    out[slot] = place
    return out
}

/// 分成一批一批去查，一批最多 VET_MAX 個（vetPlan 一次只查這麼多）。每一步記了號碼。不是物件的丟掉。
/// 座標拿掉的是第二次查用的：第一次查到同名、但離 AI 講的位置太遠的，錯的多半是 AI 的座標
func askVetBatches(_ ops: [[String: Any]], spots: Bool = true) -> [[Any]] {
    var out: [[Any]] = []
    for (i, op) in ops.enumerated() {
        var one: [String: Any] = spots ? op : askNoSpot(op)
        one[ASK_STEP_KEY] = i
        if i % VET_MAX == 0 { out.append([]) }
        out[out.count - 1].append(one)
    }
    return out
}

/// 查完的（vetPlaces 回的 ops，好幾批接在一起）對回原本那幾步，順序照 ops
func askVetRead(_ ops: [[String: Any]], _ after: [Any]) -> [AskVetOp] {
    var back: [Int: [String: Any]] = [:]
    for raw in after {
        guard var o = raw as? [String: Any], let i = o[ASK_STEP_KEY] as? Int else { continue }
        o[ASK_STEP_KEY] = nil
        back[i] = o
    }
    return ops.enumerated().map { (i: Int, op: [String: Any]) -> AskVetOp in
        guard let o = back[i] else { return AskVetOp(op: askNoSpot(op), look: .missing) }
        guard let slot = askSlot(o), let place = o[slot] as? [String: Any] else { return AskVetOp(op: o, look: .skip) }
        if (place[AI_SEEN_KEY] as? Bool) == true { return AskVetOp(op: o, look: .found) }
        return AskVetOp(op: askNoSpot(o), look: .unsure)
    }
}

/// 要拿去列的那幾步，照原本的順序。查不到的、說不準的收不收由各功能自己決定
func askVetted(_ list: [AskVetOp], unsure: Bool, missing: Bool = false) -> [Any] {
    return list.compactMap { (x: AskVetOp) -> Any? in
        switch x.look {
        case .found, .skip: return x.op
        case .unsure: return unsure ? x.op : nil
        case .missing: return missing ? x.op : nil
        }
    }
}

/// AI 有給，但每一個在地圖上都查不到。這時候不能講成沒找到
func askAllMissing(_ list: [AskVetOp]) -> Bool {
    return !list.isEmpty && list.allSatisfy { (x: AskVetOp) -> Bool in x.look == .missing }
}

/// 上面那種情況寫的那一句，換一站、下雨、附近共用
let ASK_MAP_NONE: String = "AI 找的在地圖上都查不到，所以沒有列出來。不代表那裡沒有地方，可以再試一次。"

/// AI 給的這個地方，是不是已經在行程裡：名字和當地名稱都比，日文的簡化漢字、分店寫法也認得（vetMatch）。
/// 中文名 AI 會翻錯，所以當地名稱對上就算。自己加的站當地名稱那格可能是地址，不比
func askTwin(_ place: AiPlace, _ t: Trip) -> Bool {
    let ask: VetAsk = VetAsk(n: place.n, kr: place.kr ?? "", lat: nil, lng: nil)
    return allItems(t).contains { (x: Found) -> Bool in
        if vetMatch(ask, x.it.n) == .same { return true }
        return x.it.mine != true && !x.it.kr.isEmpty && vetMatch(ask, x.it.kr) == .same
    }
}
