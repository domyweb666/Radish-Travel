// 剛剛那一則（S05，線框 A3、A21、New-Consent）：這一天或一站最下面講完一句，從下面升起來的半頁。
// 上半還看得到這一天。寫這次改了什麼或答案、可以復原這次、看整段對話（切到問 AI 分頁）。
// 要確認的改動顯示確認卡（Permit.swift 的權限表），按「套用」才改。
// 第一次要送給 AI 時先在這裡講清楚送什麼（S03，這時直接全高，兩顆按鈕一次看得到）；沒收到回覆時這趟不動，可以再送一次。
// 對話裡一則一則的樣子（我說的、回的、確認卡、這次改了）也在這個檔，問 AI 分頁（AskScreen）共用。
// 這個檔是 SwiftUI 版才有的；確認卡、這次改了照原本的 mobile/src/sheets/ChatSheet.tsx。
import SwiftUI

/// 送給 AI 的有哪些。第一次的說明、平常的我的「送給 AI 的資料」都用這份。
/// 照 aiPrompt、routePrompt 真的送的寫（❓23）；送去哪裡的字在 Chat.swift 的 aiWhereText
let AI_SENDS: [String] = [
    "這趟的行程：在哪個城市、日期、每天排的站、去過哪幾站、幾個人、跟誰去、住哪一帶、怎麼移動、最後一天幾點的飛機或車和從哪裡走、哪幾段沒空、你填的時間、你寫的想要的、這趟的調整（例如帶長輩、有人懷孕）；旅途中還有今天第幾天、現在幾點",
    "你在看哪一天、哪一站",
    "平常的我裡的習慣，包括從哪裡出發、過敏、不吃的、身體上要避開的（例如坐輪椅）、住宿偏好、預算、你自己打的那一格",
    "前面幾句你跟 AI 說的話，最多 8 則",
    "請 AI 看某一天的路線時：那天每一站的大概座標、每一段怎麼走",
]
let AI_NOT_SENT: String = "不會送：手機的定位、名字、聯絡方式、照片。"

/// 幾點說的：兩分鐘內寫「剛剛」，今天寫幾點幾分，更早的加日期
private func talkWhen(_ at: Double) -> String {
    let date: Date = Date(timeIntervalSince1970: at)
    if Date().timeIntervalSince(date) < 120 { return "剛剛" }
    let f: DateFormatter = DateFormatter()
    f.locale = Locale(identifier: "zh_Hant_TW")
    f.dateFormat = Calendar.current.isDateInToday(date) ? "HH:mm" : "M/d HH:mm"
    return f.string(from: date)
}

/// 這則是誰說的（02-流程 9-6）。手機算的、AI 說的要分得出來；舊的存檔沒記的就不標
func talkSource(_ m: ChatMsg) -> String? {
    if m.local == true { return "手機算的，沒有問 AI" }
    if let at = m.at { return "AI 說的・\(talkWhen(at))" }
    return nil
}

/// 一條前面帶點的字
private struct TalkBullet: View {
    let text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: T.Space.s2) {
            DomyText("・", .body, tone: .secondary)
            DomyText(text, .body).fillLeading()
        }
    }
}

/// 我說的那一句：靠右、產品色。附了圖的，圖排在那句上面
struct TalkMine: View {
    let text: String
    var imgs: [String]? = nil

    var body: some View {
        VStack(alignment: .trailing, spacing: T.Space.s2) {
            if let imgs, !imgs.isEmpty {
                HStack(spacing: T.Space.s2) {
                    ForEach(imgs, id: \.self) { (ref: String) in
                        PhotoThumb(ref: ref, edge: T.Size.heroButton / 2)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("附了 \(imgs.count) 張圖")
            }
            DomyText(text, .body, tone: .onAccent)
                .padding(.vertical, T.Space.s3)
                .padding(.horizontal, T.Space.s4)
                .background(C.accent, in: RoundedRectangle(cornerRadius: T.Radius.xl, style: .continuous))
        }
        .padding(.leading, T.Space.s12)
        .frame(maxWidth: .infinity, alignment: .trailing)
    }
}

/// 一行小字：哪幾步沒做成、提醒
struct TalkNote: View {
    let text: String

    var body: some View {
        DomyText(text, .footnote, tone: .secondary)
            .padding(.horizontal, T.Space.s2)
            .fillLeading()
    }
}

/// 卡上列的改動：「景福宮　上午 → 下午」、每一天差多少。說明用的字，黑色不用橘（改版研究第 9 項）
private struct TalkChanges: View {
    let changes: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s1) {
            ForEach(Array(changes.enumerated()), id: \.offset) { _, ch in
                DomyText(ch, .subheadline)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 這一則現在怎樣，卡右上的小標（改版研究第 1 項）。要點頭才改、按了套用、說了就改好的；只是回答的沒有
func talkTag(_ m: ChatMsg) -> String? {
    if m.askOps != nil { return "要你點頭才改" }
    if !(m.ask ?? []).isEmpty { return m.asked == true ? "已套用" : "沒套用" }
    if !(m.changes ?? []).isEmpty { return "改好了" }
    return nil
}

/// 要確認的那一則回的字只是「要你點頭」：小標已經寫了，不再顯示（5-5：不用文字補介面）
private func talkBodyHidden(_ m: ChatMsg) -> Bool {
    if (m.ask ?? []).isEmpty { return false }
    return m.t == NEED_CONFIRM || m.t == NEED_CONFIRM_OLD
}

/// 確認卡：這幾樣要按「套用」才改。按之前先列出會動哪幾站（決定 9）；按過了卡留著，寫結果
private struct TalkAsk: View {
    let index: Int
    let m: ChatMsg
    let lines: [String]
    @Environment(AppStore.self) private var store

    /// 旅途中第幾天。不在旅途中是 nil
    private var today: Int? {
        if case .trip(let d)? = store.phase { return d }
        return nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                DomyText(line, .subheadline, tone: m.askOps != nil ? .primary : .secondary)
            }
            if m.askOps != nil {
                preview
                HStack(spacing: T.Space.s2) {
                    DomyButton("套用", size: .compact, haptic: true) { store.confirmAsk(index) }
                        .accessibilityIdentifier("chat-ask-apply")
                    DomyButton("不要", variant: .secondary, size: .compact) { store.skipAsk(index) }
                        .accessibilityIdentifier("chat-ask-skip")
                }
                .padding(.top, T.Space.s1)
            } else if m.asked == true && (m.changes ?? []).isEmpty {
                kept
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// 套用之前：照按了會叫的同一套規則先試算一次
    @ViewBuilder private var preview: some View {
        if let p = store.askPreviewOf(index) {
            if let note = askPreviewNote(p, onTrip: today != nil) {
                DomyText(note, .footnote, tone: .secondary)
                    .accessibilityIdentifier("chat-ask-preview")
            } else {
                VStack(alignment: .leading, spacing: T.Space.s1) {
                    DomyText("按了會改", .caption, tone: .secondary)
                    ForEach(Array(p.diff.lines.enumerated()), id: \.offset) { _, line in
                        DomyText(line, .subheadline)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("chat-ask-preview")
            }
        }
    }

    /// 按了套用、只記下調整、站沒動：照實講；旅途中給真的會變輕的「今天排輕一點」
    @ViewBuilder private var kept: some View {
        if today != nil {
            DomyText(TWEAK_KEPT_ON_TRIP, .subheadline)
            DomyButton("今天排輕一點", variant: .secondary, size: .compact, disabled: store.talkBusy) {
                store.talkLighten()
            }
            .accessibilityIdentifier("chat-lighten-\(index)")
        } else {
            DomyText(TWEAK_KEPT, .subheadline)
        }
    }
}

/// 這一輪能不能復原：還是最後一步就給按鈕，不然寫為什麼不能
struct TalkUndo: View {
    let index: Int
    let m: ChatMsg
    /// 按鈕的無障礙代號
    let id: String
    var fullWidth: Bool = false
    @Environment(AppStore.self) private var store

    init(index: Int, m: ChatMsg, id: String, fullWidth: Bool = false) {
        self.index = index
        self.m = m
        self.id = id
        self.fullWidth = fullWidth
    }

    /// 這一輪有改到行程（說了就改的、按了套用的），才有復原這回事
    static func applies(_ m: ChatMsg) -> Bool {
        if m.undo == nil { return false }
        return !(m.changes ?? []).isEmpty || m.asked == true
    }

    var body: some View {
        if m.undone == true {
            DomyText("這次復原了", .footnote, tone: .secondary)
        } else if store.canUndoRound(m) {
            DomyButton("復原這次", variant: .secondary, size: fullWidth ? .regular : .compact, fullWidth: fullWidth) {
                store.undoRound(index)
            }
            .accessibilityIdentifier(id)
        } else {
            DomyText("之後又改過了", .footnote, tone: .secondary)
        }
    }
}

/// 回的那一則：誰說的、狀態小標、說了什麼、改了哪幾站、確認卡。
/// inline 為 true（問 AI 分頁）時，「看第 N 天」和「復原這次」放在這一則裡面；「復原這次」只放最新那一則（決定 8）
struct TalkAnswer: View {
    let index: Int
    let m: ChatMsg
    var inline: Bool = false
    var seeDay: ((Int) -> Void)?
    @Environment(AppStore.self) private var store

    init(index: Int, m: ChatMsg, inline: Bool = false, seeDay: ((Int) -> Void)? = nil) {
        self.index = index
        self.m = m
        self.inline = inline
        self.seeDay = seeDay
    }

    var body: some View {
        let changes: [String] = m.changes ?? []
        VStack(alignment: .leading, spacing: T.Space.s2) {
            head
            if !talkBodyHidden(m) {
                // 話裡的站名和詞不從中間斷，AI 的回答也走這裡。念的照原字
                DomyText(cardNameGlued(m.t), .body)
                    .accessibilityLabel(m.t)
            }
            if !changes.isEmpty {
                TalkChanges(changes: changes)
            }
            if let ask = m.ask, !ask.isEmpty {
                TalkAsk(index: index, m: m, lines: ask)
            }
            if inline {
                actions
            }
        }
        .padding(.vertical, T.Space.s3)
        .padding(.horizontal, T.Space.s4)
        .background(C.surface, in: RoundedRectangle(cornerRadius: T.Radius.xl, style: .continuous))
        .padding(.trailing, inline ? T.Space.s12 : 0)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// 誰說的在左，狀態小標在右
    @ViewBuilder private var head: some View {
        let source: String? = talkSource(m)
        let tag: String? = talkTag(m)
        if source != nil || tag != nil {
            HStack(alignment: .center, spacing: T.Space.s2) {
                if let source {
                    DomyText(source, .caption, tone: .secondary)
                }
                Spacer(minLength: 0)
                if let tag {
                    Tag(tag, tone: m.askOps != nil ? .accent : .neutral)
                        .accessibilityIdentifier("chat-tag-\(index)")
                }
            }
        }
    }

    @ViewBuilder private var actions: some View {
        // 跟著復原紀錄最上面那一步：之後只問了一句只回答的，這一則的復原還在
        let undo: Bool = TalkUndo.applies(m) && (store.canUndoRound(m) || m.undone == true)
        let see: Bool = seeDay != nil && m.day != nil && !(m.changes ?? []).isEmpty
        if see || undo {
            HStack(spacing: T.Space.s2) {
                if see, let seeDay, let day = m.day {
                    DomyButton("看第 \(day) 天", variant: .plain, size: .compact) { seeDay(day) }
                        .accessibilityIdentifier("chat-see-day-\(index)")
                }
                if undo {
                    TalkUndo(index: index, m: m, id: "chat-undo-\(index)")
                }
            }
        }
    }
}

/// 同意卡按鈕上面那一列：線條圖示、一行粗的、一行小字。沒有加密的那列用警告色
private struct TalkWhereRow: View {
    let row: AIWhereRow
    let id: String
    /// 圖示那一格跟著字級放大：定死的話，大字時圖示會凸到內距外、貼到右邊的字（做法同 MenuRowIcon）
    @ScaledMetric(relativeTo: .body) private var iconWidth: CGFloat = T.Space.s6

    init(row: AIWhereRow, id: String) {
        self.row = row
        self.id = id
    }

    private var symbol: String {
        switch row.icon {
        case .computer: return "desktopcomputer"
        case .cloud: return "cloud"
        case .server: return "server.rack"
        case .account: return "person.crop.circle"
        case .key: return "key"
        case .quota: return "number"
        case .locked: return "lock"
        case .unlocked: return "lock.open"
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: T.Space.s3) {
            Image(systemName: symbol)
                .font(T.TypeScale.body.font)
                .foregroundStyle(row.warn ? C.destructive : C.textPrimary)
                .frame(width: iconWidth)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: T.Space.s1) {
                DomyText(
                    sentenceGlued(row.title), .subheadline, tone: row.warn ? .destructive : .primary, weight: .semibold
                )
                .accessibilityLabel(row.title)
                if let note = row.note {
                    DomyText(sentenceGlued(note), .footnote, tone: .secondary)
                        .accessibilityLabel(note)
                }
            }
            .fillLeading()
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(id)
    }
}

/// 第一次要送到某個地方的說明（S03，線框 New-Consent，改版研究 5-6）。按「同意並送出」才送；先不要的話，講的字留著。
/// 送去哪、用誰的帳號、有沒有加密三列放在按鈕正上方；會送出的內容收進「看會送出的內容」。
/// 同意過的地方不再問，換到沒同意過的地方再問一次
struct TalkConsent: View {
    let text: String
    let onDecline: () -> Void
    @Environment(AppStore.self) private var store
    /// 「看會送出的內容」打開了沒
    @State private var open: Bool = false

    init(text: String, onDecline: @escaping () -> Void) {
        self.text = text
        self.onDecline = onDecline
    }

    /// 為什麼又問一次。第一次問就不寫
    private func why(_ ask: TalkPending) -> String? {
        if ask.moved { return "送去的地方剛剛換了，這句還沒送出去。看一下新的地方，同意再送。" }
        if !store.s.aiAgreed.isEmpty { return "送去的地方跟你之前同意的不一樣，所以再問一次。" }
        return nil
    }

    var body: some View {
        if case .consent(_, let ask) = store.talkStage {
            form(ask)
        }
    }

    private func form(_ ask: TalkPending) -> some View {
        let rows: [AIWhereRow] = aiWhereRows(ask.dest)
        return VStack(alignment: .leading, spacing: T.Space.s3) {
            DomyText(sentenceGlued("送出之前，先講清楚"), .title2)
                .accessibilityLabel("送出之前，先講清楚")
                .accessibilityAddTraits(.isHeader)
            if ask.wish {
                sentenceText("這趟已經照你選的排好了。按「先不要」這趟一樣在，只是你寫的那句不會送。", .body)
                    .accessibilityIdentifier("chat-consent-wish")
            }
            if let line = why(ask) {
                DomyText(line, .body)
                    .accessibilityIdentifier("chat-consent-why")
            }
            sends
            VStack(alignment: .leading, spacing: T.Space.s3) {
                ForEach(Array(rows.enumerated()), id: \.offset) { i, row in
                    TalkWhereRow(row: row, id: i == 0 ? "chat-consent-where" : "chat-consent-where-\(i)")
                }
            }
            .padding(.top, T.Space.s1)
            // 最後一列到按鈕 20，按鈕不黏在清單上
            .padding(.bottom, T.Space.s5 - T.Space.s3)
            // 字放大到並排放不下就一顆一列，「同意並送出」不會被切掉
            PairLayout(spacing: T.Space.s2) {
                DomyButton("先不要", variant: .secondary, fullWidth: true) {
                    store.talkDecline()
                    onDecline()
                }
                .accessibilityIdentifier("chat-consent-no")
                DomyButton("同意並送出", fullWidth: true) {
                    store.talkConsent(ask.dest)
                }
                .accessibilityIdentifier("chat-consent")
            }
            sentenceText("同意過的地方不再問。要收回，到「我」的「AI 和資料」，點「送給 AI 的資料」。先不要的話，你講的都留著。", .footnote, tone: .secondary)
        }
    }

    /// 送什麼、不送什麼，收在這裡，點了展開
    @ViewBuilder private var sends: some View {
        Button {
            if TouchTravel.dragged { return }
            withAnimation(Motion.transition) {
                open.toggle()
            }
        } label: {
            HStack(spacing: T.Space.s1) {
                DomyText("看會送出的內容", .subheadline, tone: .strong, weight: .semibold)
                Image(systemName: open ? "chevron.up" : "chevron.down")
                    .font(T.TypeScale.footnote.font.weight(.semibold))
                    .foregroundStyle(C.strong)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: T.Size.touch)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("chat-consent-sends")
        if open {
            VStack(alignment: .leading, spacing: T.Space.s2) {
                TalkBullet(text: "你講的這句：「\(text)」")
                ForEach(Array(AI_SENDS.enumerated()), id: \.offset) { _, line in
                    TalkBullet(text: line)
                }
                DomyText(AI_NOT_SENT, .body)
            }
        }
    }
}

/// 一張兩行說法卡（改版研究第 6 項、5-4）：第一行是那句話，第二行寫按了會怎樣，右邊送出圓。點了直接送出
struct SayCardRow: View {
    let card: SayCard
    let enabled: Bool
    let action: () -> Void

    init(card: SayCard, enabled: Bool, action: @escaping () -> Void) {
        self.card = card
        self.enabled = enabled
        self.action = action
    }

    var body: some View {
        Button(action: steady(action)) {
            HStack(alignment: .center, spacing: T.Space.s3) {
                VStack(alignment: .leading, spacing: T.Space.s1) {
                    // 「第 2 天晚上」不從中間斷。念的是整張卡的原字
                    DomyText(sentenceGlued(card.say), .body, tone: enabled ? .primary : .disabled, weight: .semibold)
                    DomyText(sentenceGlued(card.does), .footnote, tone: enabled ? .secondary : .disabled)
                }
                .fillLeading()
                LineIcon(IconPaths.send, color: enabled ? C.onAccent : C.textDisabled)
                    .frame(width: T.Size.buttonCompact, height: T.Size.buttonCompact)
                    .background(enabled ? C.accent : C.surfaceMuted, in: Circle())
                    .accessibilityHidden(true)
            }
            .padding(.vertical, T.Space.s3)
            .padding(.horizontal, T.Space.s4)
            .frame(maxWidth: .infinity, minHeight: T.Size.touch, alignment: .leading)
            .background(C.surface, in: RoundedRectangle(cornerRadius: T.Radius.lg, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel("\(card.say)，\(card.does)")
        .accessibilityHint(hint)
    }

    private var hint: String {
        if card.addDay != nil { return "點了打開自己加一站" }
        return card.nearbyDay == nil ? "點了直接送出" : "點了打開附近的清單"
    }
}

struct ReplySheet: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav
    /// 現在是半高還是全高。手指拉的也記在這裡
    @State private var detent: PresentationDetent = .medium

    init() {}

    private func asking(_ stage: TalkStage) -> Bool {
        if case .consent = stage { return true }
        return false
    }

    /// 等同意時開到全高，「同意並送出／先不要」不用捲。同意了接著等回覆，收回半高，上面看得到這一天
    private func fit(_ old: TalkStage, _ now: TalkStage) {
        if asking(now) {
            detent = .large
        } else if asking(old) && now == .busy {
            detent = .medium
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: T.Space.s4) {
                content
            }
            .padding(.horizontal, T.Size.screenMargin)
            .padding(.top, T.Space.s6)
            .padding(.bottom, T.Space.s6)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(C.canvas.ignoresSafeArea())
        .sheetHeights([.medium, .large], selection: $detent)
        .presentationDragIndicator(.visible)
        .onChange(of: store.talkStage, initial: true) { (old: TalkStage, now: TalkStage) in
            fit(old, now)
        }
        .onDisappear { store.talkDismiss() }
    }

    @ViewBuilder private var content: some View {
        switch store.talkStage {
        case .consent(let text, _):
            TalkConsent(text: text) {
                // 開一趟寫的那句按先不要：半頁留著，講清楚行程在、那句沒送
                if case .wishHeld = store.talkStage { return }
                sheets.close()
            }
        case .held(let why, again: let again):
            if again {
                lastRound
            } else {
                held(why)
            }
        case .wishHeld(let why):
            wishHeld(why)
        case .idle, .busy:
            lastRound
        }
    }

    @ViewBuilder private var lastRound: some View {
        if let me = store.lastTalk, me < store.s.chat.count {
            round(me)
        } else {
            DomyText("還沒有講過話。", .body, tone: .secondary)
            closeButton("好")
        }
    }

    /// 要 AI 的新的一句沒送出去（沒網路、句數用完）。字已經留在講的那一列
    @ViewBuilder private func held(_ why: TalkHold) -> some View {
        switch why {
        case .offline:
            DomyText("沒網路，這句還沒送出去，這趟沒有動。", .headline)
            DomyText("打的字留在輸入框，連上網路再送。手機做得到的照樣改。", .body, tone: .secondary)
        case .quota:
            // ❓29：要不要賣、在哪賣，閘門 4 定。線框那格［ ］不放上來
            DomyText("這趟的 AI 句數用完了。這句沒有送出去，這趟沒有動。", .headline)
            DomyText("手機做得到的照樣改，打的字留著。", .body, tone: .secondary)
        case .noAI:
            DomyText("現在沒接 AI，這句沒有送出去，這趟沒有動。", .headline)
        }
        closeButton("好")
    }

    /// 剛開好一趟，寫的那句沒有送給 AI：行程在，那句留在問 AI 旅程的輸入框（第 1 天）
    @ViewBuilder private func wishHeld(_ why: WishHold) -> some View {
        DomyText("這趟排好了。你寫的那句還沒有送給 AI。", .headline)
            .accessibilityIdentifier("reply-wish-held")
        if let wish = store.s.trip?.wish {
            TalkMine(text: wish)
        }
        DomyText("\(wishWhy(why))這趟是手機照你選的排的。", .body, tone: .secondary)
        DomyText("那句在「問 AI 旅程」的輸入框，隨時可以送。", .body, tone: .secondary)
        closeButton("好")
    }

    private func wishWhy(_ why: WishHold) -> String {
        switch why {
        case .offline:
            return "現在沒網路。"
        case .quota:
            return "這趟的 AI 句數用完了。"
        case .noAI:
            return "現在沒接 AI。到「我」的「AI 和資料」，點「開發測試用」，填 Claude API 金鑰就能接 AI。"
        case .declined:
            return "你按了先不要，什麼都沒有送出去。"
        }
    }

    /// 等回覆時寫的字。開一趟寫的那句，多講一句行程已經在了
    private func waitLine(_ m: ChatMsg) -> String {
        if !store.talkBusy { return "這句沒有回覆。" }
        if m.wish == true { return "這趟先由手機照你選的排好了。AI 正在看這句，回了會列出改了哪些。" }
        return "想一下…"
    }

    /// 最後一輪：我說的，下面是回的（或等回覆、沒收到回覆）
    @ViewBuilder private func round(_ me: Int) -> some View {
        let m: ChatMsg = store.s.chat[me]
        let after: [Int] = Array((me + 1)..<store.s.chat.count)
        TalkMine(text: m.t, imgs: m.imgs)
        if let code = m.failed {
            failed(me, code)
        } else if after.isEmpty {
            DomyText(waitLine(m), .body, tone: .secondary)
            closeButton("好")
        } else {
            ForEach(after, id: \.self) { (i: Int) in
                reply(i)
            }
            footer(after)
        }
    }

    @ViewBuilder private func reply(_ i: Int) -> some View {
        let m: ChatMsg = store.s.chat[i]
        if m.r == .sys {
            TalkNote(text: m.t)
        } else {
            TalkAnswer(index: i, m: m)
        }
    }

    /// 好、復原這次；下面看整段對話
    @ViewBuilder private func footer(_ after: [Int]) -> some View {
        let ai: Int? = after.first { (i: Int) -> Bool in store.s.chat[i].r == .ai }
        HStack(spacing: T.Space.s2) {
            closeButton("好")
            if let ai, TalkUndo.applies(store.s.chat[ai]) {
                TalkUndo(index: ai, m: store.s.chat[ai], id: "reply-undo", fullWidth: true)
            }
        }
        openAskButton
    }

    /// 沒收到回覆（線框 A21）：這趟沒有動，可以再送一次
    @ViewBuilder private func failed(_ me: Int, _ code: String) -> some View {
        Card {
            DomyText("這句沒有收到回覆，這趟沒有動。", .headline)
            if me < store.s.chat.count, store.s.chat[me].wish == true {
                DomyText("這趟還在，是手機照你選的排的。", .body, tone: .secondary)
            }
            if let line = store.talkAgainWhy {
                DomyText(line, .body, tone: .secondary)
                    .accessibilityIdentifier("reply-again-why")
            }
            // ❓28：這次算不算句數，等收費方式定了再寫
            // 白話原因，不寫 HTTP 數字（Chat.swift 的 TalkFail）
            if let why = talkFailWhy(talkFailOf(code), bridge: store.aiDest?.kind == AIKind.bridge) {
                DomyText(why, .body, tone: .secondary)
                    .accessibilityIdentifier("reply-fail-why")
            }
        }
        // 再送有機會成的才放：金鑰、額度、電腦重開要先處理，問 AI 旅程那一則有對應的按鈕
        if talkFailCanRetry(talkFailOf(code)) {
            DomyButton("再送一次", disabled: store.talkBusy, fullWidth: true) {
                store.retryTalk(me)
            }
            .accessibilityIdentifier("reply-retry")
        }
        DomyButton("好，先不改", variant: .secondary, fullWidth: true) {
            sheets.close()
        }
        .accessibilityIdentifier("reply-skip")
        openAskButton
    }

    private func closeButton(_ title: String) -> some View {
        DomyButton(title, fullWidth: true) {
            sheets.close()
        }
        .accessibilityIdentifier("reply-done")
    }

    private var openAskButton: some View {
        DomyButton("看整段對話", variant: .plain, size: .compact) {
            sheets.close()
            nav.show(.ask)
        }
        .accessibilityIdentifier("reply-open-ask")
    }
}
