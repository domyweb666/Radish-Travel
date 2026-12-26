// 沒有資料包的城市「換一個」：請 AI 找三個候選、挑一個換上去。規則和送出去的那句在 RadishCore/SwapAsk.swift，畫面在 Sheets/StopSwapAskPane.swift。
// 使用者按了才送。同意、句數、同一個代號重送都照聊天那一套（AppStore.swift 的 talk、talkSend）。
// 找到的候選留在記憶體：半頁關掉再開還看得到，不用再問一次。不進存檔、不進對話。
import Foundation
import Observation

/// 某一站的「換一個」現在怎樣
enum SwapAskStage: Equatable {
    case idle
    /// 第一次要送到這個地方：等他按同意。moved 是等他按的時候地方換了
    case consent(AIDest, moved: Bool)
    case waiting(since: Date)
    /// 沒收到回覆，或讀不懂。why 是白話原因，不知道就是 nil
    case failed(why: String?)
    /// AI 有回，但沒有能用的
    case empty
}

struct SwapAskRun: Equatable {
    var stage: SwapAskStage = .idle
    var ideas: [SwapIdea] = []
    /// 給過的名字，再找的時候請 AI 不要重複
    var seen: [String] = []
    /// 送出去、還沒收到回覆的那一句的代號。再送一次用同一個，後端不會多算
    var rid: String?
    /// 正在查地圖、要換上去的那一個
    var taking: String?
    /// 剛剛挑的那個換不上去，為什麼
    var note: String?
}

/// 每一站各一份，用這趟和那一站的代號記
@MainActor
@Observable
final class SwapDesk {
    static let shared: SwapDesk = SwapDesk()
    fileprivate(set) var runs: [String: SwapAskRun] = [:]

    private init() {}
}

extension AppStore {
    private func swapKey(_ tripId: String?, _ stopId: String) -> String {
        return (tripId ?? "") + "|" + stopId
    }

    /// 改這一站要不要放「換一個」：叫得到 AI、這趟它答得了、這一站能換
    func swapAskOn(_ trip: Trip, _ it: Stop) -> Bool {
        guard let dest = aiDest, swapAskable(trip, it) else { return false }
        return dest.kind != AIKind.server || serverServes(trip)
    }

    func swapRun(_ stopId: String) -> SwapAskRun {
        return SwapDesk.shared.runs[swapKey(s.trip?.id, stopId)] ?? SwapAskRun()
    }

    private func swapSet(_ key: String, _ change: (inout SwapAskRun) -> Void) {
        var run: SwapAskRun = SwapDesk.shared.runs[key] ?? SwapAskRun()
        change(&run)
        SwapDesk.shared.runs[key] = run
    }

    /// 按了「請 AI 找三個」。沒網路、句數用完不送（畫面看 talkHold 寫原因）；沒同意過先問
    func swapAsk(_ stopId: String) {
        guard let trip = s.trip, let x = findItem(trip, stopId), swapAskOn(trip, x.it), let dest = aiDest else { return }
        let key: String = swapKey(trip.id, stopId)
        let run: SwapAskRun = swapRun(stopId)
        if case .waiting = run.stage { return }
        if run.taking != nil { return }
        if talkHold != nil {
            Haptic.notify(.error)
            return
        }
        if !aiAllowed(s, dest) {
            swapSet(key) { (r: inout SwapAskRun) -> Void in r.stage = .consent(dest, moved: false) }
            return
        }
        swapSend(trip, x, dest, key)
    }

    /// 同意頁按「同意並送出」。shown 是畫面上寫的那個地方，等他按的時候換了就照新的再問
    func swapAgree(_ stopId: String, _ shown: AIDest) {
        let key: String = swapKey(s.trip?.id, stopId)
        switch consentStep(shown, aiDestNow()) {
        case .askAgain(let now):
            swapSet(key) { (r: inout SwapAskRun) -> Void in r.stage = .consent(now, moved: true) }
            Haptic.notify(.error)
        case .gone:
            swapSet(key) { (r: inout SwapAskRun) -> Void in r.stage = .idle }
        case .send(let dest):
            mutate { (d: inout AppState) -> Void in
                agreeAI(&d, dest)
            }
            swapSet(key) { (r: inout SwapAskRun) -> Void in r.stage = .idle }
            swapAsk(stopId)
        }
    }

    /// 同意頁按「先不要」，或沒按就關掉半頁：什麼都不送
    func swapDecline(_ stopId: String) {
        guard case .consent = swapRun(stopId).stage else { return }
        swapSet(swapKey(s.trip?.id, stopId)) { (r: inout SwapAskRun) -> Void in r.stage = .idle }
    }

    private func swapSend(_ trip: Trip, _ x: Found, _ dest: AIDest, _ key: String) {
        let stopId: String = x.it.id
        let old: SwapAskRun = SwapDesk.shared.runs[key] ?? SwapAskRun()
        let rid: String = old.rid ?? newRequestId()
        let seen: [String] = old.seen
        let settings: Settings = s.settings
        let sent: Trip = swapAskTrip(trip, stopId)
        let msg: String = swapAskText(x.it, seen: seen)
        var clock: ChatClock? = phase.map { (p: Phase) -> ChatClock in chatClock(p) }
        // 首爾的換一個，過了的時段裡還沒去的站也能換；跟 AI 講了現在幾點，它會說過了的不能動
        if slotPast(tripNow(clock), x.s.day, x.s.part) { clock = nil }
        let at: ChatClock? = clock
        swapSet(key) { (r: inout SwapAskRun) -> Void in
            r.stage = .waiting(since: Date())
            r.rid = rid
            r.note = nil
        }
        Task { @MainActor in
            do {
                // 不帶前面的對話：這一句自己就講完了
                let prompt: String = aiPrompt(msg, sent, settings, [], at, talkFocus(sent, nil, stopId))
                let raw: BrainOut
                do {
                    let ask: ServerAsk? = serverChatAsk(msg, sent, settings, [], at, ServerLook.stop(stopId), requestId: rid)
                    raw = try await askAI(prompt, dest, server: ask)
                } catch AskError.stale {
                    // 跟聊天一樣：代號用過了或內容對不上，換一個新的自動再送一次
                    let again: String = newRequestId()
                    self.swapSet(key) { (r: inout SwapAskRun) -> Void in r.rid = again }
                    let ask: ServerAsk? = serverChatAsk(msg, sent, settings, [], at, ServerLook.stop(stopId), requestId: again)
                    raw = try await askAI(prompt, dest, server: ask)
                }
                self.passNoted(trip.id, raw.left)
                self.countAISentence(trip.id)
                // 等的時候行程可能加了別站，照現在的對
                var now: Trip = sent
                if let t = self.s.trip, t.id == trip.id, findItem(t, stopId) != nil { now = t }
                let ideas: [SwapIdea] = swapIdeas(raw.ops, now, stopId, seen: seen)
                self.swapSet(key) { (r: inout SwapAskRun) -> Void in
                    r.rid = nil
                    r.stage = ideas.isEmpty ? SwapAskStage.empty : SwapAskStage.idle
                    // 再找一次沒找到，前面那幾個留著
                    if !ideas.isEmpty {
                        r.ideas = ideas
                        r.seen += ideas.map { (i: SwapIdea) -> String in i.place.n }
                    }
                }
            } catch {
                let used: Bool = (error as? AskError) == AskError.quota
                if used { self.passUsedUp(trip.id) }
                let why: String? = self.swapFailWhy(error, dest)
                self.swapSet(key) { (r: inout SwapAskRun) -> Void in
                    // 句數用完由 talkHold 講，買了通行證就不用再看到這次沒成
                    r.stage = used ? SwapAskStage.idle : SwapAskStage.failed(why: why)
                }
                Haptic.notify(.error)
            }
        }
    }

    /// 沒回好的白話原因，跟路線那一頁（MapSheet 的 failWhy）同一套
    private func swapFailWhy(_ error: Error, _ dest: AIDest) -> String? {
        let bridge: Bool = dest.kind == AIKind.bridge
        if let e = error as? AskError { return talkFailWhy(talkFailCode(e), bridge: bridge) }
        if let e = error as? URLError {
            let late: Bool = e.code == URLError.Code.timedOut && !bridge
            return talkFailWhy(late ? TalkFail.busy : TalkFail.net, bridge: bridge)
        }
        return nil
    }

    /// 點了一個：先查地圖（跟聊天的 replace 同一套，查不到的不換），再換上去，一步可以復原。換成了回 true
    func swapTake(_ stopId: String, _ idea: SwapIdea) async -> Bool {
        guard let trip = s.trip, findItem(trip, stopId) != nil, swapRun(stopId).taking == nil else { return false }
        let key: String = swapKey(trip.id, stopId)
        swapSet(key) { (r: inout SwapAskRun) -> Void in
            r.taking = idea.id
            r.note = nil
        }
        let one: BrainOut = BrainOut(reply: "", ops: [swapIdeaOp(idea, stopId)])
        let out: BrainOut = await vetPlaces(one, city: trip.cityNow)
        swapSet(key) { (r: inout SwapAskRun) -> Void in r.taking = nil }
        // 查的時候換到別趟了：不換
        guard s.trip?.id == trip.id else { return false }
        // 候選留了一陣子，這個地方可能已經從別的地方排進來了：不排兩次
        let twice: Bool = s.trip.map { (t: Trip) -> Bool in swapHas(t, idea) } ?? false
        // 先試一次，換得成才留復原
        var probe: AppState = s
        guard !twice, !out.ops.isEmpty, swapTakeIdea(&probe, stopId, out.ops) != nil else {
            var why: String = out.reply.isEmpty ? "「\(idea.place.n)」換不上去，挑別的。" : out.reply
            if twice { why = "「\(idea.place.n)」已經在行程裡了，挑別的。" }
            let note: String = why
            swapSet(key) { (r: inout SwapAskRun) -> Void in
                r.ideas.removeAll { (i: SwapIdea) -> Bool in i.id == idea.id }
                r.note = note
            }
            Haptic.notify(.error)
            return false
        }
        let ops: [Any] = out.ops
        act(undoable: true) { (d: inout AppState) -> String? in
            return swapTakeIdea(&d, stopId, ops)
        }
        return true
    }
}
