// 今日（分頁最上層）：只講今天。照現在幾點放一件最重要的事，下面再列今天的提醒。
// 2026-12-10 多米改版清單第 3 項：「需要有個今日，就是專門回答今天，然後給予提醒的，會依據時間提醒當前最重要的事或是目的。」
// 還沒出發：倒數、還沒訂的、下一則提醒。旅途中：下一站（跟這趟同一張卡）、今天要訂的、晚上看明天。最後一天：回程。回來之後：去過的。
// 規則都是現成的（Remind.swift、Now.swift、Book.swift），這裡只挑今天的出來排。
import SwiftUI

struct TodayScreen: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav

    var body: some View {
        Screen("今日", actions: { TopActions() }) {
            // 每分鐘重畫一次：時段（上午／下午／晚上）跟著現在走
            TimelineView(.periodic(from: Date(), by: 60)) { ctx in
                content(ctx.date)
            }
        }
    }

    @ViewBuilder
    private func content(_ now: Date) -> some View {
        VStack(alignment: .leading, spacing: T.Space.s6) {
            DomyText(dateLine(now), .subheadline, tone: .secondary)
                .padding(.top, -T.Space.s4)
                .accessibilityIdentifier("today-date")
            if let trip = store.s.trip, let phase = store.phase {
                switch phase {
                case .plan(let daysToGo):
                    planToday(trip, daysToGo)
                case .trip(let day):
                    tripToday(trip, day, now)
                case .done:
                    doneToday(trip)
                }
            } else {
                NoTrip(message: "排好一趟之後，這裡每天告訴你今天最重要的事。")
            }
        }
    }

    /// 例：12/16（三）・晚上 8:05
    private func dateLine(_ now: Date) -> String {
        let c: DateComponents = Calendar.current.dateComponents([.hour, .minute], from: now)
        let h: Int = c.hour ?? 0
        let m: Int = c.minute ?? 0
        let half: Int = h > 12 ? h - 12 : h
        let mm: String = m < 10 ? "0\(m)" : "\(m)"
        return "\(fmtDay(store.today))・\(clockPart(h)) \(half):\(mm)"
    }

    private func clockPart(_ h: Int) -> String {
        if h < 5 { return "凌晨" }
        if h < 12 { return "早上" }
        if h < 13 { return "中午" }
        return h < 18 ? "下午" : "晚上"
    }

    /* ---------- 還沒出發 ---------- */

    @ViewBuilder
    private func planToday(_ trip: Trip, _ daysToGo: Int) -> some View {
        let unbooked: [Stop] = unbookedOf(trip, store.s.checks)
        Card(tone: .tint) {
            DomyText(daysToGo <= 1 ? "明天就出發" : "還有 \(daysToGo) 天出發", .title2)
                .accessibilityIdentifier("today-focus")
            if !unbooked.isEmpty {
                DomyText("最要緊：還有 \(unbooked.count) 站要先訂。", .body)
                DomyButton("看要訂的", fullWidth: true) {
                    nav.push(.check)
                }
                .accessibilityIdentifier("today-open-check")
            } else if daysToGo <= 1 {
                DomyText("最要緊：行李和證件再看一次。", .body)
                DomyButton("看檢查這趟", fullWidth: true) {
                    nav.push(.check)
                }
                .accessibilityIdentifier("today-open-check")
            } else {
                DomyText("要先訂的都訂好了，今天沒有要做的。", .body, tone: .secondary)
            }
        }
        remindSection(upcoming: true)
    }

    /* ---------- 旅途中 ---------- */

    @ViewBuilder
    private func tripToday(_ trip: Trip, _ day: Int, _ now: Date) -> some View {
        let hour: Int = Calendar.current.component(.hour, from: now)
        let last: Bool = day >= trip.days
        let todayBook: [Stop] = unbookedOf(trip, store.s.checks).filter { (it: Stop) -> Bool in
            dayStops(trip, day).contains { (x: Found) -> Bool in x.it.id == it.id }
        }
        DomyText("第 \(day) 天・現在是\(PART[need: partAt(hour)])", .headline)
            .accessibilityIdentifier("today-focus")
        if last {
            Card(tone: .tint) {
                DomyText("今天回家", .title2)
                DomyText("記得退房，去機場的時間留寬一點。", .body)
                DomyButton("看回程須知", variant: .secondary, fullWidth: true) {
                    nav.push(.notes)
                }
                .accessibilityIdentifier("today-open-back")
            }
        }
        TripNextStop(trip: trip, day: day)
        if !todayBook.isEmpty {
            Card {
                DomyText("今天要去、還沒標訂好的", .headline)
                ForEach(todayBook, id: \.id) { (it: Stop) in
                    DomyText(it.n, .body)
                }
                DomyButton("去標訂好", variant: .secondary, size: .compact) {
                    nav.push(.check)
                }
            }
        }
        if hour >= 18 && !last, let next = tomorrowFirst(trip, day) {
            Card {
                DomyText("明天第一站", .footnote, tone: .secondary)
                DomyText(next.it.n, .headline)
                DomyText(PART[need: next.s.part], .subheadline, tone: .secondary)
            }
            .accessibilityIdentifier("today-tomorrow")
        }
        remindSection(upcoming: false)
        DomyButton("問 AI 今天的事", variant: .secondary, fullWidth: true) {
            nav.show(.ask)
        }
        .accessibilityIdentifier("today-ask")
    }

    private func tomorrowFirst(_ trip: Trip, _ day: Int) -> Found? {
        return dayStops(trip, day + 1).first { (x: Found) -> Bool in x.it.status == .kept }
    }

    /* ---------- 回來之後 ---------- */

    @ViewBuilder
    private func doneToday(_ trip: Trip) -> some View {
        Card(tone: .tint) {
            DomyText("這趟已經回來了", .title2)
                .accessibilityIdentifier("today-focus")
            DomyText("去過的站和照片都收在這一趟裡。", .body, tone: .secondary)
            if !visitedOf(trip).isEmpty {
                DomyButton("看去過的", variant: .secondary, fullWidth: true) {
                    nav.push(.visited(.current))
                }
            }
        }
    }

    /* ---------- 提醒 ---------- */

    /// 今天的提醒。還沒出發時改列接下來的三則
    @ViewBuilder
    private func remindSection(upcoming: Bool) -> some View {
        let all: [Reminder] = remindersOf(store.s, store.today)
        let list: [Reminder] = upcoming
            ? Array(all.prefix(3))
            : all.filter { (r: Reminder) -> Bool in r.on == store.today }
        if !list.isEmpty {
            DomySection(upcoming ? "接下來的提醒" : "今天的提醒") {
                ForEach(list, id: \.id) { (r: Reminder) in
                    TextRow(r.title, note: remindWhen(r))
                }
            }
            .accessibilityIdentifier("today-reminders")
        }
    }
}
