// 「換一個」請 AI 找三個候選、挑一個換上去，每個城市同一套。送和等的那一段四種共用，在 AppStore+AskOnce.swift；
// 規則和送出去的那句在 RadishCore/SwapAsk.swift，畫面在 Sheets/StopSwapAskPane.swift。
import Foundation

extension AppStore {
    func swapKey(_ stopId: String) -> String {
        return askKey("swap|" + stopId)
    }

    /// 按了「請 AI 找三個」
    func swapAsk(_ stopId: String) {
        guard let trip = s.trip, let x = findItem(trip, stopId), swapAskable(trip, x.it) else { return }
        let key: String = swapKey(stopId)
        let seen: [String] = askRun(key).seen
        let sent: Trip = swapAskTrip(trip, stopId)
        var clock: ChatClock? = askClock()
        // 過了的時段裡還沒去的站也能換；跟 AI 講了現在幾點，它會說過了的不能動
        if slotPast(tripNow(clock), x.s.day, x.s.part) { clock = nil }
        let job: AskJob = AskJob(
            key: key, before: trip, sent: sent, msg: swapAskText(x.it, seen: seen, pack: trip.hasPack),
            look: ServerLook.stop(stopId), clock: clock)
        // 只是列出來給他挑，行程改過也能用：照現在的對，現在沒有這一站了才照送出去的
        askOnce(job) { (raw: BrainOut, _: Bool) -> AskDone in
            var now: Trip = sent
            if let t = self.s.trip, t.id == trip.id, findItem(t, stopId) != nil { now = t }
            let ideas: [SwapIdea] = swapIdeas(raw.ops, now, stopId, seen: seen, settings: self.s.settings)
            // 再找一次沒找到，前面那幾個留著
            if ideas.isEmpty { return .empty }
            self.askSet(key) { (r: inout AskRun) -> Void in
                r.ideas = ideas
                r.seen += ideas.map { (i: SwapIdea) -> String in i.place.n }
            }
            return .good
        }
    }

    /// 點了一個：查地圖、換上去。換成了回 true
    func swapTake(_ stopId: String, _ idea: SwapIdea) async -> Bool {
        guard let trip = s.trip, findItem(trip, stopId) != nil else { return false }
        return await askTake(swapKey(stopId), idea, op: askReplaceOp(idea, stopId), fail: "換不上去") {
            (d: inout AppState, ops: [Any]) -> String? in
            return swapTakeIdea(&d, stopId, ops)
        }
    }
}
