// 這趟的回顧：回來把這趟收起來之後，數這趟做了什麼（畫面在 Radish/Components/HarvestSheet.swift）。
// 只數做了的：去過幾站、寫了幾句、幾張照片。沒去的、沒寫的不數也不講。
import Foundation

/// 回顧裡最多畫幾顆蘿蔔。多的不畫，數字照實寫
let HARVEST_MAX: Int = 24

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

/// 蘿蔔一排幾顆：少的時候排窄一點，才不會只有孤零零一排
func harvestColumns(_ count: Int) -> Int {
    let n: Int = min(max(0, count), HARVEST_MAX)
    if n <= 8 { return 4 }
    if n <= 15 { return 5 }
    return 6
}

/// 每一排放清單裡的第幾個，第一排是最下面那排。先去的在下面
func harvestRows(_ count: Int) -> [[Int]] {
    let n: Int = min(max(0, count), HARVEST_MAX)
    let columns: Int = harvestColumns(n)
    var rows: [[Int]] = []
    var from: Int = 0
    while from < n {
        let to: Int = min(n, from + columns)
        rows.append(Array(from..<to))
        from = to
    }
    return rows
}

/// 第 index 顆晚第一顆多久開始落。最後一顆剛好晚 spread 秒
func harvestDelay(_ index: Int, _ count: Int, _ spread: Double) -> Double {
    let last: Int = min(count, HARVEST_MAX) - 1
    guard last > 0 else { return 0 }
    return spread * Double(min(max(0, index), last)) / Double(last)
}
