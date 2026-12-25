// 畫面外框：分頁的外框（Screen）、彈出卡的外框（SheetScaffold）、提示條、捲動切口的淡出。
// 對應 mobile 的 components/Screen.tsx、components/Sheet.tsx、components/NoticeBar.tsx。
// 分頁列 2026-12-09 換成系統 TabView（改版研究決定 5），在 RadishApp.swift；原本自畫的懸浮膠囊（DomyTabBar）拿掉了。
import Accessibility
import Observation
import SwiftUI
import UIKit

/// 提示條一條多高（有「復原」那顆時是點擊高度）。頁底要讓出它，捲到底時「復原」才不會疊在最後一顆按鈕上（R27）
private let noticeHeight: CGFloat = T.Size.touch

/// 分頁裡捲動內容底部要留的空間。系統分頁列已經把自己的高度算進安全區（內容不會被它蓋住），
/// 這裡只留提示條的位置：提示條貼在分頁列上方 12，捲到底時最後一塊停在提示條上面再空 12，
/// 「復原」不會疊在頁底的按鈕上（改版研究第 8 項、R27）。原本懸浮列時是 92。
/// 這是一行提示條的位置；提示條折成好幾行時照量到的高度留（NoticeStage.room）
let tabBarClearance: CGFloat = noticeHeight + T.Space.s3 + T.Space.s3

/// 整頁內容的代號：再點一次分頁時捲回這裡
private let screenTop: String = "screen-top"

/// 分頁的外框：畫布色、左右 20 邊距、大標題、區塊之間間距 s6。
/// actions 是跟大標題同一排、靠右的圓鈕（這趟的「復原」和這趟的設定）；推進頁不給。2026-12-15 起不再自己佔一排，第一屏多一列內容。
/// 鍵盤出來時 SwiftUI 會自己把正在打的那一格推上來。
/// 要捲到某一塊：在那一塊加 `.id("名字")`，外面包 ScrollViewReader 傳 proxy 進來用，或用 `scrollTo` 參數。
struct Screen<Actions: View, Content: View>: View {
    let title: String
    /// 設了就捲到那個 id（操作說明用）。捲完自己不會清掉，要呼叫的人清
    var scrollTo: String?
    /// scrollTo 捲過去時，那一塊停在看得到那一段的哪裡。沒給是 .center（原本的做法）；給 .top 是捲到頂
    var scrollAnchor: UnitPoint = .center
    /// 捲動的階段變了就叫（手指在捲、放開後還在滑、停了、程式在捲）。沒給就不管。
    /// 這趟分頁用它分辨是手指捲的還是點分頁程式捲的，手指捲到哪一天，天數分頁才跟著換
    var onScrollPhase: ((ScrollPhase) -> Void)?
    /// 看得到的那一段有多高（扣掉狀態列、下緣安全區；系統分頁列在安全區裡，一起扣掉）。
    /// 這趟分頁點天數捲過去時，用它算那一天要停在哪。scrollTo 的比例點也是照扣掉安全區的那一段算
    var onVisibleHeight: ((CGFloat) -> Void)?
    /// 往下捲之後，狀態列下緣接 16 點淡出。頁面自己有黏在最上面的一塊（這趟的地圖），那一塊黏住時會被淡出蓋到上緣，
    /// 可以關掉，改在黏頂那一塊下緣自己加 `.fadeBelow()`
    var fadeTop: Bool = true
    @ViewBuilder var actions: Actions
    @ViewBuilder var content: Content
    /// 捲離頁頂了沒。頁頂時不淡出，不然會蓋到右上角那排圓鈕
    @State private var scrolledDown: Bool = false
    /// 分頁最上層再點一次分頁要捲回頁頂（R08）。半頁、預覽裡拿不到就不管
    @Environment(Nav.self) private var nav: Nav?
    @Environment(\.shellTab) private var shellTab: TabKey?

    /// 頁底要留多少：平常留一行提示條的位置，提示條比較高的時候照它真的高度
    private var bottomRoom: CGFloat {
        return max(tabBarClearance, NoticeStage.shared.room(shellTab))
    }

    init(
        _ title: String, scrollTo: String? = nil, scrollAnchor: UnitPoint = .center,
        onScrollPhase: ((ScrollPhase) -> Void)? = nil,
        onVisibleHeight: ((CGFloat) -> Void)? = nil,
        fadeTop: Bool = true,
        @ViewBuilder actions: () -> Actions,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.scrollTo = scrollTo
        self.scrollAnchor = scrollAnchor
        self.onScrollPhase = onScrollPhase
        self.onVisibleHeight = onVisibleHeight
        self.fadeTop = fadeTop
        self.actions = actions()
        self.content = content()
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: T.Space.s6) {
                    ScreenHeader(title: title, tabRoot: Actions.self != EmptyView.self) {
                        actions
                    }
                    content
                }
                .padding(.top, T.Space.s2)
                .padding(.horizontal, T.Size.screenMargin)
                .padding(.bottom, bottomRoom)
                .frame(maxWidth: .infinity, alignment: .leading)
                .id(screenTop)
            }
            .scrollDismissesKeyboard(.interactively)
            .onScrollPhaseChange { (_: ScrollPhase, now: ScrollPhase) in
                if let onScrollPhase {
                    onScrollPhase(now)
                }
            }
            .onScrollGeometryChange(for: CGFloat.self) { (g: ScrollGeometry) -> CGFloat in
                return g.containerSize.height - g.contentInsets.top - g.contentInsets.bottom
            } action: { (_: CGFloat, h: CGFloat) in
                if let onVisibleHeight {
                    onVisibleHeight(h)
                }
            }
            .onScrollGeometryChange(for: Bool.self) { (g: ScrollGeometry) -> Bool in
                return g.contentOffset.y + g.contentInsets.top > T.Space.s2
            } action: { (_: Bool, now: Bool) in
                scrolledDown = now
            }
            .background(C.canvas.ignoresSafeArea())
            .safeAreaInset(edge: .top, spacing: 0) { statusCover }
            .onChange(of: nav?.topTap ?? 0) { (_: Int, _: Int) in
                // 只有分頁最上層、而且是現在這個分頁的那一頁捲；推進頁、別的分頁不動
                guard Actions.self != EmptyView.self, let nav, let shellTab, nav.tab == shellTab else { return }
                withAnimation(Motion.transition) {
                    proxy.scrollTo(screenTop, anchor: .top)
                }
            }
            .onChange(of: scrollTo) { _, target in
                guard let target else { return }
                withAnimation(Motion.transition) {
                    proxy.scrollTo(target, anchor: scrollAnchor)
                }
            }
        }
    }

    /// 往下捲的時候，內容不要跑到狀態列底下跟時間疊在一起。自己不佔高度，只把底色往上鋪滿安全區，
    /// 下緣再接 16 點淡出，捲上去的字不會一刀切（改版研究第 8 項、R33）。
    /// 只有分頁最上層（有右上角那排）要；推進頁的導覽列自己有底色
    @ViewBuilder private var statusCover: some View {
        if Actions.self != EmptyView.self {
            Color.clear
                .frame(height: 0)
                .frame(maxWidth: .infinity)
                .background(C.canvas, ignoresSafeAreaEdges: .top)
                .fadeBelow(fadeTop && scrolledDown)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

/// 頁頭：大標題在左、右上角那排圓鈕在右，同一排（Screen、FixedScreen 共用，兩種頁頭一樣高）。
/// 標題先拿寬度，放不下就換行；圓鈕只佔自己的寬。大標題放大到輔助字級第一級為止，再大一行放不了幾個字。
/// tabRoot 是分頁最上層：有沒有圓鈕都留一顆圓鈕的高度，五個分頁的標題才會在同一個高度
private struct ScreenHeader<Actions: View>: View {
    let title: String
    let tabRoot: Bool
    @ViewBuilder var actions: Actions

    init(title: String, tabRoot: Bool, @ViewBuilder actions: () -> Actions) {
        self.title = title
        self.tabRoot = tabRoot
        self.actions = actions()
    }

    var body: some View {
        HStack(alignment: .center, spacing: T.Space.s3) {
            // 大字換行時斷在頓號後面，不從詞中間斷（「照／片」）。念的照原字，UI 測試也比對原字
            DomyText(sentenceGlued(title), .largeTitle)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .accessibilityLabel(title)
                .accessibilityAddTraits(.isHeader)
                // UI 測試拿它認「捲到頂了」（SceneShared.swift 的 toTop）。每一頁的標題字不一樣，要有固定的代號才認得
                .accessibilityIdentifier("screen-title")
                .fillLeading()
                .layoutPriority(1)
            actions
        }
        .frame(minHeight: tabRoot ? T.Size.iconButton : nil)
    }
}

/// 捲動內容的切口：16 點畫布色，上面實、下面透明。黏在上面的東西下緣用（改版研究第 8 項、R33）
struct CanvasFade: View {
    var body: some View {
        LinearGradient(colors: [C.canvas, C.canvas.opacity(0)], startPoint: .top, endPoint: .bottom)
            .frame(height: T.Space.s4)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

extension View {
    /// 在這一塊的下緣外面接一段淡出，不佔高度、不擋點擊。黏頂區、自畫的頂端用：`.fadeBelow()`。
    /// on 給 false 就不畫（例：還在頁頂、還沒黏住）
    func fadeBelow(_ on: Bool = true) -> some View {
        overlay(alignment: .bottom) {
            if on {
                CanvasFade()
                    .offset(y: T.Space.s4)
                    .transition(.opacity)
            }
        }
        .animation(Motion.transition, value: on)
    }
}

extension Screen where Actions == EmptyView {
    init(
        _ title: String, scrollTo: String? = nil, scrollAnchor: UnitPoint = .center,
        @ViewBuilder content: () -> Content
    ) {
        self.init(title, scrollTo: scrollTo, scrollAnchor: scrollAnchor, actions: { EmptyView() }, content: content)
    }
}

/// 不整頁捲動的分頁外框：大標題和右上角同一排固定在上面，內容自己管捲動（問 AI 的對話）。
/// 底部留分頁列的空間
struct FixedScreen<Actions: View, Content: View>: View {
    let title: String
    @ViewBuilder var actions: Actions
    @ViewBuilder var content: Content

    init(_ title: String, @ViewBuilder actions: () -> Actions, @ViewBuilder content: () -> Content) {
        self.title = title
        self.actions = actions()
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s3) {
            ScreenHeader(title: title, tabRoot: true) {
                actions
            }
            content
        }
        .padding(.top, T.Space.s2)
        .padding(.horizontal, T.Size.screenMargin)
        .padding(.bottom, tabBarClearance)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(C.canvas.ignoresSafeArea())
    }
}

/// 彈出卡的外框：系統的頁面卡片，可以往下拉關掉；右上角一直有「關閉」。
/// 用在 `.sheet` 裡面。scroll 為 false 時內容自己管捲動（例如對話、地圖）。
/// 開著的時候有提示條，就在這張裡面的下緣出現（SheetNotice），內容讓出位置，不會被蓋住；
/// 外面自己用 safeAreaInset 釘了下緣按鈕的（MapSheet），提示條在按鈕上面。
struct SheetScaffold<Content: View>: View {
    let title: String
    var scroll: Bool = true
    let onClose: () -> Void
    @ViewBuilder var content: Content

    init(_ title: String, scroll: Bool = true, onClose: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.title = title
        self.scroll = scroll
        self.onClose = onClose
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: T.Space.s3) {
                // 大字換行時斷在「、」和空格，不會斷成「幾／點走」。念的照原字
                DomyText(sentenceGlued(title), .title2, lines: 2)
                    .accessibilityLabel(title)
                    .fillLeading()
                    .accessibilityAddTraits(.isHeader)
                DomyIconButton(title: "關閉", label: "關閉", neutral: true, action: onClose)
            }
            .padding(.horizontal, T.Size.screenMargin)
            .padding(.top, T.Space.s5)
            .padding(.bottom, T.Space.s3)
            if scroll {
                ScrollView {
                    VStack(alignment: .leading, spacing: T.Space.s4) {
                        content
                    }
                    .padding(.horizontal, T.Size.screenMargin)
                    .padding(.bottom, T.Space.s6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .scrollDismissesKeyboard(.interactively)
            } else {
                VStack(alignment: .leading, spacing: T.Space.s3) {
                    content
                }
                .padding(.horizontal, T.Size.screenMargin)
                .padding(.bottom, T.Space.s6)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            SheetNotice()
        }
        .background(C.canvas.ignoresSafeArea())
    }
}

/// 講的那一列（問 AI）跟系統分頁列之間留的空。系統分頁列已經在安全區裡，只要一點呼吸空間。
/// 名字沿用懸浮列時代（那時是 88，要讓出整條懸浮列）
let tabBarRoom: CGFloat = T.Space.s2

/// 鍵盤露出來超過這麼高才算「鍵盤出來了」。接實體鍵盤時只有一條快捷列（含下緣安全區大約這麼高），照沒有鍵盤排
private let keyboardFloor: CGFloat = T.Size.tabBarBottom + T.Size.tabBar + T.Space.s3

/// 鍵盤出來了沒。講的那一列、提示條都看這一份，不會一個貼著鍵盤一個沒有。
/// 外殼（RadishApp.swift 的 RootView）聽系統通知來改。系統分頁列被鍵盤蓋住就好，不用自己收
@MainActor
@Observable
final class KeyboardStage {
    static let shared: KeyboardStage = KeyboardStage()
    private(set) var up: Bool = false

    private init() {}

    /// 接實體鍵盤時只有一條或在畫面外，就照沒有鍵盤排
    func willShow(_ note: Notification) {
        guard let end = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        let shown: CGFloat = UIScreen.main.bounds.height - end.minY
        change(shown > keyboardFloor)
    }

    func willHide() {
        change(false)
    }

    private func change(_ now: Bool) {
        if up == now { return }
        withAnimation(Motion.transition) {
            up = now
        }
    }
}

/// 問 AI 分頁最下面講的那一列（Components/TalkBar.swift）大約多高，不含下緣留的空：上緣留的空加輸入框。
/// 說法那一排 2026-12-09 搬進對話（改版研究第 6 項），這裡不算。只在 TalkBar 還沒回報量到的高度時用（TalkBarHeight）
let talkBarClearance: CGFloat = T.Space.s2 + T.Size.field

/// 講的那一列量到多高（含下緣留的空）。TalkBar 出現時回報、消失時歸零；提示條照這個貼在它上面。
/// 0 是還沒量到，照 talkBarClearance 估
@MainActor
@Observable
final class TalkBarHeight {
    static let shared: TalkBarHeight = TalkBarHeight()
    var height: CGFloat = 0

    private init() {}
}

/// 釘在分頁列上方的那一條（例：開一趟的「還沒填」和「幫我排」）量到多高、在哪個分頁。
/// 那一條出現時寫進 height 和 tab，消失時歸零（height 0、tab nil）。提示條在同一個分頁時多讓出 height，不會疊在那一條上。
/// 2026-12-15 打底先加；還沒有頁面寫它，所以現在提示條的位置不變
@MainActor
@Observable
final class PinnedBarHeight {
    static let shared: PinnedBarHeight = PinnedBarHeight()
    var height: CGFloat = 0
    var tab: TabKey? = nil

    private init() {}
}

/// 半頁開著多久還沒關，提示條才在半頁裡出現。做完就自己收起來的半頁不會閃一下
private let sheetNoticeDelay: Double = 0.8  // 等半頁收掉的時間，不是動畫

/// 現在是哪一則提示由半頁顯示。外殼看到是同一則就不畫，不會兩條一起看得到
@MainActor
@Observable
final class NoticeStage {
    static let shared: NoticeStage = NoticeStage()
    /// Notice.id。nil 是沒有半頁在顯示
    var inSheet: Int?
    /// 每個分頁的提示條量到多高。沒有提示條的分頁不在裡面
    private var heights: [TabKey: CGFloat] = [:]

    private init() {}

    /// 這個分頁的捲動內容底部要讓出多少：提示條的高度，加上下各 12。沒有提示條是 0
    func room(_ tab: TabKey?) -> CGFloat {
        guard let tab, let height = heights[tab] else { return 0 }
        return height + T.Space.s3 + T.Space.s3
    }

    /// NoticeBar 回報。nil 是提示條收掉了
    func report(_ tab: TabKey, _ height: CGFloat?) {
        if heights[tab] == height { return }
        withAnimation(Motion.transition) {
            heights[tab] = height
        }
    }
}

/// 提示條的樣子，外殼和半頁共用
private struct NoticeCard: View {
    let notice: Notice
    let onUndo: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(spacing: T.Space.s3) {
            // 有「復原」時整條的上下不留空（那顆自己有 44 高）；字變兩行時靠這裡的空，才不會貼到上下邊。一行時還是 44 高
            // 站名不從中間斷行（「無窮／花」），念的照原字
            DomyText(sentenceGlued(notice.text), .subheadline, color: C.surface)
                .accessibilityLabel(notice.text)
                .padding(.vertical, notice.canUndo ? T.Space.s2 : 0)
            if notice.canUndo {
                Button {
                    onUndo()
                } label: {
                    // 提示條是反色的：淺色時深底配亮橘；深色時底變淺，亮橘只有 1.9:1（R31），
                    // 改用淺色那一套的深橘字（C.strong 照淺色取值）
                    DomyText("復原", .callout, color: scheme == .dark ? C.strong : C.bright)
                        .environment(\.colorScheme, .light)
                        .frame(minWidth: T.Size.touch, minHeight: T.Size.touch)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("notice-undo")
            }
        }
        .padding(.vertical, notice.canUndo ? 0 : T.Space.s3)
        .padding(.horizontal, T.Space.s4)
        .background(C.textPrimary, in: RoundedRectangle(cornerRadius: T.Radius.lg, style: .continuous))
        .domyElevation(T.Elevation.level2)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("notice-bar")
    }
}

/// 提示條：做完一個動作後告訴你發生了什麼，可以復原的會帶一顆「復原」。
/// 每個分頁各掛一份在 NavigationStack 外面（RadishApp.swift），只有選中的那個分頁畫。
/// 系統分頁列在安全區裡，所以這裡的下緣就是分頁列上緣：沒有講的那一列的頁，下緣貼在分頁列上方 12；
/// 問 AI 最上層有講的那一列，貼在那一列上面（改版研究第 8 項、R27）。鍵盤出來時安全區換成鍵盤上緣，一樣照這個貼
struct NoticeBar: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav
    /// 掛在哪個分頁
    let tab: TabKey

    init(tab: TabKey) {
        self.tab = tab
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            if let notice = shown {
                NoticeCard(notice: notice) {
                    store.dismissNotice()
                    store.undo()
                }
                // 回報量到的高度，頁底照這個讓出來（NoticeStage.room）
                .onGeometryChange(for: CGFloat.self) { (g: GeometryProxy) -> CGFloat in g.size.height } action: { (h: CGFloat) in
                    NoticeStage.shared.report(tab, h)
                }
                .onDisappear {
                    // 前一則淡出時下一則可能已經在了，那就不清
                    if shown == nil { NoticeStage.shared.report(tab, nil) }
                }
                .padding(.horizontal, T.Size.screenMargin)
                .padding(.bottom, bottom)
                .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    }

    /// 這個分頁現在要畫的那一則。別的分頁、半頁接手的不畫
    private var shown: Notice? {
        guard nav.tab == tab, let notice = store.notice, NoticeStage.shared.inSheet != notice.id else { return nil }
        return notice
    }

    /// 這一頁最下面有沒有講的那一列：問 AI 分頁最上層、有這趟的時候（AskScreen 照這個放 TalkBar）
    private var talk: Bool {
        return tab == .ask && nav.ask.isEmpty && store.s.trip != nil
    }

    /// 這個分頁有釘在分頁列上方的那一條（PinnedBarHeight），提示條多讓出它的高度。沒有是 0
    private var pinned: CGFloat {
        let bar: PinnedBarHeight = PinnedBarHeight.shared
        return bar.tab == tab ? bar.height : 0
    }

    private var bottom: CGFloat {
        if !talk { return T.Space.s3 + pinned }
        // 講的那一列整條（量到的；沒量到就估：下面留的空照鍵盤換，加那一列本身），再空一點
        let measured: CGFloat = TalkBarHeight.shared.height
        if measured > 0 { return measured + T.Space.s2 + pinned }
        let below: CGFloat = KeyboardStage.shared.up ? T.Space.s2 : tabBarRoom
        return below + talkBarClearance + T.Space.s2 + pinned
    }
}

/// 念提示條：外殼只掛一份。不管提示條畫在哪個分頁或半頁，VoiceOver 都由這裡念一次
struct NoticeVoice: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        Color.clear
            .frame(width: 0, height: 0)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onChange(of: store.notice?.id, initial: true) { (_: Int?, now: Int?) in
                if now != nil {
                    announce()
                }
            }
    }

    /// 用高優先：按完按鈕焦點會跳走，一般優先的會被蓋掉
    private func announce() {
        guard let notice = store.notice else { return }
        var words: AttributedString = AttributedString(notice.canUndo ? notice.text + "可以復原。" : notice.text)
        words.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(words).post()
    }
}

/// 半頁裡面的提示條，放在 SheetScaffold 下緣。拿不到 AppStore 就不出現
private struct SheetNotice: View {
    @Environment(AppStore.self) private var store: AppStore?
    /// 這張半頁接手顯示的那一則
    @State private var shown: Int?

    var body: some View {
        VStack(spacing: 0) {
            if let store, let notice = store.notice, notice.id == shown {
                NoticeCard(notice: notice) {
                    store.dismissNotice()
                    store.undo()
                }
                .padding(.horizontal, T.Size.screenMargin)
                .padding(.vertical, T.Space.s3)
                .frame(maxWidth: .infinity)
                // 這一條有底色，捲到底下的內容不會從提示條旁邊露出半截；上緣淡出，不會一刀切。
                // 捲動內容讓出的就是這一條的高度，往下捲都看得到
                .background(C.canvas)
                .overlay(alignment: .top) {
                    CanvasFade()
                        .rotationEffect(.degrees(180))
                        .offset(y: -T.Space.s4)
                }
                .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity)
        .task(id: store?.notice?.id) {
            await takeOver()
        }
        .onDisappear {
            // 半頁收掉了，還沒過時的那一則還給外殼
            NoticeStage.shared.inSheet = nil
        }
    }

    private func takeOver() async {
        guard let id = store?.notice?.id else { return }
        try? await Task.sleep(for: .seconds(sheetNoticeDelay))
        if Task.isCancelled { return }
        withAnimation(Motion.transition) {
            shown = id
            NoticeStage.shared.inSheet = id
        }
    }
}
