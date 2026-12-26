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
    /// 四套各自取的牌名。換了跟誰去，牌名跟著換成那一套的
    let names: [TripKind: String]

    @MainActor
    init(_ store: AppStore) {
        self.picks = travelOpening(store.s)
        self.shown = travelPicks(store.s)
        self.names = travelNames(store.s)
    }
}

/// 開一趟上面那張小牌在螢幕上的位置：按「用這張開一趟」時大牌縮到這裡。不用叫畫面重算，所以不是 @Observable
@MainActor
final class TravelSpot {
    var frame: CGRect? = nil
    /// 那一列在不在畫面上。切到別的分頁、走到下一步就不在
    var shown: Bool = false
}

/// 蓋滿整個螢幕的旅行牌。open 有值就開
struct TravelCover: ViewModifier {
    @Environment(AppStore.self) private var store
    @Binding var open: TravelOpen?
    /// 收掉時大牌縮到哪。nil 是照平常滑下去
    let spot: TravelSpot?
    /// 答案存好、牌收完之後做的事
    let onUsed: () -> Void
    @State private var used: Bool = false

    init(open: Binding<TravelOpen?>, spot: TravelSpot? = nil, onUsed: @escaping () -> Void = {}) {
        self._open = open
        self.spot = spot
        self.onUsed = onUsed
    }

    func body(content: Content) -> some View {
        content.fullScreenCover(item: $open, onDismiss: { closed() }) { (now: TravelOpen) in
            TravelCardFlow(
                picks: now.picks, startAtCard: now.picks.done, opened: now.shown.who, names: now.names,
                onSkip: {
                    // 正在收的時候又點到的不算
                    guard open != nil else { return }
                    // 改到一半不改了：已經有牌的，改到一半的那一份不留；第一次做到一半跳過的留著，點小牌接著做。
                    // 取好的名字照樣存
                    let named: TravelPicks? = travelNameOnly(store.s.travelHalf, shown: now.shown)
                    if now.shown.done { store.keepTravelHalf(nil) }
                    if let named { store.useTravelCard(named, shown: now.shown) }
                    store.skipTravelCard()
                    open = nil
                },
                onDone: { (picks: TravelPicks) in
                    guard open != nil else { return }
                    used = true
                    store.useTravelCard(picks, shown: now.shown)
                },
                landing: { spot?.shown == true ? spot?.frame : nil },
                onClose: { (quick: Bool) in close(quick) }
            )
            .environment(\.travelKeep, { (picks: TravelPicks) in
                // 存好或離開之後，收掉的那半秒再點到的不要又存成做到一半
                guard open != nil, !used else { return }
                store.keepTravelHalf(picks)
            })
            .environment(store)
            .tint(C.accent)
            // 要縮到小牌的那一次，背景淡掉要看得到後面那一頁
            .presentationBackground(spot == nil ? TarotInk.night : Color.clear)
        }
        // 每開一次都從還沒用過算起
        .onChange(of: open?.id) { (_: UUID?, now: UUID?) in
            if now != nil { used = false }
        }
    }

    /// quick 是大牌已經縮到小牌的位置，直接拿掉，不要再滑下去
    private func close(_ quick: Bool) {
        var way: Transaction = Transaction()
        way.disablesAnimations = quick
        withTransaction(way) {
            open = nil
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
    @Environment(\.dynamicTypeSize) private var typeSize
    /// 小牌的位置報到這裡，大牌收掉時縮過來
    let spot: TravelSpot?
    let action: () -> Void

    init(spot: TravelSpot? = nil, action: @escaping () -> Void) {
        self.spot = spot
        self.action = action
    }

    var body: some View {
        let picks: TravelPicks = travelPicks(store.s)
        let lines: (head: String, more: String)? = travelLines(picks)
        let head: String = lines?.head ?? "還沒做旅行牌"
        // 會不會幫他排要看城市和有沒有接 AI，這裡不講，去哪那一列下面會寫
        let more: String = lines?.more ?? "點這裡做一張。"
        Button(action: action) {
            HStack(spacing: T.Space.s3) {
                TravelMiniCard(picks: picks)
                    .frame(width: T.Size.button)
                    .onGeometryChange(for: CGRect.self) { (g: GeometryProxy) -> CGRect in g.frame(in: .global) } action: { (box: CGRect) in
                        spot?.frame = box
                    }
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: T.Space.s1) {
                    DomyText(head, .headline)
                    if !more.isEmpty {
                        DomyText(more, .footnote, tone: .secondary, lines: typeSize.isAccessibilitySize ? nil : 2)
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
        .onAppear { spot?.shown = true }
        .onDisappear { spot?.shown = false }
    }
}
