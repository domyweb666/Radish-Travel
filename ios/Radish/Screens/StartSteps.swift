// 開一趟三步的殼（介面重新規劃片 6，畫面規格 Start1 到 Start3）：
// 最上面一排返回鈕和圓點，再來大標和一行說明，中間是這一步的內容，主要按鈕釘在分頁列上方。
// 每一步放什麼、按了做什麼在 StartTrip.swift；這裡只管外框。
// 不用 Kit/Scaffold.swift 的 Screen：它的大標在最上面、右邊接圓鈕，這裡大標上面還要一排圓點。
import SwiftUI

/// 捲動內容最上面的代號：換一步時捲回這裡
private let startTop: String = "start-top"

/// 現在第幾步。圓點旁邊寫的、VoiceOver 念的是同一句
private func startStepText(_ step: Int, _ count: Int) -> String {
    return "第 \(step) 步，共 \(count) 步"
}

/// 上面那排圓點：有幾步就幾顆，現在這一步是深的，旁邊寫第幾步。不用主色，主色留給下面那顆按鈕
struct StartDots: View {
    let step: Int
    let count: Int

    var body: some View {
        HStack(spacing: T.Space.s2) {
            ForEach(1...max(1, count), id: \.self) { (n: Int) in
                Circle()
                    .fill(n == step ? C.textPrimary : C.fieldBorder)
                    .frame(width: T.Space.s2, height: T.Space.s2)
            }
            DomyText(startStepText(step, count), .footnote, tone: .secondary, numeric: true)
                .padding(.leading, T.Space.s1)
        }
        .frame(minHeight: T.Size.touch)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(startStepText(step, count))
        .accessibilityIdentifier("start-step-\(step)")
    }
}

/// 左上角的返回：白底圓鈕，回上一步。上一步選的都還在
struct StartBackButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "chevron.left")
                .font(T.TypeScale.headline.font)
                // 圓底大小固定，箭頭不要大到頂到邊
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .foregroundStyle(C.textPrimary)
                .frame(width: T.Size.iconButton, height: T.Size.iconButton)
                .background(C.surface, in: Circle())
                .domyElevation(T.Elevation.level1)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel("回上一步")
        .accessibilityIdentifier("start-back")
    }
}

/// 釘在分頁列上方的那一條：放這一步的主要按鈕，上面可以有一兩行字。
/// 高度寫進 PinnedBarHeight，提示條會讓到它上面。三步共用同一條，換步時不會先消失再出現
struct StartBar<Content: View>: View {
    @ViewBuilder var content: Content
    /// 量到多高。切到別的分頁再回來，照這個寫回 PinnedBarHeight
    @State private var height: CGFloat = 0

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(spacing: T.Space.s1) {
            content
        }
        .padding(.horizontal, T.Size.screenMargin)
        .padding(.top, T.Space.s2)
        // 跟下面的分頁列是兩塊東西，隔 s3
        .padding(.bottom, T.Space.s3)
        .frame(maxWidth: .infinity)
        .background(C.canvas)
        // 上緣淡出：捲到這一條底下的字不會一刀切
        .overlay(alignment: .top) {
            LinearGradient(colors: [C.canvas.opacity(0), C.canvas], startPoint: .top, endPoint: .bottom)
                .frame(height: T.Space.s4)
                .offset(y: -T.Space.s4)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("start-bar")
        .onGeometryChange(for: CGFloat.self) { (g: GeometryProxy) -> CGFloat in g.size.height } action: { (h: CGFloat) in
            height = h
            pin(h, on: true)
        }
        .onAppear {
            pin(height, on: true)
        }
        .onDisappear {
            pin(0, on: false)
        }
    }

    /// on 是 false 就是這一條不在了
    private func pin(_ value: CGFloat, on: Bool) {
        let bar: PinnedBarHeight = PinnedBarHeight.shared
        bar.height = on ? value : 0
        bar.tab = on ? TabKey.trip : nil
    }
}

/// 一步的外框。step 從 1 算；onBack 沒給就不畫返回鈕（第一步）。
/// count 不到 2（今天就出發的單頁）不畫圓點，也不念第幾步
struct StartStepShell<Content: View, Bar: View>: View {
    let step: Int
    let count: Int
    let title: String
    let note: String
    var onBack: (() -> Void)?
    /// 設了就捲到那個 id（還沒選的那一格）。捲完自己不會清掉，要呼叫的人清
    var scrollTo: String?
    @ViewBuilder var content: Content
    @ViewBuilder var bar: Bar
    @Environment(\.shellTab) private var shellTab: TabKey?
    /// 捲離頁頂了沒。頁頂時狀態列下緣不淡出
    @State private var scrolledDown: Bool = false
    /// VoiceOver 的焦點在不在大標上。換步時移過去，不然焦點留在「下一步」，聽不出已經換頁了
    @AccessibilityFocusState private var titleFocused: Bool

    init(
        step: Int, count: Int, title: String, note: String,
        onBack: (() -> Void)? = nil, scrollTo: String? = nil,
        @ViewBuilder content: () -> Content, @ViewBuilder bar: () -> Bar
    ) {
        self.step = step
        self.count = count
        self.title = title
        self.note = note
        self.onBack = onBack
        self.scrollTo = scrollTo
        self.content = content()
        self.bar = bar()
    }

    /// 提示條佔的那一段多高（連上下的空）。沒有提示條是 0
    private var noticeRoom: CGFloat {
        return NoticeStage.shared.room(shellTab)
    }

    /// 提示條後面墊一條畫布色，捲動內容停在它上面，最後那顆按鈕不會從提示條旁邊露出半截字。
    /// 做法同半頁裡的提示條（Kit/Scaffold.swift 的 SheetNotice）。放在 StartBar 外面，才不會算進它回報的高度
    @ViewBuilder
    private var noticeBand: some View {
        if noticeRoom > 0 {
            C.canvas
                .frame(height: noticeRoom)
                .frame(maxWidth: .infinity)
                .overlay(alignment: .top) {
                    CanvasFade()
                        .rotationEffect(.degrees(180))
                        .offset(y: -T.Space.s4)
                }
                .accessibilityHidden(true)
        }
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: T.Space.s5) {
                    head
                    content
                }
                .padding(.top, T.Space.s2)
                .padding(.horizontal, T.Size.screenMargin)
                .padding(.bottom, T.Space.s5)
                .frame(maxWidth: .infinity, alignment: .leading)
                .id(startTop)
            }
            .scrollDismissesKeyboard(.interactively)
            .onScrollGeometryChange(for: Bool.self) { (g: ScrollGeometry) -> Bool in
                return g.contentOffset.y + g.contentInsets.top > T.Space.s2
            } action: { (_: Bool, now: Bool) in
                scrolledDown = now
            }
            .background(C.canvas.ignoresSafeArea())
            .safeAreaInset(edge: .top, spacing: 0) { statusCover }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 0) {
                    noticeBand
                    // 鍵盤出來時收起來，不擋正在打的那一格
                    if !KeyboardStage.shared.up {
                        StartBar {
                            bar
                        }
                    }
                }
            }
            .onChange(of: step) { (_: Int, _: Int) in
                // 換了一步：從頭看起。不演動畫，上一步捲到哪跟這一步無關
                proxy.scrollTo(startTop, anchor: .top)
                focusTitle()
            }
            .onChange(of: scrollTo) { (_: String?, target: String?) in
                guard let target else { return }
                withAnimation(Motion.transition) {
                    proxy.scrollTo(target, anchor: .center)
                }
            }
        }
    }

    /// 換了一步：等新的內容排好，焦點移到大標，VoiceOver 會念標題和第幾步
    private func focusTitle() {
        titleFocused = false
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(T.Motion.transition))
            titleFocused = true
        }
    }

    /// 返回鈕和圓點一排，下面大標和說明。大標放大到輔助字級第一級為止，跟其他分頁的大標一樣
    private var head: some View {
        VStack(alignment: .leading, spacing: T.Space.s3) {
            HStack(spacing: T.Space.s3) {
                if let onBack {
                    StartBackButton(action: onBack)
                }
                if count > 1 {
                    StartDots(step: step, count: count)
                }
                Spacer(minLength: 0)
            }
            .frame(minHeight: T.Size.iconButton)
            // 大字換行時斷在標點後面，不會斷成「住／哪一帶」。念的照原字
            DomyText(sentenceGlued(title), .largeTitle)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .accessibilityLabel(title)
                .accessibilityValue(count > 1 ? startStepText(step, count) : "")
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($titleFocused)
                .accessibilityIdentifier("start-title")
            DomyText(sentenceGlued(note), .body, tone: .secondary)
                .accessibilityLabel(note)
                .accessibilityIdentifier("start-note")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// 往下捲的時候，內容不要跑到狀態列底下跟時間疊在一起（照 Screen 的做法）：自己不佔高度，只把底色往上鋪滿安全區
    private var statusCover: some View {
        Color.clear
            .frame(height: 0)
            .frame(maxWidth: .infinity)
            .background(C.canvas, ignoresSafeAreaEdges: .top)
            .fadeBelow(scrolledDown)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
