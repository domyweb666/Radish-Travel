// 行程改過之後，清單上哪幾站要標「換了」「移了」「剛改」。手感修正第 1、3 項共用（.uiux/08-手感修正-2026-12-20/）。
// 跟 Chat.swift 的 tripDiff 不一樣：那個是寫給人看的一行一行字，這個只記新的這一版裡，哪一站是換的、哪一站是移的。
// 只放在記憶體（AppStore.marks），不進存檔：關掉 app 就沒有了。
import Foundation

/// 新的這一版裡，一站跟改之前比起來怎樣。沒動的不記
enum StopMark: String, Sendable {
    /// 改之前沒有這一站
    case swapped
    /// 本來就有，換了時段或換了天
    case moved
}

/// 是誰改的。清單上的小標跟著不一樣
enum MarkSource: String, Sendable {
    /// 剛排好那張卡的「換一版」
    case shuffle
    /// 問 AI 旅程改的（手機自己照做的也算）
    case ai
}

/// 比改之前、改之後：新的這一版裡換掉的和移動的站，用站的代號記。拿掉的站已經不在清單上，不記
func stopMarks(_ before: Trip, _ after: Trip) -> [String: StopMark] {
    var was: [String: Found] = [:]
    for x in allItems(before) where was[x.it.id] == nil { was[x.it.id] = x }
    var out: [String: StopMark] = [:]
    for x in allItems(after) where out[x.it.id] == nil {
        guard let old = was[x.it.id] else {
            out[x.it.id] = .swapped
            continue
        }
        if old.s.day != x.s.day || old.s.part != x.s.part { out[x.it.id] = .moved }
    }
    return out
}

/// 這一次改動的標記
struct TripMarks: Equatable, Sendable {
    /// 哪一趟
    let tripId: String?
    let source: MarkSource
    /// 改之前的樣子。同一輪分兩步改的（直接改的、按了套用的）從這裡重新比
    let base: Trip
    let stops: [String: StopMark]
    /// 哪幾天有標記
    let days: Set<Int>
    /// 標的時候行程的樣子（planMarkOf）。之後算出來不一樣，就是又改過了，標記要收掉
    let mark: String
    /// 已經亮過的天。一天只亮一次
    var seen: Set<Int> = []

    /// 沒有站要標就是 nil
    init?(_ before: Trip, _ after: Trip, _ source: MarkSource) {
        let found: [String: StopMark] = stopMarks(before, after)
        if found.isEmpty { return nil }
        var on: Set<Int> = []
        for x in allItems(after) where found[x.it.id] != nil { on.insert(x.s.day) }
        self.tripId = after.id
        self.source = source
        self.base = before
        self.stops = found
        self.days = on
        self.mark = planMarkOf(after)
    }

    /// 還是標的時候那一趟、那個樣子
    func fits(_ trip: Trip?) -> Bool {
        guard let trip else { return false }
        return trip.id == tripId && planMarkOf(trip) == mark
    }

    /// 清單那一列的小標。沒動的是 nil
    func word(_ id: String) -> String? {
        guard let m = stops[id] else { return nil }
        if source == .ai { return "剛改" }
        return m == .swapped ? "換了" : "移了"
    }

    /// 第 day 天要不要亮一下：AI 改的、那天有標記、還沒亮過
    func shouldFlash(_ day: Int) -> Bool {
        return source == .ai && days.contains(day) && !seen.contains(day)
    }
}

/// 做完一步之後標記該變成怎樣。
/// source 有給：這一步要標。沒給：行程還是標的時候那樣就留著（寫一句、標訂好了都不算改行程），改過、換趟、復原就收掉。
/// joined 為 true：跟前一步算同一輪（AI 直接改的之後又按了套用），從那一輪開始之前比
func nextMarks(
    _ old: TripMarks?, before: Trip?, after: Trip?, source: MarkSource? = nil, joined: Bool = false
) -> TripMarks? {
    if let old, old.fits(after) { return old }
    guard let source, let before, let after, before.id == after.id else { return nil }
    if joined, let old, old.source == source, old.fits(before) {
        var out: TripMarks? = TripMarks(old.base, after, source)
        // 前一步亮過的天不再亮，這一步又改到的那幾天除外
        let again: Set<Int> = TripMarks(before, after, source)?.days ?? []
        out?.seen = old.seen.subtracting(again)
        return out
    }
    return TripMarks(before, after, source)
}
