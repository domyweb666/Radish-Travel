// 地圖上的號碼圓點（改版研究 2026-11-28 第 7 項、R32）：號碼跟清單一樣，太近的站併成一顆「1–2」。
// 只算位置和字，畫在 Radish/Components/DayMap.swift。SwiftUI 版才有，mobile/ 沒有對應的。
import Foundation

/// 一站在地圖上的點。num 是這天第幾站，跟清單的號碼一樣
struct MapDotIn: Equatable, Sendable {
    let key: String
    let num: Int
    let lat: Double
    let lng: Double
}

/// 畫出來的一顆圓點：一站，或太近併在一起的幾站
struct MapDotGroup: Equatable, Sendable {
    let keys: [String]
    let nums: [Int]
    let lat: Double
    let lng: Double
    /// 圓點上的字：「3」「1–2」「1、3」
    let label: String
}

/// 號碼排好接起來：連號寫「1–3」，不連號寫「1、3」
func numsLabel(_ nums: [Int]) -> String {
    let s: [Int] = nums.sorted()
    guard let first = s.first, let last = s.last else { return "" }
    if s.count == 1 { return String(first) }
    var run: Bool = true
    for i in 1..<s.count where s[i] != s[i - 1] + 1 {
        run = false
    }
    if run { return "\(first)–\(last)" }
    return s.map { (n: Int) -> String in String(n) }.joined(separator: "、")
}

/// 照順序一站一站看：跟已經有的某一顆的第一站，緯度差在 latGap、經度差在 lngGap 以內，就併進那一顆；
/// 都不近就自己一顆。併起來的位置取平均。gap 由畫面照地圖框住的範圍和圓點大小換算
func mapDotGroups(_ pts: [MapDotIn], latGap: Double, lngGap: Double) -> [MapDotGroup] {
    var heads: [MapDotIn] = []
    var members: [[MapDotIn]] = []
    for p in pts {
        let hit: Int? = heads.firstIndex { (h: MapDotIn) -> Bool in
            return abs(h.lat - p.lat) <= latGap && abs(lngWrap(h.lng - p.lng)) <= lngGap
        }
        if let i = hit {
            members[i].append(p)
        } else {
            heads.append(p)
            members.append([p])
        }
    }
    return members.map { (list: [MapDotIn]) -> MapDotGroup in
        let n: Double = Double(list.count)
        var lat: Double = 0
        var lng: Double = 0
        for p in list { lat += p.lat }
        for x in lngUnfold(list.map { (p: MapDotIn) -> Double in p.lng }) { lng += x }
        let nums: [Int] = list.map { (p: MapDotIn) -> Int in p.num }
        return MapDotGroup(
            keys: list.map { (p: MapDotIn) -> String in p.key }, nums: nums,
            lat: lat / n, lng: lngWrap(lng / n), label: numsLabel(nums))
    }
}
