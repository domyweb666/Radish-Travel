// 我的旅行（從「我」推進來；原本是「旅行」分頁 S19，線框 .uiux/03-線框/線框/A15-Trips.dc.html）。
// 只放還在排的：現在這趟、其他排好的（有才出現）、開新的一趟；可以同時排好幾趟，點一下就切過去。
// 2026-12-15：分段拿掉。去過的趟只在「我」的去過的地方（WorldScreen）；「下次再來」自己一頁（TripsLaterScreen，Push.later）。
// 去過的地方找不到的趟（一站去過的都沒有的舊資料）才留在這一頁最下面，不讓它不見。
// 去過的那一趟是推進頁（VisitedScreen），從這裡的「看這趟去過的站」進去。
// 對應 mobile/src/screens/TripsScreen.tsx。
import SwiftUI

/// 一組：小標題、白卡。線框的小標題是小灰字，不是 DomySection 的大標題
private struct TripsGroup<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            DomyText(title, .footnote, tone: .secondary)
                .padding(.horizontal, T.Space.s1)
                .accessibilityAddTraits(.isHeader)
            DomySection {
                content
            }
        }
    }
}

/// 一趟一列：有封面照就放在左邊，右邊是箭頭
private struct TripRow: View {
    let title: String
    let meta: String
    let cover: String?
    let testId: String
    let action: () -> Void

    private var row: some View {
        HStack(spacing: T.Space.s3) {
            if let cover {
                TripCover(ref: cover)
            }
            VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
                DomyText(title, .headline, lines: 2)
                DomyText(meta, .footnote, tone: .secondary)
            }
            .fillLeading()
            Chevron()
        }
        .padding(.vertical, T.Space.s3)
        .frame(minHeight: T.Size.row)
        .padding(.horizontal, T.Space.s4)
        .contentShape(Rectangle())
    }

    var body: some View {
        Button(action: action) { row }
            .buttonStyle(RowPressStyle())
            .padding(.horizontal, -T.Space.s4)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(title)，\(meta)")
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier(testId)
    }
}

/// 封面照：方的一小張。檔案讀不到時顯示灰底，不讓版面跳掉
private struct TripCover: View {
    let ref: String

    var body: some View {
        // 線框 A15 的封面是 80 點的方塊：一列高 52 加 24 加 4
        let edge: CGFloat = T.Size.row + T.Space.s6 + T.Space.s1
        let shape = RoundedRectangle(cornerRadius: T.Radius.md, style: .continuous)
        PhotoImage(ref: ref, edge: edge)
            .frame(width: edge, height: edge)
            .background(C.surfaceMuted)
            .clipShape(shape)
            .accessibilityHidden(true)
    }
}

struct TripsScreen: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav
    private let goTrip: () -> Void

    init(goTrip: @escaping () -> Void) {
        self.goTrip = goTrip
    }

    private var curPulled: Int {
        guard let cur = store.s.trip else { return 0 }
        return visitedOf(cur).count
    }

    private func range(_ start: String, _ days: Int) -> String {
        return "\(fmtDay(start))到 \(fmtDay(addDays(start, days - 1)))"
    }

    private func when(_ t: Trip, _ debugDay: Int?) -> String {
        let p: Phase = phaseOf(t.start, t.days, store.today, debugDay)
        switch p {
        case .plan(let daysToGo):
            return "還有 \(daysToGo) 天"
        case .trip(let day):
            return "旅途中，第 \(day) 天"
        case .done:
            return "已經回來了"
        }
    }

    /// 去過的地方找不到的趟（World.swift 的 basketsOutsideWorld）。平常是空的
    private var strays: [Basket] { basketsOutsideWorld(store.s) }

    private var empty: Bool {
        return store.s.trip == nil && store.s.shelf.isEmpty && strays.isEmpty
    }

    var body: some View {
        Screen("我的旅行") {
            if empty {
                DomyEmptyState(
                    icon: IconPaths.tabTrips,
                    title: "還沒有排好的旅行",
                    message: "排好的每一趟都會列在這裡，可以同時排好幾趟。",
                    actionTitle: "開一趟"
                ) {
                    goTrip()
                }
            } else {
                if let cur = store.s.trip {
                    currentSection(cur)
                }
                if !store.s.shelf.isEmpty {
                    shelfSection
                }
                newTripButton
                if !strays.isEmpty {
                    straysSection
                }
            }
        }
    }

    private func currentSection(_ cur: Trip) -> some View {
        let pulled: Int = curPulled
        return TripsGroup("現在這趟") {
            TripRow(
                title: tripTitle(cur),
                meta: "\(range(cur.start, cur.days))・\(when(cur, store.s.debugDay))",
                cover: cur.cover,
                testId: "trip-card-current"
            ) {
                goTrip()
            }
            if pulled > 0 {
                DomyListRow(meta: "到目前為止去過 \(pulled) 站", title: "看這趟去過的站") {
                    nav.push(.visited(.current))
                }
                .accessibilityIdentifier("trips-album-current")
            }
        }
    }

    /// 有其他排好的才畫。點一下切到那一趟，現在這趟原樣留著（可以復原）
    private var shelfSection: some View {
        TripsGroup("其他排好的") {
            ForEach(store.s.shelf, id: \.id) { (x: Shelved) in
                TripRow(
                    title: tripTitle(x.trip),
                    // 收起來的不去了，不寫還有幾天
                    meta: "\(range(x.trip.start, x.trip.days))・"
                        + (x.shut == true ? "收起來了" : when(x.trip, x.debugDay)),
                    cover: x.trip.cover,
                    testId: "trip-card-\(x.id)"
                ) {
                    let id: String = x.id
                    store.act(undoable: true) { (d: inout AppState) -> String? in
                        return openShelved(&d, id)
                    }
                    goTrip()
                }
            }
        }
    }

    /// 線框 A15：有這趟時是次要按鈕（主要的是現在這趟），沒有這趟時是主要按鈕
    private var newTripButton: some View {
        let hasCur: Bool = store.s.trip != nil
        return DomyButton("開新的一趟", variant: hasCur ? .secondary : .primary, fullWidth: true) {
            // 現在這趟先放到其他排好的，可以復原
            if store.s.trip != nil {
                store.mutate(undoable: true) { (d: inout AppState) in
                    shelveCurrent(&d)
                }
            }
            goTrip()
        }
        .accessibilityIdentifier("trips-new")
    }

    private func basketMeta(_ b: Basket) -> String {
        if let start = b.start, !start.isEmpty, let days = b.days, days != 0 {
            return range(start, days)
        }
        return "沒有去過的站"
    }

    /// 收起來了、但去過的地方找不到的趟：留在這裡，點了照樣打開那一趟
    private var straysSection: some View {
        TripsGroup("收起來的") {
            ForEach(strays, id: \.id) { (b: Basket) in
                TripRow(
                    title: basketName(b),
                    meta: basketMeta(b),
                    cover: b.cover,
                    testId: "basket-card-\(b.id)"
                ) {
                    nav.push(.visited(.basket(id: b.id)))
                }
            }
        }
    }
}

/// 下次再來自己一頁（Push.later），從「我」的「下次再來」那一列進來（有東西才有那一列）
struct TripsLaterScreen: View {
    var body: some View {
        Screen("下次再來") {
            LaterList()
        }
    }
}

/// 下次再來的清單：拿掉的、排不進去的地方，每列可以排回這趟。只有 TripsLaterScreen 用
private struct LaterList: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        if !store.s.seeds.isEmpty {
            DomySection(footer: "下次開一趟會先排這些地方，排不進去的留在這裡。你自己加的、AI 加的、以前去過的，要自己排回去。") {
                ForEach(store.s.seeds, id: \.id) { (seed: Seed) in
                    seedRow(seed)
                }
            }
        } else {
            DomyEmptyState(
                icon: IconPaths.sprout,
                title: "這裡現在是空的",
                message: "拿掉的、排不進去的地方會放在這裡，之後可以排回來。"
            )
        }
    }

    private func seedRow(_ seed: Seed) -> some View {
        HStack(spacing: T.Space.s3) {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                DomyText(nameGlued(seed.n), .body)
                    .accessibilityLabel(seed.n)
                DomyText("\(seed.a)・\(seed.why)", .footnote, tone: .secondary)
            }
            .fillLeading()
            // 別的城市的站排不進這趟，不放按鈕
            if let trip = store.s.trip, seedFits(seed, trip) {
                DomyButton("排回這趟", variant: .secondary, size: .compact) {
                    restore(seed.id)
                }
                .accessibilityIdentifier("seed-restore-\(seed.id)")
            }
        }
        .padding(.vertical, T.Space.s3)
        .frame(minHeight: T.Size.row)
    }

    /// 排回這趟。沒排成（這趟已經有了、能排的時段都過了）就只講原因，不多一步復原
    private func restore(_ seedId: String) {
        guard var trip = store.s.trip, let phase = store.phase else { return }
        var seeds: [Seed] = store.s.seeds
        let before: Int = seeds.count
        let message: String = restoreSeed(&trip, &seeds, seedId, tripNow(chatClock(phase)))
        if seeds.count == before {
            store.say(message)
            return
        }
        let nextTrip: Trip = trip
        let nextSeeds: [Seed] = seeds
        store.act(undoable: true) { (d: inout AppState) -> String? in
            d.trip = nextTrip
            d.seeds = nextSeeds
            return message
        }
    }
}
