// 「這趟」分頁（S01，線框 A1、A2、A4、A9）。沒有行程時是開一趟。
// 右上角是更多；標題下面一行日期，再來是提醒條。檢查這趟、須知、代購在旅程須知分頁，平常的我在「我」分頁。
// 2026-12-10 多米改版：「可以一路滑拿掉」。QC-0013 每一天連續排下去的做法拿掉，改回一次看一天：
// 地圖和天數分頁在上面，點分頁換一天；旅途中打開是今天，「下一站」接在今天那一行下面。點地圖開這一天的路線。
// 最下面跟 AI 講的那一列拿掉了（#95：問 AI 有自己的分頁，手機螢幕放不下），一站頁的還在。
// 第一趟排好後的三步操作說明拿掉了（02-流程 1-4、❓38 建議刪，方向說明 A17「跟著 1-4 刪操作說明」）。
// 對應 mobile/src/screens/TripScreen.tsx。子元件（每天的分頁、地圖、一站的列）在 TripScreenParts.swift，
// 下一站卡在 Components/TripNextStop.swift（2026-12-15 搬過去），剛排好那張卡、回來後那張卡在 Components/TripCards.swift。
import SwiftUI

/// 點分頁捲過去用的代號
private func dayKey(_ d: Int) -> String {
    return "trip-day-\(d)"
}

struct TripScreen: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav
    @Environment(Sheets.self) private var sheets
    /// 這一天每一站在畫面上的位置。原本給操作說明照亮第一站用，說明拿掉了，TripDayCard 還要這個參數
    @State private var frames: SpotFrames = SpotFrames()

    init() {}

    /// 旅途中的今天是第幾天。不在旅途中就是 nil
    private var today: Int? {
        if case .trip(let d)? = store.phase { return d }
        return nil
    }

    var body: some View {
        Group {
            if let trip = store.s.trip, let phase = store.phase {
                tripBody(trip, phase)
            } else {
                StartTrip(goSettings: { nav.show(.me) })
            }
        }
        .pushPages(store.s.trip.map(tripTitle) ?? "開一趟")
    }

    /// 現在看的是第幾天：點了哪一天（記在 Nav，切分頁回來還在，問 AI 也照這個）；
    /// 還沒換過就跟著今天（旅途中）或第 1 天
    private func shownDay(_ trip: Trip) -> Int {
        return max(1, min(nav.tripDay ?? today ?? 1, trip.days))
    }

    /// 一次看一天（2026-12-10 多米：「可以一路滑拿掉」）。上面地圖和天數分頁，點分頁換一天
    private func tripBody(_ trip: Trip, _ phase: Phase) -> some View {
        let shown: Int = shownDay(trip)
        return Screen(
            tripTitle(trip),
            actions: {
                TopActions(more: { sheets.open(.more(day: shown)) })
            }
        ) {
            header(trip, phase)
            if phase == Phase.done {
                DoneCard(trip: trip)
            } else {
                PlannedCard(trip: trip)
            }
            banners(trip, phase)
            VStack(alignment: .leading, spacing: T.Space.s3) {
                TripDayMap(trip: trip, day: shown)
                TripDayTabs(trip: trip, value: shown, today: today) { (d: Int) in
                    withAnimation(Motion.transition) {
                        nav.tripDay = d
                    }
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("trip-pinned")
            dayBlock(trip, shown)
                .id(dayKey(shown))
                .transition(.opacity)
            uncheckedNote(trip, phase)
        }
    }

    /// 這趟還有幾站沒核對。都核對過、已經回來就不講
    @ViewBuilder
    private func uncheckedNote(_ trip: Trip, _ phase: Phase) -> some View {
        if phase != Phase.done, let line = uncheckedLine(trip) {
            DomyText(line, .footnote, tone: .secondary, align: .center)
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("trip-unchecked")
        }
    }

    /// 一天：第 N 天・日期，旅途中的今天多一張下一站，再來這天休館的那一條、這一天的清單
    private func dayBlock(_ trip: Trip, _ d: Int) -> some View {
        VStack(alignment: .leading, spacing: T.Space.s3) {
            TripDayHead(trip: trip, day: d, today: today)
            if d == today {
                TripNextStop(trip: trip, day: d)
            }
            DayShutBanner(trip: trip, day: d)
            TripDayCard(trip: trip, day: d, frames: frames)
            if store.phase == Phase.done {
                DomyText("有去過但沒按到的，點那一站可以補。", .footnote, tone: .secondary)
            }
        }
    }

    /// 標題下面一行，短：出發前「還有 24 天出發・住明洞一帶」、旅途中「今天第 2 天・住明洞一帶」、回來後「已經回來」。
    /// 住宿名字、這趟的調整在更多的「行程設定」
    private func subtitle(_ trip: Trip, _ phase: Phase) -> String {
        let hotel: HotelPt = HOTEL[need: baseOf(trip, store.s.settings)]
        let stay: String = "住\(hotel.n)一帶"
        switch phase {
        case .plan(let daysToGo):
            return "還有 \(daysToGo) 天出發・\(stay)"
        case .trip(let d):
            return "今天第 \(d) 天・\(stay)"
        case .done:
            return "已經回來"
        }
    }

    /// 標題下面只留日期那一行。檢查這趟、須知、代購搬到旅程須知分頁（2026-12-10 改版）
    @ViewBuilder
    private func header(_ trip: Trip, _ phase: Phase) -> some View {
        DomyText(subtitle(trip, phase), .subheadline, tone: .secondary)
            .padding(.top, -T.Space.s4)
            .id("trip-top")
    }

    /// 跳到旅程須知分頁的檢查這趟
    private func openCheck() {
        nav.guidePart = .check
        nav.show(.guide)
    }

    /// 要先訂、還沒在「檢查這趟」標訂好的站。全部標完這一條就不見
    private func unbookedText(_ trip: Trip, _ phase: Phase) -> String? {
        if phase == Phase.done { return nil }
        let unbooked: [Stop] = unbookedOf(trip, store.s.checks)
        if unbooked.isEmpty { return nil }
        var lead: String = ""
        if case .plan(let daysToGo) = phase, daysToGo <= 7 {
            lead = "還有 \(daysToGo) 天出發。"
        }
        return "\(lead)\(unbooked.count) 站要先訂，還沒標訂好。"
    }

    /// 要先訂、平常的我改過了：放在地圖上面。旅途中一打開就捲到今天，這幾條在上面，往回捲看得到
    @ViewBuilder
    private func banners(_ trip: Trip, _ phase: Phase) -> some View {
        if let text = unbookedText(trip, phase) {
            Banner(text, actionTitle: "看要先訂的") {
                openCheck()
            }
        }
        if store.s.settingsDirty && tripVisited(trip) {
            // 有去過的站不整趟重排，跟行程設定一樣擋
            Banner(
                "「平常的我」改過了。這趟有去過的站，不整趟重排；想改哪一天，直接說。",
                actionTitle: "知道了"
            ) {
                store.mutate { (d: inout AppState) -> Void in
                    d.settingsDirty = false
                }
            }
        } else if store.s.settingsDirty {
            Banner("「平常的我」改過了，這趟還是照舊的排。", actionTitle: "照新的設定重排") {
                replan()
            }
        }
    }

    /// 有去過的站就不重排，只講原因，不多一步復原
    private func replan() {
        guard let trip = store.s.trip else { return }
        if tripVisited(trip) {
            store.say(NO_REGEN_VISITED)
            return
        }
        store.act(undoable: true) { (d: inout AppState) -> String? in
            return replanCurrent(&d)
        }
    }
}
