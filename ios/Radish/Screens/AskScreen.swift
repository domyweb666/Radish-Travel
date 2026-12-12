// 「問 AI」分頁（S04，線框 A14，改版研究 2026-11-28 5-4、5-5、5-6）：這趟的整段對話，最新的在最下面。
// 最上面一行「這句問：第 3 天・12/18（五）」點了換天（只影響下一句），旁邊「到這趟看這天」切到這趟分頁那一天。
// 說法是對話裡的兩行卡（第一行那句話、第二行按了會怎樣、右邊送出圓），點了直接送出。沒接 AI 時列手機聽得懂的幾句，
// 下面一張淡橘卡「填 Claude API 金鑰」直接開金鑰頁。
// 手機答的那則標「手機算的，沒有問 AI」。輸入列在最下面、分頁列上面，跟這一天最下面那一列是同一串對話。
// 原本是從這趟打開的彈出卡（mobile/src/sheets/ChatSheet.tsx），片 3 搬成分頁；一則一則的樣子在 Sheets/ReplySheet.swift。
// AI 端點：AI_ENDPOINT（Chat.swift）在 app 啟動時從 Info.plist 讀進來，已經是完整網址。
import SwiftUI

/// 捲到底用的記號
private let ASK_END: String = "ask-end"
/// 同意卡出現時捲到卡頂用的記號
private let ASK_CONSENT: String = "ask-consent"
/// 講過話之後，對話最後面最多放幾張還沒講過的說法卡
private let ASK_MORE_CARDS: Int = 2

/// 放出來的一張說法卡。index 是在整份清單裡第幾張，無障礙代號用它（chat-hint-N），不會因為收掉講過的就換號
private struct ShownCard: Identifiable {
    let index: Int
    let card: SayCard
    var id: Int { index }
}

struct AskScreen: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav
    /// 「填 Claude API 金鑰」打開的金鑰頁（跟平常的我那一列同一張）
    @State private var keyOpen: Bool = false
    @State private var backup: String = ""
    @State private var importErr: String?

    init() {}

    /// 這句問第幾天：跟著這趟分頁最後看的那一天；還沒換過天就是今天（旅途中）或第 1 天
    private func askDay(_ trip: Trip) -> Int {
        var today: Int? = nil
        if case .trip(let d)? = store.phase { today = d }
        return max(1, min(nav.tripDay ?? today ?? 1, trip.days))
    }

    /// 說法卡。沒接 AI 的時候是本機指令聽得懂的（Chat.swift 的 localSayCards）
    private func cards(_ trip: Trip) -> [SayCard] {
        let day: Int = askDay(trip)
        if store.aiOn { return aiSayCards(day: day) }
        return localSayCards(trip, store.s.seeds, store.talkNowPublic, day: day)
    }

    /// 要放出來的說法卡。還沒講過話全放；講過之後只放還沒講過的，最多 ASK_MORE_CARDS 張
    private func shownCards(_ trip: Trip) -> [ShownCard] {
        let all: [SayCard] = cards(trip)
        var out: [ShownCard] = []
        for (i, c) in all.enumerated() {
            out.append(ShownCard(index: i, card: c))
        }
        if store.s.chat.isEmpty { return out }
        let mine: [ChatMsg] = store.s.chat.filter { (m: ChatMsg) -> Bool in m.r == .me }
        let said: Set<String> = Set(mine.map { (m: ChatMsg) -> String in m.t })
        let left: [ShownCard] = out.filter { (x: ShownCard) -> Bool in !said.contains(x.card.say) }
        return Array(left.prefix(ASK_MORE_CARDS))
    }

    /// 這句現在能不能送：沒在等上一句；送不出去給 AI 的時候，只有手機答得出的能送（跟 TalkBar 同一套）
    private func canSay(_ say: String, _ target: TalkTarget) -> Bool {
        if store.talkBusy { return false }
        if store.talkHold != nil && store.talkNeedsAI(say, target: target) { return false }
        return true
    }

    private func say(_ text: String, _ target: TalkTarget) {
        if !canSay(text, target) { return }
        if store.talk(text, target: target) {
            store.keptBack(target)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s3) {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                TopActions()
                DomyText("問 AI 旅程", .largeTitle)
                    .accessibilityAddTraits(.isHeader)
                // 這趟問最多的是什麼（照字猜的分類）。問不到幾句不顯示，收起來之後在去過的那一趟也看得到
                if store.s.trip != nil, let top = askSummaryLine(store.s.chat) {
                    DomyText(top, .footnote, tone: .secondary, lines: 2)
                        .accessibilityLabel(top + "照你問的字猜的分類。")
                        .accessibilityIdentifier("ask-top")
                }
            }
            .padding(.horizontal, T.Size.screenMargin)
            if let trip = store.s.trip {
                looking(trip)
                    .padding(.horizontal, T.Size.screenMargin)
                talk(trip)
            } else {
                empty
            }
        }
        .padding(.top, T.Space.s2)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(C.canvas.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if let trip = store.s.trip {
                let day: Int = askDay(trip)
                TalkBar(label: "第 \(day) 天", target: .day(day), ids: "chat", hints: [], images: true) {}
            }
        }
        .sheet(isPresented: $keyOpen) {
            MeEditorSheet(kind: .claude, backup: $backup, importErr: $importErr, close: { keyOpen = false })
                .environment(store)
                .tint(C.accent)
        }
    }

    private var empty: some View {
        DomyEmptyState(
            icon: IconPaths.tabAsk,
            title: "還沒有這趟",
            message: "先在「這趟」排好一趟，再來這裡跟 AI 講要怎麼改。",
            actionTitle: "去排一趟",
            action: { nav.show(.trip) }
        )
        .padding(.horizontal, T.Size.screenMargin)
        .padding(.bottom, tabBarClearance)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// 這句問：第 N 天・日期（點了換天）、到這趟看這天
    private func looking(_ trip: Trip) -> some View {
        let day: Int = askDay(trip)
        let days: [Int] = trip.days >= 1 ? Array(1...trip.days) : []
        return HStack(spacing: T.Space.s2) {
            Menu {
                ForEach(days, id: \.self) { (d: Int) in
                    Button("第 \(d) 天・\(tripDayLabel(trip, d))") {
                        Haptic.select()
                        nav.tripDay = d
                    }
                }
            } label: {
                HStack(spacing: T.Space.s1) {
                    DomyText("這句問：第 \(day) 天・\(tripDayLabel(trip, day))", .subheadline, weight: .semibold, lines: 1)
                    Image(systemName: "chevron.down")
                        .font(T.TypeScale.footnote.font.weight(.semibold))
                        .foregroundStyle(C.textSecondary)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: T.Size.touch)
                .contentShape(Rectangle())
            }
            .accessibilityLabel("這句問第 \(day) 天，點了換天")
            .accessibilityIdentifier("ask-day")
            Spacer(minLength: 0)
            DomyButton("到這趟看這天", variant: .secondary, size: .compact) {
                nav.tripDay = day
                nav.show(.trip)
            }
            .accessibilityIdentifier("ask-see-day")
        }
    }

    /// 中間的對話。有新的一則、或開始等回覆時捲到底；同意卡出現時捲到卡頂
    private func talk(_ trip: Trip) -> some View {
        let target: TalkTarget = .day(askDay(trip))
        let shown: [ShownCard] = shownCards(trip)
        return ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: T.Space.s2) {
                    intro
                    ForEach(Array(store.s.chat.enumerated()), id: \.offset) { index, m in
                        line(index, m)
                    }
                    if store.talkBusy {
                        TalkNote(text: "想一下…")
                    }
                    if case .consent(let text, _) = store.talkStage {
                        Card {
                            TalkConsent(text: text) {}
                        }
                        .id(ASK_CONSENT)
                    } else {
                        ForEach(shown) { (x: ShownCard) in
                            SayCardRow(card: x.card, enabled: canSay(x.card.say, target)) {
                                say(x.card.say, target)
                            }
                            .accessibilityIdentifier("chat-hint-\(x.index)")
                        }
                        if !store.aiOn {
                            keyCard
                        }
                    }
                    Color.clear.frame(height: 0).id(ASK_END)
                }
                .padding(.horizontal, T.Size.screenMargin)
                .padding(.vertical, T.Space.s2)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollDismissesKeyboard(.interactively)
            .frame(maxHeight: .infinity)
            .onAppear { toEnd(proxy) }
            .onChange(of: store.s.chat.count) { _, _ in toEnd(proxy) }
            .onChange(of: store.talkStage) { _, now in
                if case .consent = now {
                    toConsent(proxy)
                } else {
                    toEnd(proxy)
                }
            }
        }
    }

    /// 最上面一行小字。還沒接 AI 時只講一句，下面就是手機聽得懂的說法卡
    private var intro: some View {
        let remote: String = "想改、想問，直接講。改完會列出動了哪幾站，可以復原。AI 不知道即時的營業時間和票價，去之前查一下。"
        let local: String = "還沒接上 AI，手機聽得懂這幾句。"
        return TalkNote(text: store.aiOn ? remote : local)
    }

    /// 沒接 AI 時最下面那張淡橘卡：想問別的要先接 AI，按鈕直接開金鑰頁
    private var keyCard: some View {
        Card(tone: .tint) {
            DomyText("想問別的，像雨天備案，要先接上 AI。", .subheadline)
            DomyButton("填 Claude API 金鑰", variant: .secondary, size: .compact) {
                keyOpen = true
            }
            .accessibilityIdentifier("chat-open-key")
        }
        .padding(.top, T.Space.s2)
    }

    @ViewBuilder private func line(_ index: Int, _ m: ChatMsg) -> some View {
        switch m.r {
        case .me:
            mine(index, m)
        case .ai:
            TalkAnswer(index: index, m: m, inline: true, seeDay: { (d: Int) in
                nav.tripDay = d
                nav.show(.trip)
            })
        case .sys:
            TalkNote(text: m.t)
        }
    }

    /// 我說的那句。沒收到回覆的，最後一句可以再送一次
    @ViewBuilder private func mine(_ index: Int, _ m: ChatMsg) -> some View {
        TalkMine(text: m.t, imgs: m.imgs)
        if m.failed != nil {
            VStack(alignment: .trailing, spacing: T.Space.s1) {
                DomyText("這句沒有收到回覆，這趟沒有動。", .footnote, tone: .secondary, align: .trailing)
                if index == store.lastTalk {
                    if let line = store.talkAgainWhy {
                        DomyText(line, .footnote, tone: .secondary, align: .trailing)
                            .accessibilityIdentifier("chat-again-why")
                    }
                    DomyButton("再送一次", variant: .secondary, size: .compact, disabled: store.talkBusy) {
                        store.retryTalk(index)
                    }
                    .accessibilityIdentifier("chat-retry")
                }
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }

    @MainActor
    private func toEnd(_ proxy: ScrollViewProxy) {
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(T.Motion.pressDuration))
            withAnimation(Motion.transition) {
                proxy.scrollTo(ASK_END, anchor: .bottom)
            }
        }
    }

    /// 同意卡出現：捲到卡頂，先看到「送出之前，先講清楚」（改版研究第 3 項）
    @MainActor
    private func toConsent(_ proxy: ScrollViewProxy) {
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(T.Motion.pressDuration))
            withAnimation(Motion.transition) {
                proxy.scrollTo(ASK_CONSENT, anchor: .top)
            }
        }
    }
}
