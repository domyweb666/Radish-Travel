// 「更多」：不常用的動作收在這裡，從這趟右上角打開（線框 A7）。
// 最上面：復原上一步（有得復原才有，單獨一列）。
// 這一天：上午和下午對調、今天排輕一點、整天跟別天對調、自己加一站、重排這一天、下雨換室內（後兩列在 Components/ 各自的檔）；
// 這趟：花費、行程設定、傳給旅伴看（開 ShareTripSheet）、貼上別處排好的行程、換一趟或開新的一趟；
// 這趟的順路清單（有加過才有，每一列可以排進這一天、可以拿掉）；「這趟不排了」單獨放最下面。
// 對調不能做的時候（有已經過了的時段、有拔起來的站，Now.swift 的 dayFrozen）那一列不出現。
// 對應 mobile/src/sheets/MoreSheet.tsx。TS 的 onAdd、onSettings 改成 sheets.open(.add(day:part:))、sheets.open(.settings)。
import SwiftUI

struct MoreSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav
    private let day: Int

    init(day: Int) {
        self.day = day
    }

    var body: some View {
        if let trip = store.s.trip {
            page(trip)
        } else {
            gone
        }
    }

    /// 沒有行程（剛收起來）：TS 是什麼都不顯示。這裡留一張空白的卡，還開著就關掉
    private var gone: some View {
        C.canvas
            .ignoresSafeArea()
            .onAppear {
                if sheets.req == SheetReq.more(day: day) {
                    sheets.close()
                }
            }
    }

    /// 旅途中的現在；出發前、回來後是 nil
    private var now: TripNow? {
        guard let phase = store.phase else { return nil }
        return tripNow(chatClock(phase))
    }

    private func page(_ trip: Trip) -> some View {
        SheetScaffold("更多", onClose: { sheets.close() }) {
            undoSection
            daySection(trip)
            tripSection(trip)
            poolSection(trip)
            archiveSection
        }
    }

    /// 復原上一步：放最上面單獨一列，不用在一長串裡找
    @ViewBuilder
    private var undoSection: some View {
        if store.canUndo {
            DomySection {
                SettingsRow("復原上一步") {
                    sheets.close()
                    store.undo()
                }
                .accessibilityIdentifier("more-undo")
            }
        }
    }

    /// 今天排輕一點要先不去的那一站（旅途中才有）：還沒去的第一個主要景點，自己加的不算；
    /// 今天還沒去的只剩自己加的才拿自己加的（RadishCore/PlanEdits.swift 的 lightenPick）
    private func lightStop(_ trip: Trip) -> Stop? {
        guard let phase = store.phase else { return nil }
        guard case .trip(let today) = phase else { return nil }
        return lightenPick(trip, today, store.s.checks)
    }

    private func daySection(_ trip: Trip) -> some View {
        let at: TripNow? = now
        // 有已經過了的時段、有拔起來的站就不能對調，那一列不出現
        let hasHalves: Bool = slotAt(trip, day, .am) != nil && slotAt(trip, day, .pm) != nil
        let canSwap: Bool = hasHalves && !dayFrozen(trip, at, day)
        let light: Stop? = lightStop(trip)
        let others: [Int] = swapDayChoices(trip, day, at)
        return DomySection("第 \(day) 天") {
            if canSwap {
                SettingsRow("上午和下午對調") {
                    swapHalves()
                }
                .accessibilityIdentifier("more-swap")
            }
            if let light {
                SettingsRow("今天排輕一點", value: "先不去\(light.n)") {
                    lighten(light)
                }
                .accessibilityIdentifier("more-light")
            }
            if !others.isEmpty {
                PickerRow("整天跟別天對調", value: "選一天") {
                    ForEach(others, id: \.self) { (other: Int) in
                        Button("第 \(other) 天 \(tripDayLabel(trip, other))") {
                            swapDay(other)
                        }
                    }
                }
                .accessibilityIdentifier("more-swap-day")
            }
            SettingsRow("自己加一站") {
                sheets.open(.add(day: day, part: nil))
            }
            .accessibilityIdentifier("more-add")
            ReplanDayRow(day: day)
            RainRow(day: day)
        }
    }

    private func tripSection(_ trip: Trip) -> some View {
        DomySection("這趟") {
            SettingsRow("花費") {
                sheets.close()
                nav.push(.cost)
            }
            .accessibilityIdentifier("more-cost")
            SettingsRow("行程設定", value: "日期、住哪") {
                sheets.open(.settings)
            }
            .accessibilityIdentifier("more-settings")
            SettingsRow("傳給旅伴看") {
                sheets.open(.shareTrip)
            }
            .accessibilityIdentifier("more-share")
            PasteTripRow(day: day)
            SettingsRow("換一趟或開新的一趟") {
                sheets.close()
                nav.push(.trips)
            }
            .accessibilityIdentifier("more-trips")
        }
    }

    /// 收起來單獨一塊放最下面，不跟常用的擠在一起。可以復原。
    /// 去過任何一站就收進去過的旅行，一站都沒去過就放到其他排好的（TripActions.swift 的 archiveTrip）
    private var archiveSection: some View {
        DomySection {
            SettingsRow("這趟不排了，收起來", destructive: true) {
                store.act(undoable: true) { (d: inout AppState) -> String? in
                    archiveTrip(&d)
                }
                sheets.close()
            }
            .accessibilityIdentifier("more-archive")
        }
    }

    @ViewBuilder
    private func poolSection(_ trip: Trip) -> some View {
        let pool: [String] = trip.pool ?? []
        // 這一天還有沒有能排的時段（不在路上、還沒過）。沒有就不給「排進第 N 天」
        let room: Bool = dayHasRoom(trip, day, now)
        if !pool.isEmpty {
            DomySection("順路清單") {
                ForEach(Array(pool.enumerated()), id: \.element) { pair in
                    poolRow(pair.offset, pair.element, room)
                }
            }
        }
    }

    /// 順路清單的一列：名字，右邊「排進第 N 天」「拿掉」。一列放不下（名字長、字放大）就名字一行、按鈕一行；
    /// 字再大，兩顆按鈕也各一行。按鈕固定照自己的寬，不然 HStack 先對半分，「第幾天」會被切掉。
    /// 按了之後半頁留著，提示條在半頁下緣
    private func poolRow(_ index: Int, _ name: String, _ room: Bool) -> some View {
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: T.Space.s3) {
                DomyText(name, .body, lines: 1)
                    .fillLeading()
                HStack(spacing: 0) {
                    poolButtons(index, name, room)
                }
                .fixedSize(horizontal: true, vertical: false)
            }
            VStack(alignment: .trailing, spacing: 0) {
                DomyText(name, .body)
                    .fillLeading()
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 0) {
                        poolButtons(index, name, room)
                    }
                    .fixedSize(horizontal: true, vertical: false)
                    VStack(alignment: .trailing, spacing: 0) {
                        poolButtons(index, name, room)
                    }
                }
            }
        }
        .padding(.vertical, T.Space.s3)
        .frame(minHeight: T.Size.row)
    }

    /// 兩顆按鈕。橫的排還是直的排由外面包的 HStack、VStack 決定
    @ViewBuilder
    private func poolButtons(_ index: Int, _ name: String, _ room: Bool) -> some View {
        if room {
            DomyButton(
                "排進第 \(day) 天", variant: .plain, size: .compact, label: "把\(name)排進第 \(day) 天"
            ) {
                planPool(name)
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

    /// 順路清單的一個名字排進這一天，同一步從清單拿掉。提示條講排到哪，可以復原
    private func planPool(_ name: String) {
        let which: Int = day
        let at: TripNow? = now
        store.act(undoable: true) { (d: inout AppState) -> String? in
            return poolToDay(&d, name, which, at)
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

    private func lighten(_ stop: Stop) {
        let big: Bool = isBig(stop)
        store.act(undoable: true) { (d: inout AppState) -> String? in
            guard var trip = d.trip else { return nil }
            var seeds: [Seed] = d.seeds
            _ = seedOut(&trip, &seeds, stop.id, "那天想排輕一點")
            d.trip = trip
            d.seeds = seeds
            if big { return "今天的主要景點「\(stop.n)」先放到下次再來。" }
            return "「\(stop.n)」先放到下次再來。"
        }
        sheets.close()
    }
}
