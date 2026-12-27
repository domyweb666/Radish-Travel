// 「換一個」的半頁內容（2026-12-26）：請 AI 找三個，點一個換上去，每個城市同一張。首爾叫不到 AI、或按了「用手機排」，才換成三張牌（StopSwapPane）。
// 狀態和動作在 App/AppStore+SwapAsk.swift、AppStore+AskOnce.swift，等待、按鈕、同意那幾塊在 Components/AskOnceViews.swift，外面是 StopSwapSheet（Sheets/StopMenuSheet.swift）。
// 打開不會自己去問：按了才送，按之前看得到會用掉一句。找到的留著，關掉再開還在。
import SwiftUI
import UIKit

struct StopSwapAskPane: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize
    let it: Stop
    let trip: Trip
    /// 點了一個（true）、沒換成（false）：外面先把這一站凍住，換上去的那一下才不會閃成「不在這趟裡了」
    let onHold: (Bool) -> Void
    /// 換好了
    let onDone: () -> Void
    /// 「用手機排」：換成三張牌。沒有資料包的城市是 nil
    let onPhone: (() -> Void)?
    /// 「自己加一站」：叫不到 AI、又沒有牌可以發的城市才有
    let onOwn: (() -> Void)?
    let onClose: () -> Void

    init(
        it: Stop, trip: Trip, onHold: @escaping (Bool) -> Void, onDone: @escaping () -> Void,
        onPhone: (() -> Void)?, onOwn: (() -> Void)?, onClose: @escaping () -> Void
    ) {
        self.it = it
        self.trip = trip
        self.onHold = onHold
        self.onDone = onDone
        self.onPhone = onPhone
        self.onOwn = onOwn
        self.onClose = onClose
    }

    private var key: String {
        return store.swapKey(it.id)
    }

    private var detents: Set<PresentationDetent> {
        if typeSize.isAccessibilitySize { return [.large] }
        return [.fraction(SWAP_SHEET_FRACTION), .large]
    }

    var body: some View {
        let run: AskRun = store.askRun(key)
        SheetScaffold("換掉\(it.n)", onClose: onClose) {
            if case .consent(let dest, let moved) = run.stage {
                AskConsentBlock(
                    key: key, dest: dest, moved: moved, what: "要換的是哪一站、它大概在哪，請 AI 找三個附近的",
                    prefix: "swap-ask"
                ) {
                    store.swapAsk(it.id)
                }
            } else {
                page(run)
            }
        }
        .presentationDetents(detents)
        // 沒按同意就滑掉：當成先不要
        .onDisappear { store.askDecline(key) }
        .onChange(of: run.stage) { (old: AskStage, now: AskStage) in
            announce(old, now)
        }
    }

    /// 找好了、沒找到，用聽的也要知道
    private func announce(_ old: AskStage, _ now: AskStage) {
        guard case .waiting = old else { return }
        var text: String = "找好了"
        switch now {
        case .empty: text = store.askRun(key).lost ? ASK_MAP_NONE : SWAP_ASK_NONE
        case .failed: text = "AI 沒有回好，這一站沒有動。"
        case .changed: text = ASK_CHANGED
        case .idle, .consent, .waiting: break
        }
        // 回到 idle 但沒有候選、或句數用完：不是找好了
        if now == AskStage.idle && (store.askRun(key).ideas.isEmpty || store.talkHold == TalkHold.quota) { return }
        UIAccessibility.post(notification: .announcement, argument: text)
    }

    /* ---------- 找之前、等、找到的 ---------- */

    @ViewBuilder
    private func page(_ run: AskRun) -> some View {
        if !whenLine.isEmpty {
            DomyText(whenLine, .subheadline, tone: .secondary)
                .accessibilityIdentifier("swap-ask-when")
        }
        if !run.ideas.isEmpty {
            DomySection(footer: footer(run.ideas)) {
                ForEach(Array(run.ideas.enumerated()), id: \.element.id) { i, idea in
                    row(idea, i, run)
                }
            }
        }
        if let note = run.note {
            DomyText(note, .subheadline)
                .accessibilityIdentifier("swap-ask-note")
        }
        if case .waiting(let since) = run.stage {
            AskWaitCard(since: since, prefix: "swap-ask")
        } else {
            AskStatusCard(
                stage: run.stage, none: run.lost ? ASK_MAP_NONE : SWAP_ASK_NONE, failed: "AI 沒有回好，這一站沒有動。",
                prefix: "swap-ask")
            AskGoBlock(
                key: key, trip: trip, title: "請 AI 找三個", again: "都不要，再找三個", has: !run.ideas.isEmpty,
                prefix: "swap-ask", onPhone: onPhone, onOwn: onOwn
            ) {
                store.swapAsk(it.id)
            }
        }
    }

    private var whenLine: String {
        var out: [String] = []
        if let at = findItem(trip, it.id)?.s { out.append("第 \(at.day) 天\(PART[need: at.part])") }
        // 這支手機問不到、或 AI 答不了這一趟：下面那張卡會講找不了，這裡不叫人去請 AI
        let off: AskOff? = store.askOff(trip)
        if off != AskOff.noAI && off != AskOff.notServed { out.append("請 AI 找三個附近、同類的，點一個就換") }
        return out.joined(separator: "・")
    }

    /// 有查過的、有沒查過的，分開講
    private func footer(_ ideas: [SwapIdea]) -> String {
        let packed: Int = ideas.filter { (i: SwapIdea) -> Bool in i.packId != nil }.count
        if packed == 0 { return "這幾個是 AI 找的，沒有核對過，去之前自己查一下。換了可以復原。" }
        if packed == ideas.count { return "這幾個是 AI 從整理好的資料裡挑的。換了可以復原。" }
        return "這幾個是 AI 找的。標「AI 加的」的沒有核對過，去之前自己查一下。換了可以復原。"
    }

    /// 一個候選：名字、當地名、須知（資料包的寫哪一帶、停多久、固定休哪天）、多遠、小標。整列點了就換
    private func row(_ idea: SwapIdea, _ index: Int, _ run: AskRun) -> some View {
        let p: AiPlace = idea.place
        let facts: [String] = [swapAwayLine(idea, trip, it.id, store.s.settings), nearbyIdeaTag(idea)]
        // 資料包的須知沒核對過的不放在這裡，換上去之後一站頁會標清楚
        let about: String? = idea.packId == nil ? p.tip : askPackLine(idea, trip)
        let last: String = facts.joined(separator: "・")
        let mine: Bool = run.taking == idea.id
        let spoken: String = [p.n, otherName(p.kr, than: p.n) ?? "", about ?? "", last].filter { (x: String) -> Bool in !x.isEmpty }
            .joined(separator: "，")
        var busy: Bool = run.taking != nil
        if case .waiting = run.stage { busy = true }
        return Button {
            if TouchTravel.dragged { return }
            take(idea)
        } label: {
            HStack(spacing: T.Space.s3) {
                VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
                    DomyText(nameGlued(p.n), .headline)
                    if let kr = otherName(p.kr, than: p.n) {
                        DomyText(kr, .footnote, tone: .secondary)
                    }
                    if let about {
                        DomyText(about, .subheadline)
                    }
                    DomyText(mine ? "在地圖上查一下…" : last, .footnote, tone: .secondary)
                }
                .fillLeading()
                if mine {
                    ProgressView().tint(C.accent)
                } else {
                    Chevron()
                }
            }
            .padding(.vertical, T.Space.s3)
            .frame(minHeight: T.Size.row)
            .padding(.horizontal, T.Space.s4)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
        .disabled(busy)
        .padding(.horizontal, -T.Space.s4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityHint("換成這一個")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("swap-ask-row-\(index)")
    }

    private func take(_ idea: SwapIdea) {
        let app: AppStore = store
        let stopId: String = it.id
        onHold(true)
        Task { @MainActor in
            if await app.swapTake(stopId, idea) {
                onDone()
            } else {
                onHold(false)
            }
        }
    }
}

/// 三張牌上面那一行：這是手機自己排的，沒有問 AI。句數用完的，旁邊放通行證。
/// cards 是 false（一張牌都沒有）就只在句數用完時出現
struct SwapPhoneLine: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize
    var cards: Bool = true

    private var row: AnyLayout {
        if typeSize.isAccessibilitySize {
            return AnyLayout(VStackLayout(alignment: .leading, spacing: T.Space.s1))
        }
        return AnyLayout(HStackLayout(spacing: T.Space.s3))
    }

    var body: some View {
        let empty: Bool = store.talkHold == TalkHold.quota
        if cards && !empty {
            DomyText(ASK_PHONE_NOTE, .footnote, tone: .secondary)
                .accessibilityIdentifier("stop-swap-phone")
        } else if empty {
            row {
                DomyText(
                    cards ? "\(ASK_PHONE_NOTE)。\(askOffText(.quota))" : askOffText(.quota), .footnote, tone: .secondary
                )
                .fillLeading()
                .accessibilityIdentifier("stop-swap-phone")
                DomyButton("買這趟通行證", variant: .secondary, size: .compact) {
                    store.openPass()
                }
                .accessibilityIdentifier("stop-swap-pass")
            }
        }
    }
}
