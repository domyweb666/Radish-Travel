// 請 AI 給幾個候選的那一次來回：換一站、重排一天、下雨、附近四種共用。
// 這裡管：叫不叫得到、第一次先問同意、送出去、換代號再送一次、記句數、沒回好的原因、挑了一個查地圖換上去。
// 每一種自己的訊息、回來的怎麼用，寫在各自的 AppStore+….swift（例：AppStore+SwapAsk.swift）；規則在 RadishCore/AskIdeas.swift，
// 等待、同意、按鈕那幾塊畫面在 Components/AskOnceViews.swift。
//
// 用法：
//   let key = askKey("day|2")                     這一件事的鑰匙，前面會自己加上這趟的代號
//   askOnce(AskJob(key: …, before: …, sent: …, msg: …, look: …, clock: …)) { raw, same in … return .good }
//   askRun(key)                                   畫面讀這個：現在在哪一步、找到哪幾個
// 使用者按了才送。找到的留在記憶體：半頁關掉再開還看得到，不用再問一次。不進存檔、不進對話。
import Foundation
import Observation

/// 這一次問 AI 現在怎樣
enum AskStage: Equatable {
    case idle
    /// 第一次要送到這個地方：等他按同意。moved 是等他按的時候地方換了
    case consent(AIDest, moved: Bool)
    case waiting(since: Date)
    /// 沒收到回覆，或讀不懂。why 是白話原因，不知道就是 nil
    case failed(why: String?)
    /// AI 有回，但沒有能用的
    case empty
    /// 等的時候行程改過了，回來的沒有用（ASK_CHANGED）
    case changed
}

/// 回來的那一份用得怎樣，由各自的 done 決定
enum AskDone {
    case good, empty, changed
}

/// 送出去的那一份。沒收到回覆、再按一次時，內容一樣就用同一個代號，後端才不會多算一句
struct AskSent: Equatable {
    var rid: String
    let msg: String
    let trip: Trip
    let settings: Settings
    let clock: ChatClock?
}

struct AskRun: Equatable {
    var stage: AskStage = .idle
    /// 找到的候選。列清單的（換一站、附近）用；重排一天、下雨的預覽放各自的地方，這裡留空
    var ideas: [SwapIdea] = []
    /// 給過的名字，再找的時候請 AI 不要重複
    var seen: [String] = []
    /// 這次沒有能列的，是因為 AI 找的在地圖上都查不到（askAllMissing）。stage 是 .empty 時才看
    var lost: Bool = false
    /// 正在查地圖、要排上去的那一個（SwapIdea.id）
    var taking: String?
    /// 剛剛挑的那個排不上去，為什麼
    var note: String?
    /// 只有這個檔會寫
    var sent: AskSent?
}

/// 每一件事各一份，用 askKey 的鑰匙記
@MainActor
@Observable
final class AskDesk {
    static let shared: AskDesk = AskDesk()
    fileprivate(set) var runs: [String: AskRun] = [:]

    private init() {}
}

/// 要送出去的一句
struct AskJob {
    /// askKey 給的
    let key: String
    /// 按下去那一刻的行程。句數記在這一趟，回來時也拿它比有沒有改過
    let before: Trip
    /// 送給 AI 看的那一份（可以跟 before 不一樣，例：把不能動的站標成鎖住）
    let sent: Trip
    /// 那一句，最多 ASK_MSG_MAX 個字
    let msg: String
    /// 在看哪一天、哪一站。假的 AI（UITestScenes+AskOnce.swift）也靠這個知道是第幾天
    let look: ServerLook
    /// 按下去那一刻的現在，用 askClock() 拿。nil 是不跟 AI 講現在幾點
    let clock: ChatClock?
}

extension AppStore {
    /* ---------- 狀態 ---------- */

    /// 這一件事的鑰匙。what 自己取，不要跟別種撞到（例："swap|p3"、"day|2"、"rain|2"、"near|2"）
    func askKey(_ what: String) -> String {
        return (s.trip?.id ?? "") + "|" + what
    }

    func askRun(_ key: String) -> AskRun {
        return AskDesk.shared.runs[key] ?? AskRun()
    }

    /// 改那一份狀態。畫面不要自己改，由各自的 AppStore+….swift 改
    func askSet(_ key: String, _ change: (inout AskRun) -> Void) {
        var run: AskRun = AskDesk.shared.runs[key] ?? AskRun()
        change(&run)
        AskDesk.shared.runs[key] = run
    }

    /// 現在叫不到 AI 的原因。nil 是叫得到（同不同意過不算，那個按了才問）。
    /// 有值的時候：首爾退回手機規則，別的城市講原因（askOffText）
    func askOff(_ trip: Trip) -> AskOff? {
        guard let dest = aiDest else { return .noAI }
        if dest.kind == AIKind.server && !serverServes(trip) { return .notServed }
        switch talkHold {
        case .offline?: return .offline
        case .quota?: return .quota
        case .noAI?: return .noAI
        case nil: return nil
        }
    }

    /// 按下去那一刻的現在。還沒出發、回來了也有，沒有這趟才是 nil
    func askClock() -> ChatClock? {
        return phase.map { (p: Phase) -> ChatClock in chatClock(p) }
    }

    /* ---------- 送 ---------- */

    /// 送一句。叫不到 AI 不送、震一下（畫面自己看 askOff 寫原因）；正在等、正在查地圖不重送；
    /// 沒同意過的先停在 .consent，畫面放 AskConsentBlock，同意了由 askAgree 接著送。
    /// AI 有回就記一句，再叫 done：第一個是 AI 回的（ops 還沒整理），第二個是送出去到現在行程、訂好的勾、現在的時段都沒變。
    /// done 把結果收好（askSet 或自己的地方），回 .good、.empty（一個能用的都沒有）、.changed（行程變了，不用這一份）
    func askOnce(_ job: AskJob, done: @escaping @MainActor (BrainOut, Bool) -> AskDone) {
        guard let dest = aiDest else { return }
        let key: String = job.key
        let run: AskRun = askRun(key)
        if case .waiting = run.stage { return }
        if run.taking != nil { return }
        if askOff(job.before) != nil {
            Haptic.notify(.error)
            return
        }
        if !aiAllowed(s, dest) {
            askSet(key) { (r: inout AskRun) -> Void in r.stage = .consent(dest, moved: false) }
            return
        }
        // 牌的名字 AI 用不到。先拿掉，改了名字才不會被當成另一句
        let settings: Settings = withoutCardName(s.settings)
        let checks: [String: Bool] = s.checks
        let visited: [String: Int] = visitedOf(s.baskets)
        // 上一次沒收到回覆、內容又一樣：代號和那時候的「現在」都用原本的，後端才認得是同一句
        var made: AskSent = AskSent(
            rid: newRequestId(), msg: job.msg, trip: job.sent, settings: settings, clock: job.clock)
        if let old = run.sent, old.msg == made.msg, old.settings == settings, askSameTrip(old.trip, job.sent),
            (old.clock == nil) == (job.clock == nil), tripNow(old.clock)?.day == tripNow(job.clock)?.day,
            tripNow(old.clock)?.part == tripNow(job.clock)?.part
        {
            made = old
        }
        let sent: AskSent = made
        let at: TripNow? = tripNow(askClock())
        askSet(key) { (r: inout AskRun) -> Void in
            r.stage = .waiting(since: Date())
            r.sent = sent
            r.note = nil
            r.lost = false
        }
        Task { @MainActor in
            do {
                // 不帶前面的對話：這一句自己就講完了
                let prompt: String = aiPrompt(
                    sent.msg, sent.trip, settings, [], sent.clock, askFocus(sent.trip, job.look), visited: visited)
                let raw: BrainOut
                do {
                    let ask: ServerAsk? = serverChatAsk(
                        sent.msg, sent.trip, settings, [], sent.clock, job.look, visited: visited, requestId: sent.rid)
                    raw = try await askAI(prompt, dest, server: ask)
                } catch AskError.stale {
                    // 跟聊天一樣：代號用過了或內容對不上，換一個新的自動再送一次
                    let again: String = newRequestId()
                    self.askSet(key) { (r: inout AskRun) -> Void in r.sent?.rid = again }
                    let ask: ServerAsk? = serverChatAsk(
                        sent.msg, sent.trip, settings, [], sent.clock, job.look, visited: visited, requestId: again)
                    raw = try await askAI(prompt, dest, server: ask)
                }
                self.passNoted(job.before.id, raw.left)
                self.countAISentence(job.before.id)
                let same: Bool = askStill(self.s, job.before, checks, at, tripNow(self.askClock()))
                let got: AskDone = done(raw, same)
                self.askSet(key) { (r: inout AskRun) -> Void in
                    r.sent = nil
                    switch got {
                    case .good: r.stage = .idle
                    case .empty: r.stage = .empty
                    case .changed: r.stage = .changed
                    }
                }
            } catch {
                let used: Bool = (error as? AskError) == AskError.quota
                if used { self.passUsedUp(job.before.id) }
                let why: String? = askFailWhy(error, dest)
                self.askSet(key) { (r: inout AskRun) -> Void in
                    // 句數用完由 askOff 講，買了通行證就不用再看到這次沒成
                    r.stage = used ? AskStage.idle : AskStage.failed(why: why)
                }
                Haptic.notify(.error)
            }
        }
    }

    /// 同意頁按「同意並送出」。shown 是畫面上寫的那個地方，等他按的時候換了就照新的再問。
    /// again 是再叫一次原本那個動作（例：{ store.swapAsk(id) }），照現在的行程重新組那一句
    func askAgree(_ key: String, _ shown: AIDest, again: () -> Void) {
        switch consentStep(shown, aiDestNow()) {
        case .askAgain(let now):
            askSet(key) { (r: inout AskRun) -> Void in r.stage = .consent(now, moved: true) }
            Haptic.notify(.error)
        case .gone:
            askSet(key) { (r: inout AskRun) -> Void in r.stage = .idle }
        case .send(let dest):
            mutate { (d: inout AppState) -> Void in
                agreeAI(&d, dest)
            }
            askSet(key) { (r: inout AskRun) -> Void in r.stage = .idle }
            again()
        }
    }

    /// 同意頁按「先不要」，或沒按就關掉半頁：什麼都不送。不在同意頁就不動
    func askDecline(_ key: String) {
        guard case .consent = askRun(key).stage else { return }
        askSet(key) { (r: inout AskRun) -> Void in r.stage = .idle }
    }

    /* ---------- 挑了一個 ---------- */

    /// 點了清單裡的一個：先查地圖（跟聊天同一套，查不到的不排；資料包的不用查），再排上去，一步可以復原。排上去了回 true。
    /// op 是那一步（askReplaceOp、askAddOp）；apply 把查過的那一步套上去，回提示條那一句，沒成回 nil。
    /// fail 是沒成時接在名字後面的字（例："換不上去"）。沒成的會從清單拿掉，原因寫在 AskRun.note
    func askTake(
        _ key: String, _ idea: SwapIdea, op: [String: Any], fail: String,
        apply: @escaping (inout AppState, [Any]) -> String?
    ) async -> Bool {
        guard let trip = s.trip, askRun(key).taking == nil else { return false }
        askSet(key) { (r: inout AskRun) -> Void in
            r.taking = idea.id
            r.note = nil
        }
        let out: BrainOut = await vetPlaces(BrainOut(reply: "", ops: [op]), city: trip.cityNow)
        askSet(key) { (r: inout AskRun) -> Void in r.taking = nil }
        // 查的時候換到別趟了：不排
        guard let now = s.trip, now.id == trip.id else { return false }
        // 候選留了一陣子，這個地方可能已經從別的地方排進來了：不排兩次
        let twice: Bool = askHas(now, idea)
        // 先試一次，排得成才留復原
        var probe: AppState = s
        let ops: [Any] = out.ops
        guard !twice, !ops.isEmpty, apply(&probe, ops) != nil else {
            var why: String = out.reply.isEmpty ? "「\(idea.place.n)」\(fail)，挑別的。" : out.reply
            if twice { why = "「\(idea.place.n)」已經在行程裡了，挑別的。" }
            let note: String = why
            askSet(key) { (r: inout AskRun) -> Void in
                r.ideas.removeAll { (i: SwapIdea) -> Bool in i.id == idea.id }
                r.note = note
            }
            Haptic.notify(.error)
            return false
        }
        act(undoable: true) { (d: inout AppState) -> String? in
            return apply(&d, ops)
        }
        return true
    }
}

/// 提示詞裡「使用者現在在看哪裡」那一句，跟送後端的 look 講同一件事
private func askFocus(_ t: Trip, _ look: ServerLook) -> String {
    switch look {
    case .day(let day): return talkFocus(t, day, nil)
    case .stop(let id): return talkFocus(t, nil, id)
    case .whole: return WISH_FOCUS
    }
}

/// 沒回好的白話原因，跟路線那一頁（MapSheet 的 failWhy）同一套
private func askFailWhy(_ error: Error, _ dest: AIDest) -> String? {
    let bridge: Bool = dest.kind == AIKind.bridge
    if let e = error as? AskError { return talkFailWhy(talkFailCode(e), bridge: bridge) }
    if let e = error as? URLError {
        let late: Bool = e.code == URLError.Code.timedOut && !bridge
        return talkFailWhy(late ? TalkFail.busy : TalkFail.net, bridge: bridge)
    }
    return nil
}
