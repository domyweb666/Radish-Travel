// 「附近還有什麼」請 AI 找三個、挑一個排進這一天，每個城市同一套。送和等的那一段在 AppStore+AskOnce.swift，
// 先查地圖在 AppStore+AskVet.swift；規則和送出去的那句在 RadishCore/NearbyAsk.swift，畫面在 Sheets/NearbySheet.swift。
import Foundation

extension AppStore {
    /// 起點換了（拔了一站、換成別站）就是另一件事：之前找到的是從別的地方算的
    func nearbyKey(_ trip: Trip?, _ day: Int) -> String {
        guard let trip else { return askKey("near|\(day)") }
        return askKey("near|\(day)|" + (nearbyOrigin(trip, s.settings, day, dayNow).stopId ?? "home"))
    }

    /// 按了「請 AI 找三個」。這天一個能排的時段都沒有就不送，免得白用一句
    func nearbyAsk(_ day: Int) {
        guard let trip = s.trip else { return }
        let clock: ChatClock? = askClock()
        let origin: NearbyOrigin = nearbyOrigin(trip, s.settings, day, tripNow(clock))
        guard let part = nearbyPart(trip, day, origin, tripNow(clock)) else { return }
        let key: String = nearbyKey(trip, day)
        let seen: [String] = askRun(key).seen
        let codes: AskCodes = AskCodes(trip)
        let job: AskJob = AskJob(
            key: key, before: trip, sent: codes.trip,
            msg: nearbyAskText(trip, s.settings, day, part, codes, seen: seen, now: tripNow(clock)),
            look: ServerLook.day(day), clock: clock)
        askOnce(job) { (raw: BrainOut, _: Bool) -> AskDone in
            if raw.ops.isEmpty { return .empty }
            return self.askVetThen(key, codes.back(raw.ops), city: trip.cityNow) { (list: [AskVetOp]) -> AskDone in
                // 只是列出來給他挑，行程改過也能用：照現在的對。起點那一站不在了才照送出去的
                var now: Trip = trip
                if let t = self.s.trip, t.id == trip.id, self.nearbyKey(t, day) == key { now = t }
                let ideas: [SwapIdea] = nearbyIdeas(
                    list, now, self.s.settings, day, tripNow(self.askClock()), seen: seen)
                // 再找一次沒找到，前面那幾個留著
                if ideas.isEmpty {
                    self.askSet(key) { (r: inout AskRun) -> Void in r.lost = askAllMissing(list) }
                    return .empty
                }
                self.askSet(key) { (r: inout AskRun) -> Void in
                    r.ideas = ideas
                    r.seen += ideas.map { (i: SwapIdea) -> String in i.place.n }
                }
                return .good
            }
        }
    }

    /// 挑了一個和時段：查地圖、排進去。排好了回 true
    func nearbyTake(_ day: Int, _ idea: SwapIdea, _ part: Part) async -> Bool {
        guard let trip = s.trip else { return false }
        let origin: NearbyOrigin = nearbyOrigin(trip, s.settings, day, dayNow)
        let after: String? = origin.part == part ? origin.stopId : nil
        return await askTake(nearbyKey(trip, day), idea, op: askAddOp(idea, day, part), fail: "排不進去") {
            (d: inout AppState, ops: [Any]) -> String? in
            return nearbyTakeIdea(&d, day, part, after, ops)
        }
    }

    /// 挑了一個、要換掉下一站（2026-12-30）：查地圖、換上去，原本那站是他自己放的就收進下次再來。換成了回 true
    func nearbySwapTake(_ day: Int, _ idea: SwapIdea, _ stopId: String) async -> Bool {
        guard let trip = s.trip, findItem(trip, stopId) != nil else { return false }
        return await askTake(nearbyKey(trip, day), idea, op: askReplaceOp(idea, stopId), fail: "換不上去") {
            (d: inout AppState, ops: [Any]) -> String? in
            return nearbySwapIdea(&d, stopId, ops)
        }
    }
}
