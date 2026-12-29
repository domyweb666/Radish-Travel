// 這趟的設定（介面重新規劃片 4，.uiux/13-介面重新規劃-2026-12-23/畫面規格.md 的 TripSettings）：推進頁，Push.tripSettings。
// 從這趟右上角那顆進來，取代原本的「更多」半頁。由上到下：
// 名字和封面、日期和天數、幾點到幾點走、住的地方；幾個人、跟誰去、特別想要的、想怎麼玩、怎麼移動、哪幾段沒空（右邊寫現在的值，各開表單自己那一段，Sheets/TripSettingsSheet.swift）；
// 傳給旅伴看、貼上別處排好的行程；換一趟或開新的一趟；最下面單獨一張「這趟不排了，收起來」。
// 每一列的動作都是原本更多裡那一列的，可以復原的照舊可以復原。
// 更多裡其他幾列的新家：復原在這趟標題旁邊（trip-undo）；只動一天的五列在調整這天（Sheets/DaySheet.swift）；
// 自己加一站是每天下面的「在這天加一站」，順路清單併進那張半頁（Components/PoolList.swift）；花費在準備的「花費」那一列。
// 存一份備份檔 2026-12-26 拿掉：存的是手機裡全部的趟，跟「我」的「備份」那一頁同一件事。
import SwiftUI

struct TripSettingsScreen: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav
    @Environment(Sheets.self) private var sheets

    init() {}

    var body: some View {
        Screen("這趟的設定") {
            if let trip = store.s.trip {
                formRows(trip)
                wayRows(trip)
                passRows
                poolRows(trip)
                shareRows
                DomySection {
                    SettingsRow("換一趟，或開新的一趟") {
                        nav.push(.trips)
                    }
                    .accessibilityIdentifier("set-trips")
                }
                archiveBlock(trip)
            } else {
                // 這一頁開著的時候這趟不見了（例：在別的地方按了復原）。不自己跳走，講一聲，返回就是開一趟
                DomyText("現在沒有這趟。", .body, tone: .secondary)
                    .accessibilityIdentifier("set-gone")
            }
        }
    }

    /* ---------- 這趟的基本資料 ---------- */

    /// 每一列只開表單的一段，點哪列就只改那件事。這一張是哪幾天、住哪
    private func formRows(_ trip: Trip) -> some View {
        DomySection {
            SettingsRow("名字和封面", value: tripTitle(trip)) {
                sheets.open(.settings(part: .look))
            }
            .accessibilityIdentifier("set-row-look")
            SettingsRow("日期和天數", value: datesValue(trip), glued: true) {
                sheets.open(.settings(part: .dates))
            }
            .accessibilityIdentifier("set-row-dates")
            SettingsRow(
                "幾點到、幾點走",
                value: tripEndsLine(trip.arrive, trip.leave, early: trip.early == true, depart: trip.depart)
            ) {
                sheets.open(.settings(part: .ends))
            }
            .accessibilityIdentifier("set-row-ends")
            SettingsRow("住的地方", value: stayValue(trip)) {
                sheets.open(.settings(part: .stay))
            }
            .accessibilityIdentifier("set-row-stay")
        }
    }

    /// 這一張是跟誰去、怎麼玩
    private func wayRows(_ trip: Trip) -> some View {
        DomySection {
            SettingsRow("幾個人", value: tripPeopleLine(trip.people)) {
                sheets.open(.settings(part: .people))
            }
            .accessibilityIdentifier("set-row-people")
            SettingsRow("跟誰去", value: whoValue(trip)) {
                sheets.open(.settings(part: .who))
            }
            .accessibilityIdentifier("set-row-who")
            SettingsRow("特別想要的", value: wishValue(trip)) {
                sheets.open(.settings(part: .wish))
            }
            .accessibilityIdentifier("set-row-wish")
            SettingsRow("想怎麼玩", value: styleValue(trip)) {
                sheets.open(.settings(part: .style))
            }
            .accessibilityIdentifier("set-row-style")
            SettingsRow("怎麼移動", value: rideLine(trip)) {
                sheets.open(.settings(part: .drive))
            }
            .accessibilityIdentifier("set-row-drive")
            SettingsRow("哪幾段沒空", value: busyValue(trip)) {
                sheets.open(.settings(part: .busy))
            }
            .accessibilityIdentifier("set-row-busy")
        }
    }

    private func whoValue(_ trip: Trip) -> String {
        let text: String = whoText(trip.who, trip.kidAge)
        return text.isEmpty ? "還沒選" : text
    }

    /// 那句可能很長，只放前面幾個字，點進去看得到全部
    private func wishValue(_ trip: Trip) -> String {
        let text: String = oneLine(trip.wish ?? "")
        if text.isEmpty { return "還沒寫" }
        return text.count > 20 ? String(text.prefix(19)) + "…" : text
    }

    /// 一兩段直接寫，再多的寫幾段
    private func busyValue(_ trip: Trip) -> String {
        let list: [TripBusy] = trip.busy ?? []
        if list.isEmpty { return "都有空" }
        return list.count > 2 ? "\(list.count) 段" : busyText(list)
    }

    /// 例：1/8（五）到 1/12（二）
    private func datesValue(_ trip: Trip) -> String {
        let last: String = addDays(trip.start, max(trip.days, 1) - 1)
        return "\(fmtDay(trip.start))到 \(fmtDay(last))"
    }

    /// 填了住宿名稱就寫名稱；沒填，首爾寫住哪一帶。還沒決定住哪一帶時路線是先照平常的我那一帶算的，照實寫。
    /// 別的城市沒有哪一帶，沒填就寫還沒填
    private func stayValue(_ trip: Trip) -> String {
        let more: Int = staysClean(trip.stays, days: trip.days)?.count ?? 0
        let first: String = firstStay(trip)
        return more > 0 ? "\(first)，中途換 \(more) 間" : first
    }

    private func firstStay(_ trip: Trip) -> String {
        if let name = trip.stayName, !name.isEmpty { return name }
        guard trip.hasPack else { return "還沒填" }  // city-ok: 住哪一帶只有首爾有分區
        let area: String = HOTEL[need: baseOf(trip, store.s.settings)].n
        if trip.base == nil { return "還沒決定，先算\(area)一帶" }
        return "\(area)一帶"
    }

    /// 這趟有什麼不一樣選了哪幾個，照表單上的順序
    private func styleValue(_ trip: Trip) -> String {
        let picked: [Tweak] = trip.tweaks ?? []
        let names: [String] = TWEAKS.filter { (k: Tweak) -> Bool in picked.contains(k) }
            .map { (k: Tweak) -> String in TWEAK_TEXT[need: k].name }
        return names.isEmpty ? "跟平常一樣" : names.joined(separator: "、")
    }

    /* ---------- 這趟通行證 ---------- */

    /// 只有走蘿蔔旅行後端的人才有這一列（自己填金鑰、連電腦、沒接 AI 的不算句數，用不到）。
    /// 右邊寫有沒有、還剩幾句，點了開付費頁（Sheets/PassSheet.swift）
    @ViewBuilder
    private var passRows: some View {
        if store.passOn {
            DomySection {
                SettingsRow("這趟通行證", value: passValue) {
                    store.openPass()
                }
                .accessibilityIdentifier("set-pass")
            }
        }
    }

    private var passValue: String {
        let left: Int = store.talkLeft ?? 0
        let has: String = store.tripHasPass ? "有" : "還沒買"
        if left <= 0 { return "\(has)，AI 句數用完了" }
        return "\(has)，還能問 AI \(left) 句"
    }

    /* ---------- 回來後的順路清單 ---------- */

    /// 順路清單平常在「在這天加一站」的半頁裡。回來後每天下面沒有那一顆，清單就沒有地方看了，
    /// 所以只在回來後、清單不是空的時候放在這裡：看得到、可以拿掉（可以復原），不給「排進第 N 天」。
    /// 包一層認得出來的代號，測試認這一塊在不在
    @ViewBuilder
    private func poolRows(_ trip: Trip) -> some View {
        if store.phase == Phase.done && !(trip.pool ?? []).isEmpty {
            PoolList(day: max(trip.days, 1), canPlan: false)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("set-pool")
        }
    }

    /* ---------- 傳出去、貼進來 ---------- */

    /// 貼上那一列已經回來了就不出現（PasteTripRow 自己看）
    private var shareRows: some View {
        DomySection {
            SettingsRow("傳給旅伴看") {
                sheets.open(.shareTrip)
            }
            .accessibilityIdentifier("set-share")
            PasteTripRow(day: shownDay)
        }
    }

    /// 這趟分頁現在看的那一天（TripScreen 的 shownDay 同一個算法）：貼的字沒寫第幾天就從這一天放
    private var shownDay: Int {
        guard let trip = store.s.trip else { return 1 }
        var today: Int? = nil
        if case .trip(let d)? = store.phase { today = d }
        return max(1, min(nav.tripDay ?? today ?? 1, trip.days))
    }

    /* ---------- 收起來 ---------- */

    /// 單獨一張放最下面，不跟常用的擠在一起。下面那行照實講收到哪：
    /// 有去過的站收進去過的地方，一站都沒去過放到我的旅行（TripActions.swift 的 archiveTrip）
    private func archiveBlock(_ trip: Trip) -> some View {
        let place: String = tripVisited(trip) ? "去過的地方" : "我的旅行"
        return DomySection(footer: "收起來的，在「我」的「\(place)」找得回來。") {
            SettingsRow("這趟不排了，收起來", destructive: true) {
                archive()
            }
            .accessibilityIdentifier("set-archive")
        }
    }

    /// 可以復原。收掉之後這一頁沒有東西可以設定，回這趟分頁最上層（那裡變成開一趟），提示條和「復原」在那裡
    private func archive() {
        store.act(undoable: true) { (d: inout AppState) -> String? in
            return archiveTrip(&d)
        }
        nav.show(.trip)
    }
}
