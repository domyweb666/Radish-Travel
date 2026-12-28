// 請 AI 換站（重排一天、下雨、附近）時，站的代號送短的：s1、s2…。
// 為什麼：原本的代號像 aimjk3x7qmy，Haiku 抄錯過（.vibe/重排一天-試排.md），抄錯一個那一站就對不上。
// 資料包的站（p0、p12a）不換：本來就短，候選清單和休館都靠這個代號認。
//
// 用法：
//   let codes = AskCodes(送出去的複本)       鎖住的先標好再給
//   codes.trip                              換好代號的那一份，給 AskJob.sent
//   codes.code(真代號)                       寫進訊息、ServerLook.stop 用的
//   codes.back(raw.ops)                      AI 回的換回真代號，再往下用
// 純函式。同一份行程每次換出來都一樣，沒收到回覆再送一次時後端才認得是同一句。
import Foundation

struct AskCodes: Sendable {
    let trip: Trip
    private let short: [String: String]
    private let long: [String: String]

    init(_ t: Trip) {
        let pack: Set<String> = Set(placesOf(t).map { (p: Place) -> String in p.id })
        let used: Set<String> = usedIds(t)
        var out: Trip = t
        var short: [String: String] = [:]
        var long: [String: String] = [:]
        var n: Int = 0
        for si in out.slots.indices {
            for ii in out.slots[si].items.indices {
                let id: String = out.slots[si].items[ii].id
                if pack.contains(id) { continue }
                if short[id] == nil {
                    repeat { n += 1 } while used.contains("s\(n)")
                    short[id] = "s\(n)"
                    long["s\(n)"] = id
                }
                out.slots[si].items[ii].id = short[id] ?? id
            }
        }
        trip = out
        self.short = short
        self.long = long
    }

    /// 真代號 → 送出去的代號。沒換過的（資料包的站、不在行程裡的）原樣
    func code(_ id: String) -> String {
        return short[id] ?? id
    }

    /// 送出去的代號 → 真代號。不認得的原樣，後面對不到站就會丟掉
    func real(_ code: String) -> String {
        return long[code] ?? code
    }

    /// AI 回的 ops：id、with 寫成代號的換回真代號；地點的須知寫到代號、座標、ops 的，那句拿掉。其他不動
    func back(_ ops: [Any]) -> [Any] {
        return ops.map { (raw: Any) -> Any in
            guard var o = raw as? [String: Any] else { return raw }
            if let ids = o["ids"] as? [Any] {
                o["ids"] = ids.map { (x: Any) -> Any in (x as? String).map { (c: String) -> String in real(c) } ?? x }
            }
            for key in ["id", "with", "place"] {
                if let code = o[key] as? String {
                    o[key] = real(code)
                } else if var place = o[key] as? [String: Any], let tip = place["tip"] as? String, !askTipOK(tip) {
                    place["tip"] = ""
                    o[key] = place
                }
            }
            return o
        }
    }
}

/// 訊息裡列站用的：「[s1]、[s2]」。ids 給真代號
func askCodeList(_ ids: [String], _ codes: AskCodes) -> String {
    return ids.map { (id: String) -> String in "[\(codes.code(id))]" }.joined(separator: "、")
}

/// 須知裡有沒有寫到代號（s19、p12a）、ops、座標。給人看的，有就整句不用
func askTipOK(_ tip: String) -> Bool {
    let code: String = "(?<![A-Za-z0-9])([sp][0-9]{1,3}[a-z]?|ops|lat|lng)(?![A-Za-z0-9])"
    for rule in [code, "緯度|經度", "[0-9]{1,3}\\.[0-9]{3,}"]
    where tip.range(of: rule, options: .regularExpression) != nil {
        return false
    }
    return true
}
