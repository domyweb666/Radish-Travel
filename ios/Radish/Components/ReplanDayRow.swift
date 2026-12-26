// 「重排這一天」那一列。day 是要重排的那一天。
// 放在調整這天半頁（Sheets/DaySheet.swift）自己一張白卡裡，標題下面一行講鎖住的站不會動。
// 叫得到 AI：開 DayAskSheet，按了才問，排好先列出拿掉誰、換上誰，按確定才換（規則在 RadishCore/DayAsk.swift）。
// 叫不到 AI、或這天一個位子都沒有：手機自己排（RadishCore/ReplanDay.swift），照實寫沒有問 AI。
// 這天沒有還能排的時段（過了、都在路上）、已經回來了，就不出現。
// 手機排的會拿掉站時，一樣先列出來（ReplanConfirmSheet），按確定才換，換的就是列的那一版（多米 2026-12-26 點頭）。
// 這趟的設定改了要整趟重排（Sheets/TripSettingsSheet.swift）也用同一張確認。
import SwiftUI
import UIKit

struct ReplanDayRow: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    let day: Int
    /// 手機排好、等使用者看過的那一版
    @State private var asking: ReplanReady? = nil
    /// 按了確定、等確認那張收起來才換的。兩個動畫不要撞在一起
    @State private var going: ReplanReady? = nil
    /// 請 AI 排的那張開著
    @State private var asksAI: Bool = false
    /// 在那張按了「用手機排」，等它收起來才排
    @State private var phoneNext: Bool = false
    /// 看過、不要那一版：等那張收起來才丟，不然收的時候會閃回問之前的樣子
    @State private var dropNext: Bool = false
    /// going 是 AI 排的
    @State private var goingAI: Bool = false

    var body: some View {
        if let trip = store.s.trip, store.phase != Phase.done, canReplanDay(trip, day, store.dayNow) {
            StopMenuRow(title: "重排這一天", note: "鎖住的站不會動，排完可以復原") {
                store.dayTidy(day)
                if store.dayAsksAI(day) {
                    asksAI = true
                } else {
                    replan()
                }
            }
            .accessibilityIdentifier("day-replan")
            .sheet(item: $asking, onDismiss: { confirmed() }) { (ready: ReplanReady) in
                ReplanConfirmSheet(
                    title: "第 \(day) 天會換掉 \(ready.gone.count) 站", gone: ready.gone, showsDay: false,
                    note: "\(ASK_PHONE_NOTE)。拿掉的不會放進下次再來。換了可以復原。", fresh: ready.fresh,
                    close: { asking = nil }
                ) {
                    going = ready
                    asking = nil
                }
                .environment(store)
                .tint(C.accent)
            }
            // 掛在背景上：同一個元件掛兩張半頁，有的版本只認後面那張
            .background {
                Color.clear
                    .sheet(isPresented: $asksAI, onDismiss: { askClosed() }) {
                        DayAskSheet(
                            day: day, trip: trip,
                            onPhone: {
                                phoneNext = true
                                asksAI = false
                            },
                            onGo: { (ready: ReplanReady) in
                                goingAI = true
                                going = ready
                                asksAI = false
                            },
                            onDrop: {
                                dropNext = true
                                asksAI = false
                            },
                            onClose: { asksAI = false }
                        )
                        .environment(store)
                        .tint(C.accent)
                    }
            }
        }
    }

    private func askClosed() {
        if dropNext {
            dropNext = false
            store.dayDrop(day)
        }
        if phoneNext {
            phoneNext = false
            replan()
        } else {
            confirmed()
        }
    }

    /// 手機排。先在複本上排：沒有別的可以換就只講原因，不多一步復原。沒有站會被拿掉就直接換，有的話先列出來
    private func replan() {
        guard let before = store.s.trip else { return }
        let at: TripNow? = store.dayNow
        var next: AppState = store.s
        let said: String? = replanDay(&next, day, at).map { (text: String) -> String in
            return dayPhoneSaid(text, pack: before.hasPack)  // city-ok: 只換手機排好那句怎麼寫
        }
        guard let trip = next.trip, trip != before else {
            if let said { store.say(said) }
            return
        }
        let ready: ReplanReady = ReplanReady(
            before: before, checks: store.s.checks, at: at, next: trip, gone: replanGone(store.s, next), said: said,
            fresh: replanFresh(before, trip))
        if ready.gone.isEmpty {
            swap(ready, ai: false)
        } else {
            asking = ready
        }
    }

    private func confirmed() {
        guard let ready = going else { return }
        let ai: Bool = goingAI
        going = nil
        goingAI = false
        if ai { store.dayDrop(day) }
        if replanStill(store.s, ready, store.dayNow) {
            swap(ready, ai: ai)
        } else {
            store.say(REPLAN_STALE)
        }
    }

    /// 整份換上去，復原一次就回來。AI 排的，新的站在背景查地圖
    private func swap(_ ready: ReplanReady, ai: Bool) {
        store.act(undoable: true, marking: ai ? MarkSource.ai : MarkSource.shuffle) { (d: inout AppState) -> String? in
            d.trip = ready.next
            return ready.said
        }
        if ai { store.vetStart() }
        sheets.close()
    }
}

/// 請 AI 換第 day 天的排法：按了才問、等、沒回好；排好了換成確認那張
struct DayAskSheet: View {
    @Environment(AppStore.self) private var store
    let day: Int
    let trip: Trip
    let onPhone: () -> Void
    let onGo: (ReplanReady) -> Void
    /// 看過、不要這一版：下次打開重新問
    let onDrop: () -> Void
    let onClose: () -> Void

    private let failed: String = "AI 沒有回好，這一天沒有動。"

    private var key: String {
        return store.dayKey(day)
    }

    var body: some View {
        let run: AskRun = store.askRun(key)
        Group {
            if let ready = store.dayReady(day) {
                confirm(ready)
            } else {
                SheetScaffold("重排第 \(day) 天", onClose: onClose) {
                    if case .consent(let dest, let moved) = run.stage {
                        AskConsentBlock(
                            key: key, dest: dest, moved: moved, what: "要重排的是第幾天、哪幾站不能動", prefix: "day-ask"
                        ) {
                            store.dayAsk(day)
                        }
                    } else {
                        page(run)
                    }
                }
            }
        }
        // 沒按同意就滑掉：當成先不要
        .onDisappear { store.askDecline(key) }
        .onChange(of: run.stage) { (old: AskStage, now: AskStage) in
            announce(old, now)
        }
    }

    @ViewBuilder
    private func page(_ run: AskRun) -> some View {
        DomyText(DAY_ASK_WHEN, .subheadline, tone: .secondary)
            .accessibilityIdentifier("day-ask-when")
        if case .waiting(let since) = run.stage {
            AskWaitCard(since: since, prefix: "day-ask")
        } else {
            AskStatusCard(stage: run.stage, none: DAY_ASK_NONE, failed: failed, prefix: "day-ask")
            AskGoBlock(
                key: key, trip: trip, title: "請 AI 重排這一天", again: "請 AI 重排這一天", prefix: "day-ask", onPhone: onPhone,
                phoneNote: dayPhoneNote(pack: trip.hasPack)  // city-ok: 只換說明，用手機排每個城市都有
            ) {
                store.dayAsk(day)
            }
        }
    }

    private func confirm(_ ready: ReplanReady) -> some View {
        return ReplanConfirmSheet(
            title: dayAskTitle(day, gone: ready.gone.count, fresh: ready.fresh.count), gone: ready.gone,
            showsDay: false, note: dayAskNote(gone: ready.gone, fresh: ready.fresh), fresh: ready.fresh,
            moved: ready.moved, cut: ready.cut, warn: dayAskEatNote(tripOwnSettings(store.s), ready.fresh),
            close: onDrop
        ) {
            onGo(ready)
        }
    }

    /// 排好了、沒排成，用聽的也要知道
    private func announce(_ old: AskStage, _ now: AskStage) {
        guard case .waiting = old else { return }
        var text: String = "排好了"
        switch now {
        case .empty: text = DAY_ASK_NONE
        case .failed: text = failed
        case .changed: text = ASK_CHANGED
        case .idle, .consent, .waiting: break
        }
        // 回到 idle 但沒有排好的：句數用完
        if now == AskStage.idle && store.dayReady(day) == nil { return }
        UIAccessibility.post(notification: .announcement, argument: text)
    }
}

/// 重排之前先列出會換掉哪幾站。按「先不要」、往下滑關掉都是什麼都不變
struct ReplanConfirmSheet: View {
    let title: String
    let gone: [Found]
    /// 整趟重排要寫是第幾天的；只重排一天只寫時段
    let showsDay: Bool
    let note: String
    /// 換上哪幾站
    var fresh: [Found] = []
    /// 留著、換了時段的
    var moved: [ReplanMove] = []
    /// AI 提了、手機沒排的
    var cut: [String] = []
    /// 要先注意的（過敏）
    var warn: String? = nil
    let close: () -> Void
    let go: () -> Void

    var body: some View {
        SheetScaffold(title, onClose: close) {
            DomyText(sentenceGlued(note), .subheadline, tone: .secondary)
                .accessibilityLabel(note)
                .accessibilityIdentifier("replan-note")
            if let warn {
                DomyText(sentenceGlued(warn), .subheadline, tone: .destructive)
                    .accessibilityLabel(warn)
                    .accessibilityIdentifier("replan-warn")
            }
            if !fresh.isEmpty {
                DomySection("換上") {
                    ForEach(fresh, id: \.it.id) { (x: Found) in
                        TextRow(x.it.n, note: "\(when(x))・\(aiTag(x.it) ?? factLabel(factOf(x.it.id)))")
                            .accessibilityElement(children: .combine)
                            .accessibilityIdentifier("replan-new-\(x.it.id)")
                    }
                }
            }
            if !moved.isEmpty {
                DomySection("換時段") {
                    ForEach(moved) { (x: ReplanMove) in
                        TextRow(x.n, note: "\(PART[need: x.from])換到\(PART[need: x.to])")
                            .accessibilityElement(children: .combine)
                            .accessibilityIdentifier("replan-move-\(x.id)")
                    }
                }
            }
            if !gone.isEmpty {
                // 只有拿掉的時候，標題已經講了，不用再放一次小標
                DomySection(fresh.isEmpty && moved.isEmpty ? nil : "拿掉") {
                    ForEach(gone, id: \.it.id) { (x: Found) in
                        TextRow(x.it.n, note: when(x))
                            .accessibilityElement(children: .combine)
                            .accessibilityIdentifier("replan-gone-\(x.it.id)")
                    }
                }
            }
            if !cut.isEmpty {
                DomySection("AI 提了、沒有排的") {
                    ForEach(Array(cut.enumerated()), id: \.offset) { _, line in
                        DomyText(line, .subheadline, tone: .secondary)
                            .fillLeading()
                            .padding(.vertical, T.Space.s3)
                    }
                }
            }
            DomyButton("確定，重排", fullWidth: true) {
                go()
            }
            .accessibilityIdentifier("replan-go")
            DomyButton("先不要", variant: .secondary, fullWidth: true) {
                close()
            }
            .accessibilityIdentifier("replan-cancel")
        }
    }

    private func when(_ x: Found) -> String {
        let part: String = PART[need: x.s.part]
        return showsDay ? "第 \(x.s.day) 天\(part)" : part
    }
}
