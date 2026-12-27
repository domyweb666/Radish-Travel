// 請 AI 給候選的半頁共用的幾塊：等待、沒回好、按鈕、第一次的同意。換一站先用，重排一天、下雨、附近也用這幾塊。
// 狀態是 store.askRun(key)（App/AppStore+AskOnce.swift）。
// prefix 是識別碼的開頭（換一站是 swap-ask）：-waiting、-none、-failed、-changed、-go、-cost、-offline、-off、-quota、-pass、-phone、-own；
// 同意頁是 -consent-title、-consent-no、-consent-yes
import SwiftUI

/// 等 AI 的那一張卡
struct AskWaitCard: View {
    let since: Date
    let prefix: String

    var body: some View {
        Card {
            HStack(spacing: T.Space.s3) {
                ProgressView()
                    .tint(C.accent)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
                    DomyText("AI 在想…", .headline)
                        .accessibilityIdentifier("\(prefix)-waiting")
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
}

/// 上一次沒成、沒找到、行程改過：照實講。其他時候什麼都不畫
struct AskStatusCard: View {
    let stage: AskStage
    /// 沒找到時的那一句
    let none: String
    /// 沒回好時的那一句，要講清楚什麼沒有動（例：「AI 沒有回好，這一站沒有動。」）
    let failed: String
    let prefix: String

    var body: some View {
        switch stage {
        case .empty:
            card(none, nil, "none")
        case .failed(let why):
            card(failed, why, "failed")
        case .changed:
            card(ASK_CHANGED, nil, "changed")
        case .idle, .consent, .waiting:
            EmptyView()
        }
    }

    private func card(_ text: String, _ why: String?, _ id: String) -> some View {
        Card {
            DomyText(text)
            if let why {
                DomyText(why, .subheadline, tone: .secondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("\(prefix)-\(id)")
    }
}

/// 按了才送的那一顆，下面寫會用掉一句。叫不到 AI 時講原因，句數用完放通行證。
/// onPhone 是「用手機排」（這趟有資料包才給），onOwn 是「自己加一站」（沒有手機規則可退的才給）：
/// 叫不到、沒回好、沒找到、還沒同意送出去的時候才放，平常不放，免得兩顆很像
struct AskGoBlock: View {
    @Environment(AppStore.self) private var store
    let key: String
    let trip: Trip
    /// 第一次按的那一顆（例：「請 AI 找三個」）
    let title: String
    /// 已經有結果、再按一次的那一顆（例：「都不要，再找三個」）
    let again: String
    /// 已經有結果了：再按一次的那一顆退成次要的
    var has: Bool = false
    /// 還沒有結果、但不該催他再按的時候（下雨那張講了都在室內），第一次按的那一顆改用次要的樣子
    var calm: Bool = false
    let prefix: String
    var onPhone: (() -> Void)? = nil
    /// 「用手機排」下面的說明。沒有是 nil
    var phoneNote: String? = nil
    var onOwn: (() -> Void)? = nil
    let onAsk: () -> Void

    var body: some View {
        let run: AskRun = store.askRun(key)
        let off: AskOff? = store.askOff(trip)
        // 說明貼著它講的那一顆（8），下面的次要按鈕另外隔開（20）
        VStack(spacing: T.Space.s5) {
            VStack(spacing: T.Space.s2) {
                switch off {
                case .quota?:
                    reason(.quota, "quota")
                case .noAI?:
                    reason(.noAI, "off")
                case .notServed?:
                    reason(.notServed, "off")
                case .offline?:
                    ask(run, disabled: true)
                    DomyText(askOffText(.offline), .footnote, tone: .destructive, align: .center)
                        .accessibilityIdentifier("\(prefix)-offline")
                case nil:
                    ask(run, disabled: run.taking != nil)
                    if let cost = askCostText(store.talkLeft) {
                        DomyText(cost, .footnote, tone: .secondary, align: .center)
                            .accessibilityIdentifier("\(prefix)-cost")
                    }
                }
            }
            if off == .quota {
                DomyButton("買這趟通行證", variant: .secondary, fullWidth: true) {
                    store.openPass()
                }
                .accessibilityIdentifier("\(prefix)-pass")
            }
            if off != nil || stuck(run.stage) || !store.aiAgreedHere {
                if let onPhone {
                    VStack(spacing: T.Space.s2) {
                        DomyButton("用手機排", variant: .secondary, fullWidth: true, action: onPhone)
                            .accessibilityIdentifier("\(prefix)-phone")
                        if let phoneNote {
                            DomyText(phoneNote, .footnote, tone: .secondary, align: .center)
                                .accessibilityIdentifier("\(prefix)-phone-note")
                        }
                    }
                }
            }
            if off != nil, let onOwn {
                DomyButton("自己加一站", variant: .secondary, fullWidth: true, action: onOwn)
                    .accessibilityIdentifier("\(prefix)-own")
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func ask(_ run: AskRun, disabled: Bool) -> some View {
        let text: String = stuck(run.stage) ? "再試一次" : (has ? again : title)
        let look: ButtonVariant = has ? .plain : (calm ? .secondary : .primary)
        return DomyButton(text, variant: look, disabled: disabled, fullWidth: true, action: onAsk)
            .accessibilityIdentifier("\(prefix)-go")
    }

    private func reason(_ off: AskOff, _ id: String) -> some View {
        DomyText(askOffText(off), .subheadline, tone: .secondary, align: .center)
            .accessibilityIdentifier("\(prefix)-\(id)")
    }

    private func stuck(_ stage: AskStage) -> Bool {
        switch stage {
        case .failed, .empty, .changed: return true
        case .idle, .consent, .waiting: return false
        }
    }
}

/// 第一次要送到這個地方：內容、順序、按鈕照聊天的同意頁（ReplySheet.swift 的 TalkConsent），同意記在同一個地方。
/// what 是這一種另外多送的那一句；onYes 是再叫一次原本那個動作
struct AskConsentBlock: View {
    @Environment(AppStore.self) private var store
    let key: String
    let dest: AIDest
    let moved: Bool
    let what: String
    let prefix: String
    let onYes: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s4) {
            DomyText("送出之前，先講清楚", .title3)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("\(prefix)-consent-title")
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
                    store.askDecline(key)
                }
                .accessibilityIdentifier("\(prefix)-consent-no")
                DomyButton("同意並送出", fullWidth: true) {
                    store.askAgree(key, dest, again: onYes)
                }
                .accessibilityIdentifier("\(prefix)-consent-yes")
            }
            DomyText(
                "同意過的地方不再問。要收回，到「我」的「AI 和資料」，點「送給 AI 的資料」。", .footnote, tone: .secondary)
            DomySection("會送出的內容", footer: AI_NOT_SENT) {
                sendLine(what)
                ForEach(Array(AI_SENDS.enumerated()), id: \.offset) { _, line in
                    sendLine(line)
                }
            }
        }
    }

    private func sendLine(_ text: String) -> some View {
        DomyText(sentenceGlued(text), .subheadline)
            .accessibilityLabel(text)
            .fillLeading()
            .padding(.vertical, T.Space.s3)
    }
}
