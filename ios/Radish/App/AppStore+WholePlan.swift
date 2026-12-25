// 請 AI 把整趟排好、重排（.vibe/排整趟規格.md 第 2、6、7、8、9 節）。
// 叫得到 AI（連電腦的 CLI、自己填的金鑰、後端，任一條）才走這裡；叫不到的照舊（選牌、手機規則重排）。
// 流程：wholeStart → 沒網路就講、沒同意過先問 → 送出去等（等待畫面）→ readWholePlan → buildWholeTrip
//   → 排好：一個可以復原的 act 換上去，再背景一站一站查地圖（vetTrip），查完一站改一站，不進復原紀錄
//   → 鎖住的站被動到：再叫一次，第二次還是就算沒排成
//   → 沒排成：行程不動，畫面講「這次沒排成，沒有扣次數。再試一次」，不自動重試
// 規則（提示詞、解析、檢查、對地圖）都在 RadishCore，這裡只管什麼時候叫、結果放哪。
import Foundation
import SwiftUI

/// 沒排成是哪一種
enum WholeFailWhy: Equatable {
    /// 按下去的時候沒有網路，沒有送
    case offline
    /// 送了，沒排成（沒回、讀不懂、一站都沒有、鎖住的站被動到兩次）
    case failed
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
        guard let dest = aiDest else { return false }
        // 後端的排整趟還沒接（Server.swift 的 serverWholeOn）：只走後端的人先照舊，不放一顆按了一定沒排成的按鈕
        return dest.kind != AIKind.server || serverWholeOn()
    }

    /// 等待、等同意、沒排成（不含沒網路那一句）的整頁要不要蓋上來
    var wholeCovering: Bool {
        switch wholeStage {
        case .idle: return false
        case .consent, .waiting: return true
        case .failed(let why, note: _): return why == WholeFailWhy.failed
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
        wholeStage = .idle
        vetStop()
    }

    /// 聊天裡說了「幫我排」「重排，這次不要那麼趕」：記進對話，再照按鈕那條路走
    /// 回 false：沒網路，沒有送也沒有記，字留在那一列
    func wholeFromTalk(_ msg: String, _ ask: WholeAsk, _ target: TalkTarget) -> Bool {
        guard s.trip != nil else { return false }
        let day: Int = talkDayOf(target)
        if !NetWatch.shared.online {
            say(WHOLE_OFFLINE_TEXT + "。")
            Haptic.notify(.error)
            return false
        }
        mutate { (d: inout AppState) -> Void in
            d.chat.append(ChatMsg(r: .me, t: msg, day: day))
            d.chat.append(ChatMsg(r: .sys, t: WHOLE_TALK_SAID))
        }
        wholeStart(note: ask.note)
        return true
    }

    /// 真的送出去。提示詞和收到之後的檢查用同一份「不能動的站」、同一個「現在」
    private func wholeRun(_ dest: AIDest, _ note: String) {
        guard let old = s.trip else { return }
        // 上一輪地圖還在查：它會改到站的位置，排到一半行程不能變
        vetStop()
        let base: Settings = s.settings
        let redo: Bool = !allItems(old).isEmpty
        let held: Set<String> = tripHeld(old, s.checks)
        let now: TripNow? = talkNowPublic
        let on: String = today
        let prompt: String = wholePlanPrompt(old, base, basket: [], held: held, note: note, redo: redo, now: now)
        wholeSeq += 1
        let seq: Int = wholeSeq
        wholeStage = .waiting(since: Date(), redo: redo, onTrip: now != nil)
        wholeTask = Task { @MainActor [weak self] in
            var built: WholeBuilt? = nil
            var tries: Int = 0
            // 鎖住、去過的站被動到（.redo）再叫一次；第二次還是就算沒排成。其他的錯不重試
            while tries < 2 {
                tries += 1
                var text: String? = nil
                do {
                    text = try await askAIText(prompt, dest)
                } catch {
                    text = nil
                }
                guard let self, !Task.isCancelled, self.wholeSeq == seq else { return }
                guard let got = text, let out = readWholePlan(got) else { break }
                let result: WholeBuilt = buildWholeTrip(out, old, base, held: held, now: now, on: on)
                if case .redo = result, tries < 2 { continue }
                built = result
                break
            }
            guard let self, self.wholeSeq == seq else { return }
            self.wholeTask = nil
            self.wholeFinish(built, old: old, redo: redo, note: note)
        }
    }

    /// AI 那份讀完、檢查完：排好就用一個可以復原的動作換上去（按復原回到排之前，新開的一趟就是回到空的），
    /// 其他都算沒排成，行程不動
    private func wholeFinish(_ built: WholeBuilt?, old: Trip, redo: Bool, note: String) {
        var made: Trip? = nil
        if case .ok(let next, _)? = built { made = next }
        // 等的時候這趟不能變：變了的話排好的那一版是照舊的算的，換上去會蓋掉後來改的
        // 剛排好那張卡第一次出現會記 planMark，那不算改行程
        var same: Trip? = s.trip
        same?.planMark = old.planMark
        guard let next = made, same == old else {
            wholeStage = .failed(.failed, note: note)
            Haptic.notify(.error)
            return
        }
        act(undoable: true) { (d: inout AppState) -> String? in
            // 留著的站放不下的、訂好的勾都照整趟重排那一套收（ReplanDay.swift）
            let said: ReplanSaid = settleReplan(&d, old, next, byAI: true)
            d.settingsDirty = false
            return wholeDoneText(next, redo: redo) + said.lost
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

/// 聊天裡說了「幫我排」之後，對話裡記的那一行
let WHOLE_TALK_SAID: String = "整趟交給 AI 排。排好會直接換上去，不喜歡可以按復原。"
