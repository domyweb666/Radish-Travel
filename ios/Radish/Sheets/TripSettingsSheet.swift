// 改這趟的基本資料的半頁：排好之後回來改。從這趟的設定（Screens/TripSettingsScreen.swift）的每一列打開，
// 一次只開表單的一段（sheets.open(.settings(part:))）；存的規則照整份表單算，沒開的那幾段照這趟現在的值。
// 只改名稱、封面、日期、人數、住宿名稱，行程原樣留著。
// 跟誰去、特別想要的、自己開車、哪幾段沒空、中途換住的地方（2026-12-29）存起來行程也不動；叫得到 AI 就多一顆照新的重排。
// 改沒空的時段，原本排在那裡的站留著，講一句（RadishCore/TripSetup.swift 的 setBusy）。
// 改天數只動尾巴（RadishCore/PlanEdits.swift 的 resizeDays），旅途中也能改；去過的、已經到的那天不能拿掉。
// 改住哪一帶、這趟有什麼不一樣：給兩顆，「存起來，這趟不動」或照新的重排（2026-12-15，不洗掉手動改過的）。
// 整趟重排會拿掉目前行程裡的站時，先列出是哪幾站（ReplanDayRow.swift 的 ReplanConfirmSheet），按確定才存、才換；收進下次再來的照舊由提示條講。
// 照新的重排（2026-12-26）：叫得到 AI 就先存、半頁收完再請 AI 重排；叫不到的，首爾用手機規則，別的城市不放那一顆。改天數的照舊用手機規則。
// 改到離時間：只動第一天、最後一天（RadishCore/PlanEdits.swift 的 reslotEnds），新變成在路上的時段裡的站放到下次再來。
// 對應 mobile/src/sheets/TripSettingsSheet.tsx。
import SwiftUI

/// TS 的 [...tweaks].sort().join()：排好再比，順序不一樣不算改過
private func sortedTweakKeys(_ list: [Tweak]) -> [String] {
    let keys: [String] = list.map { (k: Tweak) -> String in k.rawValue }
    return keys.sorted()
}

struct TripSettingsSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    /// 正在改的草稿。還沒動過是 nil，這時顯示的是這趟現在的樣子
    @State private var draft: TripFormValue?
    /// 草稿是哪一趟的。半頁開著的時候按復原可能換到別趟，那份草稿就不能用在現在這趟
    @State private var draftTrip: String?
    /// 有改過還沒存就按關閉：問一聲
    @State private var askClose: Bool = false
    /// 整趟重排好、等使用者看過會換掉哪幾站的那一版
    @State private var asking: ReplanReady? = nil
    /// 按了確定、等確認那張收起來才換的
    @State private var going: ReplanReady? = nil
    /// 表單放哪幾段。沒給就是整頁；「這趟的設定」每一列只想開自己那一段時給那一段（存的規則一樣，照整份表單算）
    private let parts: Set<TripFormPart>

    init(parts: Set<TripFormPart> = TRIP_FORM_ALL) {
        self.parts = parts
    }

    /// 半頁的標題：只開一段就寫那一段是什麼
    private var title: String {
        if only(.dates) { return "日期和天數" }
        if only(.ends) { return "幾點到、幾點走" }
        if only(.stay) { return "住的地方" }
        if only(.people) { return "幾個人" }
        if only(.who) { return "跟誰去" }
        if only(.wish) { return "特別想要的" }
        if only(.drive) { return "怎麼移動" }
        if only(.busy) { return "哪幾段沒空" }
        if only(.style) { return "想怎麼玩" }
        if only(.look) { return "名字和封面" }
        return "這趟的設定"
    }

    /// 只開了這一段
    private func only(_ part: TripFormPart) -> Bool {
        return parts.count == 1 && parts.contains(part)
    }

    /// 這趟的草稿。別趟的不算
    private func draftOfThis(_ trip: Trip) -> TripFormValue? {
        return draftTrip == trip.id ? draft : nil
    }

    /// 手上的草稿是別趟的：那一趟剛剛改的沒有存
    private func stale(_ trip: Trip) -> Bool {
        return draft != nil && draftTrip != trip.id
    }

    /// 改過、還沒存
    private func dirty(_ trip: Trip) -> Bool {
        guard let now = draftOfThis(trip) else { return false }
        // 表單自己查到的路上多久不算他改的
        var saved: TripFormValue = formOf(trip)
        saved.departWay = now.departWay
        return now != saved
    }

    private func close(_ trip: Trip) {
        if dirty(trip) {
            askClose = true
        } else {
            sheets.close()
        }
    }

    private func formNow(_ trip: Trip) -> TripFormValue {
        return draftOfThis(trip) ?? formOf(trip)
    }

    /// 旅途中的現在；出發前、回來後是 nil
    private var now: TripNow? {
        guard let phase = store.phase else { return nil }
        return tripNow(chatClock(phase))
    }

    /// 改了天數：一定要整趟重排
    private func daysChanged(_ form: TripFormValue, _ trip: Trip) -> Bool {
        return form.days != trip.days
    }

    /// 改了第一天幾點到、最後一天幾點走：只動頭尾兩天
    private func endsChanged(_ form: TripFormValue, _ trip: Trip) -> Bool {
        return form.arrive != trip.arrive || form.leave != trip.leave
            || (form.cleanEarly == true) != (trip.early == true) || form.cleanDepart != trip.depart
    }

    private func staysChanged(_ form: TripFormValue, _ trip: Trip) -> Bool {
        return form.cleanStays != staysClean(trip.stays, days: trip.days)
    }

    private func driveChanged(_ form: TripFormValue, _ trip: Trip) -> Bool {
        return (form.cleanDrive == true) != (trip.drive == true) || (form.cleanHired == true) != (trip.hired == true)
    }

    private func busyChanged(_ form: TripFormValue, _ trip: Trip) -> Bool {
        return (form.cleanBusy ?? []) != (trip.busy ?? [])
    }

    /// 改了哪幾樣會影響怎麼排，用畫面上的叫法。空的就是直接存，不用選。
    /// 跟誰去、特別想要的、開車、換住處只有 AI 會照著排；沒空的時段手機的規則（首爾）也會避開
    private func planChanges(_ form: TripFormValue, _ trip: Trip) -> [String] {
        let ai: Bool = store.wholeOn
        let phone: Bool = trip.hasPack  // city-ok: 沒接 AI 時只有首爾手機排得了，才問要不要照新的重排
        var out: [String] = []
        if (ai || phone) && form.start != nil && form.start != trip.start { out.append("出發日期") }
        if baseChanged(form, trip) { out.append("住哪一帶") }
        if ai && staysChanged(form, trip) { out.append("中途換住的地方") }
        if tweaksChanged(form, trip) { out.append("這趟有什麼不一樣") }
        if ai {
            let next: (who: [TripWho]?, kidAge: String?) = cleanWho(form.who, kidAge: form.kidAge)
            if next.who != trip.who || next.kidAge != trip.kidAge { out.append("跟誰去") }
            if cleanWish(form.wish) != trip.wish { out.append("特別想要的") }
            if driveChanged(form, trip) { out.append("怎麼移動") }
        }
        if (ai || phone) && busyChanged(form, trip) { out.append("哪幾段沒空") }
        return out
    }

    private func baseChanged(_ form: TripFormValue, _ trip: Trip) -> Bool {
        return form.base != trip.base
    }

    private func tweaksChanged(_ form: TripFormValue, _ trip: Trip) -> Bool {
        return sortedTweakKeys(form.tweaks) != sortedTweakKeys(trip.tweaks ?? [])
    }

    /// 改了會影響怎麼排的（planChanges）、天數沒改：可以只存，也可以照新的重排，讓使用者選
    private func canChoose(_ form: TripFormValue, _ trip: Trip) -> Bool {
        return !planChanges(form, trip).isEmpty
    }

    /// 剛標成沒空、但原本排了站的：那幾站的名字。要整趟重排時不算
    private func busyKept(_ form: TripFormValue, _ trip: Trip) -> [String] {
        if daysChanged(form, trip) || !busyChanged(form, trip) { return [] }
        var copy: Trip = trip
        return setBusy(&copy, form.cleanBusy)
    }

    /// 這趟有沒有已經去過的站
    private func hasVisited(_ trip: Trip) -> Bool {
        return allItems(trip).contains { (x: Found) -> Bool in x.it.status == .pulled }
    }

    /// 照新的重排那一顆能不能放。去過的站會不見的不放；叫得到 AI 是請 AI 重排，叫不到的只有首爾能用手機排
    private func canRegen(_ trip: Trip, visited: Bool) -> Bool {
        if visited { return false }
        return store.wholeOn ? store.wholeCanRedo : trip.hasPack  // city-ok: 接了 AI 每個城市都能重排，沒接只有首爾手機排得了
    }

    /// 按了照新的重排
    private func regenNew(_ form: TripFormValue, _ tripId: String?) {
        guard store.wholeOn else {
            save(form, true, tripId)
            return
        }
        guard store.s.trip?.id == tripId else { return }
        // 先存（一步），半頁收完再請 AI 重排（另一步）。沒排成、沒網路，改的設定也還在
        save(form, false, tripId)
        sheets.askWhole()
    }

    /// 只存、不重排的話，到離時間這樣改會有哪幾站被放到下次再來。沒改到離時間、要整趟重排時是空的
    private func endsMoved(_ form: TripFormValue, _ trip: Trip) -> [String] {
        if !daysChanged(form, trip) && !endsChanged(form, trip) { return [] }
        guard let arrive = form.arrive, let leave = form.leave else { return [] }
        var copy: Trip = trip
        copy.depart = form.cleanDepart
        copy.departWay = form.departWay
        var seeds: [Seed] = []
        if let days = form.days, daysChanged(form, trip) {
            return resizeDays(
                &copy, &seeds, days: days, arrive: arrive, leave: leave, early: form.early, now: now) ?? []
        }
        return reslotEnds(&copy, &seeds, arrive: arrive, leave: leave, early: form.early, now: now)
    }

    private func quoted(_ names: [String]) -> String {
        let list: [String] = names.map { (n: String) -> String in "「\(n)」" }
        return list.joined(separator: "、")
    }

    private func save(_ form: TripFormValue, _ regen: Bool, _ tripId: String?) {
        // 表單是哪一趟的就只存進那一趟
        guard store.s.trip?.id == tripId else { return }
        if regen {
            planRegen(form)
            return
        }
        Haptic.notify(.success)
        guard let start = form.start, !start.isEmpty,
            let days = form.days, days != 0,
            let arrive = form.arrive,
            let leave = form.leave,
            let people = form.people, people != 0
        else { return }
        // 按下那一刻的現在：旅途中已經過了的時段不動
        let at: TripNow? = now
        let who: (who: [TripWho]?, kidAge: String?) = cleanWho(form.who, kidAge: form.kidAge)
        store.act(undoable: true) { (d: inout AppState) -> String? in
            guard var trip = d.trip else { return nil }
            let before: Trip = trip
            let early: Bool = form.cleanEarly == true
            let ends: Bool = arrive != trip.arrive || leave != trip.leave || early != (trip.early == true)
                || form.cleanDepart != trip.depart
            // 頭尾兩天哪幾段在路上照新的飛機時間算，要比 resizeDays、reslotEnds 先換
            trip.depart = form.cleanDepart
            // 表單上查到的路上多久一起帶著，頭尾哪幾段排得了才跟表單寫的一樣。對不上的 Trip.departWayNow 不會用
            trip.departWay = form.departWay
            trip.tweaks = form.cleanTweaks
            trip.start = start
            trip.people = people
            trip.base = form.base
            trip.stayName = form.cleanStayName
            trip.staySpot = form.cleanStaySpot
            trip.name = form.cleanName
            trip.cover = form.cover
            trip.stays = form.cleanStays
            clearHomeGo(&trip, from: before)
            trip.drive = form.cleanDrive
            trip.hired = form.cleanHired
            changeWho(&trip, who.who, who.kidAge)
            changeWish(&trip, &d.chat, cleanWish(form.wish))
            var said: String = "這趟的設定改好了。"
            if days != trip.days {
                // 天數：只動尾巴，還在的天一站都不動
                var seeds: [Seed] = d.seeds
                guard let moved = resizeDays(
                    &trip, &seeds, days: days, arrive: arrive, leave: leave, early: form.early, now: at)
                else { return "這幾天已經過了或有去過的站，天數沒有改。" }
                d.seeds = seeds
                said += moved.isEmpty ? "" : "\(quoted(moved))放到下次再來了。"
            } else if ends {
                // 到離時間：只關掉頭尾兩天新變成在路上的時段，那裡的站放到下次再來；其他站不動
                var seeds: [Seed] = d.seeds
                let moved: [String] = reslotEnds(
                    &trip, &seeds, arrive: arrive, leave: leave, early: form.early, now: at)
                d.seeds = seeds
                if !moved.isEmpty {
                    said += "在路上的時段關掉了，\(quoted(moved))放到下次再來了。"
                }
            }
            // 到離時間先改好再記沒空：在路上的時段不算
            let kept: [String] = setBusy(&trip, form.cleanBusy)
            if !kept.isEmpty {
                said += "沒空的時段裡\(quoted(kept))留著沒動，要空出來就移到別的時段。"
            }
            // 去的日期變了的，「訂好了」的勾不能照舊算數
            said += dropMovedBooks(&d, before, trip)
            d.trip = trip
            // 只改日期、不重排：星期幾變了，可能排到休館那天
            return said + closedTail(before, trip)
        }
        sheets.close()
    }

    /// 整趟重排：先在複本上排好、看會拿掉哪幾站。沒有就直接存，有的話先列出來。
    /// 收進下次再來的不列，表單上面那段話和提示條會講
    private func planRegen(_ form: TripFormValue) {
        guard let trip = store.s.trip,
            let start = form.start, !start.isEmpty,
            let days = form.days, days != 0,
            let arrive = form.arrive,
            let leave = form.leave,
            let people = form.people, people != 0
        else { return }
        var next: TripDraft = draftOf(trip)
        next.tweaks = form.cleanTweaks
        next.start = start
        next.days = days
        next.arrive = arrive
        next.leave = leave
        next.people = people
        next.base = form.base
        next.stayName = form.cleanStayName
        next.staySpot = form.cleanStaySpot
        next.name = form.cleanName
        next.cover = form.cover
        next.early = form.cleanEarly
        next.stays = form.cleanStays
        next.drive = form.cleanDrive
        next.hired = form.cleanHired
        next.busy = form.cleanBusy
        next.depart = form.cleanDepart
        next.departWay = form.departWay
        // 重排不該弄丟的（機票、花費紀錄、匯率、問了 AI 幾句）replanTrip 會帶著
        var made: Trip = replanTrip(
            trip, next, store.s.settings, visited: visitedOf(store.s.baskets), checks: store.s.checks)
        // replanTrip 照原本那趟帶過去的，換成這次改的
        let who: (who: [TripWho]?, kidAge: String?) = cleanWho(form.who, kidAge: form.kidAge)
        changeWho(&made, who.who, who.kidAge)
        let wish: String? = cleanWish(form.wish)
        if wish != made.wish {
            made.wish = wish
            made.wishOff = nil
        }
        var after: AppState = store.s
        _ = settleReplan(&after, trip, made)
        let ready: ReplanReady = ReplanReady(
            before: trip, checks: store.s.checks, at: now, next: made, gone: replanGone(store.s, after), said: nil)
        if ready.gone.isEmpty {
            regen(ready)
        } else {
            asking = ready
        }
    }

    private func confirmed() {
        guard let ready = going else { return }
        going = nil
        if replanStill(store.s, ready, now) {
            regen(ready)
        } else {
            store.say(REPLAN_STALE)
        }
    }

    /// 把排好的那一版換上去。跟只存起來一樣，一步可以復原
    private func regen(_ ready: ReplanReady) {
        Haptic.notify(.success)
        store.act(undoable: true) { (d: inout AppState) -> String? in
            let after: ReplanSaid = settleReplan(&d, ready.before, ready.next)
            if ready.before.wish != ready.next.wish { forgetWishTalk(&d.chat) }
            d.settingsDirty = false
            // 沒資料的城市：站都在原位就不說重排了
            if !ready.before.hasPack && sameSpots(ready.before, ready.next) {  // city-ok: 只換提示條那句
                return "這趟的設定改好了，站都沒有動。" + after.lost
            }
            return "這趟的設定改了，整趟重排了。" + after.kept + after.lost
        }
        sheets.close()
    }

    var body: some View {
        if let trip = store.s.trip {
            content(trip)
        }
    }

    private func content(_ trip: Trip) -> some View {
        let form: TripFormValue = formNow(trip)
        let missing: [String] = missingOf(form)
        let visited: Bool = hasVisited(trip)
        // 改天數只動尾巴；去過的、已經到的那天不能拿掉，那種不給存
        let regen: Bool = false
        let blocked: Bool = (form.days ?? trip.days) < daysFloor(trip, now)
        let choose: Bool = canChoose(form, trip)
        let moved: [String] = endsMoved(form, trip)
        let binding: Binding<TripFormValue> = Binding<TripFormValue>(
            get: { draftOfThis(trip) ?? formOf(trip) },
            set: { (v: TripFormValue) in
                draft = v
                draftTrip = trip.id
            }
        )
        let minStart: String = trip.start < store.today ? trip.start : store.today
        return SheetScaffold(title, onClose: { close(trip) }) {
            if stale(trip) {
                Banner("現在換成「\(tripTitle(trip))」這趟了。剛剛在上一趟改的沒有存。")
                    .accessibilityIdentifier("settings-swapped")
            }
            TripForm(value: binding, minStart: minStart, fallbackBase: store.s.settings.base, parts: parts)
            if only(.dates) {
                // 幾點到、幾點走自己一列，只開日期這一段時看不到，講一聲在哪裡改
                let ends: String = "第一天幾點到、最後一天幾點走，在「幾點到、幾點走」那一列改。"
                DomyText(sentenceGlued(ends), .footnote, tone: .secondary)
                    .accessibilityLabel(ends)
                    .accessibilityIdentifier("settings-ends-where")
            }
            notice(form, trip, moved)
            if !missing.isEmpty {
                DomyText("還沒填：\(missing.joined(separator: "、"))", .footnote, tone: .secondary)
            }
            if choose {
                chooseButtons(
                    form, trip, off: !missing.isEmpty || blocked,
                    movedAny: !moved.isEmpty || daysChanged(form, trip), visited: visited)
            } else {
                DomyButton(
                    "存起來",
                    disabled: !missing.isEmpty || blocked,
                    fullWidth: true
                ) {
                    save(form, regen, trip.id)
                }
                .accessibilityIdentifier("settings-save")
            }
        }
        .onChange(of: trip.id) { (_: String?, _: String?) in
            // 「改的還沒存」問的是上一趟的，不用再問
            askClose = false
        }
        // 改過還沒存就不給往下滑關掉，免得改的不見。關閉鈕還在，按了會問
        .interactiveDismissDisabled(dirty(trip))
        .sheet(item: $asking, onDismiss: { confirmed() }) { (ready: ReplanReady) in
            ReplanConfirmSheet(
                title: "重排會換掉 \(ready.gone.count) 站", gone: ready.gone, showsDay: true,
                note: "這幾站會從這趟拿掉，不會放進下次再來。按確定才會存起來，存完可以復原。",
                close: { asking = nil }
            ) {
                going = ready
                asking = nil
            }
            .environment(store)
            .tint(C.accent)
        }
        .alert("改的還沒存", isPresented: $askClose) {
            Button("不存，關掉", role: .destructive) { sheets.close() }
            Button("繼續改", role: .cancel) {}
        } message: {
            Text("關掉的話，剛剛改的不會存，這趟照原本的。")
        }
    }

    /// 改了住哪一帶或這趟有什麼不一樣：「存起來，這趟不動」是主鈕，照新的重排是次要的。
    /// 不能重排的（有去過的站、沒接 AI 的別的城市）那一顆不畫，上面那段話會講
    @ViewBuilder
    private func chooseButtons(
        _ form: TripFormValue, _ trip: Trip, off: Bool, movedAny: Bool, visited: Bool
    ) -> some View {
        VStack(spacing: T.Space.s2) {
            // 到離時間也改了、有站要放到下次再來：不能講成這趟不動
            DomyButton(movedAny ? "存起來，其他站不動" : "存起來，這趟不動", disabled: off, fullWidth: true) {
                save(form, false, trip.id)
            }
            .accessibilityIdentifier("settings-save")
            if canRegen(trip, visited: visited) {
                DomyButton(regenTitle(form, trip), variant: .secondary, disabled: off, fullWidth: true) {
                    regenNew(form, trip.id)
                }
                .accessibilityIdentifier("settings-save-regen")
            }
        }
    }

    /// 「存起來，照新的住處重排」「存起來，照新的條件重排」；兩樣都改了就兩個都寫
    private func regenTitle(_ form: TripFormValue, _ trip: Trip) -> String {
        let base: Bool = baseChanged(form, trip) || staysChanged(form, trip)
        let other: Bool = planChanges(form, trip).contains { (x: String) -> Bool in
            return x != "住哪一帶" && x != "中途換住的地方"
        }
        if base && other { return "存起來，照新住的地方和條件重排" }
        return base ? "存起來，照新住的地方重排" : "存起來，照新的條件重排"
    }

    /// 整趟重排留著哪些站，跟 dayHeld（RadishCore/ReplanDay.swift）同一套
    /// 沒資料的城市每一站都是自己挑的，照樣會換位置，不能講成留著
    private func keptWords(_ trip: Trip) -> String {
        if !trip.hasPack { return "訂好的、名字寫了幾點的、有照片或寫過一句的、鎖住的站" }  // city-ok: 只換哪些站會留著那句
        return "訂好的、自己挑的、有照片或寫過一句的、鎖住的站"
    }

    /// 兩顆上面那段話：只存起來會怎樣、重排會怎樣。不把沒照新條件排的講成排好了
    private func chooseText(_ form: TripFormValue, _ trip: Trip, _ visited: Bool) -> String {
        let way: Bool = baseChanged(form, trip) || staysChanged(form, trip) || driveChanged(form, trip)
        var out: String = "你改了\(planChanges(form, trip).joined(separator: "、"))。只存起來的話排好的站不動，還是照原本的條件排的。"
        if way { out += "每天的交通會重算（估）。" }
        if visited {
            return out + "這趟已經有去過的站，不能整趟重排，去過的紀錄會不見。"
        }
        if !canRegen(trip, visited: visited) {
            // 叫得到 AI 還不能重排的是空的或走完的，沒有東西可以重排，不用講
            return out + (store.wholeOn ? "" : "現在沒接 AI，沒辦法照新的重排。") + "存完可以復原。"
        }
        if store.wholeOn {
            return out + "要照新的重排也可以，會請 AI 排。" + WHOLE_REDO_KEEPS
        }
        return out + "要照新的重排也可以，\(keptWords(trip))會留著，其他重新排。存完都可以復原。"
    }

    @ViewBuilder
    private func notice(_ form: TripFormValue, _ trip: Trip, _ moved: [String]) -> some View {
        let visited: Bool = hasVisited(trip)
        let days: Int = form.days ?? trip.days
        let floor: Int = daysFloor(trip, now)
        if days < floor {
            Banner("最少要留 \(floor) 天，那天以前你已經到了或有去過的站。")
                .accessibilityIdentifier("settings-blocked")
        } else {
            if days != trip.days {
                Banner(daysText(days, trip, moved))
                    .accessibilityIdentifier("settings-days")
            } else if endsChanged(form, trip) {
                Banner(endsText(moved))
                    .accessibilityIdentifier("settings-ends")
            }
            if let line = departCheckLine(trip, start: form.start, days: form.days, depart: form.cleanDepart) {
                Banner(line)
                    .accessibilityIdentifier("settings-depart-check")
            }
            let kept: [String] = busyKept(form, trip)
            if !kept.isEmpty {
                Banner("沒空的時段裡原本排了\(quoted(kept))，會留著不動。要空出來就移到別的時段。")
                    .accessibilityIdentifier("settings-busy-kept")
            }
            if canChoose(form, trip) {
                Banner(chooseText(form, trip, visited))
                    .accessibilityIdentifier("settings-choice")
            }
        }
    }

    /// 改了天數會怎樣
    private func daysText(_ days: Int, _ trip: Trip, _ moved: [String]) -> String {
        var out: String = days > trip.days ? "後面多 \(days - trip.days) 天，先空著。" : "後面少 \(trip.days - days) 天。"
        if !moved.isEmpty { out += "\(quoted(moved))會放到下次再來。" }
        return out + "其他站都不動。存完可以復原。"
    }

    /// 改了到離時間、不重排的話會怎樣
    private func endsText(_ moved: [String]) -> String {
        if moved.isEmpty {
            return "你改了到離時間。不重排的話，只動第一天和最後一天哪幾個時段在路上，排好的站都不動。存完可以復原。"
        }
        return "你改了到離時間。不重排的話，第一天、最後一天新變成在路上的時段會關掉，排在那裡的\(quoted(moved))會放到下次再來，其他站不動。存完可以復原。"
    }
}
