// 跟 AI 講的那一列（線框 A1、A1-Keyboard、A2、A19、A20）：釘在畫面最下面、懸浮分頁列上面，一直都在。
// 左邊的小字寫 AI 在看哪裡（第 3 天、今天、某一站），只是標示，不能點，純文字不像按鈕；右邊送出。上面一排說法照這趟走到哪換；
// 問 AI 分頁給空的說法，改用對話裡的兩行說法卡（改版研究 2026-11-28 第 6 項）。輸入框框線用能按的框 C.controlBorder。
// 鍵盤出來時整列跟著上來，貼在鍵盤上面；分頁列收起來（Scaffold.swift 的 KeyboardStage）。送出之後升起「剛剛那一則」（ReplySheet）。
// 沒網路、句數用完時，要 AI 的說法變灰，打的字留著；手機答得出的照樣答、本機指令聽得懂的照樣改。
// 沒接 AI 時提示字不叫人「跟 AI 講」；送不出去時按鍵盤的送出鍵會震一下。
// 這個檔是 SwiftUI 版才有的，mobile/ 沒有對應的 TS。
//
// 現在只有問 AI 分頁用它。這趟分頁和一站頁最下面那一列 QC-0013 都拿掉了（多米：問 AI 有專門的地方，手機螢幕太小）
import SwiftUI

/// 小標最多幾個字：站名太長就截掉，不要把輸入框擠沒了
private let TALK_TAG_MAX: Int = 7
/// 輸入框最多打幾個字
let TALK_MAX: Int = 200

/// 講的那一列本身。問 AI 分頁用它（ids 給 "chat"，送出後不升半頁，回覆接在對話裡）
struct TalkBar: View {
    let label: String
    let target: TalkTarget
    /// 無障礙代號的開頭：這一天、一站是 talk，問 AI 分頁是 chat
    var ids: String
    /// 上面那排說法。nil 是照這趟走到哪換（AppStore.talkHints）
    var hints: [String]?
    /// true：輸入框左邊多一顆附圖（截圖、照片）。問 AI 分頁用（2026-12-10 多米：「ai 能看截圖，能塞圖片檔案」）
    var images: Bool
    var onSent: () -> Void

    @Environment(AppStore.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize
    @FocusState private var focused: Bool

    init(
        label: String, target: TalkTarget, ids: String, hints: [String]? = nil, images: Bool = false,
        onSent: @escaping () -> Void
    ) {
        self.label = label
        self.target = target
        self.ids = ids
        self.hints = hints
        self.images = images
        self.onSent = onSent
    }

    /// 這一列附了哪幾張圖
    private var attached: [String] {
        return store.talkImages[target] ?? []
    }

    private var text: Binding<String> {
        Binding<String>(
            get: { store.drafts[target] ?? "" },
            set: { (v: String) in
                store.typeDraft(target, v.count > TALK_MAX ? String(v.prefix(TALK_MAX)) : v)
            }
        )
    }

    private var typed: String {
        (store.drafts[target] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// 要 AI 的句子現在送不出去
    private var hold: TalkHold? { store.talkHold }

    /// 這句現在能不能送：有字（或附了圖）、沒在等上一句；送不出去給 AI 的時候，只有手機答得出、本機指令聽得懂的能送。
    /// 附了圖一定要 AI
    private func canSend(_ s: String) -> Bool {
        if store.talkBusy { return false }
        if s.isEmpty && attached.isEmpty { return false }
        if hold != nil && (!attached.isEmpty || store.talkNeedsAI(s, target: target)) { return false }
        return true
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            if let line = holdLine {
                DomyText(line, .footnote, tone: .secondary)
                    .accessibilityIdentifier("\(ids)-hold")
            }
            // 句數用完、而且是走蘿蔔旅行後端的：可以買這趟通行證。他自己按才開付費頁（Sheets/PassSheet.swift）
            if hold == TalkHold.quota && store.passOn {
                DomyButton("買這趟通行證", variant: .secondary, size: .compact) {
                    focused = false
                    store.openPass()
                }
                .accessibilityIdentifier("\(ids)-pass")
            }
            if !hintList.isEmpty {
                hintRow
            }
            if !attached.isEmpty {
                attachedRow
            }
            inputRow
        }
        .padding(.top, T.Space.s2)
        .padding(.horizontal, T.Size.screenMargin)
        // 系統分頁列已經讓出安全區，下面只留一點空（tabBarRoom）；鍵盤出來時一樣只留一點空
        .padding(.bottom, KeyboardStage.shared.up ? T.Space.s2 : tabBarRoom)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(C.canvas.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) { Hairline() }
        // 回報量到的高度，提示條照這個貼在這一列上面（Scaffold.swift 的 TalkBarHeight）
        .onGeometryChange(for: CGFloat.self) { (g: GeometryProxy) -> CGFloat in g.size.height } action: { (h: CGFloat) in
            TalkBarHeight.shared.height = h
        }
        .onDisappear { TalkBarHeight.shared.height = 0 }
    }

    /// 輸入列上面那一行（A19、A20）。❓29 要不要賣、在哪賣還沒定（閘門 4），線框那格［ ］不放上來
    private var holdLine: String? {
        switch hold {
        case .offline?:
            return "沒網路：手機做得到的照樣改，要 AI 的先打好"
        case .quota?:
            return "這趟的 AI 句數用完了。手機做得到的照樣改，打的字留著。"
        case .noAI?, nil:
            // 走後端、算句數的時候，剩 5 句以內才講（❓29 先這樣定）
            if let left = store.talkLeft, left <= 5 {
                return "這趟還能問 AI \(left) 句。手機答得出的不算。"
            }
            return nil
        }
    }

    /// 上面那排說法。問 AI 分頁給空的：說法改成對話裡的兩行卡（改版研究第 6 項），這一列就不放
    private var hintList: [String] {
        return hints ?? store.talkHints(target)
    }

    private var hintRow: some View {
        let list: [String] = hintList
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: T.Space.s2) {
                ForEach(Array(list.enumerated()), id: \.offset) { index, h in
                    Chip(h, disabled: !canSend(h)) { send(h, typedNow: false) }
                        .accessibilityIdentifier("\(ids)-hint-\(index)")
                }
            }
        }
        .scrollClipDisabled()
    }

    /// 附了的圖，一排小縮圖，右上角可以拿掉
    private var attachedRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: T.Space.s2) {
                ForEach(attached, id: \.self) { (ref: String) in
                    PhotoThumb(ref: ref, edge: T.Size.field)
                        .overlay(alignment: .topTrailing) {
                            Button {
                                drop(ref)
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(T.TypeScale.body.font)
                                    .foregroundStyle(C.textPrimary, C.surface)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("拿掉這張圖")
                        }
                }
            }
            .padding(.top, T.Space.s1)
        }
        .accessibilityIdentifier("\(ids)-images")
    }

    private func drop(_ ref: String) {
        let left: [String] = attached.filter { (x: String) -> Bool in x != ref }
        store.talkImages[target] = left.isEmpty ? nil : left
        PhotoStore.removeLater(ref)
    }

    /// 附圖那一顆：開系統相簿挑一張（截圖也在相簿裡），縮小存好放進這一列
    private var attachButton: some View {
        PhotoPicker(
            disabled: attached.count >= PhotoStore.max || store.talkBusy,
            onPicked: { (ref: String) in
                store.talkImages[target] = attached + [ref]
            },
            onFailed: {
                store.say("這張圖讀不出來，換一張試試。")
            }
        ) { (busy: Bool) in
            Image(systemName: busy ? "hourglass" : "photo.badge.plus")
                .font(T.TypeScale.body.font)
                // 圓鈕大小固定，圖示不跟著字級放大，不然會凸出圓框（右邊的送出也是固定大小）
                .dynamicTypeSize(...DynamicTypeSize.large)
                .foregroundStyle(C.textPrimary)
                .frame(width: T.Size.field, height: T.Size.field)
                .background(C.surfaceMuted, in: Circle())
                .contentShape(Circle())
        }
        .accessibilityLabel("附圖片或截圖")
        .accessibilityIdentifier("\(ids)-attach")
    }

    private var inputRow: some View {
        HStack(spacing: T.Space.s2) {
            if images {
                attachButton
            }
            HStack(spacing: T.Space.s2) {
                if !tight {
                    tag
                }
                TextField("", text: text, prompt: Text(promptText).foregroundStyle(C.textSecondary))
                    .font(T.TypeScale.body.font)
                    .foregroundStyle(C.textPrimary)
                    .tint(C.accent)
                    .focused($focused)
                    .submitLabel(.send)
                    .onSubmit { send(typed, typedNow: true) }
                    .accessibilityLabel(store.aiOn ? "跟 AI 講\(label)" : "\(label)想改哪裡，打一句")
                    .accessibilityIdentifier("\(ids)-input")
            }
            // 沒放小標時，左邊的空由輸入框自己留
            .padding(.leading, tight ? T.Space.s4 : T.Space.s1 + T.Space.s1 / 2)
            .padding(.trailing, T.Space.s3)
            .frame(maxWidth: .infinity, minHeight: T.Size.field)
            .background(C.surface, in: Capsule())
            .overlay(
                Capsule().strokeBorder(
                    focused ? C.textPrimary : C.controlBorder,
                    lineWidth: focused ? T.Size.hairline * 2 : T.Size.hairline)
            )
            .contentShape(Capsule())
            .onTapGesture { focused = true }
            sendButton
        }
    }

    /// 字放大後小標和提示字擠在同一格放不下，系統會把提示字縮得比小標還小：不放小標（畫面最上面「這句問」就寫著第幾天），
    /// 提示字也換短的
    private var tight: Bool {
        return typeSize > .xLarge
    }

    /// 輸入框裡的提示字。沒接 AI 時不叫人跟 AI 講
    private var promptText: String {
        if tight { return store.aiOn ? "跟 AI 講" : "打一句" }
        return store.aiOn ? "想改、想問，跟 AI 講" : "想改哪裡，打一句"
    }

    /// AI 在看哪裡。只是標示，不能點，所以是純文字、不畫膠囊（改版研究 5-4、R17）
    private var tag: some View {
        let short: String = label.count > TALK_TAG_MAX ? String(label.prefix(TALK_TAG_MAX - 1)) + "…" : label
        return DomyText(short, .footnote, tone: .secondary, weight: .semibold, lines: 1)
            .fixedSize()
            .padding(.leading, T.Space.s2 + T.Space.s1 / 2)
            .accessibilityHidden(true)
    }

    private var sendButton: some View {
        let on: Bool = canSend(typed)
        return Button {
            send(typed, typedNow: true)
        } label: {
            LineIcon(IconPaths.send, color: on ? C.onAccent : C.textDisabled)
                .frame(width: T.Size.field, height: T.Size.field)
                .background(on ? C.accent : C.surfaceMuted, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(!on)
        .accessibilityLabel("送出")
        .accessibilityIdentifier("\(ids)-send")
    }

    /// 送一句。typedNow 是框裡打的那句：先從框裡拿走，沒收下就放回去；點說法送出去的，不動框裡打到一半的字
    private func send(_ raw: String, typedNow: Bool) {
        let said: String = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if !canSend(said) {
            // 送出鈕是灰的按不到，會走到這裡的是鍵盤上的送出鍵：有字卻送不出去，震一下讓他知道
            if typedNow && !said.isEmpty { Haptic.notify(.warning) }
            return
        }
        // 只附了圖、沒打字：替他問一句
        let msg: String = said.isEmpty ? "幫我看這張圖。" : said
        // 先清掉再送：前一句還在等同意的話，talk 會把那句放回這一列
        if typedNow { store.drafts[target] = nil }
        let ok: Bool = store.talk(msg, target: target)
        if !ok {
            if typedNow && store.drafts[target] == nil { store.drafts[target] = raw }
            return
        }
        store.keptBack(target)
        focused = false
        onSent()
    }
}
