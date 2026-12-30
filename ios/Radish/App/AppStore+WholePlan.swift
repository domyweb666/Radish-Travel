// 請 AI 把整趟排好、重排（.vibe/排整趟規格.md 第 2、6、7、8、9 節）。
// 叫得到 AI（連電腦的 CLI、自己填的金鑰、後端，任一條）才走這裡；叫不到的用手機規則排（wholeByPhone、StartTrip.swift 的 go）。
// 流程：wholeStart → 沒網路就講、沒同意過先問 → 送出去等（等待畫面）→ readWholePlan → buildWholeTrip
//   → 排好：一個可以復原的 act 換上去，再背景一站一站查地圖（vetTrip），查完一站改一站，不進復原紀錄
//   → 鎖住的站被動到：再叫一次，第二次還是就算沒排成
//   → 沒排成：行程不動，畫面講「這次沒排成。再試一次」，不自動重試
// 走後端時，等到一半離開 app 或斷線：用同一個代號接著問（Server.swift 的 waitServerPlan），後端說還在做就等。
//   等太久、一直連不上，才停下來講，再按一次還是接著同一次。
// 走蘿蔔旅行後端的人送 /v1/plan（整理好的欄位，提示詞在後端組），次數由後端管：
//   後端說沒有次數了（plan_quota）→ 行程不動、不留沒排成那一頁，打開付費頁（openPass）。
//   自己填金鑰、連電腦的照舊送提示詞，不管次數。
// 規則（提示詞、欄位、解析、檢查、對地圖）都在 RadishCore，這裡只管什麼時候叫、結果放哪。
import Foundation
import SwiftUI
import UIKit

/// 沒排成是哪一種
enum WholeFailWhy: Equatable {
    /// 按下去的時候沒有網路，沒有送
    case offline
    /// 送了，沒排成（沒回、讀不懂、一站都沒有、鎖住的站被動到兩次）
    case failed
    /// 後端說上一次還在做，等太久了
    case still
    /// 斷線，一直連不回去，不知道排好了沒
    case lost
}

/// 請 AI 排整趟現在怎樣
enum WholeStage: Equatable {
    case idle
    /// 第一次要送到這個地方：等他按同意。note 是重排附的那一句
    case consent(dest: AIDest, note: String)
    /// 送出去了，等 AI。since 是開始等的時間（等了幾秒從它算）；redo 是重排；onTrip 是旅途中（只排還沒過的時段）
    case waiting(since: Date, redo: Bool, onTrip: Bool)
    /// 沒排成，行程沒動。note 留著，再試一次用
    case failed(WholeFailWhy, note: String)
}

extension AppStore {
    /// 這支手機現在叫不叫得到 AI 排整趟。叫不到的時候開一趟、重排整個照舊
    var wholeOn: Bool {
        return aiDest != nil
    }

    /// 這一趟還能不算次數排整趟幾次（0 或 1），後端上次講的，存在手機裡、沒網路也看得到。
    /// nil：不是走後端的（自己填金鑰、連電腦，不限次數），或這一趟還沒問過後端
    var wholePlanLeft: Int? {
        if !passOn { return nil }
        return passPlanLeft(PassStore.shared.book, s.trip?.id)
    }

    /// 這一趟還能重排幾次，沒有通行證是 0。nil 跟上面一樣
    var wholeRedoLeft: Int? {
        if !passOn { return nil }
        return passRedoLeft(PassStore.shared.book, s.trip?.id)
    }

    /// 走後端、而且手機已經知道這一趟排整趟和重排都沒有次數了：不用送，直接開付費頁。
    /// 上一次送出去還不知道結果的（斷線、app 被關掉）不擋：再送同一個代號後端不會多算
    private func wholeOutOfQuota(_ dest: AIDest) -> Bool {
        guard dest.kind == AIKind.server, let id = s.trip?.id else { return false }
        if serverPlanKeptLive(wholeKeptLoad(), tripId: id, at: Date().timeIntervalSince1970) { return false }
        // 免費那一次在別趟用掉了、這趟又沒有通行證：這一趟還沒問過後端也知道會被擋
        return passPlanBlocked(PassStore.shared.book, id) || passFreeGone(PassStore.shared.book, id)
    }

    /// 開一趟那幾頁用：走後端，這支手機免費排整趟那一次用過了。新開的一趟還沒有通行證，按「幫我排」只會開付費頁，
    /// 所以字和按鈕要先講清楚。自己填金鑰、連電腦的不算次數，是 false；後端還沒講過的也是 false
    var wholeFreeGone: Bool {
        if !passOn { return false }
        return passFreeGone(PassStore.shared.book, nil)
    }

    /// 按「請 AI 重排」會被次數擋下來：畫面不問這次想改什麼，直接開付費頁
    var wholeRedoBlocked: Bool {
        guard let dest = aiDest else { return false }
        return wholeOutOfQuota(dest)
    }

    /// 等待、等同意、沒排成（不含沒網路那一句）的整頁要不要蓋上來
    var wholeCovering: Bool {
        switch wholeStage {
        case .idle: return false
        case .consent, .waiting: return true
        case .failed(let why, note: _): return why != WholeFailWhy.offline
        }
    }

    /// 按鈕下面要不要寫沒有網路那一句
    var wholeOffline: Bool {
        if case .failed(let why, note: _) = wholeStage { return why == WholeFailWhy.offline }
        return false
    }

    /// 現在這趟能不能按「幫我排」：叫得到 AI、還沒有站、還沒回來
    var wholeCanStart: Bool {
        guard wholeOn, let trip = s.trip else { return false }
        return wholeStartable(trip, phase)
    }

    /// 現在這趟能不能請 AI 重排：叫得到 AI、已經有站、還沒回來
    var wholeCanRedo: Bool {
        guard wholeOn, let trip = s.trip, phase != Phase.done else { return false }
        return !allItems(trip).isEmpty
    }

    /// 沒網路、沒排成的時候，能不能先用手機排一版：這趟還是空的、城市有整理好的資料。
    /// 旅途第 2 天起不給：手機是整趟一起排的，會排到已經過去的那幾天
    var wholeCanPhone: Bool {
        guard let trip = s.trip, trip.hasPack, wholeStartable(trip, phase) else { return false }
        if case .trip(let day)? = phase { return day <= 1 }
        return true
    }

    /// 「先用手機排一版」：不問 AI，照手機的規則排，一步可以復原。想要的那句留在這趟上，不自動送
    func wholeByPhone() {
        guard wholeCanPhone else { return }
        wholeStop()
        vetStop()
        Haptic.notify(.success)
        act(undoable: true) { (d: inout AppState) -> String? in
            guard let said = phonePlan(&d) else { return nil }
            return PHONE_PLAN_SAID + said
        }
    }

    /// 重排這趟，按的地方沒有位置寫沒網路那一句（平常的我改過了、這趟的設定）：用提示條講
    func wholeRedoFromBar() {
        wholeStart()
        if wholeOffline {
            wholeStop()
            say(WHOLE_OFFLINE_TEXT)
        }
    }

    /// 按「幫我排」、按重排、聊天說了那句：這趟交給 AI 排。空的是排整趟，有站是重排。note 是附的那一句。
    /// 沒網路：不送，講那一句。沒同意過送去這個地方：先問
    func wholeStart(note: String = "") {
        guard s.trip != nil, wholeTask == nil, phase != Phase.done else { return }
        guard let dest = aiDest else { return }
        if !NetWatch.shared.online {
            wholeStage = .failed(.offline, note: note)
            Haptic.notify(.error)
            return
        }
        if wholeOutOfQuota(dest) {
            openPass(for: s.trip?.id)
            return
        }
        if !aiAllowed(s, dest) {
            wholeStage = .consent(dest: dest, note: note)
            return
        }
        wholeRun(dest, note)
    }

    /// 同意頁按「同意並送出」。shown 是畫面上寫的那個地方：等他按的時候地方換了就照新的再問一次
    func wholeAgree(_ shown: AIDest) {
        guard case .consent(dest: _, note: let note) = wholeStage else { return }
        switch consentStep(shown, aiDestNow()) {
        case .askAgain(let now):
            wholeStage = .consent(dest: now, note: note)
            Haptic.notify(.error)
        case .gone:
            wholeStage = .idle
            say("現在沒接 AI，這趟沒有送出去。")
        case .send(let dest):
            mutate { (d: inout AppState) -> Void in
                agreeAI(&d, dest)
            }
            wholeStage = .idle
            wholeStart(note: note)
        }
    }

    /// 等待畫面按「先不排」、同意頁按「先不要」、沒排成按「先不排」：取消那次呼叫，退回去。行程不動
    func wholeStop() {
        wholeSeq += 1
        wholeTask?.cancel()
        wholeTask = nil
        wholeAway.end()
        wholeStage = .idle
    }

    /// 沒排成那一頁按「再試一次」，或沒網路那一句旁邊再按一次
    func wholeRetry() {
        var note: String = ""
        if case .failed(_, note: let kept) = wholeStage { note = kept }
        wholeStage = .idle
        wholeStart(note: note)
    }

    /// 換了一趟、整包換掉：等的、查的都是原本那一趟的，全部不要
    func wholeDrop() {
        wholeSeq += 1
        wholeTask?.cancel()
        wholeTask = nil
        wholeAway.end()
        wholeStage = .idle
        vetStop()
    }

    /// 聊天裡說了「幫我排」「重排，這次不要那麼趕」：記進對話，再照按鈕那條路走
    /// 回 false：沒網路，沒有送也沒有記，字留在那一列
    func wholeFromTalk(_ msg: String, _ ask: WholeAsk, _ target: TalkTarget) -> Bool {
        guard s.trip != nil else { return false }
        let day: Int = talkDayOf(target)
        if !NetWatch.shared.online {
            say(WHOLE_OFFLINE_TEXT)
            Haptic.notify(.error)
            return false
        }
        // 已經知道沒有次數了：不記「整趟交給 AI 排」那一行，字留在那一列，直接開付費頁
        if let dest = aiDest, wholeOutOfQuota(dest) {
            openPass(for: s.trip?.id)
            return false
        }
        mutate { (d: inout AppState) -> Void in
            d.chat.append(ChatMsg(r: .me, t: msg, day: day))
            d.chat.append(ChatMsg(r: .sys, t: WHOLE_TALK_SAID))
        }
        wholeStart(note: ask.note)
        return true
    }

    /// 真的送出去。送的內容和收到之後的檢查用同一份「不能動的站」、同一個「現在」。
    /// 走後端的送 /v1/plan；自己填金鑰、連電腦的照舊送提示詞
    private func wholeRun(_ dest: AIDest, _ note: String) {
        guard let old = s.trip else { return }
        // 上一輪地圖還在查：它會改到站的位置，排到一半行程不能變
        vetStop()
        let base: Settings = s.settings
        let redo: Bool = !allItems(old).isEmpty
        // 每個城市自己加的站都留在原位（tripHeldAI）。比 tripHeld 多出來的那幾站是 soft：
        // AI 沒照做不重叫、不算沒排成，手機自己放回原位（buildWholeTrip）
        let held: Set<String> = tripHeldAI(old, s.checks)
        let soft: Set<String> = held.subtracting(tripHeld(old, s.checks))
        let clock: ChatClock? = phase.map { (p: Phase) -> ChatClock in chatClock(p) }
        let now: TripNow? = tripNow(clock)
        let on: String = today
        // 「下次再來」只有第一次排整趟才送，重排不送
        let basket: [String] = redo ? [] : wholeBasket(old)
        let viaServer: Bool = dest.kind == AIKind.server
        var prompt: String = ""
        var plan: ServerPlanAsk? = nil
        if viaServer {
            plan = wholeServerAsk(old, base, basket: basket, held: held, note: note, redo: redo, clock: clock)
        } else {
            prompt = wholePlanPrompt(old, base, basket: basket, held: held, note: note, redo: redo, now: now)
        }
        let text: String = prompt
        let first: ServerPlanAsk? = plan
        wholeSeq += 1
        let seq: Int = wholeSeq
        wholeStage = .waiting(since: Date(), redo: redo, onTrip: now != nil)
        // 切去別的 app 時系統多給一小段時間，快排好的就收得到
        wholeAway.begin()
        wholeTask = Task { @MainActor [weak self] in
            var built: WholeBuilt? = nil
            var blocked: ServerPlanQuota? = nil
            var why: WholeFailWhy = WholeFailWhy.failed
            var ask: ServerPlanAsk? = first
            var renewed: Bool = false
            var tries: Int = 0
            // 鎖住、去過的站被動到（.redo）再叫一次；第二次還是就算沒排成。其他的錯不重試。
            // 走後端時兩次用同一個代號、同一包，後端不會多算一次
            while tries < 2 {
                tries += 1
                var out: WholePlanOut? = nil
                var left: ServerLeft? = nil
                var stale: Bool = false
                do {
                    if viaServer {
                        // 後端排不了這趟（沒有代號）：sending 是 nil，out 留著 nil，下面當成沒排成
                        if let sending = ask {
                            let got: ServerPlanGot = try await waitServerPlan(sending, dest)
                            out = got.plan
                            left = got.left
                        }
                    } else {
                        let raw: String = try await askAIText(text, dest)
                        out = readWholePlan(raw)
                    }
                } catch let quota as ServerPlanQuota {
                    blocked = quota
                } catch AskError.stale {
                    stale = true
                } catch ServerPlanLate.still {
                    why = WholeFailWhy.still
                } catch ServerPlanLate.lost {
                    why = WholeFailWhy.lost
                } catch {
                    out = nil
                }
                guard let self, !Task.isCancelled, self.wholeSeq == seq else { return }
                if stale, !renewed, var again = ask {
                    // 後端說這個代號回滿了，或內容對不上：換一個新的再送一次（會再算一次），只換一次
                    renewed = true
                    again.requestId = newRequestId()
                    ask = again
                    wholeKeptSave(serverPlanKeep(nil, again, at: Date().timeIntervalSince1970))
                    tries -= 1
                    continue
                }
                // 後端排好了就算了一次：就算下面檢查沒過，剩幾次也照它講的記
                if let left { self.passNoted(old.id, left) }
                if blocked != nil { break }
                guard let got = out else { break }
                let result: WholeBuilt = buildWholeTrip(got, old, base, held: held, now: now, on: on, soft: soft)
                if case .redo = result, tries < 2 { continue }
                built = result
                break
            }
            guard let self, self.wholeSeq == seq else { return }
            self.wholeTask = nil
            wholeAway.end()
            if let quota = blocked {
                self.wholeBlocked(old.id, quota)
                return
            }
            self.wholeFinish(built, old: old, redo: redo, note: note, why: why)
        }
    }

    /// 開這一趟時記下的那幾筆（Trip.wants）現在還在下次再來的，站名送給 AI 先排
    private func wholeBasket(_ trip: Trip) -> [String] {
        let wants: [String] = trip.wants ?? []
        return s.seeds.filter { (x: Seed) -> Bool in wants.contains(x.id) }.map { (x: Seed) -> String in x.n }
    }

    /// 要送後端的那一次。上一次送出去還不知道結果、行程也沒動，就用同一個代號（後端不會多算）；不然用新的。
    /// 送之前先記下來：app 中途被關掉，下次再按還對得上
    private func wholeServerAsk(
        _ old: Trip, _ base: Settings, basket: [String], held: Set<String>, note: String, redo: Bool,
        clock: ChatClock?
    ) -> ServerPlanAsk? {
        let made: ServerPlanAsk? = serverPlanAsk(
            old, base, basket: basket, held: held, note: note, redo: redo, clock: clock, requestId: newRequestId())
        guard var ask = made else { return nil }
        let kept: ServerPlanKept = serverPlanKeep(wholeKeptLoad(), ask, at: Date().timeIntervalSince1970)
        ask.requestId = kept.requestId
        wholeKeptSave(kept)
        return ask
    }

    /// 後端說排整趟、重排沒有次數了：行程不動、不留沒排成那一頁，記下剩幾次，打開付費頁
    private func wholeBlocked(_ tripId: String?, _ quota: ServerPlanQuota) {
        wholeKeptSave(nil)
        if let id = tripId {
            PassStore.shared.note(id, passPlanAsLeft(PassStore.shared.book, id, quota.left))
        }
        wholeStage = .idle
        openPass(for: tripId)
    }

    /// AI 那份讀完、檢查完：排好就用一個可以復原的動作換上去（按復原回到排之前，新開的一趟就是回到空的），
    /// 其他都算沒排成，行程不動。why 是沒收到那一份的原因
    private func wholeFinish(_ built: WholeBuilt?, old: Trip, redo: Bool, note: String, why: WholeFailWhy) {
        var made: Trip? = nil
        if case .ok(let next, _)? = built { made = next }
        // 等的時候這趟不能變：變了的話排好的那一版是照舊的算的，換上去會蓋掉後來改的
        // 剛排好那張卡第一次出現會記 planMark，那不算改行程
        var same: Trip? = s.trip
        same?.planMark = old.planMark
        guard let next = made, same == old else {
            wholeStage = .failed(why, note: note)
            Haptic.notify(.error)
            sayAloud(wholeFailTitle(why) + "。" + wholeFailNote(why))
            return
        }
        // 這一次有結果了，代號不用再記
        wholeKeptSave(nil)
        act(undoable: true) { (d: inout AppState) -> String? in
            // 留著的站放不下的、訂好的勾都照整趟重排那一套收（ReplanDay.swift）
            let said: ReplanSaid = settleReplan(&d, old, next, byAI: true)
            d.settingsDirty = false
            // 送過「下次再來」的：排進去的從清單上拿掉。同一步，按復原會一起回來
            var wanted: String = ""
            if !redo, let wants = old.wants, var trip = d.trip {
                wanted = settleBasket(&d, &trip, wants)
                trip.wants = nil
                d.trip = trip
            }
            return wholeDoneText(next, redo: redo) + wanted + said.lost
        }
        wholeStage = .idle
        Haptic.notify(.success)
        vetStart()
    }

    /* ---------- 對地圖：背景一站一站查（規格第 7 節） ---------- */

    /// 這趟 AI 加的、還沒查過的站，一站一站拿去查。查完一站改一站，不進復原紀錄
    func vetStart() {
        vetStop()
        guard let trip = s.trip else { return }
        let stops: [Stop] = allItems(trip).map { (x: Found) -> Stop in x.it }
        let asks: [VetStop] = vetStops(stops)
        if asks.isEmpty { return }
        vetRun = vetRunStart(asks)
        let city: CityInfo = trip.cityNow
        let tripId: String? = trip.id
        vetTask = Task { @MainActor [weak self] in
            let done: VetRun = await vetTrip(asks, city: city) { (id: String, answer: VetAnswer) -> Void in
                guard let self, self.s.trip?.id == tripId, self.vetRun != nil else { return }
                self.vetRun?.put(id, answer)
                self.vetApply(id, answer)
            }
            guard let self, !Task.isCancelled, self.s.trip?.id == tripId, self.vetRun != nil else { return }
            // 沒網路停下來的那幾站是「還沒查」，照 vetTrip 回來的為準
            self.vetRun = done
            self.vetTask = nil
        }
    }

    /// 這一輪不查了，進度也清掉（復原、換趟、要重排）
    func vetStop() {
        vetTask?.cancel()
        vetTask = nil
        if vetRun != nil { vetRun = nil }
    }

    /// 查到一站：照結果改那一站（位置換成地圖上的、記查得到或查不到）。說不準的不動。
    /// 走 mutate、不留復原：這不是使用者做的動作，按復原要退的是「排整趟」那一步
    private func vetApply(_ id: String, _ answer: VetAnswer) {
        if answer == VetAnswer.unsure { return }
        mutate { (d: inout AppState) -> Void in
            guard var trip = d.trip else { return }
            for si in trip.slots.indices {
                for ii in trip.slots[si].items.indices where trip.slots[si].items[ii].id == id {
                    var stop: Stop = trip.slots[si].items[ii]
                    vetStopApply(&stop, answer)
                    trip.slots[si].items[ii] = stop
                }
            }
            d.trip = trip
        }
    }
}

/* ---------- 切去別的 app 時跟系統多要一小段時間 ---------- */

/// 等 AI 的時候跟系統要的背景時間（大約 30 秒，系統決定）。用完就還，app 照常被暫停，回來再接著問
@MainActor
private final class WholeAway {
    private var token: UIBackgroundTaskIdentifier = UIBackgroundTaskIdentifier.invalid

    func begin() {
        end()
        token = UIApplication.shared.beginBackgroundTask(withName: "whole-plan") { [weak self] in
            self?.end()
        }
    }

    func end() {
        if token == UIBackgroundTaskIdentifier.invalid { return }
        UIApplication.shared.endBackgroundTask(token)
        token = UIBackgroundTaskIdentifier.invalid
    }
}

@MainActor
private let wholeAway: WholeAway = WholeAway()

/* ---------- 送出去、還不知道結果的那一次（Server.swift 的 ServerPlanKept），存在手機裡 ---------- */

private let WHOLE_KEPT_KEY: String = "org.domyweb.radish.plan-kept"

private func wholeKeptLoad() -> ServerPlanKept? {
    guard let data = UserDefaults.standard.data(forKey: WHOLE_KEPT_KEY) else { return nil }
    return try? JSONDecoder().decode(ServerPlanKept.self, from: data)
}

/// nil 是清掉
private func wholeKeptSave(_ kept: ServerPlanKept?) {
    guard let kept = kept, let data = try? JSONEncoder().encode(kept) else {
        UserDefaults.standard.removeObject(forKey: WHOLE_KEPT_KEY)
        return
    }
    UserDefaults.standard.set(data, forKey: WHOLE_KEPT_KEY)
}

/// 聊天裡說了「幫我排」之後，對話裡記的那一行
let WHOLE_TALK_SAID: String = "整趟交給 AI 排。排好會直接換上去，不喜歡可以按復原。"
