// 旅行牌的入口：第一趟之前自動開、開一趟第一步上面那張小牌、平常的我裡的那一列（.vibe/每個城市拉齊-施工規格.md 第 0 節）。
// 牌面、一題一題問、動畫都在 TravelCard/（TravelCardFlow、TravelMiniCard），這裡只管什麼時候開、答案存去哪。
// 規則在 RadishCore 的 TravelCard.swift，存檔和復原在 AppStore 的 useTravelCard、skipTravelCard、keepTravelHalf。
import SwiftUI

/// 第一趟之前要不要自動跳出來。正式版一律會；UI 測試（帶 -uitest）預設不跳，帶 -uitest-travel 才跟正式版一樣
enum TravelGate {
    static var auto: Bool {
        #if DEBUG
            let args: [String] = ProcessInfo.processInfo.arguments
            if args.contains("-uitest") && !args.contains("-uitest-travel") { return false }
        #endif
        return true
    }
}

/// 旅行牌每選一張、每打一個字叫一次：做到一半 app 被關掉，下次打開接著做。不算答過
private struct TravelKeepKey: EnvironmentKey {
    static let defaultValue: @MainActor @Sendable (TravelPicks) -> Void = { (_: TravelPicks) in }
}

extension EnvironmentValues {
    var travelKeep: @MainActor @Sendable (TravelPicks) -> Void {
        get { self[TravelKeepKey.self] }
        set { self[TravelKeepKey.self] = newValue }
    }
}

/// 開著的那一次。picks 是打開時放什麼，shown 是平常的我那時的樣子（取消了哪個標籤跟它比）
struct TravelOpen: Identifiable {
    let id: UUID = UUID()
    let picks: TravelPicks
    let shown: TravelPicks

    @MainActor
    init(_ store: AppStore) {
        self.picks = travelOpening(store.s)
        self.shown = travelPicks(store.s)
    }
}

/// 蓋滿整個螢幕的旅行牌。open 有值就開
struct TravelCover: ViewModifier {
    @Environment(AppStore.self) private var store
    @Binding var open: TravelOpen?
    /// 答案存好、牌收完之後做的事
    let onUsed: () -> Void
    @State private var used: Bool = false

    init(open: Binding<TravelOpen?>, onUsed: @escaping () -> Void = {}) {
        self._open = open
        self.onUsed = onUsed
    }

    func body(content: Content) -> some View {
        content.fullScreenCover(item: $open, onDismiss: { closed() }) { (now: TravelOpen) in
            TravelCardFlow(
                picks: now.picks, startAtCard: now.picks.done,
                onSkip: {
                    // 改到一半不改了：已經有牌的，改到一半的那一份不留；第一次做到一半跳過的留著，點小牌接著做
                    if now.shown.done { store.keepTravelHalf(nil) }
                    store.skipTravelCard()
                    open = nil
                },
                onDone: { (picks: TravelPicks) in
                    used = true
                    store.useTravelCard(picks, shown: now.shown)
                    open = nil
                }
            )
            .environment(\.travelKeep, { (picks: TravelPicks) in store.keepTravelHalf(picks) })
            .environment(store)
            .tint(C.accent)
        }
    }

    private func closed() {
        guard used else { return }
        used = false
        onUsed()
    }
}

/// 小牌加兩行字，點了打開旅行牌。開一趟的第一步、平常的我共用
struct TravelRow: View {
    @Environment(AppStore.self) private var store
    let action: () -> Void

    init(action: @escaping () -> Void) {
        self.action = action
    }

    var body: some View {
        let picks: TravelPicks = travelPicks(store.s)
        let lines: (head: String, more: String)? = travelLines(picks)
        let head: String = lines?.head ?? "還沒做旅行牌"
        let more: String = lines?.more ?? "沒做也能排，照一般的排法。點這裡做一張。"
        Button(action: action) {
            HStack(spacing: T.Space.s3) {
                TravelMiniCard(picks: picks)
                    .frame(width: T.Size.button)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: T.Space.s1) {
                    DomyText(head, .headline)
                    if !more.isEmpty {
                        DomyText(more, .footnote, tone: .secondary, lines: 2)
                    }
                }
                .fillLeading()
                Chevron()
            }
            .padding(T.Space.s3)
            .background(C.surface, in: RoundedRectangle(cornerRadius: T.Radius.lg, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("我的旅行牌，\(head)，\(more)")
        .accessibilityHint("點了可以改")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("travel-row")
    }
}
