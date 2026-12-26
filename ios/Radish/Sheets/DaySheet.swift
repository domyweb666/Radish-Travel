// 調整這天（介面重新規劃片 3，.uiux/13-介面重新規劃-2026-12-23/畫面規格.md 的 DaySheet）：半頁。
// 從這趟每天標題右邊那顆「調整這天」打開：sheets.open(.daySheet(day:))。動的都是帶進來的那一天，不是今天。
// 白卡五列：這天排輕一點、下雨換成室內的、排順序（開 OrderDaySheet）、上午和下午對調、整天跟別天對調；隔一段一張卡「重排這一天」；
// 再隔一段小標「整趟」，下面「整趟換一版」（原本在剛排好那張卡上，叫「換一版」）。
// 這幾列原本在「更多」半頁（片 4 退場了），引擎函式沒換，照舊走 store.act(undoable: true)，這趟標題旁的「復原」退得回來。
// 副標下面一句講刪一站、換一站要去哪裡按（2026-12-25 新手走查：在這張找不到）。
// 做不了的列不出現；只有下雨那一列每天都在，沒得換時按了講原因（Components/RainRow.swift）。
// 別的城市（trip.hasPack 是 false）沒有下雨那一列，也沒有整趟換一版（從空白開始，沒有哪一版可以換）。
// AI 排的行程、現在叫得到 AI：有「請 AI 重排」了，也不放整趟換一版。
import SwiftUI

/// 調整這天半頁裡現在有哪幾列。這趟那顆「調整這天」也看這一份：一列都沒有就不放那顆
struct DayAdjust {
    /// 排輕一點要先不去的那一站。沒有可以拿的是 nil
    var light: Stop? = nil
    var rain: Bool = false
    /// 能動的站至少兩站，才有順序可以排
    var order: Bool = false
    var swapHalf: Bool = false
    /// 可以整天對調的那幾天
    var others: [Int] = []
    var replan: Bool = false
    var shuffle: Bool = false

    /// 最上面那張白卡有沒有東西
    var hasDayRows: Bool {
        return light != nil || rain || order || swapHalf || !others.isEmpty
    }

    var isEmpty: Bool {
        return !hasDayRows && !replan && !shuffle
    }
}

/// 第 day 天現在可以怎麼調整。已經回來、旅途中已經過去的那幾天都不能調整
/// canRedo 是現在能不能請 AI 重排（AppStore 的 wholeCanRedo）：AI 排的那趟已經有「請 AI 重排」，就不放整趟換一版
func dayAdjust(_ s: AppState, _ phase: Phase?, _ day: Int, canRedo: Bool) -> DayAdjust {
    var out: DayAdjust = DayAdjust()
    guard let trip = s.trip, let phase, phase != Phase.done else { return out }
    guard day >= 1, day <= trip.days else { return out }
    let now: TripNow? = tripNow(chatClock(phase))
    if let now, day < now.day { return out }
    // 有已經過了的時段、有拔起來的站就不能對調
    let hasHalves: Bool = slotAt(trip, day, .am) != nil && slotAt(trip, day, .pm) != nil
    out.light = lightenPick(trip, day, s.checks)
    out.rain = trip.hasPack
    out.order = canOrderDay(trip, day, now)
    out.swapHalf = hasHalves && !dayFrozen(trip, now, day)
    out.others = swapDayChoices(trip, day, now)
    out.replan = canReplanDay(trip, day, now)
    // 有去過的站，整趟重排會把去過的紀錄洗掉（reshuffleCurrent 會擋），這一列就不放
    let byAI: Bool = trip.planNotes != nil && canRedo
    out.shuffle = trip.hasPack && !tripVisited(trip) && !byAI
    return out
}

struct DaySheet: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(\.dynamicTypeSize) private var typeSize
    private let day: Int

    init(day: Int) {
        self.day = day
    }

    /// 旅途中的現在；出發前、回來後是 nil
    private var now: TripNow? {
        guard let phase = store.phase else { return nil }
        return tripNow(chatClock(phase))
    }

    /// 輔助使用的大字：一開就是整張高，七列才看得完
    private var detents: Set<PresentationDetent> {
        if typeSize.isAccessibilitySize { return [.large] }
        return [.fraction(0.86), .large]  // domy-ignore: 規格的半頁約 600 高，多一句說明和排順序那一列再加高，七列要不用捲就看完
    }

    var body: some View {
        Group {
            if let trip = store.s.trip, day >= 1, day <= trip.days {
                page(trip)
            } else {
                SheetScaffold("調整這天", onClose: { sheets.close() }) {
                    DomyText("這一天不在這趟裡了。", .body, tone: .secondary)
                }
            }
        }
        .presentationDetents(detents)
    }

    /// 「1/10（日）・3 站，1 站鎖住」。鎖住的算法跟清單上那顆鎖的小標一樣：說過重排不動、還沒去的
    private func summary(_ trip: Trip) -> String {
        let stops: [Found] = dayStops(trip, day)
        let date: String = tripDayLabel(trip, day)
        if stops.isEmpty { return "\(date)・這天沒有排站" }
        let locked: Int = stops.filter { (x: Found) -> Bool in
            return stopLocked(x.it) && x.it.status != .pulled
        }.count
        if locked == 0 { return "\(date)・\(stops.count) 站" }
        return "\(date)・\(stops.count) 站，\(locked) 站鎖住"
    }

    /// 這天有還沒去的站，那一列右邊才有「改」
    private func hasEditable(_ trip: Trip) -> Bool {
        return dayStops(trip, day).contains { (x: Found) -> Bool in x.it.status == .kept }
    }

    private func page(_ trip: Trip) -> some View {
        let can: DayAdjust = dayAdjust(store.s, store.phase, day, canRedo: store.wholeCanRedo)
        return SheetScaffold("調整第 \(day) 天", onClose: { sheets.close() }) {
            DomyText(summary(trip), .subheadline, tone: .secondary)
                // 接在標題下面。不能往上縮：這是捲動區第一塊，負的留白會被捲動區的上緣切掉
                .accessibilityIdentifier("day-sheet-when")
            if hasEditable(trip) {
                DomyText("只想刪掉或換掉一站，關掉這張，按那一站右邊的「改」。", .footnote, tone: .secondary)
                    .accessibilityIdentifier("day-sheet-tip")
            }
            if can.isEmpty {
                DomyText("這天現在沒有可以調整的。", .body, tone: .secondary)
            }
            if can.hasDayRows {
                dayRows(trip, can)
            }
            if can.replan {
                DomySection {
                    ReplanDayRow(day: day)
                }
                // 規格兩張卡之間隔 20：外框每塊隔 16，這裡補 4
                .padding(.top, T.Space.s1)
            }
            if can.shuffle {
                VStack(alignment: .leading, spacing: T.Space.s2) {
                    DomyText("整趟", .footnote, tone: .secondary)
                        .padding(.horizontal, T.Space.s1)
                        .accessibilityAddTraits(.isHeader)
                    DomySection {
                        StopMenuRow(title: "整趟換一版", note: "鎖住、訂好的站不會動，排完可以復原") {
                            // 半頁先收，這趟那一頁等它收完才換、才翻（TripScreen 的 shuffleAfterSheet）
                            sheets.askShuffle()
                        }
                        .accessibilityIdentifier("trip-shuffle")
                    }
                }
                .padding(.top, T.Space.s1)
            }
        }
    }

    /// 最上面那張白卡：只動這一天的五列
    private func dayRows(_ trip: Trip, _ can: DayAdjust) -> some View {
        return DomySection {
            if let light = can.light {
                StopMenuRow(title: "這天排輕一點", note: "先不去\(light.n)，會放進下次再來") {
                    lighten(light)
                }
                .accessibilityIdentifier("day-light")
            }
            if can.rain {
                RainRow(day: day)
            }
            if can.order {
                StopMenuRow(title: "排順序", note: "也能拖到別的時段") {
                    sheets.open(.orderDay(day: day))
                }
                .accessibilityIdentifier("day-order")
            }
            if can.swapHalf {
                StopMenuRow(title: "上午和下午對調") {
                    swapHalves()
                }
                .accessibilityIdentifier("day-swap-half")
            }
            if !can.others.isEmpty {
                PickerRow("整天跟別天對調", value: "選一天") {
                    ForEach(can.others, id: \.self) { (other: Int) in
                        Button("第 \(other) 天 \(tripDayLabel(trip, other))") {
                            swapDay(other)
                        }
                    }
                }
                .accessibilityIdentifier("day-swap-day")
            }
        }
    }

    private func swapHalves() {
        let which: Int = day
        // 按下那一刻的現在：半頁開著的時候上午過了、或剛拔了一站，就不換
        let at: TripNow? = now
        store.act(undoable: true) { (d: inout AppState) -> String? in
            guard var trip = d.trip else { return nil }
            if dayFrozen(trip, at, which) {
                return "第 \(which) 天有已經過了的時段或拔起來的站，上午和下午不能對調"
            }
            let before: Trip = trip
            let err: String? = swapParts(&trip, which, .am, .pm)
            d.trip = trip
            if let err { return err }
            // 換了時段，可能排到不開的時候
            return "第 \(which) 天上午和下午對調了。" + closedTail(before, trip)
        }
        sheets.close()
    }

    /// 整天跟別天對調。有一天不能搬（過了的時段、拔起來的站）就不動，話裡會講
    private func swapDay(_ other: Int) {
        let which: Int = day
        let at: TripNow? = now
        store.act(undoable: true) { (d: inout AppState) -> String? in
            guard var trip = d.trip else { return nil }
            let before: Trip = trip
            let said: String = swapWholeDays(&trip, which, other, at)
            d.trip = trip
            // 換了天，星期幾不一樣，可能排到休館那天
            return said + closedTail(before, trip)
        }
        sheets.close()
    }

    /// 這天排輕一點：那一站整站放進下次再來，之後排得回來。每一天都能按（原本只有旅途中的今天有），
    /// 提示條照實講是哪一天
    private func lighten(_ stop: Stop) {
        let big: Bool = isBig(stop)
        let which: String = now?.day == day ? "今天" : "第 \(day) 天"
        store.act(undoable: true) { (d: inout AppState) -> String? in
            guard var trip = d.trip else { return nil }
            var seeds: [Seed] = d.seeds
            // 半頁開著的時候這一站被拿掉、換掉了：不動，也不講放進去了
            guard seedOut(&trip, &seeds, stop.id, "那天想排輕一點") != nil else { return nil }
            d.trip = trip
            d.seeds = seeds
            if big { return "\(which)的主要景點「\(stop.n)」先放到下次再來。" }
            return "「\(stop.n)」先放到下次再來。"
        }
        sheets.close()
    }
}
