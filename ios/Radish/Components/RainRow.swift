// 「下雨，換成室內的」那一列。day 是要換的那一天。每個城市、每天都在。
// 放在調整這天半頁（Sheets/DaySheet.swift）最上面那張白卡裡，分隔線由外面的 DomySection 畫。
// 使用者自己按，app 不查天氣。按了開一張半頁請 AI 換，先列出換掉哪幾站，再按才換。
// 首爾叫不到 AI、或按了「用手機排」：列手機規則排的（RadishCore/RainSwap.swift），寫明沒有問 AI。別的城市照實講原因。
// 這天沒有能換的站，按了講一句實話，不動行程。
// 請 AI 的規則在 RadishCore/RainAsk.swift，狀態和動作在 App/AppStore+RainAsk.swift。
import SwiftUI
import UIKit

/// 手機規則用：那天有下雨會想換掉的站（戶外的，或宮殿、老街），但都換不動（rainStops 不拿的那幾種）。不能講成沒有會換的站
private let RAIN_ALL_HELD: String = "這天戶外的站都換不動（鎖住、訂好、自己加的或已經過了），沒有動。"

struct RainRow: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    let day: Int
    @State private var asking: Bool = false
    /// 這張半頁列手機自己排的
    @State private var phone: Bool = false
    /// 半頁收起來之後要換的。半頁還開著就改行程，兩個動畫會撞在一起
    @State private var going: [RainPick] = []
    @State private var goingAsk: [RainAskPick] = []

    var body: some View {
        if let trip = store.s.trip, store.phase != Phase.done {
            // 先讀出來：只在半頁的內容裡讀，SwiftUI 不會記得要跟著它重畫，第一次打開會拿到按之前的值
            let byHand: Bool = phone
            let plan: [RainPick] = byHand || byPhone(trip) ? rainPlan(store.s, day, store.rainNow) : []
            row(trip, plan)
                .sheet(isPresented: $asking, onDismiss: { swap() }) {
                    RainSheet(
                        day: day, trip: trip, phone: byHand, plan: plan, none: phoneWhy,
                        onPhone: { phone = true }, close: { asking = false },
                        goPhone: {
                            going = plan
                            asking = false
                        },
                        goAsk: { (picks: [RainAskPick]) -> Void in
                            goingAsk = picks
                            asking = false
                        }
                    )
                    .environment(store)
                    .tint(C.accent)
                }
        }
    }

    /// 首爾現在叫不到 AI。之前找到的還在就留著看；剛剛沒回好的先講清楚，由他自己按「用手機排」
    private func byPhone(_ trip: Trip) -> Bool {
        if !trip.hasPack || store.askOff(trip) == nil || !store.rainPicks(day).isEmpty { return false }  // city-ok: 手機規則只有首爾有資料，別的城市請 AI 換
        switch store.askRun(store.rainKey(day)).stage {
        case .waiting, .failed: return false
        case .idle, .consent, .empty, .changed: return true
        }
    }

    /// 那一列。手機算得出來的，標題下面先講會換掉幾站
    private func row(_ trip: Trip, _ plan: [RainPick]) -> some View {
        let count: String? = byPhone(trip) && !plan.isEmpty ? "會換掉 \(plan.count) 站" : nil
        return StopMenuRow(title: "下雨，換成室內的", note: count) {
            tap(trip, plan)
        }
        .accessibilityIdentifier("day-rain")
    }

    /// 沒得換只講原因，行程不動，也不多一步復原
    private func tap(_ trip: Trip, _ plan: [RainPick]) {
        if byPhone(trip) {
            if plan.isEmpty {
                store.say(phoneWhy)
                return
            }
            phone = true
        } else {
            var waiting: Bool = false
            if case .waiting = store.askRun(store.rainKey(day)).stage { waiting = true }
            if !waiting && rainAskable(store.s, day, store.rainNow).isEmpty {
                store.say(rainAskStuck(store.s, day))
                return
            }
            phone = false
        }
        asking = true
    }

    /// 手機規則沒得換的原因
    private var phoneWhy: String {
        if !rainStops(store.s, day, store.rainNow).isEmpty { return RAIN_NONE }
        return anyOutdoor ? RAIN_ALL_HELD : RAIN_NO_OUTDOOR
    }

    /// 這一天還沒去的站裡有沒有下雨會想換掉的（rainOut：戶外的，和宮殿、老街；吃的不算，跟 rainStops 同一個認法），不管換不換得動
    private var anyOutdoor: Bool {
        guard let trip = store.s.trip else { return false }
        return dayStops(trip, day).contains { (x: Found) -> Bool in
            return rainOut(x.it) && x.it.c != .eat && x.it.status == .kept
        }
    }

    private func swap() {
        let picks: [RainPick] = going
        let ask: [RainAskPick] = goingAsk
        going = []
        goingAsk = []
        phone = false
        if picks.isEmpty && ask.isEmpty { return }
        let which: Int = day
        if ask.isEmpty {
            store.act(undoable: true) { (d: inout AppState) -> String? in
                return applyRain(&d, which, picks)
            }
        } else {
            store.rainTake(which, ask)
        }
        sheets.close()
    }
}

/// 換之前先列出來：請 AI 換的，或手機自己排的
private struct RainSheet: View {
    @Environment(AppStore.self) private var store
    let day: Int
    let trip: Trip
    let phone: Bool
    let plan: [RainPick]
    /// 手機規則一站都沒得換時的那一句
    let none: String
    let onPhone: () -> Void
    let close: () -> Void
    let goPhone: () -> Void
    let goAsk: ([RainAskPick]) -> Void

    private var key: String {
        return store.rainKey(day)
    }

    var body: some View {
        let run: AskRun = store.askRun(key)
        SheetScaffold("第 \(day) 天換成室內的", onClose: close) {
            if phone {
                phonePage
            } else if case .consent(let dest, let moved) = run.stage {
                AskConsentBlock(
                    key: key, dest: dest, moved: moved, what: "這天有哪幾站可以換，請 AI 把戶外的換成附近室內的",
                    prefix: "rain-ask"
                ) {
                    store.rainAsk(day)
                }
            } else {
                askPage(run)
            }
        }
        // 沒按同意就滑掉：當成先不要
        .onDisappear { store.askDecline(key) }
        .onChange(of: run.stage) { (old: AskStage, now: AskStage) in
            announce(old, now)
        }
    }

    /* ---------- 手機自己排的 ---------- */

    @ViewBuilder
    private var phonePage: some View {
        DomyText(ASK_PHONE_NOTE, .subheadline, tone: .secondary)
            .accessibilityIdentifier("rain-phone")
        if store.askOff(trip) == AskOff.quota {
            DomyText(askOffText(.quota), .subheadline, tone: .secondary)
                .accessibilityIdentifier("rain-quota")
            DomyButton("買這趟通行證", variant: .secondary, fullWidth: true) {
                store.openPass()
            }
            .accessibilityIdentifier("rain-pass")
        }
        if plan.isEmpty {
            DomyText(none)
                .accessibilityIdentifier("rain-phone-none")
        } else {
            DomySection {
                ForEach(plan, id: \.outId) { (p: RainPick) in
                    TextRow(p.place.n, note: "\(PART[need: p.part])・換掉「\(p.outName)」")
                }
            }
            DomyButton("換成這些", fullWidth: true) {
                goPhone()
            }
            .accessibilityIdentifier("rain-go")
        }
        cancel
    }

    private var cancel: some View {
        DomyButton("先不要", variant: .secondary, fullWidth: true) {
            close()
        }
        .accessibilityIdentifier("rain-cancel")
    }

    /* ---------- 請 AI 換的 ---------- */

    @ViewBuilder
    private func askPage(_ run: AskRun) -> some View {
        let picks: [RainAskPick] = store.rainPicks(day)
        if picks.isEmpty {
            DomyText("請 AI 看這天哪幾站在戶外，各找一個附近室內的。看過再決定換不換。", .subheadline, tone: .secondary)
                .accessibilityIdentifier("rain-ask-how")
        } else {
            DomySection(footer: footer(picks)) {
                ForEach(picks, id: \.outId) { (p: RainAskPick) in
                    row(p)
                }
            }
            if let allergy = rainAskAllergy(picks, store.s) {
                DomyText(allergy, .subheadline)
                    .accessibilityIdentifier("rain-ask-allergy")
            }
        }
        if case .waiting(let since) = run.stage {
            AskWaitCard(since: since, prefix: "rain-ask")
        } else {
            if !picks.isEmpty {
                DomyButton("換成這些", fullWidth: true) {
                    goAsk(picks)
                }
                .accessibilityIdentifier("rain-go")
                cancel
            }
            // 剛講完不用換，下面那一顆就不再催他換，只留「再看一次」
            let indoor: Bool = picks.isEmpty && run.stage == AskStage.idle && store.rainAllIndoor(day)
            if indoor {
                Card {
                    DomyText(RAIN_ASK_INDOOR)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("rain-ask-indoor")
            }
            AskStatusCard(
                stage: run.stage, none: run.lost ? ASK_MAP_NONE : RAIN_ASK_NONE, failed: "AI 沒有回好，這一天沒有動。",
                prefix: "rain-ask")
            AskGoBlock(
                key: key, trip: trip, title: indoor ? "再看一次" : "請 AI 換成室內的", again: "都不要，再找一次",
                has: !picks.isEmpty, calm: indoor, prefix: "rain-ask", onPhone: trip.hasPack ? onPhone : nil  // city-ok: 多一顆用手機排，請 AI 換每個城市都有
            ) {
                store.rainAsk(day)
            }
        }
    }

    private func footer(_ picks: [RainAskPick]) -> String {
        if picks.allSatisfy({ (p: RainAskPick) -> Bool in rainSure(p) }) { return "換了可以復原。" }
        return "標「\(RAIN_ASK_UNCHECKED)」的，去之前自己查一下。換了可以復原。"
    }

    /// 換上的名字、當地名、須知、換掉誰和多遠、在不在室內核對過沒有
    private func row(_ p: RainAskPick) -> some View {
        let place: AiPlace = p.idea.place
        let about: String? = p.idea.packId == nil ? place.tip : askPackLine(p.idea, trip)
        return VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
            DomyText(nameGlued(place.n), .headline)
            if let kr = otherName(place.kr, than: place.n) {
                DomyText(kr, .footnote, tone: .secondary)
            }
            if let about {
                DomyText(about, .subheadline)
            }
            DomyText(rainAskLine(p), .footnote, tone: .secondary)
            if !rainSure(p) {
                DomyText(RAIN_ASK_UNCHECKED, .footnote, tone: .secondary)
            }
        }
        .fillLeading()
        .padding(.vertical, T.Space.s3)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("rain-ask-row-\(p.outId)")
    }

    /// 找好了、沒找到，用聽的也要知道
    private func announce(_ old: AskStage, _ now: AskStage) {
        guard case .waiting = old else { return }
        var text: String = "找好了"
        switch now {
        case .empty: text = store.askRun(key).lost ? ASK_MAP_NONE : RAIN_ASK_NONE
        case .failed: text = "AI 沒有回好，這一天沒有動。"
        case .changed: text = ASK_CHANGED
        case .waiting: return
        case .idle, .consent:
            // 接著要查地圖、或句數用完的，還沒有結果
            if store.rainPicks(day).isEmpty {
                if !store.rainAllIndoor(day) { return }
                text = RAIN_ASK_INDOOR
            }
        }
        UIAccessibility.post(notification: .announcement, argument: text)
    }
}
