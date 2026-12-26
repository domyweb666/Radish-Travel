// 「下雨，換成室內的」請 AI 換。送和等的那一段四種共用，在 AppStore+AskOnce.swift；先查地圖在 AppStore+AskVet.swift；
// 規則和送出去的那句在 RadishCore/RainAsk.swift，畫面在 Components/RainRow.swift。
import Foundation
import Observation

/// 找到的留在記憶體：關掉再開還看得到，不用再問一次。鑰匙是 rainKey
@MainActor
@Observable
final class RainDesk {
    static let shared: RainDesk = RainDesk()
    fileprivate(set) var picks: [String: [RainAskPick]] = [:]
    /// AI 說都在室內的那幾站。站變了就不算
    fileprivate(set) var indoor: [String: [String]] = [:]

    private init() {}
}

extension AppStore {
    func rainKey(_ day: Int) -> String {
        return askKey("rain|\(day)")
    }

    /// 旅途中的現在；出發前、回來後是 nil
    var rainNow: TripNow? {
        return tripNow(askClock())
    }

    private func rainIds(_ day: Int) -> [String] {
        return rainAskable(s, day, rainNow).map { (x: Found) -> String in x.it.id }
    }

    /// 找到、現在還能換的
    func rainPicks(_ day: Int) -> [RainAskPick] {
        return rainAskLeft(RainDesk.shared.picks[rainKey(day)] ?? [], s, day, rainNow)
    }

    /// 上一次 AI 說這幾站都在室內，之後站沒變過
    func rainAllIndoor(_ day: Int) -> Bool {
        guard let ids = RainDesk.shared.indoor[rainKey(day)] else { return false }
        return !ids.isEmpty && ids == rainIds(day)
    }

    /// 按了「請 AI 換成室內的」
    func rainAsk(_ day: Int) {
        let ids: [String] = rainIds(day)
        guard let trip = s.trip, let sent = rainAskTrip(s, day), !ids.isEmpty else { return }
        let key: String = rainKey(day)
        let seen: [String] = askRun(key).seen
        let codes: AskCodes = AskCodes(sent)
        let checks: [String: Bool] = s.checks
        let at: TripNow? = rainNow
        let job: AskJob = AskJob(
            key: key, before: trip, sent: codes.trip, msg: rainAskText(trip, day, ids, codes, seen: seen),
            look: ServerLook.day(day), clock: askClock())
        askOnce(job) { (raw: BrainOut, same: Bool) -> AskDone in
            if !same { return .changed }
            RainDesk.shared.indoor[key] = nil
            if raw.ops.isEmpty {
                RainDesk.shared.picks[key] = nil
                RainDesk.shared.indoor[key] = ids
                return .good
            }
            let ops: [Any] = rainAskOps(codes.back(raw.ops), ids)
            if ops.isEmpty { return .empty }
            return self.askVetThen(key, ops, city: trip.cityNow) { (list: [AskVetOp]) -> AskDone in
                // 查地圖的時候也可能改過行程
                if !askStill(self.s, trip, checks, at, self.rainNow) { return .changed }
                let picks: [RainAskPick] = rainAskPicks(list, self.s, day, ids, seen: seen)
                // 再找一次沒找到，前面那幾個留著
                if picks.isEmpty {
                    self.askSet(key) { (r: inout AskRun) -> Void in r.lost = askAllMissing(list) }
                    return .empty
                }
                RainDesk.shared.picks[key] = picks
                self.askSet(key) { (r: inout AskRun) -> Void in
                    r.seen += picks.map { (p: RainAskPick) -> String in p.idea.place.n }
                }
                return .good
            }
        }
    }

    /// 按了「換成這些」：照列的換上去，一步可以復原。先在複本上試，換不成就只講，不多一步復原
    func rainTake(_ day: Int, _ picks: [RainAskPick]) {
        let at: TripNow? = rainNow
        var probe: AppState = s
        guard applyRainAsk(&probe, day, picks, at) != nil else {
            say(ASK_CHANGED)
            return
        }
        act(undoable: true) { (d: inout AppState) -> String? in
            return applyRainAsk(&d, day, picks, at)
        }
        let key: String = rainKey(day)
        RainDesk.shared.picks[key] = nil
        askSet(key) { (r: inout AskRun) -> Void in r = AskRun() }
    }
}
