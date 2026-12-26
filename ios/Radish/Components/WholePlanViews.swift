// 請 AI 排整趟的幾塊畫面（.vibe/排整趟規格.md 第 2、7、8 節）。狀態和動作在 App/AppStore+WholePlan.swift。
//   WholeCover       蓋滿整頁的那一張：等同意、等待（已經等了幾秒、先不排）、沒排成（再試一次）
//   WholeStartCard   這趟還是空的時候，最上面那張「幫我排」；沒網路的那一句寫在按鈕下面
//   WholeNotesBlock  排好之後行程最上面：地圖查到哪的那一行、「這趟要先知道的事」「排不進去的」兩塊（可以收起來）、手機調過什麼
// 等待畫面不放假的進度步驟：只有轉圈和真的秒數。
import SwiftUI
import UIKit

/// 同意頁上講會送出什麼。跟 RadishCore 的 wholePlanPrompt 實際組的東西要對得上
private let WHOLE_CONSENT_WHAT: String =
    "要請 AI 排，會送出這趟的城市、日期、幾個人、住的大概位置、跟誰去、你寫的想要的、現在排了哪些站，還有「平常的我」裡的習慣（包含過敏和不吃的）。住的地方叫什麼、地址不會送。"

/* ---------- 蓋滿整頁的那一張 ---------- */

/// 掛在外殼最上面，半頁開著的時候半頁裡也掛一份（RadishApp.swift）。沒有事的時候什麼都不畫
struct WholeCover: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        if store.wholeCovering {
            ZStack {
                C.canvas.ignoresSafeArea()
                // 一頁放得下就置中；字放到很大放不下的時候（同意頁最長）改成可以捲，下面的按鈕才按得到
                ViewThatFits(in: .vertical) {
                    page
                    ScrollView {
                        page
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, T.Space.s5)
                    }
                }
                .padding(.horizontal, T.Size.screenMargin)
                .frame(maxWidth: .infinity)
            }
            .transition(.opacity)
            // 自己是一個容器：識別碼掛在這一層，裡面每一塊的識別碼照舊
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
            .accessibilityIdentifier("whole-cover")
        }
    }

    @ViewBuilder
    private var page: some View {
        switch store.wholeStage {
        case .idle:
            EmptyView()
        case .consent(let dest, _):
            consent(dest)
        case .waiting(let since, _, let onTrip):
            waiting(since, onTrip)
        case .failed:
            failed
        }
    }

    /// 等待：一句「正在排，通常不到一分鐘」，下面是真的等了幾秒，再一顆「先不排」
    private func waiting(_ since: Date, _ onTrip: Bool) -> some View {
        VStack(spacing: T.Space.s5) {
            ProgressView()
                .controlSize(.large)
                .tint(C.accent)
                .accessibilityHidden(true)
            VStack(spacing: T.Space.s2) {
                DomyText(WHOLE_WAIT_TEXT, .title2, align: .center)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("whole-wait-title")
                if onTrip {
                    DomyText(WHOLE_WAIT_ON_TRIP, .subheadline, tone: .secondary, align: .center)
                        .accessibilityIdentifier("whole-wait-on-trip")
                }
                TimelineView(.periodic(from: since, by: 1)) { context in
                    DomyText(
                        wholeWaitedText(Int(context.date.timeIntervalSince(since))), .subheadline, tone: .secondary,
                        align: .center, numeric: true
                    )
                    .accessibilityIdentifier("whole-wait-seconds")
                }
            }
            DomyButton(WHOLE_WAIT_STOP, variant: .secondary) {
                store.wholeStop()
            }
            .accessibilityIdentifier("whole-wait-stop")
        }
    }

    /// 第一次要送到這個地方：講清楚送什麼、送去哪，按了才送
    private func consent(_ dest: AIDest) -> some View {
        VStack(alignment: .leading, spacing: T.Space.s5) {
            DomyText("排之前，先跟你說會送出什麼", .title2)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("whole-consent-title")
            Card {
                DomyText(WHOLE_CONSENT_WHAT, .body)
                DomyText(aiWhereText(dest), .subheadline, tone: .secondary)
            }
            VStack(spacing: T.Space.s2) {
                DomyButton("同意並送出", fullWidth: true) {
                    store.wholeAgree(dest)
                }
                .accessibilityIdentifier("whole-consent-yes")
                DomyButton("先不要", variant: .plain, fullWidth: true) {
                    store.wholeStop()
                }
                .accessibilityIdentifier("whole-consent-no")
            }
        }
    }

    /// 沒排成：行程沒動，不自動重試
    private var failed: some View {
        VStack(spacing: T.Space.s5) {
            VStack(spacing: T.Space.s2) {
                DomyText(WHOLE_FAIL_TEXT, .title2, align: .center)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("whole-fail-title")
                DomyText("這趟沒有動。", .subheadline, tone: .secondary, align: .center)
            }
            VStack(spacing: T.Space.s2) {
                DomyButton("再試一次", fullWidth: true) {
                    store.wholeRetry()
                }
                .accessibilityIdentifier("whole-fail-retry")
                DomyButton(WHOLE_WAIT_STOP, variant: .plain, fullWidth: true) {
                    store.wholeStop()
                }
                .accessibilityIdentifier("whole-fail-stop")
            }
        }
    }
}

/* ---------- 這趟還是空的：幫我排 ---------- */

/// 這趟還沒有站、叫得到 AI 的時候放在行程最上面。沒網路時按了不送，按鈕下面寫那一句；下面自己加站照樣能用
struct WholeStartCard: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        Card(tone: .tint) {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                DomyText("這趟還是空的", .headline)
                DomyText("按一下，請 AI 把每一天排好。排好之後都可以改。", .subheadline, tone: .secondary)
            }
            DomyButton("幫我排", fullWidth: true) {
                store.wholeStart()
            }
            .accessibilityIdentifier("whole-go")
            if store.wholeOffline {
                DomyText(WHOLE_OFFLINE_TEXT, .footnote, tone: .destructive)
                    .accessibilityIdentifier("whole-offline")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("whole-start-card")
        // 沒網路那一句是按了才冒出來的字，用聽的也要知道
        .onChange(of: store.wholeOffline) { (_: Bool, now: Bool) in
            if now {
                UIAccessibility.post(notification: .announcement, argument: WHOLE_OFFLINE_TEXT)
            }
        }
    }
}

/* ---------- 排好之後行程最上面那幾塊 ---------- */

/// 可以收起來的一塊：標題一列能按，右邊寫幾條和箭頭
private struct WholeFold<Content: View>: View {
    let title: String
    let count: Int
    let key: String
    @Binding var open: Bool
    @ViewBuilder var content: Content
    @Environment(\.dynamicTypeSize) private var typeSize: DynamicTypeSize

    init(_ title: String, count: Int, key: String, open: Binding<Bool>, @ViewBuilder content: () -> Content) {
        self.title = title
        self.count = count
        self.key = key
        self._open = open
        self.content = content()
    }

    var body: some View {
        Card {
            Button {
                // 展開收合會推動下面整片行程：用不彈的那一個，也不震（Kit/Motion.swift 那張表）
                withAnimation(Motion.expand) {
                    open.toggle()
                }
            } label: {
                HStack(spacing: T.Space.s3) {
                    DomyText(title, .headline)
                        .fillLeading()
                    DomyText("\(count) 條", .footnote, tone: .secondary)
                    Image(systemName: open ? "chevron.up" : "chevron.down")
                        .font(T.TypeScale.footnote.font)
                        .foregroundStyle(C.textSecondary)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: T.Size.touch)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressStyle())
            // 卡自己上下已經留 s4，這一列的點擊高度不用再把卡撐高。
            // 輔助大字時標題會折成兩行、比點擊高度還高，再往內收就貼到卡的上緣和下面的字，所以不收
            .padding(.vertical, typeSize.isAccessibilitySize ? 0 : -T.Space.s2)
            // 名字和狀態直接掛在按鈕上：另外包一層的話，讀屏點兩下靠的是替它點中間，不是按鈕自己的動作
            .accessibilityLabel("\(title)，\(count) 條")
            .accessibilityValue(open ? "打開著" : "收起來了")
            .accessibilityIdentifier("\(key)-head")
            if open {
                VStack(alignment: .leading, spacing: T.Space.s2) {
                    content
                }
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("\(key)-body")
            }
        }
    }
}

/// 這兩塊看過了沒。第一次打開著，同一次開 app 都不動它；下次再打開 app 就先收起來，
/// 不然每次都要捲過一大塊才看到第 1 天（大字尤其長）。AI 重排、內容變了會再打開
@MainActor enum WholeNotesSeen {
    private static let key: String = "wholeNotesSeen"
    /// 這次開 app 才第一次看到的
    private static var now: Set<String> = []

    /// 該不該打開著
    static func open(_ mark: String) -> Bool {
        return now.contains(mark) || !(UserDefaults.standard.stringArray(forKey: key) ?? []).contains(mark)
    }

    static func saw(_ mark: String) {
        var list: [String] = UserDefaults.standard.stringArray(forKey: key) ?? []
        if list.contains(mark) { return }
        now.insert(mark)
        list.append(mark)
        UserDefaults.standard.set(Array(list.suffix(20)), forKey: key)
    }

    static func reset() {
        now = []
        UserDefaults.standard.removeObject(forKey: key)
    }
}

/// 行程最上面：地圖查到哪的一行，「這趟要先知道的事」「排不進去的」兩塊，手機調過什麼的一行小字，再一顆請 AI 重排。
/// 不是 AI 排的、也沒有在查地圖的這趟，什麼都不畫
struct WholeNotesBlock: View {
    @Environment(AppStore.self) private var store
    let trip: Trip
    @State private var warnOpen: Bool
    @State private var leftOpen: Bool

    init(trip: Trip) {
        self.trip = trip
        let open: Bool = trip.planNotes.map { (n: WholeNotes) -> Bool in WholeNotesSeen.open(wholeNotesMark(n)) } ?? true
        _warnOpen = State(initialValue: open)
        _leftOpen = State(initialValue: open)
    }

    var body: some View {
        let notes: WholeNotes? = trip.planNotes
        let mark: String? = notes.map { (n: WholeNotes) -> String in wholeNotesMark(n) }
        let warn: [String] = notes?.warn ?? []
        let left: [String] = notes.map { (n: WholeNotes) -> [String] in wholeLeftLines(n) } ?? []
        let fixed: String? = notes.flatMap { (n: WholeNotes) -> String? in wholeFixedLine(n) }
        let vet: String? = vetRunLine(store.vetRun)
        if notes != nil || vet != nil {
            VStack(alignment: .leading, spacing: T.Space.s3) {
                if let vet {
                    DomyText(vet, .footnote, tone: .secondary)
                        .accessibilityIdentifier("whole-vet-line")
                }
                if !warn.isEmpty {
                    WholeFold("這趟要先知道的事", count: warn.count, key: "whole-warn", open: $warnOpen) {
                        lines(warn)
                        DomyText("這些是 AI 照日期想的，沒有核對過，出發前自己再查一次。", .footnote, tone: .secondary)
                    }
                }
                if !left.isEmpty {
                    WholeFold("排不進去的", count: left.count, key: "whole-left", open: $leftOpen) {
                        lines(left)
                    }
                }
                if let fixed {
                    DomyText(fixed, .footnote, tone: .secondary)
                        .accessibilityIdentifier("whole-fixed")
                }
                if notes != nil && store.wholeCanRedo {
                    DomyButton("請 AI 重排", variant: .secondary, size: .compact) {
                        store.wholeStart()
                    }
                    .accessibilityIdentifier("whole-redo")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("whole-notes")
            .onAppear { if let mark { WholeNotesSeen.saw(mark) } }
            .onChange(of: mark) { (_: String?, new: String?) in
                guard let new else { return }
                let open: Bool = WholeNotesSeen.open(new)
                warnOpen = open
                leftOpen = open
                WholeNotesSeen.saw(new)
            }
        }
    }

    /// 一條一行
    private func lines(_ items: [String]) -> some View {
        ForEach(items.indices, id: \.self) { (i: Int) in
            DomyText(items[i], .subheadline)
        }
    }
}
