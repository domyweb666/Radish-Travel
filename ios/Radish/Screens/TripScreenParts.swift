// 「這趟」分頁裡的幾塊：天數切換（最前面一格「整趟」）、每一天前面那一行、一站的列、一天的行程卡，
// 這天有站不開的那一塊（DayFixBanner）、整趟一天一列的那張卡（TripAllDays）、頁面上面能點的提醒條（TripNoteRow）。
// 旅途中的「下一站」卡 2026-12-15 搬到 Components/TripNextStop.swift，只放今日；這趟的清單在下一站那一列加小標「下一站」。
// 原本記每一天捲到哪裡的 DayScroll，跟著「一路滑」一起拿掉了（2026-12-10）。
// 介面重新規劃片 5（2026-12-24）：嵌在頁面裡的小地圖（TripDayMap）拿掉，收成這天標題列右邊的「地圖」（TripScreen 的 mapButton），
// 點了開的還是 Sheets/MapSheet.swift；天數切換改成一條淡灰底、選中白底；整趟從每天一張小卡改成一張白卡、一天一列。
// 對應 mobile/src/screens/TripScreen.tsx 裡的 DayTabs、StopRow、DayCard（每天那一行是 QC-0013 加的）。
import SwiftUI

/// 天數那一排橫向捲動用的代號：「整趟」那一格是 0，每一天是第幾天
private let allTabKey: Int = 0

/// 天數那一排的一格
struct DayTabItem: Hashable {
    /// 橫向捲動用的代號，同一排不能重複
    let key: Int
    let text: String
    /// 念給 VoiceOver 的
    let label: String
    /// 識別碼
    let id: String
    /// 照字的寬度，不跟別格平分（「整趟」「沒記哪天」）
    var fixed: Bool = false
    /// 右上角一顆紅點
    var alert: Bool = false
}

/// 天數切換那一排（規格 Trip、TripAll）：一條淡灰底，一天一格只寫第幾天，標到的那一格是白底。
/// 選中的不用產品色：一個畫面只留一顆實心產品色的按鈕。日期寫在下面那天的標題，這裡不寫。
/// 放得下就平分整排寬；天數多、字放大放不下，改成可以左右滑，標到的那一格捲到看得到的地方。
/// 這趟（TripDayTabs）和去過的那一趟（VisitedScreen.swift）共用
struct DayTabStrip: View {
    let items: [DayTabItem]
    /// 標到的是哪一格（DayTabItem.key）
    let marked: Int
    let onPick: (Int) -> Void
    /// 分頁那一排橫向捲到哪一格。只管這一排，不會動到外面整頁
    @State private var at: Int? = nil
    /// 量到的寬：看得到的那一段、只寫數字的一格、不只寫數字的每一格（照 key 記）。左右滑的時候用來算一格多寬
    @State private var viewW: CGFloat = 0
    @State private var dayW: CGFloat = 0
    @State private var ownW: [Int: CGFloat] = [:]

    init(items: [DayTabItem], marked: Int, onPick: @escaping (Int) -> Void) {
        self.items = items
        self.marked = marked
        self.onPick = onPick
    }

    /// 不只寫數字的那幾格（「整趟」「今天」「沒記哪天」），寬度要自己量
    private var odd: [DayTabItem] {
        return items.filter { (x: DayTabItem) -> Bool in x.fixed || Int(x.text) == nil }
    }

    /// 這一格比只有數字的寬多少（旅途中寫「今天」的那一格）。照字寬度的那幾格另外算，這裡是 0
    private func extra(_ x: DayTabItem) -> CGFloat {
        if x.fixed || Int(x.text) != nil { return 0 }
        return max(0, (ownW[x.key] ?? 0) - dayW)
    }

    /// 左右滑的時候一格（只寫數字的）多寬：停在最前面時，最後露出的那一格剛好露一半，看得出後面還有。
    /// 露出的格數盡量多，一格不比字需要的窄。跟標到哪一格無關，換天時不會變。還沒量到是 nil，照字的寬度
    private var peekW: CGFloat? {
        guard viewW > 0, dayW > 0, items.count > 1 else { return nil }
        let gap: CGFloat = T.Space.s1 / 2
        // full 是整格都看得到的格數，它的下一格露一半
        for full in stride(from: items.count - 1, through: 1, by: -1) {
            var room: CGFloat = viewW - CGFloat(full) * gap
            var shares: CGFloat = 0
            for x in items.prefix(full) {
                if x.fixed {
                    room -= ownW[x.key] ?? 0
                } else {
                    room -= extra(x)
                    shares += 1
                }
            }
            // 整格看得到的裡面至少要有一天，不然一天會撐得比整排還寬
            guard shares > 0 else { return nil }
            let half: DayTabItem = items[full]
            if half.fixed {
                room -= (ownW[half.key] ?? 0) / 2
            } else {
                room -= extra(half) / 2
                shares += 0.5
            }
            let width: CGFloat = room / shares
            if width >= dayW { return width }
        }
        return nil
    }

    /// 左右滑的時候這一格多寬
    private func slideW(_ x: DayTabItem) -> CGFloat? {
        guard !x.fixed, let peekW else { return nil }
        return peekW + extra(x)
    }

    /// 看不見的幾格，只拿來量字需要多寬。只寫數字的量最後一天那一格，位數最多
    private var rulers: some View {
        let last: Int = items.compactMap { (x: DayTabItem) -> Int? in Int(x.text) }.max() ?? 1
        return ZStack {
            cell("\(last)", on: true, wide: false)
                .onGeometryChange(for: CGFloat.self) { (g: GeometryProxy) -> CGFloat in g.size.width } action: { (w: CGFloat) in
                    dayW = w
                }
            ForEach(odd, id: \.key) { (x: DayTabItem) in
                cell(x.text, on: true, wide: false)
                    .onGeometryChange(for: CGFloat.self) { (g: GeometryProxy) -> CGFloat in g.size.width } action: { (w: CGFloat) in
                        ownW[x.key] = w
                    }
            }
        }
        .fixedSize()
        .hidden()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            // 放得下：每一天平分整排寬
            HStack(spacing: T.Space.s1 / 2) {
                cells(wide: true)
            }
            // 放不下（天數多、字放大）：左右滑，最後露出的那一格只露一半（peekW）
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: T.Space.s1 / 2) {
                    cells(wide: false)
                }
                .scrollTargetLayout()
            }
            .scrollPosition(id: $at, anchor: .center)
        }
        .onGeometryChange(for: CGFloat.self) { (g: GeometryProxy) -> CGFloat in g.size.width } action: { (w: CGFloat) in
            viewW = w
        }
        .background { rulers }
        .padding(.horizontal, T.Space.s1)
        .background(C.surfaceMuted, in: RoundedRectangle(cornerRadius: T.Radius.md, style: .continuous))
        .onChange(of: marked, initial: true) { (old: Int, now: Int) in
            if at == nil || old == now {
                at = now
            } else {
                withAnimation(Motion.transition) {
                    at = now
                }
            }
        }
    }

    /// 這一排的每一格。wide 是每一天要不要撐開平分整排寬（左右滑的那一種不撐）
    private func cells(wide: Bool) -> some View {
        ForEach(items, id: \.key) { (x: DayTabItem) in
            tab(x, wide: wide)
        }
    }

    private func tab(_ x: DayTabItem, wide: Bool) -> some View {
        let on: Bool = x.key == marked
        return Button {
            onPick(x.key)
        } label: {
            cell(x.text, on: on, wide: wide && !x.fixed, alert: x.alert, width: wide ? nil : slideW(x))
                // 照字寬度的不定住的話，那一排平分寬度時會先把這一格壓窄，大字時字貼到白底的邊
                .fixedSize(horizontal: x.fixed, vertical: false)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(x.label)
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : [.isButton])
        .accessibilityIdentifier(x.id)
    }

    /// 一格的樣子：一行字，標到的是白底。字不截、不折行；寬度不夠時吃掉左右的留白。
    /// 白底上下各讓 s1 當外面那一條的邊，點擊範圍連這一段算，一般字級剛好湊滿點擊高度。
    /// alert 是這天有站不開，白底右上角一顆紅點
    /// 寬度一律照標到時的粗字留，換天時每一格都不會變寬變窄。width 是左右滑時要撐到多寬
    private func cell(
        _ text: String, on: Bool, wide: Bool, alert: Bool = false, width: CGFloat? = nil
    ) -> some View {
        let weight: Font.Weight = on ? Font.Weight.semibold : Font.Weight.medium
        return DomyText(text, .subheadline, weight: .semibold, lines: 1)
            .hidden()
            .overlay {
                DomyText(text, .subheadline, tone: on ? .primary : .secondary, weight: weight, lines: 1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, T.Space.s3)
            .controlPad()
            .frame(
                minWidth: max(T.Size.touch, width ?? 0), maxWidth: wide ? CGFloat.infinity : nil,
                minHeight: T.Size.buttonCompact
            )
            .background(
                on ? C.segmentOn : Color.clear,
                in: RoundedRectangle(cornerRadius: T.Radius.sm, style: .continuous)
            )
            .overlay(alignment: .topTrailing) {
                if alert {
                    Circle()
                        .fill(C.destructive)
                        .frame(width: T.Space.s2, height: T.Space.s2)
                        .padding(T.Space.s1 / 2)
                        .accessibilityHidden(true)
                }
            }
            .padding(.vertical, T.Space.s1)
            .contentShape(Rectangle())
    }
}

/// 這趟的天數切換（樣子在 DayTabStrip）。旅途中的今天那一格寫「今天」。
/// onAll 有給，最前面多一格「整趟」（多米 2026-12-15 決定 4）；all 是 true 時標的是那一格，每一天都不標。
/// alerts 是有站不開的那幾天，那一格右上角一顆紅點
struct TripDayTabs: View {
    let trip: Trip
    let value: Int
    let today: Int?
    let all: Bool
    let alerts: Set<Int>
    let onAll: (() -> Void)?
    let onChange: (Int) -> Void

    init(
        trip: Trip, value: Int, today: Int?, all: Bool = false, alerts: Set<Int> = [],
        onAll: (() -> Void)? = nil, onChange: @escaping (Int) -> Void
    ) {
        self.trip = trip
        self.value = value
        self.today = today
        self.all = all
        self.alerts = alerts
        self.onAll = onAll
        self.onChange = onChange
    }

    /// 日期念給 VoiceOver，畫面上在這天的標題列
    private var items: [DayTabItem] {
        var out: [DayTabItem] = []
        if onAll != nil {
            out.append(
                DayTabItem(key: allTabKey, text: "整趟", label: "整趟，每天排了什麼", id: "day-tab-all", fixed: true))
        }
        for d in 1...max(1, trip.days) {
            let isToday: Bool = d == today
            let alert: Bool = alerts.contains(d)
            let date: String = fmtDay(addDays(trip.start, d - 1))
            let label: String =
                "第 \(d) 天，\(date)" + (isToday ? "，今天" : "") + (alert ? "，這天有站不開" : "")
            out.append(
                DayTabItem(key: d, text: isToday ? "今天" : "\(d)", label: label, id: "day-tab-\(d)", alert: alert))
        }
        return out
    }

    var body: some View {
        DayTabStrip(items: items, marked: all ? allTabKey : value) { (key: Int) in
            if key == allTabKey {
                onAll?()
            } else {
                onChange(key)
            }
        }
    }
}

/// 一站的列給 VoiceOver 的同名動作「改這一站」：跟右邊那顆「改」、長按開的是同一張半頁（Sheets/StopMenuSheet.swift）。
/// 沒給（去過的站、已經回來）就什麼都不加
private struct StopRowMore: ViewModifier {
    let onMore: (() -> Void)?

    func body(content: Content) -> some View {
        if let onMore {
            content
                .accessibilityAction(named: Text("改這一站"), onMore)
        } else {
            content
        }
    }
}

/// 鎖住的站那顆小標：一把鎖加「鎖住」。樣子跟 Tag 的中性色一樣
private struct LockTag: View {
    var body: some View {
        HStack(spacing: T.Space.s1 / 2) {
            Image(systemName: "lock.fill")
                .font(T.TypeScale.caption.font)
                .foregroundStyle(C.textSecondary)
                .accessibilityHidden(true)
            DomyText("鎖住", .caption, tone: .secondary)
        }
        .padding(.horizontal, T.Space.s2)
        .padding(.vertical, T.Space.s1 / 2)
        .background(C.surfaceMuted, in: Capsule())
    }
}

/* ---------- 換一版：翻一下再攤開 ---------- */

/// 翻到多斜算翻起來。轉到剛好 90 度系統會算不出變形、閃一下平的，停在快到的地方
private let foldAngle: Double = 89
/// 翻的時候遠近差多少。太大整列會歪
private let foldDepth: CGFloat = 0.4

/// 按「整趟換一版」（調整這天半頁最下面）之後，正在看的那一天怎麼演：要換掉的站翻起來（Motion.flip），翻到一半換成新的一版，再攤開。
/// 行程按下去就換好、存好了，這裡只是讓那一天的清單晚一點點換，所以中途關掉 app、按復原都不會掉資料。
/// TripScreen 拿著一份：自己的 shuffle() 按，傳給 TripDayCard 翻
@MainActor
@Observable
final class PlanFlip {
    /// 翻的是第幾天。別天照新的一版畫，不翻也不補演
    private var day: Int? = nil
    /// 翻起來的那一半，清單上還是這一版。nil 是已經換成新的了
    private var held: Trip? = nil
    /// 上一版原本的標記（連換兩次時，上一版也有「換了」的小標，翻起來時不能先不見）
    private var heldMarks: TripMarks? = nil
    /// 要換掉的站翻起來了沒
    private(set) var up: Bool = false
    /// 從翻起來到攤開完
    private var busy: Bool = false
    @ObservationIgnored private var task: Task<Void, Never>? = nil

    init() {}

    /// 換一版：先按住現在這一版，再做 change；換到了才演。day 是 nil 就只做 change。
    /// 連按兩次：第一次還在翻起來，翻過去直接是最新的那一版；已經在攤開，就從現在的角度再翻一次
    func run(_ trip: Trip, _ marks: TripMarks?, day: Int?, _ change: () -> Bool) -> Bool {
        let fresh: Bool = day != nil && held == nil
        if fresh {
            // 要在行程換掉之前按住，清單才不會跟著 store.act 的動畫先換一次
            self.day = day
            held = trip
            heldMarks = marks
        }
        let done: Bool = change()
        if fresh {
            if done {
                play()
            } else {
                held = nil
                heldMarks = nil
            }
        }
        return done
    }

    /// 第 d 天的清單現在該畫哪一版
    func shown(_ trip: Trip, _ d: Int) -> Trip {
        if let held, day == d, held.id == trip.id { return held }
        return trip
    }

    /// 第 d 天的清單還是上一版
    func holds(_ d: Int) -> Bool {
        return held != nil && day == d
    }

    /// 第 d 天的清單現在該畫哪一份標記
    func marks(_ now: TripMarks?, _ d: Int) -> TripMarks? {
        return holds(d) ? heldMarks : now
    }

    /// 第 d 天正在翻：這時候新進來的站用攤開的樣子出現，不是淡入
    func turning(_ d: Int) -> Bool {
        return busy && day == d
    }

    private func play() {
        task?.cancel()
        busy = true
        withAnimation(Motion.flip) {
            up = true
        }
        task = Task { [weak self] in
            try? await Task.sleep(for: .seconds(Motion.flipHalf))
            if Task.isCancelled { return }
            self?.open()
            try? await Task.sleep(for: .seconds(Motion.flipHalf))
            if Task.isCancelled { return }
            self?.rest()
        }
    }

    /// 翻到一半：換成新的一版，攤開。列高有變的，沒動的站跟著同一條曲線移過去
    private func open() {
        withAnimation(Motion.flip) {
            held = nil
            heldMarks = nil
            up = false
        }
    }

    private func rest() {
        busy = false
        task = nil
    }
}

/// 一站的列翻起來的樣子：繞著橫的中線往後倒到快看不見
private struct StopFold: ViewModifier {
    let folded: Bool

    func body(content: Content) -> some View {
        content
            .rotation3DEffect(
                Angle.degrees(folded ? foldAngle : 0), axis: (x: 1, y: 0, z: 0), perspective: foldDepth)
    }
}

/* ---------- AI 改到的站亮一下 ---------- */

/// 亮起來要多久，跟 Motion.glowIn 的秒數一樣。過了這段再停 Motion.glowHold 才退
private let glowRise: Double = 0.2  // 等亮完的時間，不是動畫

/// 盯著「使用者真的看得到這一天，而且這天有 AI 剛改的站還沒亮過」，成立的那一刻叫 onSee。
/// 在看這趟分頁、沒有推進到裡面的頁、沒有開半頁、app 在前景，都成立才算看得到；不成立時不問 takeFlash，那一次留著。
/// 分頁建好就一直在，切回來不會再叫 onAppear，所以看 nav.tab。換天時清單整塊換新的，靠 initial 接到。
/// 自己一個小 view：切分頁、開半頁時只重算這裡，不用整天的清單跟著重算
private struct GlowWatch: View {
    let day: Int
    let onSee: () -> Void

    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav
    @Environment(Sheets.self) private var sheets
    @Environment(\.scenePhase) private var scenePhase: ScenePhase

    private var ready: Bool {
        guard nav.tab == TabKey.trip, nav.trip.isEmpty, sheets.req == nil else { return false }
        guard scenePhase == ScenePhase.active, let marks = store.marks else { return false }
        return marks.shouldFlash(day)
    }

    var body: some View {
        Color.clear
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onChange(of: ready, initial: true) { (_: Bool, now: Bool) in
                if now && store.takeFlash(day) {
                    onSee()
                }
            }
    }
}

/// 去過的站，名稱劃掉、變淡。列上不放牌。
/// 最左邊是這一站的圖（自己的照片或場景圖，Components/StopPicture.swift），配不到圖的放種類圖示；
/// 左下疊號碼小圓（跟地圖同號）。列本身點了進這一站；還能改的站右邊多一顆獨立的小鈕「改」，
/// 點它或長按這一列都開「改這一站」半頁（介面重新規劃片 2）。不能改的（去過的站、已經回來）右邊照舊是 ›。
/// 列不用 Button：按鈕上再掛長按，放開時會連點一下的動作一起觸發，所以點和長按各掛一個手勢，按下的灰底自己畫
struct TripStopRow: View {
    /// 手指按在列上（還沒放開）。Button 才有的按下灰底，這裡自己畫。
    /// 放在最前面：最後一個參數要留給 action，呼叫的地方才能用尾隨的大括號
    @State private var pressed: Bool = false
    /// AI 排整趟之後地圖查到哪（vetRun）：還在查的站小標寫「查地圖中」
    @Environment(AppStore.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize: DynamicTypeSize
    let it: Stop
    let slot: Slot
    /// 這天第幾站，跟地圖上的號碼一樣
    var num: Int? = nil
    /// 場景圖的代號（stopScene）。配不到是 nil，放種類圖示。外面算好傳進來，按下去變灰時不用再配一次
    var scene: String? = nil
    /// 那天去不了（休館、歇業）。去得了是 nil。核對過的不用加標籤
    var shut: StopShut? = nil
    /// 排的那個時段不開。開、或那天整天不開是 nil
    var partShut: String? = nil
    /// 那天要注意、但不算不開的。沒有是 nil
    var caution: String? = nil
    /// 旅途中今天的下一站（nextStopId 挑的那一站）。多一顆小標「下一站」；收起來在今日或點進這一站按
    var isNext: Bool = false
    /// 剛剛動過的小標：「換了」「移了」「剛改」。沒動是 nil
    var mark: String? = nil
    /// 換一版換進來的站，外面加一圈產品色框
    var framed: Bool = false
    /// AI 剛改的，底色亮一下
    var glow: Bool = false
    /// 要先訂、而且自己標訂好了。小標從「要先訂」換成「訂好了」
    var booked: Bool = false
    /// 訂好的站自己記的時間（例 18:30），接在「訂好了」後面。沒記是 nil。使用者自己打的，只拿來顯示
    var bookAt: String? = nil
    /// 開「改這一站」半頁：右邊那顆「改」和長按。沒給（去過的站、已經回來）就沒有那一顆，長按也不做事
    var onMore: (() -> Void)? = nil
    let action: () -> Void

    var body: some View {
        let part: String = PART[need: slot.part]
        return HStack(spacing: 0) {
            main(part)
            if let onMore {
                moreButton(onMore)
            }
        }
        .background(C.soft.opacity(glow ? 1 : 0))
        .overlay {
            if framed {
                frameLine
            }
        }
        // 有框的那站上下多留一點，框才不會貼到路線那一塊
        .padding(.vertical, framed ? T.Space.s2 : 0)
        .padding(.horizontal, -T.Space.s4)
    }

    /// 列本身：點了進這一站，長按開改這一站。識別碼 stop-row-站代號 掛在這裡，不含右邊那顆「改」
    private func main(_ part: String) -> some View {
        HStack(spacing: T.Space.s3) {
            lead
            texts(part)
            if onMore == nil {
                Chevron()
            }
        }
        .padding(.vertical, T.Space.s3)
        .padding(.leading, T.Space.s4)
        // 右邊有「改」時，站名跟那一顆之間隔 12，字再長也不會貼上去
        .padding(.trailing, onMore == nil ? T.Space.s4 : T.Space.s3)
        .background(pressed ? C.surfaceMuted : Color.clear)
        .contentShape(Rectangle())
        // 先掛點、再掛長按：反過來掛的話，在捲動的清單裡長按會擋住捲動
        .onTapGesture {
            action()
        }
        .onLongPressGesture(
            perform: {
                guard let onMore else { return }
                Haptic.impact(.medium)
                onMore()
            },
            onPressingChanged: { (down: Bool) -> Void in
                pressed = down
            }
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken(part))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            action()
        }
        .accessibilityIdentifier("stop-row-\(it.id)")
        .modifier(StopRowMore(onMore: onMore))
    }

    /// 這一站的圖，配不到就是種類圖示。兩種一樣大，換了版面不動
    @ViewBuilder
    private var face: some View {
        if let picture = StopPicture(photos: it.photos, scene: scene, edge: StopPicture.row) {
            picture
        } else {
            CatIcon(it)
        }
    }

    /// 圖和號碼小圓。一般字級疊在左下角；輔助大字時號碼跟著變大、圖不變，
    /// 疊著會蓋住圖，所以改成排在圖下面（2026-12-24）
    @ViewBuilder
    private var lead: some View {
        if typeSize.isAccessibilitySize {
            VStack(spacing: T.Space.s1) {
                face
                if let num {
                    NumDot(String(num))
                }
            }
        } else {
            face
                .overlay(alignment: .bottomLeading) {
                    if let num {
                        NumDot(String(num))
                            .offset(x: -T.Space.s1, y: T.Space.s1)
                    }
                }
        }
    }

    /// 右邊那顆「改」：獨立的小鈕（DomyButton 小顆，點擊範圍寬高都過 44），VoiceOver 念「改這一站」加站名。
    /// 原本是沒有字的「⋯」，第一次用的人看不出那裡能刪站、移站（2026-12-25 新手走查）。
    /// 字跟著系統字級放大，只放到輔助大字第一級：再大下去這一顆會把站名擠成一行兩三個字。
    /// 寬度不讓：列放不下時是站名那邊換行
    private func moreButton(_ onMore: @escaping () -> Void) -> some View {
        DomyButton("改", variant: .secondary, size: .compact, label: "改這一站：\(it.n)", action: onMore)
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .fixedSize(horizontal: true, vertical: false)
            .padding(.trailing, T.Space.s4)
            .accessibilityIdentifier("stop-more-\(it.id)")
    }

    /// 換進來的站那一圈框。比列小一點，不碰到卡邊、上下的路線和號碼小圓
    private var frameLine: some View {
        RoundedRectangle(cornerRadius: T.Radius.md, style: .continuous)
            .strokeBorder(C.accent, lineWidth: T.Size.hairline * 2)
            .padding(.horizontal, T.Space.s1)
            .padding(.vertical, T.Space.s1 / 2)
            .allowsHitTesting(false)
    }

    /// 念給 VoiceOver 的：劃掉和小標籤看得到的，也要念得到
    private func spoken(_ part: String) -> String {
        var out: [String] = [partClock(part), it.n]
        if isNext {
            out.append("下一站")
        }
        if let mark {
            out.append(mark)
        }
        if it.status == .pulled {
            out.append("去過了")
        }
        if let shut {
            out.append(shut.gone ? shut.why : closedLabel)
        }
        if let partShut {
            out.append(partShut)
        }
        if let caution {
            out.append("這天要注意：\(caution)")
        }
        if booked {
            out.append(bookedWord)
        } else if needsBook(it) {
            out.append("要先訂")
        }
        if held {
            out.append("鎖住")
        }
        if let word = vetStopTag(it, store.vetRun) {
            out.append(word)
        }
        if let lost = vetStopNote(it) {
            out.append(lost)
        }
        if !it.why.isEmpty {
            out.append(it.why)
        }
        return out.joined(separator: "，")
    }

    /// 說過重排時不要動它。去過的站本來就不會動，不用標
    private var held: Bool {
        return stopLocked(it) && it.status != .pulled
    }

    /// 那天不開的小標籤
    private var closedLabel: String {
        return "這天\(kindWords(it.c).shut)"
    }

    /// 「訂好了」，有記時間就接在後面：「訂好了 18:30」。時間是使用者自己打的，不寫成 app 確認過
    private var bookedWord: String {
        guard let bookAt else { return "訂好了" }
        return "訂好了 \(bookAt)"
    }

    /// 「下午 17:00」：自己寫了幾點到的接在時段後面。只拿來顯示，不影響排在哪。
    /// 標了訂好的，時間寫在「訂好了」後面（bookedAt），這裡不再寫一次
    private func partClock(_ part: String) -> String {
        guard let clock = it.clock, !(booked && bookAt != nil) else { return part }
        return "\(part) \(clock)"
    }

    private func texts(_ part: String) -> some View {
        let pulled: Bool = it.status == .pulled
        // 標訂好了的寫「訂好了」，就不再寫「要先訂」
        let booking: Bool = needsBook(it) && !booked
        let aiWord: String? = vetStopTag(it, store.vetRun)
        let closed: Bool = shut?.gone == false
        let when: String = partClock(part)
        return VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
            // 哪一帶黏成一段，大字換行時不從名字中間斷
            // 不知道哪一帶的 AI 加的站，下面小標已經寫「AI 加的」，這裡只寫時段
            DomyText(
                it.a == nil && aiWord != nil ? when : nameGlued("\(when)・\(areaOf(it))"), .footnote, tone: .secondary)
            DomyText(nameGlued(it.n), .headline, tone: pulled ? .secondary : .primary)
                .strikethrough(pulled)
            // 理由行拿掉（2026-12-10 多米：「文字敘述太多」）。理由還在一站頁，VoiceOver 也照念
            warns
            // AI 加的、地圖上查不到的：站留著，照實講要自己查
            if let lost = vetStopNote(it) {
                WarnTag(lost)
            }
            if isNext || mark != nil || closed || booking || booked || held || aiWord != nil {
                TagRow {
                    if isNext {
                        Tag("下一站", tone: .accent)
                    }
                    if let mark {
                        Tag(mark, tone: .accent)
                    }
                    if closed {
                        Tag(closedLabel, tone: .warn)
                    }
                    if booking {
                        Tag("要先訂", tone: .accent)
                    }
                    if booked {
                        Tag(bookedWord, tone: .accent)
                    }
                    if held {
                        LockTag()
                    }
                    if let aiWord {
                        Tag(aiWord, tone: .warn)
                    }
                }
            }
        }
        .fillLeading()
    }

    /// 去不了的原因，或這個時段不開、那天要注意的
    @ViewBuilder
    private var warns: some View {
        if let shut, shut.gone {
            WarnTag(shut.why)
        } else if partShut != nil || caution != nil {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                if let partShut {
                    WarnTag(partShut)
                }
                if let caution {
                    WarnTag("這天要注意：\(caution)")
                }
            }
        }
    }
}

/// 行程卡裡的一列
enum TripDayRow: Identifiable {
    /// late 是在路上的時段排在最後面（離開那天），不然放最前面（抵達那天）
    case off(title: String, late: Bool)
    /// mode 是怎麼去（走路、地鐵…），text 是畫在路線那一塊裡的字
    case leg(at: Int, mode: String?, text: String)
    /// num 是這天第幾站，跟地圖上的號碼一樣
    case stop(it: Stop, slot: Slot, num: Int?)
    case blank(part: Part)

    var id: String {
        switch self {
        case .off(_, let late): return late ? "off-late" : "off"
        case .leg(let at, _, _): return "leg\(at)"
        case .stop(let it, _, _): return it.id
        case .blank(let part): return part.rawValue
        }
    }
}

/// 一天的行程排成哪幾列，和最下面那一行要用的數字
struct TripDayPlan {
    var rows: [TripDayRow]
    /// 這天有幾站
    var stops: Int
    /// 這一天列出來的有幾段路
    let legs: Int
    /// 路上大約幾分鐘（只加算得出來的那幾段）
    var total: Int
    /// 有幾段算不出多遠（沒有位置的站前後那兩段）
    var unknown: Int
    /// 還沒填住的地方：頭尾兩段沒算，最下面那一行要講
    let noStay: Bool
    /// 中途換過住處、頭尾只有一頭還沒填
    var half: Bool = false
    /// 當天來回、沒寫住哪（oneDayNoStay）：最下面那一行不講還沒填住的地方
    var quietStay: Bool = false
}

/// 一天的行程要排成哪幾列
func tripDayRows(_ trip: Trip, _ settings: Settings, _ day: Int) -> TripDayPlan {
    let slots: [Slot] = trip.slots.filter { (x: Slot) -> Bool in x.day == day }
    let stops: [Found] = dayStops(trip, day)
    // AI 估的還算數就用它的，不然照手機算的。地圖、改路線、問 AI 用的是同一份（RadishCore/WholeGo.swift）
    let legs: [RoadLeg] = roadLegs(trip, settings, day)
    let total: Int = roadTotal(legs)
    var unknown: Int = 0
    // 每一站前面一段，最後一站後面再一段回住的地方
    let legCount: Int = stops.isEmpty ? 0 : stops.count + 1
    // 別的城市還不知道住哪，頭尾兩段不列，免得每天都有兩行距離不明。
    // 還沒填的也不算進合計，最下面講還沒填；填了但查不到位置的算成不知道多遠，跟地圖那張一樣
    // 頭尾分開看：換住處那天早上從舊的出發、晚上回新的。換過去的那一間沒查到位置，照樣列一行距離不明
    let ends: DayEnds = dayEnds(settings, trip, day)
    let showStart: Bool = ends.start != nil || (stayUnplaced(trip, day, .start) && !ends.startMissing)
    let showEnd: Bool = ends.end != nil || (stayUnplaced(trip, day, .end) && !ends.endMissing)
    for i in 0..<legCount {
        if i == 0 && ends.startMissing && ends.start == nil { continue }
        if i == legCount - 1 && ends.endMissing && ends.end == nil { continue }
        if i >= legs.count || legs[i].min == nil { unknown += 1 }
    }
    // 站與站之間那一段：怎麼去、大概多久。第一站前面那段是從住的地方出發
    func legRow(_ i: Int, _ lead: String) -> TripDayRow {
        let road: RoadLeg = i < legs.count ? legs[i] : RoadLeg()
        if let go = road.go {
            // 第 1 天第一站寫先到住的地方，不寫得像人已經在飯店
            let line: String = i == 0 ? homeGoText(go, day: day) : goLegText(go, lead: lead)
            return TripDayRow.leg(at: i, mode: goMode(go), text: line)
        }
        let l: Leg? = road.leg
        var text: String = "距離不明，到時查地圖"
        if let l {
            text = legBrief(l, " ")
        }
        return TripDayRow.leg(at: i, mode: l?.mode, text: lead + text)
    }
    var rows: [TripDayRow] = []
    // 在路上的時段照先後放：第一個能排的時段之前的放最前面，之後的放最後面（回住的地方後面）
    let firstOpen: Int = slots.firstIndex { (x: Slot) -> Bool in x.off != true } ?? slots.count
    var before: [String] = []
    var after: [String] = []
    for (i, sl) in slots.enumerated() where sl.off == true {
        if i < firstOpen {
            before.append(PART[need: sl.part])
        } else {
            after.append(PART[need: sl.part])
        }
    }
    if !before.isEmpty {
        rows.append(TripDayRow.off(title: "\(before.joined(separator: "、"))在路上", late: false))
    }
    for sl in slots {
        if sl.off == true { continue }
        for it in sl.items {
            let at: Int? = stops.firstIndex { (x: Found) -> Bool in x.it.id == it.id }
            if let at, at > 0 || showStart {
                rows.append(legRow(at, at == 0 ? homeLead(day) : ""))
            }
            rows.append(TripDayRow.stop(it: it, slot: sl, num: at.map { (i: Int) -> Int in i + 1 }))
        }
        if sl.items.isEmpty {
            rows.append(TripDayRow.blank(part: sl.part))
        }
    }
    if !stops.isEmpty && showEnd {
        rows.append(legRow(stops.count, stayMoves(trip, day) ? "回今晚住的地方・" : "回住的地方・"))
    }
    if !after.isEmpty {
        rows.append(TripDayRow.off(title: "\(after.joined(separator: "、"))在路上", late: true))
    }
    let gone: Int = (ends.startMissing ? 1 : 0) + (ends.endMissing ? 1 : 0)
    return TripDayPlan(
        rows: rows, stops: stops.count, legs: max(0, legCount - gone), total: total, unknown: unknown,
        noStay: ends.noStay, half: ends.half, quietStay: oneDayNoStay(trip))
}

/// 這一天清單最下面那一行：幾站、路上大約多久（估）。字在 RadishCore/TripLines.swift，跟地圖那張講同一件事
func tripDayTotalLine(_ plan: TripDayPlan) -> String? {
    return dayTotalText(
        stops: plan.stops, legs: plan.legs, total: plan.total, unknown: plan.unknown, noStay: plan.noStay,
        half: plan.half, quiet: plan.quietStay)
}

/// 每一天前面那一行：第 N 天・日期，旅途中的今天後面多寫今天
struct TripDayHead: View {
    let trip: Trip
    let day: Int
    let today: Int?

    var body: some View {
        let date: String = tripDayLabel(trip, day)
        let text: String = "第 \(day) 天・\(date)" + (day == today ? "・今天" : "")
        return DomyText(text, .headline)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("day-head-\(day)")
    }
}

/// frames：這天每一站的位置都記在裡面（原本給操作說明用，現在只剩每一站一個捲動用的 id）
struct TripDayCard: View {
    let trip: Trip
    let day: Int
    let frames: SpotFrames
    /// 換一版時怎麼翻。翻起來的那一半，trip 收到的還是上一版（TripScreen 的 flip.shown）
    let flip: PlanFlip

    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav
    @Environment(Sheets.self) private var sheets
    @Environment(\.accessibilityReduceMotion) private var reduceMotion: Bool
    /// AI 剛改的站現在亮著
    @State private var glow: Bool = false
    @State private var glowTask: Task<Void, Never>? = nil

    /// 旅途中的今天是第幾天。不在旅途中就是 nil
    private var today: Int? {
        if case .trip(let d)? = store.phase { return d }
        return nil
    }

    /// 旅途中的現在。不在旅途中是 nil
    private var now: TripNow? {
        guard let phase = store.phase else { return nil }
        return tripNow(chatClock(phase))
    }

    /// 這一天還能不能加東西：已經回來、旅途中已經過去的天不行
    private var canAdd: Bool {
        if store.phase == Phase.done { return false }
        if let today, day < today { return false }
        return true
    }

    /// 這天的地圖在標題列右邊那顆「地圖」（TripScreen 的 mapButton），點了開路線，這裡不放。
    /// 站與站之間是一條虛線加一塊淡灰的路線（TripLegRow），跟站長得不一樣，一眼看出是路上（2026-12-10 多米改版）；
    /// 最後一行只留站數和路上幾分鐘，不再用說明字教怎麼點（多米 2026-12-09 決定 12）
    var body: some View {
        // 地鐵班表在背景讀好了要重畫
        let _: Bool = store.subwayReady
        let plan: TripDayPlan = tripDayRows(trip, store.s.settings, day)
        // 下一站只會是今天的站，別天的清單對不到，不用另外比是不是今天
        let nextId: String? = nextStopId(trip, now)
        let road: Bool = plan.stops == 0 && dayOnRoad(trip, day)
        let folded: Set<String> = foldedIds()
        return VStack(alignment: .leading, spacing: T.Space.s2) {
            VStack(alignment: .leading, spacing: 0) {
                if road {
                    // 整天在路上只留這一張，不再一個時段一列
                    TextRow(day == today ? "今天都在路上" : "這天都在路上")
                } else {
                    ForEach(plan.rows) { (row: TripDayRow) in
                        rowView(row, nextId, folded)
                    }
                }
            }
            // 開著「減少動態效果」：哪一站變了直接換，不滑也不淡入
            .transaction { (t: inout Transaction) -> Void in
                if reduceMotion {
                    t.animation = nil
                }
            }
            // 路線那一塊自己沒有上下留白：頭尾是路線時補上跟站的列一樣的 s3，才不會貼著卡片邊
            .padding(.top, !road && isLeg(plan.rows.first) ? T.Space.s3 : 0)
            .padding(.bottom, !road && isLeg(plan.rows.last) ? T.Space.s3 : 0)
            .padding(.horizontal, T.Space.s4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(C.surface)
            .clipShape(RoundedRectangle(cornerRadius: T.Radius.xl, style: .continuous))
            if let total = tripDayTotalLine(plan) {
                // 「87 分鐘（估）」黏成一段，「（估）」不會自己掉到下一行。念的照原字
                DomyText(legGlued(total), .footnote, tone: .secondary)
                    .accessibilityLabel(total)
                    .padding(.horizontal, T.Space.s4)
                    .accessibilityIdentifier("day-total-\(day)")
            }
            // 旅途中的今天：回住的地方，給司機看和找路。今日頁也有同一張
            if day == today, let home = homePlace(trip, day, .end) {
                GoHomeCard(place: home, open: false)
                    .padding(.top, T.Space.s3)
            }
        }
        .background {
            GlowWatch(day: day) {
                playGlow()
            }
        }
    }

    /// 上一版裡要翻起來的站：新的一版沒有了，或換了時段、換了天。沒動的不在裡面，停在原位。
    /// 照現在的行程比，翻到一半按了復原就會自己放平
    private func foldedIds() -> Set<String> {
        guard flip.up, flip.holds(day), let now = store.s.trip else { return [] }
        let still: Set<String> = Set(allItems(now).map { (x: Found) -> String in x.it.id })
        var out: Set<String> = []
        for x in dayStops(trip, day) {
            let id: String = x.it.id
            if !still.contains(id) || store.marks?.stops[id] != nil {
                out.insert(id)
            }
        }
        return out
    }

    /// AI 改到的站亮一下再退掉，小標留著。開著「減少動態效果」不亮，只有小標
    private func playGlow() {
        if reduceMotion { return }
        glowTask?.cancel()
        glowTask = Task { @MainActor in
            withAnimation(Motion.glowIn) {
                glow = true
            }
            try? await Task.sleep(for: .seconds(glowRise + Motion.glowHold))
            if Task.isCancelled { return }
            withAnimation(Motion.glowOut) {
                glow = false
            }
        }
    }

    /// 這一列是不是站與站之間的路線
    private func isLeg(_ row: TripDayRow?) -> Bool {
        if case .leg? = row { return true }
        return false
    }

    @ViewBuilder
    private func rowView(_ row: TripDayRow, _ nextId: String?, _ folded: Set<String>) -> some View {
        switch row {
        case .off(let title, _):
            TextRow(title)
        case .leg(let at, let mode, let text):
            TripLegRow(mode: mode, text: text)
                .accessibilityIdentifier("leg-\(day)-\(at)")
        case .stop(let it, let slot, let num):
            stopRow(it, slot, num, nextId, folded.contains(it.id))
        case .blank(let part):
            blankRow(part)
        }
    }

    /// 空著的時段：還能排的整列能按，點了開「自己加一站」、時段先選好；已經過了的只寫空著
    @ViewBuilder
    private func blankRow(_ part: Part) -> some View {
        let name: String = PART[need: part]
        // 自己說那段沒空：照寫沒空，還是可以自己加站
        let word: String = busyAt(trip.busy, day, part) ? "沒空" : "空著"
        if canAdd && !slotPast(now, day, part) {
            Button {
                sheets.open(.add(day: day, part: part))
            } label: {
                HStack(spacing: T.Space.s3) {
                    DomyText("\(name)\(word)", .body, tone: .secondary)
                        .fillLeading()
                    DomyText("＋ 加一站", .callout, tone: .strong, lines: 1)
                        .fixedSize()
                }
                .padding(.vertical, T.Space.s3)
                .padding(.horizontal, T.Space.s4)
                .frame(minHeight: T.Size.row)
                .contentShape(Rectangle())
            }
            .buttonStyle(RowPressStyle())
            .padding(.horizontal, -T.Space.s4)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(name)\(word)，加一站")
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("day-blank-\(day)-\(part.rawValue)")
        } else {
            TextRow("\(name)\(word)")
        }
    }

    /// 時段不開和要注意的這一列也照寫：清單自己看得出這站有狀況（改版研究 5-2）。
    /// 還沒去的站右邊有「改」，點它或長按開「改這一站」半頁（換一個、移動、訂好了、鎖住、這站不去都在裡面）；
    /// 去過的、已經回來的沒有
    private func stopRow(_ it: Stop, _ slot: Slot, _ num: Int?, _ nextId: String?, _ folded: Bool) -> some View {
        let id: String = it.id
        let marks: TripMarks? = flip.marks(store.marks, day)
        let word: String? = marks?.word(id)
        let byAI: Bool = marks?.source == MarkSource.ai
        let swapped: Bool = marks?.stops[id] == StopMark.swapped
        // 換一版翻到一半：換進來的站從翻起來的樣子攤開，換掉的直接拿走（那時候已經翻到看不見）。其他時候照舊淡入淡出
        let change: AnyTransition =
            flip.turning(day)
            ? AnyTransition.asymmetric(
                insertion: AnyTransition.modifier(active: StopFold(folded: true), identity: StopFold(folded: false)),
                removal: AnyTransition.identity)
            : AnyTransition.opacity
        var onMore: (() -> Void)? = nil
        if it.status == .kept && store.phase != Phase.done {
            onMore = { sheets.open(.stopMenu(id: id)) }
        }
        // 訂好了沒、自己記的時間：只拿來顯示，不影響這一列排在哪
        let checks: [String: Bool] = store.s.checks
        return TripStopRow(
            it: it, slot: slot, num: num, scene: stopScene(it, trip),
            shut: stopShut(trip, it, slot.day, store.phase),
            partShut: stopPartShut(trip, it, slot, store.phase),
            caution: stopCaution(trip, it, slot.day, store.phase),
            isNext: id == nextId, mark: word, framed: swapped && !byAI, glow: glow && byAI && word != nil,
            booked: stopBooked(it, checks), bookAt: bookedAt(it, checks), onMore: onMore
        ) {
            nav.push(.stop(id: id))
        }
        .modifier(StopFold(folded: folded))
        .spotTarget("stop-row-\(id)", in: frames)
        .transition(change)
    }
}

/// 站與站之間那一段路：左邊一條直的虛線（對齊種類圖示的中線，接起上下兩站），
/// 右邊一塊淡灰底寫怎麼去、大概多久。灰字、不加粗，跟站的列（白底、粗字站名）長得不一樣，看得出這是路上不是景點。
/// 字不限行數：放大字級時往下排，後面的「（估）」不會被截掉
struct TripLegRow: View {
    let mode: String?
    let text: String

    var body: some View {
        HStack(spacing: T.Space.s3) {
            LegLine()
                .stroke(C.fieldBorder, style: StrokeStyle(lineWidth: T.Size.hairline * 2, lineCap: .round, dash: [T.Space.s1, T.Space.s1]))
                .frame(width: T.Size.iconButton)
                .frame(minHeight: T.Space.s8, maxHeight: .infinity)
                .accessibilityHidden(true)
            HStack(alignment: .firstTextBaseline, spacing: T.Space.s1) {
                Image(systemName: legSymbol(mode))
                    .font(T.TypeScale.footnote.font)
                    .foregroundStyle(C.textSecondary)
                    .accessibilityHidden(true)
                DomyText(wayGlued(text), .footnote, tone: .secondary)
            }
            .padding(.horizontal, T.Space.s3)
            .padding(.vertical, T.Space.s1)
            .background(C.surfaceMuted, in: RoundedRectangle(cornerRadius: T.Radius.sm, style: .continuous))
            Spacer(minLength: 0)
        }
        // 字排成兩行時整列跟著長高，虛線也拉到一樣高，上下兩站才接得起來
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("路上：\(text)")
    }
}

/// 畫在路線那一塊的字：「15 分鐘（估）」「35 分（估）」黏成一段不拆開，換行時整段一起往下，「（估）」不會自己掉到下一行。
/// 數字和分鐘中間換成不換行的空格，其餘字中間塞看不見的連字號（U+2060）。只給畫面用，念給 VoiceOver 的照原字
func legGlued(_ text: String) -> String {
    let tail: String = text.hasSuffix(" 分（估）") ? " 分（估）" : " 分鐘（估）"
    // 字尾不是這段的（搭車那一步、「這個時間沒有車」）只黏前面那幾種，免得把後面的字吃掉
    guard text.hasSuffix(tail), let r = text.range(of: tail, options: .backwards) else { return legHeadGlued(text) }
    let joined: String = tail.dropFirst().map { (ch: Character) -> String in String(ch) }.joined(separator: "\u{2060}")
    return legHeadGlued(String(text[..<r.lowerBound])) + "\u{00A0}" + joined
}

/// 怎麼去那一行：照 legGlued 黏，再把「3 號線 3 站」黏成一段，大字時「3 站，」不會自己落單一行。
/// 只黏幾號線：「水仁盆唐線 7 站」整段太長，黏了一行放不下，反而從線名中間斷
func wayGlued(_ text: String) -> String {
    return legGlued(text)
        .replacingOccurrences(of: "號\u{2060}線快車 ", with: "號\u{2060}線\u{2060}快\u{2060}車 ")
        .replacingOccurrences(
            of: "(號\u{2060}線|快\u{2060}車) (?=[0-9]+\u{00A0}站)", with: "$1\u{00A0}", options: .regularExpression)
}

/// 「約」黏著數字，不會自己留在上一行的尾巴；「3 號線」「2 站」「2 次」「2.4 公里」各黏成一段，大字換行時不會斷成「2／站」；
/// 開頭「從某某站」的站名也不從中間斷。段和段中間的空格、「，」「・」後面照樣能換行
private func legHeadGlued(_ text: String) -> String {
    let out: String = text
        .replacingOccurrences(of: "約 ", with: "約\u{00A0}")
        .replacingOccurrences(of: "就在旁邊", with: nameGlued("就在旁邊"))
        .replacingOccurrences(of: " 號線", with: "\u{00A0}號\u{2060}線")
        .replacingOccurrences(of: "([0-9]) (站|次|公里)", with: "$1\u{00A0}$2", options: .regularExpression)
    guard out.hasPrefix("從"), let dot = out.firstIndex(of: "・") else { return out }
    return nameGlued(String(out[..<dot])) + String(out[dot...])
}

/// 站名黏成一段，換行時不會從名字中間斷開（例：「通／仁市場」）。名字裡本來的空格、「・」後面照樣能換行。
/// 一兩個英數後面接短的中文也不斷開（「N 首爾塔」），中間換成不換行的空格。
/// 名字後面的括號前面可以換行（「無窮花／（樂天飯店）」）：整串黏住放不下時，會斷成一行只剩一個「）」。
/// 做法跟 legGlued 一樣塞看不見的 U+2060，只給畫面用，念給 VoiceOver 的照原字
func nameGlued(_ name: String) -> String {
    let chars: [Character] = Array(name)
    var out: String = ""
    for i in chars.indices {
        let ch: Character = chars[i]
        if i > 0 {
            let b: Character = chars[i - 1]
            if ch == " " && shortHead(chars, i) {
                out += "\u{00A0}"
                continue
            }
            if b != " ", b != "・", ch != " ", !(b.isASCII && ch.isASCII), !nameTail(chars, i) {
                out += "\u{2060}"
            }
        }
        out.append(ch)
    }
    return out
}

/// 這裡是不是名字後面補充的括號開頭。日期的「1/5（二）」、數字後面的括號、「（估）」要跟前面黏著，不算
private func nameTail(_ chars: [Character], _ i: Int) -> Bool {
    guard chars[i] == "（", i > 0, !(chars[i - 1].isASCII && chars[i - 1].isNumber) else { return false }
    return i + 1 >= chars.count || chars[i + 1] != "估"
}

/// 這個空格前面是不是只有一兩個英數、後面接五個字以內的中文。後面更長的不黏：一行放不下，反而會從中間斷
private func shortHead(_ chars: [Character], _ space: Int) -> Bool {
    var head: Int = 0
    while head < space {
        let c: Character = chars[space - 1 - head]
        if !c.isASCII || !(c.isLetter || c.isNumber) { break }
        head += 1
    }
    let tail: ArraySlice<Character> = chars[(space + 1)...].prefix(while: { (c: Character) -> Bool in
        return c != " " && c != "・"
    })
    guard let first = tail.first else { return false }
    return (1...2).contains(head) && tail.count <= 5 && !first.isASCII && first.isLetter
}

/// 常出現在長句裡、拆開會讀錯的詞（截圖看到「你自／己記的」「整趟排／好」「標成訂／好了」「多一／張牌」）。
/// 長的排前面，先黏了短的就對不到長的
private let GLUED_WORDS: [String] = [
    "還沒標訂好的", "標成訂好了", "後苑英文末場", "收進行李箱", "多一張牌", "行李箱", "順路清單", "沒有加密", "自己記的", "平常的我", "伺服器", "自己", "排好", "當地", "公布",
    "地圖", "現在", "上午", "下午", "晚上", "展望台", "資訊", "都市", "都不排", "附近", "來源", "沒辦法幫你", "收不回來", "刷不了", "不經過", "核對", "不能", "不會", "不要", "沒有",
]

/// 一整句話用的（須知、開放、怎麼訂）：照標點和空格切成小段，五個字以內的各自黏住，不會斷成「中／文場」。
/// 更長的那幾段不黏：黏了一行放不下，還是會從中間斷。數字和後面的單位也黏著（「15 分鐘」），
/// 「共 1 趟」的「共」、「第 2 天」的「第」跟著後面的數字，「宮殿 16:30」這種一小段開頭的詞跟著後面的幾點，
/// 「（估）」跟著前面的數字走，不會自己掉到下一行。只給畫面用，念給 VoiceOver 的照原字
/// 長的那幾段裡，GLUED_WORDS 列的詞也不拆開
func sentenceGlued(_ text: String) -> String {
    let marks: String = " \n　，。、；：！？・（）「」()/／→"
    var out: String = ""
    var piece: String = ""
    for ch in text {
        if marks.contains(ch) {
            out += piece.count <= 5 ? nameGlued(piece) : piece
            piece = ""
            out.append(ch)
        } else {
            piece.append(ch)
        }
    }
    out += piece.count <= 5 ? nameGlued(piece) : piece
    for word in GLUED_WORDS {
        out = out.replacingOccurrences(of: word, with: nameGlued(word))
    }
    return out
        .replacingOccurrences(of: "([0-9]) (?=\\p{Han})", with: "$1\u{00A0}", options: .regularExpression)
        .replacingOccurrences(of: "(共|第) (?=[0-9])", with: "$1\u{00A0}", options: .regularExpression)
        // 只認一小段開頭六個字以內的詞，中間可能已經塞了 U+2060
        .replacingOccurrences(
            of: "(^|[・；\n])((?:\\p{Han}\u{2060}?){1,6}) (?=[0-9]{1,2}:[0-9]{2})", with: "$1$2\u{00A0}",
            options: .regularExpression)
        // 「不一定」「不用」「沒接上」「未公布」：後面的字不掉到下一行，免得單看那一行意思相反
        .replacingOccurrences(of: "([不沒未])(?=\\p{Han})", with: "$1\u{2060}", options: .regularExpression)
        .replacingOccurrences(of: "（估）", with: "\u{2060}（\u{2060}估\u{2060}）")
        // 「1 到 2 個月」「AI 加的」不拆開。金額、幾點到幾點很長，不黏
        .replacingOccurrences(
            of: "(?<![0-9,:])([0-9]{1,2}\u{00A0}到) (?=[0-9]{1,2}(?![0-9,:]))", with: "$1\u{00A0}",
            options: .regularExpression)
        .replacingOccurrences(of: "AI 加", with: "AI\u{00A0}加")
        // 「換掉淺草寺」剛好五個字，會整段黏住，放不下反而從站名中間斷。「換掉」後面留一個換行的地方
        .replacingOccurrences(of: "換\u{2060}掉\u{2060}(?!了)", with: "換\u{2060}掉", options: .regularExpression)
        // 「第 1 天跟第 2 天對調」整句會黏成一條，放不下反而從「2／天」硬拆。「跟」前面留一個換行的地方
        .replacingOccurrences(of: "天\u{2060}跟", with: "天跟")
}

/// 一整句說明（「照片只存在這支手機裡，不會上傳。」）：照 sentenceGlued 換行，念的照原字
@MainActor
func sentenceText(_ text: String, _ variant: TextVariant, tone: TextTone = .primary) -> some View {
    return DomyText(sentenceGlued(text), variant, tone: tone)
        .accessibilityLabel(text)
}

/// 路線那一塊前面的小圖：走路、地鐵、計程車、火車或巴士。認不出來的用一般的路線圖
func legSymbol(_ mode: String?) -> String {
    guard let mode else { return "questionmark.circle" }
    if mode.contains("走") || mode.contains("旁邊") { return "figure.walk" }
    if mode.contains("計程車") || mode.contains(LEG_DRIVE) { return "car.fill" }
    if mode.contains("火車") { return "train.side.front.car" }
    if mode.contains("地鐵") || mode.contains("捷運") || mode.contains("大眾運輸") { return "tram.fill" }
    if mode.contains("公車") || mode.contains("巴士") { return "bus.fill" }
    return "arrow.triangle.turn.up.right.diamond"
}

/// 一條直線，從上緣中間到下緣中間。畫成虛線接起上下兩站
private struct LegLine: Shape {
    func path(in rect: CGRect) -> Path {
        var p: Path = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        return p
    }
}

/// 這一天整天都在路上，沒有能排的時段
func dayOnRoad(_ trip: Trip, _ day: Int) -> Bool {
    return PARTS.allSatisfy { (p: Part) -> Bool in slotAt(trip, day, p) == nil }
}

/* ---------- 這天有站不開 ---------- */

/// 這一天清單裡出狀況的一站：那天整天不開（shut），或排的那個時段不開（partShut）。兩個只會有一個
struct DayTrouble: Identifiable {
    let it: Stop
    let slot: Slot
    let shut: StopShut?
    let partShut: String?

    var id: String {
        return it.id
    }
}

/// 這一天出狀況的站，照清單的順序。去過的、已經過去的天不算（stopShut、stopPartShut 自己會擋）
func dayTroubles(_ trip: Trip, _ day: Int, _ phase: Phase?) -> [DayTrouble] {
    var out: [DayTrouble] = []
    for x in dayStops(trip, day) {
        let shut: StopShut? = stopShut(trip, x.it, day, phase)
        let partShut: String? = shut == nil ? stopPartShut(trip, x.it, x.s, phase) : nil
        if shut != nil || partShut != nil {
            out.append(DayTrouble(it: x.it, slot: x.s, shut: shut, partShut: partShut))
        }
    }
    return out
}

/// 哪幾天有站不開。天數分頁照這個標紅點
func troubleDays(_ trip: Trip, _ phase: Phase?) -> Set<Int> {
    var out: Set<Int> = []
    for d in 1...max(1, trip.days) where !dayTroubles(trip, d, phase).isEmpty {
        out.insert(d)
    }
    return out
}

/// 這一天清單上面：有站那天不開、或排的時段不開，一站一塊（共用的 FixBlock）。都開就不出現。
/// 手機算得出移到哪裡（stopFix）就寫狀況、為什麼可行、「手機算的」和一顆「移到第 2 天晚上」，按了直接移、可以復原；
/// 算不出才開移站半頁；歇業的只能點進那一站看。取代原本 StopFacts.swift 的 DayShutBanner（那一份留著沒動）。
/// 識別碼沿用 day-closed-第幾天，掛在整塊上。
struct DayFixBanner: View {
    let trip: Trip
    let day: Int

    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav

    init(trip: Trip, day: Int) {
        self.trip = trip
        self.day = day
    }

    /// 旅途中的現在。修法不放已經過了的時段，按下去移站時 moveItem 也照這個擋
    private var now: TripNow? {
        guard let phase = store.phase else { return nil }
        return tripNow(chatClock(phase))
    }

    var body: some View {
        let list: [DayTrouble] = dayTroubles(trip, day, store.phase)
        if !list.isEmpty {
            VStack(alignment: .leading, spacing: T.Space.s2) {
                ForEach(list) { (x: DayTrouble) in
                    block(x, first: x.id == list.first?.id)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("day-closed-\(day)")
        }
    }

    /// 第一行的狀況：「景福宮這天休館：每週二休。」「廣藏市場・上午：還沒開，16:00 才開」
    private func title(_ x: DayTrouble) -> String {
        guard let shut = x.shut else {
            return "\(x.it.n)・\(x.partShut ?? "")"
        }
        if shut.gone {
            return "「\(x.it.n)」現在去不了：\(fullStop(shut.why))"
        }
        let dayWord: String = now?.day == day ? "今天" : "這天"
        return "\(x.it.n)\(dayWord)\(kindWords(x.it.c).shut)：\(fullStop(shut.why))"
    }

    /// 一站一塊。一個畫面只放一顆主鈕：第一塊算得出修法的才用主鈕，其他都是次要鈕
    private func block(_ x: DayTrouble, first: Bool) -> FixBlock {
        let it: Stop = x.it
        let id: String = it.id
        // 開不開是照核對資料算的，核對到哪裡照實寫。放不放得下是手機算的，所以核對狀態自己一行
        let checked: String = bookStatusWord(factOf(id)?.status ?? FactStatus.none)
        let icon: String = x.shut == nil ? "clock" : "calendar"
        if let fix = stopFix(trip, id, now) {
            return FixBlock(
                title: title(x), why: "\(fix.why)\n\(factLabel(factOf(id)))", source: "手機算的",
                actionTitle: fix.title, action: { applyFix(it, fix) }, primary: first,
                actionId: "day-fix-\(id)", icon: icon)
        }
        if x.shut?.gone == true {
            return FixBlock(
                title: title(x), source: checked,
                actionTitle: "看這一站", action: { nav.push(.stop(id: id)) }, primary: false,
                actionId: "day-fix-\(id)", icon: icon)
        }
        return FixBlock(
            title: title(x), source: checked,
            actionTitle: "移到別的時段", action: { sheets.open(.move(id: id)) }, primary: false,
            actionId: "day-fix-\(id)", icon: icon)
    }

    /// 照算好的修法移過去。跟移到別的時段同一條規則（moveItem），按下那一刻的時段過了就不移，講原因
    private func applyFix(_ it: Stop, _ fix: StopFix) {
        let id: String = it.id
        let name: String = it.n
        let toDay: Int = fix.day
        let part: Part = fix.part
        let title: String = fix.title
        let at: TripNow? = now
        store.act(undoable: true) { (d: inout AppState) -> String? in
            guard var trip = d.trip else { return nil }
            let err: String? = moveItem(&trip, id, toDay, part, at)
            d.trip = trip
            if let err { return err }
            return "「\(name)」\(title)了。"
        }
    }
}

/* ---------- 整趟：一張白卡，一天一列 ---------- */

/// 天數切換最前面那一格「整趟」選了之後看到的（介面重新規劃片 5，規格 TripAll）：一張白卡，一天一列。
/// 上面一行小字「第 1 天・1/8（五）」，那天有要先訂、還沒標訂好的站，後面加一顆小膠囊「2 站要先訂」；
/// 下面一行是那天的站，照去的順序用箭頭接起來。整天在路上、沒排站各寫一句灰字。
/// 排太滿的那一句、有站那天不開的照舊各一行小字（不開的用紅字）。點一列切到那一天。
/// 這一頁只看、不改：沒有「在這天加一站」，要改先點進那一天
struct TripAllDays: View {
    let trip: Trip
    let today: Int?
    let onPick: (Int) -> Void

    @Environment(AppStore.self) private var store

    init(trip: Trip, today: Int?, onPick: @escaping (Int) -> Void) {
        self.trip = trip
        self.today = today
        self.onPick = onPick
    }

    var body: some View {
        let days: [Int] = Array(1...max(1, trip.days))
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(days, id: \.self) { (d: Int) in
                if d > 1 {
                    Hairline()
                        .padding(.horizontal, T.Space.s4)
                }
                row(d)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(C.surface)
        .clipShape(RoundedRectangle(cornerRadius: T.Radius.xl, style: .continuous))
    }

    private func head(_ d: Int) -> String {
        return "第 \(d) 天・\(tripDayLabel(trip, d))" + (d == today ? "・今天" : "")
    }

    /// 那天的站名，照去的順序
    private func names(_ d: Int) -> [String] {
        return dayStops(trip, d).map { (x: Found) -> String in x.it.n }
    }

    /// 那天的站接成一行。quiet 是沒有站（整天在路上、還沒排），用灰字
    private func stopsLine(_ d: Int) -> (text: String, quiet: Bool) {
        let list: [String] = names(d)
        if !list.isEmpty {
            // 箭頭黏著前一站，換行都斷在箭頭後面
            let line: String = list.map { (n: String) -> String in nameGlued(n) }.joined(separator: "\u{00A0}→ ")
            return (text: line, quiet: false)
        }
        if dayOnRoad(trip, d) {
            return (text: d == today ? "今天都在路上" : "這天都在路上", quiet: true)
        }
        return (text: "這天沒有排站", quiet: true)
    }

    /// 那天要先訂、還沒標訂好、也還沒去的有幾站（跟 Remind.swift 的 unbookedOf 同一條規則，只算這一天）。
    /// 已經回來、旅途中已經過去的天不算：來不及訂了，不用再提
    private func toBook(_ d: Int) -> Int {
        if store.phase == Phase.done { return 0 }
        if let today, d < today { return 0 }
        let checks: [String: Bool] = store.s.checks
        return dayStops(trip, d).filter { (x: Found) -> Bool in
            return needsBook(x.it) && x.it.status == .kept && !stopBooked(x.it, checks)
        }.count
    }

    /// 那天不開的站，一站一句：「景福宮這天休館」「廣藏市場・上午：還沒開，16:00 才開」
    private func troubleLines(_ d: Int) -> [String] {
        return dayTroubles(trip, d, store.phase).map { (x: DayTrouble) -> String in
            guard let shut = x.shut else { return "\(x.it.n)・\(x.partShut ?? "")" }
            if shut.gone { return "「\(x.it.n)」現在去不了" }
            return "\(x.it.n)這天\(kindWords(x.it.c).shut)"
        }
    }

    /// 那天開著、但要留意的站（例：展望台那幾天限制使用）。原因點進那一天就有，這裡只講是哪一站
    private func cautionLines(_ d: Int) -> [String] {
        return dayStops(trip, d).compactMap { (x: Found) -> String? in
            guard stopCaution(trip, x.it, d, store.phase) != nil else { return nil }
            return "\(x.it.n)這天要留意，點進去看"
        }
    }

    private func spoken(_ d: Int, _ book: Int, _ full: String?, _ troubles: [String]) -> String {
        var out: [String] = [head(d)]
        let list: [String] = names(d)
        out.append(list.isEmpty ? stopsLine(d).text : list.joined(separator: "、"))
        if book > 0 { out.append("\(book) 站要先訂") }
        if let full { out.append(full) }
        out.append(contentsOf: troubles)
        out.append("點了看這一天")
        return out.joined(separator: "，")
    }

    private func row(_ d: Int) -> some View {
        let line: (text: String, quiet: Bool) = stopsLine(d)
        let book: Int = toBook(d)
        let troubles: [String] = troubleLines(d)
        let cautions: [String] = cautionLines(d)
        let full: String? = dayFullLine(trip, d, store.phase, store.s.settings)
        let weight: Font.Weight? = line.quiet ? Font.Weight.regular : nil
        return Button {
            onPick(d)
        } label: {
            HStack(alignment: .center, spacing: T.Space.s2) {
                VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
                    // 日期和小膠囊同一行；字放大放不下，膠囊自己換到下一行
                    FlowLayout(spacing: T.Space.s2, lineSpacing: T.Space.s1) {
                        DomyText(head(d), .footnote, tone: .secondary)
                        if book > 0 {
                            Tag("\(book) 站要先訂", tone: .accent)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    DomyText(line.text, .callout, tone: line.quiet ? .secondary : .primary, weight: weight)
                    if let full {
                        DomyText(full, .footnote, tone: .secondary)
                    }
                    // 整句黏成一段的話，大字一行放不下，會在「N 首爾塔」的空格先斷
                    ForEach(troubles, id: \.self) { (text: String) in
                        DomyText(sentenceGlued(text), .footnote, tone: .destructive)
                    }
                    ForEach(cautions, id: \.self) { (text: String) in
                        DomyText(sentenceGlued(text), .footnote, tone: .secondary)
                    }
                }
                .fillLeading()
                Chevron()
            }
            .padding(.vertical, T.Space.s3)
            .padding(.horizontal, T.Space.s4)
            .frame(minHeight: T.Size.row)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken(d, book, full, troubles + cautions))
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("all-day-\(d)")
    }
}

/* ---------- 頁面上能點的小列 ---------- */

/// 每天清單最後一列：「下一天：第 3 天・12/23（三） ›」，按了換到那一天。最後一天不放（呼叫的人不要放）
struct TripNextDayRow: View {
    let trip: Trip
    /// 現在看的這一天。按了去 day + 1
    let day: Int
    let action: () -> Void

    init(trip: Trip, day: Int, action: @escaping () -> Void) {
        self.trip = trip
        self.day = day
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: T.Space.s3) {
                DomyText(prepGlued("下一天：第 \(day + 1) 天・\(tripDayLabel(trip, day + 1))"), .subheadline)
                    .fillLeading()
                Chevron()
            }
            .padding(.vertical, T.Space.s3)
            .padding(.horizontal, T.Space.s4)
            .frame(minHeight: T.Size.touch)
            .background(C.surface, in: RoundedRectangle(cornerRadius: T.Radius.lg, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel("下一天：第 \(day + 1) 天・\(tripDayLabel(trip, day + 1))")
        .accessibilityIdentifier("day-next-\(day)")
    }
}

/// 這趟頁上面一列能點的提醒條：「2 站要先訂，還沒標訂好 ›」。淡橘底、整列能點。
/// warn 是過了期限要再查的事（例 K-ETA），紅字淡紅底，排在要先訂前面
struct TripNoteRow: View {
    let text: String
    let warn: Bool
    let action: () -> Void

    init(_ text: String, warn: Bool = false, action: @escaping () -> Void) {
        self.text = text
        self.warn = warn
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: T.Space.s3) {
                DomyText(text, .subheadline, tone: warn ? .destructive : .strong)
                    .fillLeading()
                Chevron(color: warn ? C.destructive : C.strong)
            }
            .padding(.vertical, T.Space.s2)
            .padding(.horizontal, T.Space.s4)
            .frame(minHeight: T.Size.touch)
            .background(
                warn ? C.destructiveSoft : C.soft,
                in: RoundedRectangle(cornerRadius: T.Radius.lg, style: .continuous)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
    }
}
