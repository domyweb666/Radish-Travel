// 這趟分頁剛排好那張卡（S01 第一次；介面重新規劃片 5 起照 .uiux/13-介面重新規劃-2026-12-23/畫面規格.md 的 TripAll：
// 淡底卡，放在「整趟」那一格、天數切換下面）。
// 回來後那張在 DoneCard.swift。TripScreen 決定放在哪，卡自己決定要不要出現。
import SwiftUI

/* ---------- 剛排好那張 ---------- */

/// 這次開 app 已經出現過的剛排好那張卡（記的是 planMarkOf）。
/// 關掉 app 再開就清空：剛排好那張卡只在排好之後第一次看到的那段時間出現
@MainActor
enum PlannedSeen {
    static var marks: Set<String> = []

    /// 這一版還是排好的樣子、那張卡該不該在。跟 AI 講的 talkFinish 也用：開一趟時寫的那句改完，卡要留著
    static func fresh(_ trip: Trip) -> Bool {
        if let saved = trip.planMark {
            return saved == planMarkOf(trip) && marks.contains(saved)
        }
        // 還沒記過：剛排好的，或更新前就排好的舊行程。舊行程動過的就不出現
        return planUntouched(trip)
    }
}

/// 淡底卡：左邊「排好了，5 天 14 站」，下面一行「有 2 站要先訂」，再一行小字照實寫這一版是誰排的（手機排的、有沒有問 AI）；
/// 右邊一顆小的「去看」，到準備的行李箱那一頁（有要先訂的才有那一行和那一顆）。
/// 下面看情況多一段：開一趟時寫的那句現在怎樣（還沒送、又送得出去才放「到問 AI 旅程送出」）。
/// 原本這裡的「換一版」介面重新規劃片 3 搬到調整這天最下面（Sheets/DaySheet.swift 的「整趟換一版」）；
/// 「回去改條件」片 5 拿掉：改條件的地方是這趟的設定（這趟右上角那顆）。
/// 只在出發前、這一版還沒動過時出現；改過一站、關掉 app 再開，就不出現了
struct PlannedCard: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav
    private let trip: Trip

    init(trip: Trip) {
        self.trip = trip
    }

    private var visible: Bool {
        let phase: Phase = phaseOf(trip.start, trip.days, store.today, store.s.debugDay)
        guard case .plan = phase else { return false }
        return PlannedSeen.fresh(trip)
    }

    /// 開一趟時寫的那句，現在送了有沒有人處理：接了 AI，或手機自己聽得懂。都沒有就不叫他去送
    private var canSend: Bool {
        if store.aiOn { return true }
        guard let wish = trip.wish else { return false }
        return wishLocalCan(wish, trip)
    }

    var body: some View {
        if visible {
            card
                // 第一次出現、整趟換一版之後（新的一版還沒記）都記一次
                .onChange(of: trip.planMark == nil, initial: true) { (_: Bool, _: Bool) in
                    remember()
                }
        }
    }

    private var card: some View {
        let text: PlanCardText = planCardText(
            trip, store.s.settings, store.s.chat, store.talkBusy, canSend: canSend)
        let held: Bool = wishStatus(trip, store.s.chat, store.talkBusy) == WishStatus.held
        let book: Int = unbookedOf(trip, store.s.checks).count
        // 沒接 AI、那句先存著：下面那行已經講了沒接 AI，這行不再寫一次「沒有問 AI」
        let head: String = (held && !canSend && trip.planBy != .ai) ? "手機排的" : text.head
        let stops: Int = allItems(trip).count
        return Card(tone: .tint) {
            // 放得下就一排：字在左、「去看」在右。字級大到放不下，按鈕換到字下面
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: T.Space.s3) {
                    lines(stops, book, head)
                        .fillLeading()
                    if book > 0 {
                        goButton
                    }
                }
                VStack(alignment: .leading, spacing: T.Space.s2) {
                    lines(stops, book, head)
                    if book > 0 {
                        goButton
                    }
                }
            }
            if let wish = text.wish {
                DomyText(wish, .subheadline)
                    .accessibilityIdentifier("planned-wish")
                if held && canSend {
                    DomyButton("到問 AI 旅程送出", variant: .secondary, size: .compact) {
                        sendWish()
                    }
                    .accessibilityIdentifier("planned-send")
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("這一版怎麼排的")
        .accessibilityIdentifier("planned-card")
    }

    /// 左邊那幾行。只講排了幾天幾站、有幾站要先訂，不寫還差幾件、做到幾成
    private func lines(_ stops: Int, _ book: Int, _ head: String) -> some View {
        VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
            DomyText("排好了，\(trip.days) 天 \(stops) 站", .headline)
                .accessibilityIdentifier("planned-title")
            if book > 0 {
                DomyText("有 \(book) 站要先訂", .subheadline, tone: .secondary)
                    .accessibilityIdentifier("planned-book-line")
            }
            DomyText(head, .footnote, tone: .secondary)
                .accessibilityIdentifier("planned-by")
        }
    }

    /// 右邊那顆「去看」：到準備的行李箱那一頁，跟這趟上面「N 站要先訂」那一條同一個去處。
    /// 照字的完整寬度定住不給壓，放不下由外面的 ViewThatFits 換到字下面
    private var goButton: some View {
        DomyButton("去看", variant: .secondary, size: .compact, label: "去準備看要先訂的站") {
            nav.showPrep(.check)
        }
        .fixedSize()
        .accessibilityIdentifier("planned-go-prep")
    }

    /// 這一版第一次出現：記下它的樣子。之後算出來對不上，就是改過了
    private func remember() {
        if trip.planMark != nil { return }
        let mark: String = planMarkOf(trip)
        PlannedSeen.marks.insert(mark)
        store.mutate { (d: inout AppState) -> Void in
            guard var t = d.trip else { return }
            t.planMark = mark
            d.trip = t
        }
    }

    /// 那句在問 AI 旅程第 1 天的輸入框裡（AppStore 的 keepDraft），切過去就能送。
    /// 片 9 問 AI 分頁退場時，這裡改成打開「用講的改」半頁
    private func sendWish() {
        nav.tripDay = 1
        nav.show(.ask)
    }
}
