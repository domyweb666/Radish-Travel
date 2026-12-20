// 這趟分頁最上面，剛排好那張卡（S01 第一次，線框 .uiux/03-線框/線框/A4-Planned.dc.html）。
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

/// 按「換一版」之後蘿蔔人想多久，再回去歡呼
private let thinkSeconds: Double = 0.6  // 蘿蔔人換動作的時間，不是畫面的動畫曲線

/// 一行寫這一版是誰排的，右邊「換一版」（同樣條件洗牌重排）和「回去改條件」（回到開一趟，剛剛填的都留著），兩顆都可以復原。
/// 下面看情況多一行：開一趟時寫的那句現在怎樣（還沒送、又送得出去才放「到問 AI 旅程送出」）、有幾站要先訂。
/// 只在出發前、這一版還沒動過時出現；改過一站、關掉 app 再開，就不出現了。
/// 蘿蔔人在旁邊歡呼，按「換一版」的當下想一下再回來歡呼。它是裝飾，放不下就不畫
struct PlannedCard: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav
    @Environment(\.accessibilityReduceMotion) private var reduceMotion: Bool
    @State private var buddy: BuddyBurst = BuddyBurst(.cheer)
    private let trip: Trip
    /// 換一版時，正在看的那一天怎麼翻（TripScreenParts.swift）
    private let flip: PlanFlip
    /// 正在看第幾天。在看整趟就是 nil，沒有清單可以翻
    private let day: Int?

    init(trip: Trip, flip: PlanFlip, day: Int?) {
        self.trip = trip
        self.flip = flip
        self.day = day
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
                // 第一次出現、換一版之後（新的一版還沒記）都記一次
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
        return Card {
            // 放得下就一行：蘿蔔人、字、兩顆在右。放不下，兩顆換到字的下一行，蘿蔔人站在這兩行旁邊，不另外佔一行；
            // 字級大到連這樣都放不下，就不畫蘿蔔人；兩顆並排也放不下，再上下排
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: 0) {
                    RadishBuddy(action: buddy.action, size: T.Size.row)
                        // 跟右邊的按鈕一樣縮高度，人照畫，卡不會變厚
                        .padding(.vertical, -T.Space.s3)
                        .padding(.trailing, T.Space.s3)
                    DomyText(head, .footnote, tone: .secondary, lines: 1)
                        .fillLeading()
                    headButtons
                        // 高度只縮按鈕的：卡只有這一行時，上下不會比別的卡厚
                        .padding(.vertical, -T.Space.s2)
                }
                HStack(alignment: .center, spacing: T.Space.s3) {
                    RadishBuddy(action: buddy.action, size: BUDDY_SIZE.card)
                        .padding(.vertical, -T.Space.s2)
                    VStack(alignment: .leading, spacing: 0) {
                        DomyText(head, .footnote, tone: .secondary)
                        headButtons
                            .padding(.leading, -T.Space.s4)
                    }
                    .fillLeading()
                }
                VStack(alignment: .leading, spacing: 0) {
                    DomyText(head, .footnote, tone: .secondary)
                    ViewThatFits(in: .horizontal) {
                        headButtons
                        VStack(alignment: .leading, spacing: 0) {
                            shuffleButton
                            dropButton
                        }
                    }
                    .padding(.leading, -T.Space.s4)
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
            if book > 0 {
                HStack(alignment: .center, spacing: T.Space.s2) {
                    DomyText("\(book) 站要先訂", .subheadline)
                        .fillLeading()
                    DomyButton("看要先訂的", variant: .plain, size: .compact) {
                        nav.guidePart = GuidePart.check
                        nav.show(.guide)
                    }
                    // 字放大時讓左邊那句換行，不截按鈕的字
                    .fixedSize()
                    .padding(.vertical, -T.Space.s2)
                    .padding(.trailing, -T.Space.s4)
                    .accessibilityIdentifier("planned-book")
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("這一版怎麼排的")
        .accessibilityIdentifier("planned-card")
    }

    /// 右邊那兩顆並排。最右邊那顆的字貼齊卡的內距。
    /// 照字的完整寬度定住不給壓：跟左邊那行字擠同一排時，HStack 會先只分一半寬給這兩顆，「回去改條件」就被截成「回去改…」。
    /// 放不下時由外面的 ViewThatFits 換到下一行或上下排，不會截字
    private var headButtons: some View {
        HStack(alignment: .center, spacing: 0) {
            shuffleButton
            dropButton
                .padding(.trailing, -T.Space.s4)
        }
        .fixedSize()
    }

    private var shuffleButton: some View {
        DomyButton("換一版", variant: .plain, size: .compact) {
            shuffle()
        }
        .accessibilityIdentifier("planned-shuffle")
    }

    private var dropButton: some View {
        DomyButton("回去改條件", variant: .plain, size: .compact) {
            drop()
        }
        .accessibilityIdentifier("planned-drop")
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

    /// 同樣的條件再排一版。可以復原。換到了，正在看的那一天翻一下、震一次；排不出別的版本就不翻也不震，提示條會講。
    /// 開著「減少動態效果」就不翻，直接換
    private func shuffle() {
        guard let now = store.s.trip else { return }
        if !reduceMotion {
            buddy.play(.think, seconds: thinkSeconds)
        }
        let done: Bool = flip.run(now, store.marks, day: reduceMotion ? nil : day) { () -> Bool in
            return store.shufflePlan()
        }
        if done {
            Haptic.select()
        }
    }

    /// 回到開一趟，剛剛填的條件（含想怎麼玩那句）放回表單。可以復原，復原拿得回這一版
    private func drop() {
        Haptic.select()
        var form: TripFormValue = formOf(trip)
        form.wish = trip.wish ?? ""
        store.act(undoable: true) { (d: inout AppState) -> String? in
            return dropPlan(&d, kept: true)
        }
        var draft: StartDraft = StartDraft()
        draft.form = form
        // 已經排過一趟了，不再問第一次的四題
        draft.first = false
        // 記下是從哪一趟帶回來的：按復原拿回那一趟時，這份草稿跟著清掉
        draft.from = trip.id
        store.startDraft = draft
    }

    /// 那句在問 AI 旅程第 1 天的輸入框裡（AppStore 的 keepDraft），切過去就能送
    private func sendWish() {
        nav.tripDay = 1
        nav.show(.ask)
    }
}
