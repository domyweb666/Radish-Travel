// 走完問一句「下次排的時候，要記得什麼？」：有哪幾個選項、記到哪一套平常的我、記完寫的那一行、復原怎麼退。
// 2026-12-23 加的。畫面在 Radish/Components/DoneCard.swift 的 NextTimeCard。
// 改的是這趟那一種旅行（Trip.kind）的平常的我，下次排才會用到；這趟已經走完，不動 settingsDirty。
import Foundation

/// 回來後那一題的答案。存的字不要改，舊存檔會讀不回來
enum NextTime: String, Codable, CaseIterable, Sendable {
    case pace  // 一天少排一點
    case walk  // 少走一點路
    case wake  // 晚一點出門
    case same  // 這次這樣就好，什麼都不改
}

let NEXT_TIME_ASK: String = "下次排的時候，要記得什麼？"

/// 選項上的字
func nextTimeLabel(_ pick: NextTime) -> String {
    switch pick {
    case .pace: return "一天少排一點"
    case .walk: return "少走一點路"
    case .wake: return "晚一點出門"
    case .same: return "這次這樣就好"
    }
}

/// 照答案改那一套平常的我。本來就是那樣的不會變
private func applyPick(_ st: inout Settings, _ pick: NextTime) {
    let was: Settings = st
    var key: ToldKey = .pace
    switch pick {
    case .pace: st.pace = st.pace == .fast ? Pace.mid : Pace.slow
    case .walk:
        st.walk = .less
        key = .walk
    case .wake:
        st.wake = .late
        key = .wake
    case .same: return
    }
    // 跟在「我」裡改一樣，算自己設過了：下次開一趟才會照這一套，不會用一般的排法蓋過去
    st.tuned = true
    noteTold(&st, was: was, also: [key])
}

/// 這趟是哪一種旅行。舊檔沒記的當成個人遊
private func tripKindOf(_ t: Trip) -> TripKind {
    return t.kind ?? TripKind.solo
}

/// 要問的選項。選了也沒差的不列；三個都沒得改、一站都沒去過、答過了就是空的（不問）
func nextTimeOptions(_ s: AppState) -> [NextTime] {
    guard let trip = s.trip, trip.nextTime == nil, !visitedOf(trip).isEmpty else { return [] }
    let st: Settings = settingsOf(s, tripKindOf(trip)) ?? s.settings
    var out: [NextTime] = []
    if st.pace != .slow { out.append(.pace) }
    if st.walk != .less { out.append(.walk) }
    if st.wake != .late { out.append(.wake) }
    if out.isEmpty { return [] }
    out.append(.same)
    return out
}

/// 記下答案，照它改這趟那一種旅行的平常的我。那一種還沒有自己的一套，就從現在這一套抄一份再改。
/// 回提示條的那一句；沒有這趟、答過了回 nil、什麼都不動
@discardableResult
func answerNextTime(_ d: inout AppState, _ pick: NextTime) -> String? {
    guard let trip = d.trip, trip.nextTime == nil else { return nil }
    d.trip?.nextTime = pick
    if pick == .same { return "好，平常的我沒有動。" }
    let kind: TripKind = tripKindOf(trip)
    var st: Settings = settingsOf(d, kind) ?? copiedSettings(d)
    applyPick(&st, pick)
    putSettings(&d, kind, st)
    return "記住了，下次\(nextTimeLabel(pick))。"
}

private func putSettings(_ d: inout AppState, _ kind: TripKind, _ st: Settings) {
    if kind == d.kind {
        d.settings = st
    } else {
        d.kindSettings[kind] = st
    }
}

/// 答過之後那張卡剩下的一行，照實寫改了什麼、去哪裡改。還沒答是 nil。
/// 這趟那一種不是現在看的那一種時，多講記在哪一套，不然去「平常的我」會找不到
func nextTimeDone(_ s: AppState) -> String? {
    guard let trip = s.trip, let pick = trip.nextTime else { return nil }
    if pick == .same { return "這次這樣就好，平常的我沒有動。" }
    var what: String = "記住了：下次\(nextTimeLabel(pick))"
    if pick == .wake { what += "，上午不排主要景點" }
    let kind: TripKind = tripKindOf(trip)
    if kind == s.kind { return what + "。到「我」的「平常的我」可以改。" }
    let name: String = TRIP_KIND[need: kind]
    return what + "。記在「\(name)」那一套，到「我」的「平常的我」選\(name)可以改。"
}

/* ---------- 復原 ---------- */

/// 答之前，這趟那一種的平常的我。留在復原紀錄裡（UndoSnap.nextWas），復原答案時一起退
struct NextTimeWas: Codable, Sendable {
    var kind: TripKind
    var settings: Settings
    /// 那一種那時還沒有自己的一套，settings 是從現在這一套抄的
    var copied: Bool
}

/// 沒有這趟、這趟已經答過了是 nil
func nextTimeWas(_ s: AppState) -> NextTimeWas? {
    guard let trip = s.trip, trip.nextTime == nil else { return nil }
    let kind: TripKind = tripKindOf(trip)
    let own: Settings? = settingsOf(s, kind)
    return NextTimeWas(kind: kind, settings: own ?? copiedSettings(s), copied: own == nil)
}

/// 復原答案時，那一項值也退得回去的，把「他答過」一起拿掉。答之前就答過的留著
private func dropTold(_ now: inout Settings, _ pick: NextTime, _ was: Settings, _ applied: Settings) {
    let key: ToldKey
    let kept: Bool
    switch pick {
    case .pace:
        key = .pace
        kept = now.pace != applied.pace
    case .walk:
        key = .walk
        kept = now.walk != applied.walk
    case .wake:
        key = .wake
        kept = now.wake != applied.wake
    case .same:
        return
    }
    if kept || toldOf(was).contains(key) { return }
    now.told = now.told?.filter { (x: String) -> Bool in x != key.rawValue }
}

/// 把答案改的那一項退回去。改「平常的我」不留復原，所以答完之後使用者自己又改過的要留著，只退還是那個答案的那一項
func undoNextTime(_ d: inout AppState, _ was: NextTimeWas, _ pick: NextTime) {
    if pick == .same { return }
    guard var now = settingsOf(d, was.kind) else { return }
    // 過敏和絕對不吃的四種共用，答完之後改過的留著，也不算動過這一套
    let base: Settings = sharingEats(was.settings, now)
    var applied: Settings = base
    applyPick(&applied, pick)
    applied.learned = now.learned
    // 牌的名字不是偏好，之後改了名字不算動過這一套。抄出來的那一份取了名字就要留著，不能整份拿掉
    if !was.copied { applied.cardName = now.cardName }
    if now == applied {
        // 之後沒再動過：整份退回去，抄出來的那一份就拿掉
        if was.copied && was.kind != d.kind {
            d.kindSettings[was.kind] = nil
            return
        }
        now.tuned = base.tuned
        now.told = base.told
    } else {
        // 之後又改過別的：這個答案那一項，退掉就不算他答過
        dropTold(&now, pick, base, applied)
    }
    switch pick {
    case .pace:
        if now.pace == applied.pace { now.pace = was.settings.pace }
    case .walk:
        if now.walk == applied.walk { now.walk = was.settings.walk }
    case .wake:
        if now.wake == applied.wake { now.wake = was.settings.wake }
    case .same:
        return
    }
    putSettings(&d, was.kind, now)
}
