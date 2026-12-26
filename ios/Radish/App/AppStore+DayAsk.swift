// 「重排這一天」請 AI 換個排法，每個城市同一套。送和等的那一段四種共用，在 AppStore+AskOnce.swift；
// 規則和送出去的那句在 RadishCore/DayAsk.swift，畫面在 Components/ReplanDayRow.swift。
import Foundation
import Observation

/// 排好、還沒按確定的那一版，用 dayKey 記。留在記憶體：半頁滑掉再開還看得到，不用再問一次
@MainActor
@Observable
final class DayAskDesk {
    static let shared: DayAskDesk = DayAskDesk()
    fileprivate(set) var ready: [String: ReplanReady] = [:]

    private init() {}
}

extension AppStore {
    func dayKey(_ day: Int) -> String {
        return askKey("day|\(day)")
    }

    /// 旅途中的現在；出發前、回來後是 nil
    var dayNow: TripNow? {
        return tripNow(askClock())
    }

    func dayReady(_ day: Int) -> ReplanReady? {
        return DayAskDesk.shared.ready[dayKey(day)]
    }

    func dayDrop(_ day: Int) {
        DayAskDesk.shared.ready[dayKey(day)] = nil
    }

    /// 打開之前：排好放著的那一版，行程改過就不能用了
    func dayTidy(_ day: Int) {
        guard let ready = dayReady(day), !replanStill(s, ready, dayNow) else { return }
        dayDrop(day)
    }

    private func dayAskNow(_ trip: Trip, _ day: Int, _ at: TripNow?) -> DayAsk {
        return dayAskOf(trip, day, s.checks, at, tripOwnSettings(s))
    }

    /// 按「重排這一天」要不要開請 AI 的那張。叫不到 AI、這天一個位子都沒有就不開，手機直接排；
    /// 句數用完的照開，那張有通行證和用手機排
    func dayAsksAI(_ day: Int) -> Bool {
        guard let trip = s.trip else { return false }
        if dayReady(day) != nil { return true }
        if case .waiting = askRun(dayKey(day)).stage { return true }
        let off: AskOff? = askOff(trip)
        if off != nil && off != .quota { return false }
        return dayAskNow(trip, day, dayNow).total > 0
    }

    /// 按了「請 AI 重排這一天」
    func dayAsk(_ day: Int) {
        guard let trip = s.trip else { return }
        let key: String = dayKey(day)
        let clock: ChatClock? = askClock()
        let at: TripNow? = tripNow(clock)
        let ask: DayAsk = dayAskNow(trip, day, at)
        if ask.total == 0 { return }
        let codes: AskCodes = AskCodes(dayAskTrip(trip, ask))
        let job: AskJob = AskJob(
            key: key, before: trip, sent: codes.trip, msg: dayAskText(ask, codes), look: ServerLook.day(day),
            clock: clock)
        askOnce(job) { (raw: BrainOut, same: Bool) -> AskDone in
            // 照現在這一份排，不照送出去的：句數剛剛加了一，用舊的換上去會把它退回來
            guard same, let now = self.s.trip else { return .changed }
            guard let plan = dayAskBuild(codes.back(raw.ops), now, ask, tripOwnSettings(self.s)) else { return .empty }
            DayAskDesk.shared.ready[key] = ReplanReady(
                before: now, checks: self.s.checks, at: at, next: plan.next, gone: plan.gone,
                said: dayAskSaid(day, plan), fresh: plan.fresh, moved: plan.moved, cut: plan.cut)
            return .good
        }
    }
}
