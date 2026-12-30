// 這趟的回顧：回來把這趟收起來之後，數這趟做了什麼（畫面在 Radish/Components/HarvestSheet.swift）。
// 只數做了的：去過幾站、寫了幾句、幾張照片。沒去的、沒寫的不數也不講。
import Foundation

/// 回顧裡最多畫幾張牌。多的不畫，數字照實寫
let HARVEST_MAX: Int = 7

/// 寫最多字的那一站。index 是它在那一趟清單裡的第幾個
struct HarvestLine: Equatable, Sendable {
    let index: Int
    let name: String
    let say: String
}

struct Harvest: Equatable, Sendable {
    let stops: Int
    let lines: Int
    let photos: Int
    /// 一句都沒寫就是 nil
    let longest: HarvestLine?
}

/// 只有空白、換行的不算寫過
func harvestOf(_ items: [BasketItem]) -> Harvest {
    var lines: Int = 0
    var photos: Int = 0
    var longest: HarvestLine? = nil
    for (i, it) in items.enumerated() {
        photos += it.photos?.count ?? 0
        let say: String = (it.say ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if say.isEmpty { continue }
        lines += 1
        // 一樣長留先去的那一站，所以要比較長才換
        if say.count > (longest?.say.count ?? 0) {
            longest = HarvestLine(index: i, name: it.n, say: say)
        }
    }
    return Harvest(stops: items.count, lines: lines, photos: photos, longest: longest)
}

/// 回顧裡「這趟記的花費」那一格：大字、下面那行、VoiceOver 念的
struct HarvestSpend: Equatable, Sendable {
    let amount: String
    let label: String
    let spoken: String
}

/// 這趟記的花費加起來。一筆都沒記、舊檔沒留整趟就是 nil，那一格不畫。
/// 算法跟花費頁同一套（spendSum、rateInUse）：只記台幣就是台幣加起來；有韓元就換成台幣，寫「約」和照誰的匯率
func harvestSpend(_ trip: Trip?) -> HarvestSpend? {
    guard let trip else { return nil }
    let list: [Spend] = trip.spend ?? []
    if list.isEmpty { return nil }
    let use: (rate: Double, own: Bool) = rateInUse(trip.rate)
    let sum: SpendSum = spendSum(list, use.rate)
    if sum.krw <= 0 {
        let text: String = money(sum.ntd)
        return HarvestSpend(amount: text, label: "這趟記的花費", spoken: "這趟記的花費 \(text)")
    }
    guard let twd = sum.twd else {
        let text: String = krwText(sum.krw)
        return HarvestSpend(amount: text, label: "這趟記的花費", spoken: "這趟記的花費 \(text)")
    }
    let text: String = money(twd)
    let from: String = rateFromText(use.own)
    return HarvestSpend(amount: "約 \(text)", label: "這趟記的花費（\(from)）", spoken: "這趟記的花費約 \(text)，\(from)")
}

/// 第 index 張晚第一張多久開始落。最後一張剛好晚 spread 秒
func harvestDelay(_ index: Int, _ count: Int, _ spread: Double) -> Double {
    let last: Int = min(count, HARVEST_MAX) - 1
    guard last > 0 else { return 0 }
    return spread * Double(min(max(0, index), last)) / Double(last)
}
