// 沒有資料包的城市「換一個」的半頁內容（2026-12-26）：請 AI 找三個，點一個換上去。首爾的是 StopSwapPane（三張牌），不走這裡。
// 狀態和動作在 App/AppStore+SwapAsk.swift，外面是 StopSwapSheet（Sheets/StopMenuSheet.swift）。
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
    let onClose: () -> Void

    init(
        it: Stop, trip: Trip, onHold: @escaping (Bool) -> Void, onDone: @escaping () -> Void,
        onClose: @escaping () -> Void
    ) {
        self.it = it
        self.trip = trip
        self.onHold = onHold
        self.onDone = onDone
        self.onClose = onClose
    }

    private var detents: Set<PresentationDetent> {
        if typeSize.isAccessibilitySize { return [.large] }
        return [.fraction(0.84), .large]  // domy-ignore: 跟首爾的換一個（StopSwapPane）一樣高
    }

    var body: some View {
        let run: SwapAskRun = store.swapRun(it.id)
        SheetScaffold("換掉\(it.n)", onClose: onClose) {
            if case .consent(let dest, let moved) = run.stage {
                consent(dest, moved)
            } else {
                page(run)
            }
        }
        .presentationDetents(detents)
        // 沒按同意就滑掉：當成先不要
        .onDisappear { store.swapDecline(it.id) }
        .onChange(of: run.stage) { (old: SwapAskStage, now: SwapAskStage) in
            announce(old, now)
        }
    }

    /// 找好了、沒找到，用聽的也要知道
    private func announce(_ old: SwapAskStage, _ now: SwapAskStage) {
        guard case .waiting = old else { return }
        var text: String = "找好了"
        switch now {
        case .empty: text = SWAP_ASK_NONE
        case .failed: text = "AI 沒有回好，這一站沒有動。"
        case .idle, .consent, .waiting: break
        }
        // 回到 idle 但沒有候選、或句數用完：不是找好了
        if now == SwapAskStage.idle && (store.swapRun(it.id).ideas.isEmpty || store.talkHold == TalkHold.quota) { return }
        UIAccessibility.post(notification: .announcement, argument: text)
    }

    /* ---------- 找之前、等、找到的 ---------- */

    @ViewBuilder
    private func page(_ run: SwapAskRun) -> some View {
        DomyText(whenLine, .subheadline, tone: .secondary)
            .accessibilityIdentifier("swap-ask-when")
        if !run.ideas.isEmpty {
            DomySection(footer: "這幾個是 AI 找的，沒有核對過，去之前自己查一下。換了可以復原。") {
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
            waiting(since)
        } else {
            status(run.stage)
            askBlock(run)
        }
    }

    private var whenLine: String {
        let how: String = "請 AI 找三個附近、同類的，點一個就換"
        guard let at = findItem(trip, it.id)?.s else { return how }
        return "第 \(at.day) 天\(PART[need: at.part])・\(how)"
    }

    /// 一個候選：名字、當地名、須知、多遠、小標。整列點了就換
    private func row(_ idea: SwapIdea, _ index: Int, _ run: SwapAskRun) -> some View {
        let p: AiPlace = idea.place
        var facts: [String] = [SWAP_ASK_TAG]
        if let away = swapAwayText(idea.away) { facts.insert(away, at: 0) }
        let last: String = facts.joined(separator: "・")
        let mine: Bool = run.taking == idea.id
        let spoken: String = [p.n, p.kr ?? "", p.tip ?? "", last].filter { (x: String) -> Bool in !x.isEmpty }
            .joined(separator: "，")
        var busy: Bool = run.taking != nil
        if case .waiting = run.stage { busy = true }
        return Button {
            take(idea)
        } label: {
            HStack(spacing: T.Space.s3) {
                VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
                    DomyText(nameGlued(p.n), .headline)
                    if let kr = p.kr, kr != p.n {
                        DomyText(kr, .footnote, tone: .secondary)
                    }
                    if let tip = p.tip {
                        DomyText(tip, .subheadline)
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

    private func waiting(_ since: Date) -> some View {
        Card {
            HStack(spacing: T.Space.s3) {
                ProgressView()
                    .tint(C.accent)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
                    DomyText("AI 在想…", .headline)
                        .accessibilityIdentifier("swap-ask-waiting")
                    TimelineView(.periodic(from: since, by: 1)) { context in
                        DomyText(
                            wholeWaitedText(Int(context.date.timeIntervalSince(since))), .subheadline, tone: .secondary,
                            numeric: true)
                    }
                    DomyText("可以先關掉，等一下再打開看。", .footnote, tone: .secondary)
                }
                .fillLeading()
            }
        }
    }

    /// 上一次沒成、沒找到：照實講，這一站沒有動
    @ViewBuilder
    private func status(_ stage: SwapAskStage) -> some View {
        switch stage {
        case .empty:
            Card { DomyText(SWAP_ASK_NONE) }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("swap-ask-none")
        case .failed(let why):
            Card {
                DomyText("AI 沒有回好，這一站沒有動。")
                if let why {
                    DomyText(why, .subheadline, tone: .secondary)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("swap-ask-failed")
        case .idle, .consent, .waiting:
            EmptyView()
        }
    }

    /// 按了才送的那一顆，下面寫會用掉一句。沒網路講原因；句數用完放買通行證
    @ViewBuilder
    private func askBlock(_ run: SwapAskRun) -> some View {
        let hold: TalkHold? = store.talkHold
        VStack(spacing: T.Space.s2) {
            if hold == TalkHold.quota {
                DomyText("這趟的 AI 句數用完了。", .subheadline, tone: .secondary, align: .center)
                    .accessibilityIdentifier("swap-ask-quota")
                DomyButton("買這趟通行證", variant: .secondary, fullWidth: true) {
                    store.openPass()
                }
                .accessibilityIdentifier("swap-ask-pass")
            } else {
                DomyButton(
                    askTitle(run), variant: run.ideas.isEmpty ? .primary : .plain,
                    disabled: hold != nil || run.taking != nil, fullWidth: true
                ) {
                    store.swapAsk(it.id)
                }
                .accessibilityIdentifier("swap-ask-go")
                if hold == TalkHold.offline {
                    DomyText(SWAP_ASK_OFFLINE, .footnote, tone: .destructive, align: .center)
                        .accessibilityIdentifier("swap-ask-offline")
                } else if let cost = swapCostText(store.talkLeft) {
                    DomyText(cost, .footnote, tone: .secondary, align: .center)
                        .accessibilityIdentifier("swap-ask-cost")
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func askTitle(_ run: SwapAskRun) -> String {
        if case .failed = run.stage { return "再送一次" }
        return run.ideas.isEmpty ? "請 AI 找三個" : "都不要，再找三個"
    }

    /* ---------- 第一次要送到這個地方 ---------- */

    /// 內容、順序、按鈕照聊天的同意頁（ReplySheet.swift 的 TalkConsent），同意記在同一個地方
    @ViewBuilder
    private func consent(_ dest: AIDest, _ moved: Bool) -> some View {
        DomyText("送出之前，先講清楚", .title3)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("swap-consent-title")
        if moved {
            DomyText("送去的地方剛剛換了，這句還沒送出去。看一下新的地方，同意再送。")
        } else if !store.s.aiAgreed.isEmpty {
            DomyText("送去的地方跟你之前同意的不一樣，所以再問一次。")
        }
        Card {
            ForEach(Array(aiWhereRows(dest).enumerated()), id: \.offset) { _, line in
                VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
                    DomyText(line.title, .body, tone: line.warn ? .destructive : .primary)
                    if let note = line.note {
                        DomyText(note, .footnote, tone: .secondary)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        PairLayout(spacing: T.Space.s2) {
            DomyButton("先不要", variant: .secondary, fullWidth: true) {
                store.swapDecline(it.id)
            }
            .accessibilityIdentifier("swap-consent-no")
            DomyButton("同意並送出", fullWidth: true) {
                store.swapAgree(it.id, dest)
            }
            .accessibilityIdentifier("swap-consent-yes")
        }
        DomyText("同意過的地方不再問。要收回，到「我」的「AI 和資料」，點「送給 AI 的資料」。", .footnote, tone: .secondary)
        DomySection("會送出的內容", footer: AI_NOT_SENT) {
            sendLine("要換的是哪一站、它大概在哪，請 AI 找三個附近的")
            ForEach(Array(AI_SENDS.enumerated()), id: \.offset) { _, line in
                sendLine(line)
            }
        }
    }

    private func sendLine(_ text: String) -> some View {
        DomyText(text, .subheadline)
            .fillLeading()
            .padding(.vertical, T.Space.s3)
    }
}
