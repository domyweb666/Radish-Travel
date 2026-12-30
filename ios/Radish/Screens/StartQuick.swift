// 今天就出發的單頁（2026-12-30）：今天就要出發、或已經到了的人，開一趟只問四件事：去哪、住哪、幾點到、去幾天。
// 其他先用預設（幾個人、最後一天幾點走，RadishCore 的 QuickStart.swift），排好再到「這趟的設定」改。
// 從開一趟第一步那一列進來，左上角返回是回原本的三步，填的都還在（去哪、住哪、去幾天跟三步共用同一份表單）。
// 這裡只有欄位。外框、釘在下面的按鈕、按了「幫我排」之後怎麼開一趟都在 StartTrip.swift（跟三步走同一條路）。
// 到的那天固定是今天，不放月曆；已經到了的人凌晨四點前算前一晚（quickStartDay）。
import SwiftUI

/// 單頁的大標，跟第一步那一列同一句
let QUICK_TITLE: String = "今天就出發"

/// 「幾點到」的五顆。後面四顆的字跟三步的「第一天幾點到」一樣
private let QUICK_ARRIVES: [(QuickArrive, String)] = [
    (.here, "已經到了"), (.early, "一早就到"), (.am, "中午前"), (.pm, "下午"), (.eve, "晚上"),
]

/// 單頁上還沒選的那一格在哪（.id），釘在下面的「還沒選」點了捲到這裡。去哪用 FormSpot.city
enum QuickSpot {
    static let arrive: String = "quick-arrive"
    static let days: String = "quick-days"
}

/// 第一個還沒選的那一格。都選了是 nil
func quickMissingSpot(_ v: TripFormValue, _ arrive: QuickArrive?) -> String? {
    if v.city == nil { return FormSpot.city }
    if arrive == nil { return QuickSpot.arrive }
    if (v.days ?? 0) == 0 { return QuickSpot.days }
    return nil
}

/// 照單頁選的把表單補齊：到的那天、幾點到照選的那一顆和現在幾點換算；沒選過的幾點走、幾個人、住哪一帶用預設。
/// 三步那邊已經自己選過的（幾點走、幾個人）不蓋掉。today 是手機上的今天，hour 是現在幾點
func quickFilled(_ form: TripFormValue, _ pick: QuickArrive, today: String, hour: Int) -> TripFormValue {
    let ends: QuickEnds = quickEnds(pick, hour: hour)
    var f: TripFormValue = form
    f.start = quickStartDay(today, hour: hour, pick: pick)
    f.arrive = ends.arrive
    f.early = ends.early
    f.arriveGuess = false
    // 只有一天的行程：三步那邊先幫忙選的（沒填飛機）不算他選的，照樣換成晚上走
    if f.leave == nil || (f.days == 1 && f.leaveGuess && f.depart == nil) {
        f.leave = quickLeave(days: f.days)
        f.leaveGuess = true
    }
    if f.people == nil {
        f.people = QUICK_PEOPLE
        f.peopleGuess = true
    }
    if f.hasPack && !f.baseDone {  // city-ok: 住哪一帶只有首爾有分區，沒選先當還沒決定
        f.baseDone = true
    }
    return f
}

/// 沒填飛機時幾點走：選過的照他選的，沒選的照天數的預設；只有一天時先幫忙選的也換成預設（quickFilled 存的也是這個）
private func quickLeavePick(_ form: TripFormValue) -> Part {
    if let leave = form.leave, !(form.days == 1 && form.leaveGuess) { return leave }
    return quickLeave(days: form.days)
}

/// 大標下面那一行講的「其他先這樣排」：幾個人、最後一天幾點走。三步那邊選過的照他選的講
func quickDefaultsLine(_ form: TripFormValue) -> String {
    let people: String = tripPeopleLine(form.people ?? QUICK_PEOPLE)
    let go: String = form.cleanDepart.map { (d: TripDepart) -> String in departWhat(d) }
        ?? "\(PART[need: quickLeavePick(form)])走"
    return "\(people)、\(form.days == 1 ? "當天" : "最後一天")\(go)"
}

/// 單頁的四題：去哪、住哪（TripForm 的那兩段）、幾點到、去幾天
struct StartQuickFields: View {
    @Environment(AppStore.self) private var store
    @Binding var value: TripFormValue

    init(value: Binding<TripFormValue>) {
        self._value = value
    }

    private var pick: QuickArrive? {
        return store.startDraft.quickArrive
    }

    /// 到的那天。還沒選幾點到先照手機上的今天
    private var startDay: String {
        return quickStartDay(store.today, hour: nowHour(), pick: pick ?? QuickArrive.am)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s5) {
            TripForm(
                value: $value, minStart: store.today, fallbackBase: store.s.settings.base,
                starting: true, parts: [.dates, .stay], quick: true)
            arriveField
                .id(QuickSpot.arrive)
            daysField
                .id(QuickSpot.days)
        }
    }

    /// 選了就在下面照實寫今天從哪一段開始排；今天排不到的寫今天不排站
    private var arriveField: some View {
        FormField("幾點到", strong: true) {
            ChipRow {
                ForEach(QUICK_ARRIVES.indices, id: \.self) { (index: Int) in
                    let option: (QuickArrive, String) = QUICK_ARRIVES[index]
                    Chip(option.1, selected: pick == option.0) {
                        store.startDraft.quickArrive = option.0
                    }
                    .accessibilityIdentifier("quick-arrive-\(option.0.rawValue)")
                }
            }
            if let pick {
                DomyText(quickTodayNote(pick, hour: nowHour(), days: value.days ?? 2), .footnote, tone: .secondary)
                    .accessibilityIdentifier("quick-today-note")
            }
        }
    }

    /// 膠囊放到 QUICK_DAYS_CHIPS 天，再多的按「更多」用加減的（做法同幾個人去）。選了在下面寫哪天到、哪天回來
    private var daysField: some View {
        let days: Int = value.days ?? 0
        let many: Bool = days > QUICK_DAYS_CHIPS
        return FormField("去幾天", strong: true) {
            ChipRow {
                ForEach(TRIP_DAYS_FLOOR...QUICK_DAYS_CHIPS, id: \.self) { (n: Int) in
                    Chip("\(n) 天", selected: days == n) {
                        value.days = n
                    }
                    .accessibilityIdentifier("quick-days-\(n)")
                }
                Chip("更多", selected: many) {
                    if many { return }
                    value.days = QUICK_DAYS_CHIPS + 1
                }
                .accessibilityIdentifier("quick-days-more")
            }
            if many {
                Stepper(value: manyDays, in: (QUICK_DAYS_CHIPS + 1)...TRIP_DAYS_MAX) {
                    DomyText("\(days) 天", .body, numeric: true)
                }
                .frame(minHeight: T.Size.touch)
                .accessibilityIdentifier("quick-days-count")
            }
            if days > 0 {
                let line: String = rangeLine(startDay, days)
                // 日期黏成一段，「（四）」不會自己掉到下一行。念的照原字
                DomyText(nameGlued(line), .footnote, tone: .secondary, numeric: true)
                    .accessibilityLabel(line)
                    .accessibilityIdentifier("quick-range")
            }
        }
    }

    private var manyDays: Binding<Int> {
        return Binding<Int>(
            get: { min(max(value.days ?? QUICK_DAYS_CHIPS + 1, QUICK_DAYS_CHIPS + 1), TRIP_DAYS_MAX) },
            set: { (n: Int) in value.days = n }
        )
    }
}
