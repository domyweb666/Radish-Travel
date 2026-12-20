// 今日分頁「今天的站」那條路：哪幾站排進去、每一站畫成哪一種。手感修正第 5 項（2026-12-20）。
// 怎麼畫在 Components/TodayPath.swift。
import Foundation

/// 這一站現在是哪一種
enum PathMark: Equatable, Sendable {
    /// 拔起來了
    case been
    /// 下一站（nextStopId 挑的那一站）
    case next
    /// 還沒到
    case ahead
}

/// 小路上的一站
struct PathStep: Identifiable, Equatable, Sendable {
    let stop: Stop
    let mark: PathMark
    /// 在小路上排第幾個，從 0 開始。只拿來決定彎左邊還是右邊，不寫在畫面上
    let at: Int

    var id: String { return stop.id }
}

/// 今天的站照清單的順序排成小路。時段過了、還沒標去過的（pastStops 那幾站）不排進來。不在旅途中是空的
func pathSteps(_ t: Trip, _ now: TripNow?) -> [PathStep] {
    guard let n = now else { return [] }
    let nextId: String? = nextStopId(t, n)
    var out: [PathStep] = []
    for x in dayStops(t, n.day) {
        let mark: PathMark
        if x.it.status == .pulled {
            mark = .been
        } else if slotPast(n, n.day, x.s.part) {
            continue
        } else {
            mark = x.it.id == nextId ? .next : .ahead
        }
        out.append(PathStep(stop: x.it, mark: mark, at: out.count))
    }
    return out
}
