// 這趟的順路清單那一塊：自己加的、不排時間、有空再去的地方，每一列可以排進這一天、可以拿掉。
// 放在「在這天加一站」的半頁裡（Sheets/AddSheet.swift，打字框是空的時候），原本在「更多」半頁，介面重新規劃片 4 搬過來。
// 清單是空的就整塊不出現。放進清單的地方是加一站第二步的「順路有空再去」。
// 回來後沒有「在這天加一站」，這份清單改從這趟的設定看、拿掉（Screens/TripSettingsScreen.swift，canPlan 給 false）。
// 規則在 RadishCore：poolToDay（PlanEdits.swift）、removeFromPool（TripActions.swift），兩個動作都可以復原。
import SwiftUI

struct PoolList: View {
    @Environment(AppStore.self) private var store
    /// 「排進第 N 天」的那一天：加一站半頁要排的那一天
    let day: Int
    /// 給不給「排進第 N 天」。回來後從這趟的設定進來的那一份只給看、給拿掉（那時候沒有哪一天可以排了）
    var canPlan: Bool = true

    /// 旅途中的現在；出發前、回來後是 nil
    private var now: TripNow? {
        guard let phase = store.phase else { return nil }
        return tripNow(chatClock(phase))
    }

    var body: some View {
        if let trip = store.s.trip {
            let pool: [String] = trip.pool ?? []
            // 這一天還有沒有能排的時段（不在路上、還沒過）。沒有就不給「排進第 N 天」
            let room: Bool = canPlan && dayHasRoom(trip, day, now)
            if !pool.isEmpty {
                DomySection("順路清單") {
                    ForEach(Array(pool.enumerated()), id: \.element) { pair in
                        row(pair.offset, pair.element, room)
                    }
                }
            }
        }
    }

    /// 一列：名字，右邊「排進第 N 天」「拿掉」。一列放不下（名字長、字放大）就名字一行、按鈕一行；
    /// 字再大，兩顆按鈕也各一行。按鈕固定照自己的寬，不然 HStack 先對半分，「第幾天」會被切掉。
    /// 右邊用負的留白抵掉膠囊自己的內距，「拿掉」的字才跟別列的箭頭切齊；點擊範圍不變，剛好到卡邊。
    /// 按了之後半頁留著（清單還有別的可以接著處理），提示條在半頁下緣
    private func row(_ index: Int, _ name: String, _ room: Bool) -> some View {
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: T.Space.s3) {
                DomyText(name, .body, lines: 1)
                    .fillLeading()
                HStack(spacing: 0) {
                    buttons(index, name, room)
                }
                .fixedSize(horizontal: true, vertical: false)
                .padding(.trailing, -T.Space.s4)
            }
            VStack(alignment: .trailing, spacing: 0) {
                DomyText(nameGlued(name), .body)
                    .accessibilityLabel(name)
                    .fillLeading()
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 0) {
                        buttons(index, name, room)
                    }
                    .fixedSize(horizontal: true, vertical: false)
                    .padding(.trailing, -T.Space.s4)
                    VStack(alignment: .trailing, spacing: 0) {
                        buttons(index, name, room)
                    }
                    .padding(.trailing, -T.Space.s4)
                }
            }
        }
        .padding(.vertical, T.Space.s3)
        .frame(minHeight: T.Size.row)
    }

    /// 兩顆按鈕。橫的排還是直的排由外面包的 HStack、VStack 決定
    @ViewBuilder
    private func buttons(_ index: Int, _ name: String, _ room: Bool) -> some View {
        if room {
            DomyButton(
                "排進第 \(day) 天", variant: .plain, size: .compact, label: "把\(name)排進第 \(day) 天"
            ) {
                plan(name)
            }
            .accessibilityIdentifier("pool-plan-\(index)")
        }
        DomyButton("拿掉", variant: .plain, size: .compact, label: "拿掉：\(name)") {
            store.act(undoable: true) { (d: inout AppState) -> String? in
                return removeFromPool(&d, name)
            }
        }
        .accessibilityIdentifier("pool-remove-\(index)")
    }

    /// 清單裡的一個名字排進這一天，同一步從清單拿掉。提示條講排到哪，可以復原
    private func plan(_ name: String) {
        let which: Int = day
        let at: TripNow? = now
        store.act(undoable: true) { (d: inout AppState) -> String? in
            return poolToDay(&d, name, which, at)
        }
    }
}
