// UI 測試用的場景：一開 app 就停在要截圖的那個狀態，不用每次從空白點過去。
// 整個檔包在 #if DEBUG，TestFlight 走 Release，這些不會進去；平常開 app 沒帶參數也不會生效。
// 啟動參數（RadishUITests/SceneUITests.swift 帶的）：
//   -uitest-scene <名字>              寫一份存檔，名字看 state(_:)
//   -uitest-dest bridge|key|endpoint  假裝接了 AI，送去的地方全是假的
//   -uitest-ai ok|fail|slow           假的 AI 怎麼回。沒帶當成 fail。有帶 -uitest-dest 就一定攔下來，不會真的打網路
//                                     swap、day、rain、nearby 是換一站、重排一天、下雨、附近各回一份能用的，後面加 -none 是一個都沒有
//                                     （UITestScenes+AskOnce.swift、UITestScenes+SwapAsk.swift）
//   -uitest-agreed                    那個地方當成同意過了
//   -uitest-offline                   假裝沒網路（在 IO/Network.swift）
//   -uitest-pass <名字>               付費頁停在那個狀態，買和補綁都是假的（AppStore+Pass.swift 的 passFake）
//   -uitest-notice-long               提示條停 30 秒，平常是 8 秒（AppStore.swift 的 noticeStay）。測試底座的 launch 預設會帶
//   -uitest-notice-keep               提示條停 120 秒，蓋過上面那個。收起來之後要先查完畫面才按「復原」的測試帶
//   -uitest-no-cards                  開一趟第三步走膠囊那一版（Screens/CardPickStep.swift 的 startCardsOn）。沒帶就跟正式版一樣是選牌
//   -uitest-travel                    第一趟之前的旅行牌照正式版自動跳出來。沒帶就不跳（Components/TravelDoor.swift 的 TravelGate）
//   -uitest-dark                      指定深色（RadishApp.swift 的 forcedScheme）。測試切系統深淺在 CI 上沒有作用
//   -uitest-hour <0 到 23>            把「現在幾點」固定在這個小時（RadishCore/Now.swift 的 PINNED_HOUR）。
//                                     有帶 -uitest-scene 而沒帶這個，一律固定早上 9 點：下一站照現在幾點挑，不固定的話下午、晚上跑出來的畫面會不一樣。
//                                     沒帶場景也可以單獨帶（例：FlowUITests 從空白排一趟，要固定幾點就帶這個）
// 日期多半從今天往前往後推，行程用 generate 排，所以資料包或規則改了這裡會跟著變。
// 開不開跟星期幾有關的場景用固定日期（fixedDay），旅途中的用 debugDay 指定今天是第幾天。
#if DEBUG
    import Foundation

    enum UITestScenes {
        static var dark: Bool {
            return ProcessInfo.processInfo.arguments.contains("-uitest-dark")
        }

        /// 假裝這支手機在後端的代號（IO/AIServer.swift 的 account）。測試時不碰鑰匙圈。沒帶 -uitest-dest 是 nil
        static var aiAccount: String?

        /// RadishApp.init 叫，要在 AppStore 建起來之前：存檔、送去哪裡都先放好
        static func prepare(_ args: [String]) {
            pinHour(args)
            if let dest = value("-uitest-dest", args) {
                setDest(dest)
                UITestAIProtocol.mode = value("-uitest-ai", args) ?? "fail"
                // 有帶的話，攔下來的請求一律當成排整趟來回（UITestScenes+Whole.swift）
                UITestAIProtocol.plan = value("-uitest-plan", args)
                _ = URLProtocol.registerClass(UITestAIProtocol.self)
            }
            guard let name = value("-uitest-scene", args), var out = state(name) else { return }
            out.guideSeen = true
            if args.contains("-uitest-agreed"), let dest = aiDestNow() {
                agreeAI(&out, dest)
            }
            write(out)
        }

        /// 場景裡的「現在幾點」。-uitest-hour 有帶、而且是 0 到 23 就用它；沒帶但有場景，固定早上 9 點；都沒有照手機的時間
        private static func pinHour(_ args: [String]) {
            if let text = value("-uitest-hour", args), let hour = Int(text), hour >= 0 && hour <= 23 {
                PINNED_HOUR = hour
                return
            }
            if value("-uitest-scene", args) != nil {
                PINNED_HOUR = 9
            }
        }

        /// 參數後面那個字。沒有就是 nil
        private static func value(_ key: String, _ args: [String]) -> String? {
            guard let i = args.firstIndex(of: key), i + 1 < args.count else { return nil }
            return args[i + 1]
        }

        /// 三種都是假的：本機沒有人聽的埠、不是金鑰的字、不會存在的網域
        private static func setDest(_ kind: String) {
            BRIDGE_URL = ""
            CLAUDE_KEY = ""
            AI_ENDPOINT = ""
            // 模擬器沒有 App Attest：假的後端照普通的送，不簽章
            AI_SERVER_OK = true
            AI_SERVER_SEND = nil
            aiAccount = "00000000-0000-4000-8000-000000000001"
            switch kind {
            case "bridge":
                BRIDGE_URL = "http://127.0.0.1:9/ask?t=uitest"
            case "key":
                CLAUDE_KEY = "uitest-fake-not-a-key"
            case "endpoint":
                AI_ENDPOINT = "https://ai.example.invalid/ask"
            default:
                break
            }
        }

        private static func write(_ s: AppState) {
            let url: URL = AppStore.defaultURL()
            do {
                let dir: URL = url.deletingLastPathComponent()
                try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
                let data: Data = try JSONEncoder().encode(s)
                try data.write(to: url, options: .atomic)
            } catch {
                NSLog("%@", "[uitest-scene] 場景寫不進去：\(error)")
            }
        }

        /* ---------- 場景 ---------- */
        // 沒寫 private 的，UITestScenes+….swift 也會用

        private static func state(_ name: String) -> AppState? {
            switch name {
            case "start": return start()
            case "plan": return plan()
            case "trip": return onTrip()
            case "done": return done()
            case "trips": return manyTrips()
            case "quota": return quota()
            case "route": return route()
            case "pool": return poolTrip()
            case "closed": return palace(shut: true)
            case "checked": return palace(shut: false)
            case "book": return bookTrip()
            // 同一趟，當成旅途中第 1 天：行李箱那一頁的出發前的事收成一行（改版研究 5-7）
            case "book-trip": return onDay(bookTrip(), 1)
            // 行李箱（2026-12-20）：要先訂的都標訂好、其他還沒做；全部做完
            case "book-booked": return checked(bookTrip(), all: false)
            case "book-ready": return checked(bookTrip(), all: true)
            // 全部做完，但三天後出發、有一站沒有核對資料：上面有再查一次，不寫可以出發了
            case "book-recheck": return checked(noBookTrip(from: 3), all: true)
            // 出發前任務線（2026-12-21）：明天出發、什麼都還沒打勾；同一趟全部辦好了，抵達那天、第 2 天、最後一天、回來後
            case "prep-eve": return eveTrip()
            // 入境卡官網停用剛結束那幾天到（公告到 2027/1/6，到 1/9 為止算剛恢復）。固定日期，過了就沒有這種畫面
            case "card-retry": return cardRetryTrip()
            case "ready-arrive": return onDay(checked(bookTrip(), all: true), 1)
            case "ready-next": return onDay(checked(bookTrip(), all: true), 2)
            case "ready-last": return onDay(checked(bookTrip(), all: true), 5)
            case "ready-done": return onDay(checked(bookTrip(), all: true), 6)
            case "late": return lateTrip()
            case "late-next": return onDay(lateTrip(), 2)
            // 2028 年才到：K-ETA 免申請公告的期限（2027/12/31）過了，行李箱那一頁最上面要有「再查一次」那一條
            case "keta-late": return ketaLateTrip()
            case "part": return partTrip()
            case "part-next": return onDay(partTrip(), 2)
            case "nearby-shut": return nearbyShut()
            case "nearby-road": return nearbyRoad()
            case "nobook": return noBookTrip()
            // 手感修正（2026-12-20）：今天第一站去過了，今日的小路三種樣子都有
            case "path": return pathTrip()
            // 第 2 天三個主要景點，排太滿
            case "full": return fullTrip()
            // 首爾去過三趟，世界地圖上是最大顆的蘿蔔
            case "world": return worldTrips()
            default: return more(name)
            }
        }

        /// 上面沒有的，依序問各包自己的檔（UITestScenes+….swift）。名字不要跟上面的重複，上面的先算
        private static func more(_ name: String) -> AppState? {
            let packs: [(String) -> AppState?] = [
                sceneBackup, sceneShare, sceneLink, sceneLock, scenePack, scenePaste, sceneHints, sceneCity,
                sceneStart, sceneToday, sceneStop, sceneTry, sceneTrip,
                sceneMenu, sceneCards, sceneWhole, scenePass,
            ]
            for make in packs {
                if let out = make(name) { return out }
            }
            return nil
        }

        /// 還沒有這趟，平常的我設過了（開一趟的表單不用答四題）
        static func start() -> AppState {
            var d: AppState = AppState()
            d.settings = usual()
            return d
        }

        /// 剛排好、十天後出發。還沒看過剛排好那張卡
        static func plan() -> AppState {
            var d: AppState = start()
            d.trip = makeTrip(10, 5, d.settings)
            return d
        }

        /// 旅途中第 2 天，第 1 天去過了。下一站是有韓文名的吃的站，設了過敏
        static func onTrip() -> AppState {
            var d: AppState = start()
            let names: [String] = ALLERGENS.prefix(2).map { (a: Allergen) -> String in a.n }
            d.settings.allergy = names
            var trip: Trip = makeTrip(-1, 8, d.settings)
            pull(&trip, [1])
            putFirst(&trip, "p9", 2)
            d.trip = trip
            return d
        }

        /// 旅途中，順路清單有三個地方
        private static func poolTrip() -> AppState {
            var d: AppState = onTrip()
            _ = addToPool(&d, "望遠市場")
            _ = addToPool(&d, "弘大那間二手書店")
            _ = addToPool(&d, "漢江公園吃泡麵")
            return d
        }

        /// 旅途中第 2 天，今天第一站已經去過：小路上有去過的、下一站、還沒到的
        private static func pathTrip() -> AppState {
            var d: AppState = onTrip()
            guard var trip = d.trip else { return d }
            let first: Int? = trip.slots.firstIndex { (x: Slot) -> Bool in x.day == 2 && !x.items.isEmpty }
            if let si = first { trip.slots[si].items[0].status = .pulled }
            // 排法改了也至少還有兩站沒去
            put(&trip, "p28", 2, .pm)
            put(&trip, "p10", 2, .eve)
            d.trip = trip
            return d
        }

        /// 去過的三趟都在首爾，加上現在排好、還沒出發的一趟
        private static func worldTrips() -> AppState {
            var d: AppState = start()
            for (i, ago) in [-400, -200, -40].enumerated() {
                var old: Trip = makeTrip(ago, 4, d.settings)
                pull(&old, [1, 2])
                d.trip = old
                _ = archiveTrip(&d)
                if !d.baskets.isEmpty { d.baskets[0].id = "uitest-\(i)" }
            }
            d.trip = makeTrip(10, 5, d.settings)
            return d
        }

        /// 回來三天了，去過前三天的站
        private static func done() -> AppState {
            var d: AppState = start()
            var trip: Trip = makeTrip(-8, 5, d.settings)
            pull(&trip, [1, 2, 3])
            d.trip = trip
            return d
        }

        /// 去過的一趟（有花費、有沒去的站、有順路清單）、收起來的一趟、放一邊的一趟、現在這趟（講過一句）
        private static func manyTrips() -> AppState {
            var d: AppState = start()
            var old: Trip = makeTrip(-40, 5, d.settings)
            pull(&old, [1, 2, 3])
            _ = addSpend(&old, 12000, "廣藏市場", 2)
            _ = addSpend(&old, 38000, "烤肉", 3)
            old.rate = 23
            old.flight = 9800
            d.trip = old
            _ = addToPool(&d, "望遠市場")
            _ = archiveTrip(&d)
            for i in d.baskets.indices {
                d.baskets[i].id = "uitest"
            }
            var closed: Trip = makeTrip(60, 4, d.settings)
            closed.name = "不去了的那趟"
            d.trip = closed
            _ = archiveTrip(&d)
            var other: Trip = makeTrip(30, 6, d.settings)
            other.name = "跟媽媽的首爾"
            d.trip = other
            shelveCurrent(&d)
            d.trip = makeTrip(10, 5, d.settings)
            let ask: String = "有哪些要先訂"
            if let answer = phoneAnswer(ask, d, 1, nil, nil) {
                d.chat.append(ChatMsg(r: .me, t: ask, day: 1))
                d.chat.append(ChatMsg(r: .ai, t: answer, day: 1, local: true, at: Date().timeIntervalSince1970))
            }
            return d
        }

        /// 這趟的 AI 句數用完了（要配 -uitest-dest endpoint，只有走後端的算句數）
        private static func quota() -> AppState {
            var d: AppState = plan()
            // 句數是後端算的：先補上這趟的代號，再把「後端說這趟沒有句數了」寫進 PassStore 會讀的那一格
            syncAIUsed(&d)
            if let id = d.trip?.id {
                var book: PassBook = PassBook()
                book.account = aiAccount ?? ""
                passEmpty(&book, id, at: Date().timeIntervalSince1970)
                PassDisk.saveBook(book)
            }
            return d
        }

        /// 第 2 天故意繞路：遠、住的地方旁邊、又跑回遠的。手機算得出改法
        private static func route() -> AppState {
            var d: AppState = start()
            var trip: Trip = makeTrip(10, 5, d.settings)
            for i in trip.slots.indices where trip.slots[i].day == 2 {
                trip.slots[i].items = []
            }
            put(&trip, "p28", 2, .am)
            put(&trip, "p10", 2, .pm)
            put(&trip, "p29", 2, .eve)
            d.trip = trip
            return d
        }

        /// 第 2 天第一站是景福宮、下午是昌德宮與後苑。shut 是景福宮那天休館（固定的週二），不然是有開的日子
        static func palace(shut: Bool) -> AppState {
            var d: AppState = start()
            let from: String = shut ? fixedDay("2027-04-12") : addDays(todayISO(), palaceFrom())
            var trip: Trip = tripOn(from, 5, d.settings)
            clear(&trip, [2])
            put(&trip, "p0", 2, .am)
            put(&trip, "p6", 2, .pm)
            d.trip = trip
            return d
        }

        /// 第 2 天排了三個主要景點：景福宮、昌德宮與後苑、國立現代美術館
        private static func fullTrip() -> AppState {
            var d: AppState = palace(shut: false)
            guard var trip = d.trip else { return d }
            put(&trip, "p1", 2, .pm)
            d.trip = trip
            return d
        }

        /// 要先訂的站好幾種：有開賣時間、有取消期限、只知道怎麼訂、開賣過了
        private static func bookTrip() -> AppState {
            var d: AppState = palace(shut: false)
            guard var trip = d.trip else { return d }
            put(&trip, "p14a", 2, .eve)
            put(&trip, "p33c", 3, .eve)
            put(&trip, "p20a", 4, .am)
            put(&trip, "p16b", 4, .eve)
            d.trip = trip
            return d
        }

        /// 要先訂的都標訂好了。all 連要辦的事、行李也都打勾
        private static func checked(_ state: AppState, all: Bool) -> AppState {
            var d: AppState = state
            guard let trip = d.trip else { return d }
            for x in allItems(trip) where needsBook(x.it) {
                d.checks[bookKey(x.it.id)] = true
            }
            if all {
                for r in CHECKLIST {
                    d.checks[r.id] = true
                }
            }
            return d
        }

        /// 明天出發，什麼都還沒打勾
        private static func eveTrip() -> AppState {
            var d: AppState = start()
            d.trip = makeTrip(1, 5, d.settings)
            return d
        }

        /// 2027-01-09 到：入境卡官網公告恢復的第三天
        private static func cardRetryTrip() -> AppState {
            var d: AppState = start()
            d.trip = tripOn("2027-01-09", 5, d.settings)
            return d
        }

        /// 2027 年才到，K-ETA 公告的期限過了。第 2 天有 N 首爾塔（那陣子展望台不開）
        private static func lateTrip() -> AppState {
            var d: AppState = start()
            let wait: Int = max(10, diffDays(todayISO(), "2027-01-10"))
            var trip: Trip = makeTrip(wait, 5, d.settings)
            putFirst(&trip, "p11", 2)
            d.trip = trip
            return d
        }

        /// 2028-01-10 才到：過了 K-ETA 免申請公告的期限（2026-12-16 查到延到 2027/12/31）。整合時加的，站照排出來的不動
        private static func ketaLateTrip() -> AppState {
            var d: AppState = start()
            let wait: Int = max(10, diffDays(todayISO(), "2028-01-10"))
            d.trip = makeTrip(wait, 5, d.settings)
            return d
        }

        /// 第 2 天（固定的週三）上午是古都食，平日 16:00 才開，那個時段不開
        private static func partTrip() -> AppState {
            var d: AppState = start()
            var trip: Trip = tripOn(fixedDay("2027-04-13"), 5, d.settings)
            clear(&trip, [2])
            put(&trip, "p30c", 2, .am)
            put(&trip, "p29", 2, .pm)
            d.trip = trip
            return d
        }

        /// 旅途中第 1 天（固定的週四）下午到，只有晚上能排，人在土俗村：最近的兩間韓服店晚上都不開，附近那張不能按。
        /// 只剩晚上，跟測試跑的時候是幾點無關
        private static func nearbyShut() -> AppState {
            var d: AppState = start()
            var trip: Trip = tripOn(fixedDay("2027-04-15"), 3, d.settings, .pm)
            clear(&trip, [1, 2, 3])
            put(&trip, "p4a", 1, .eve)
            d.trip = trip
            return onDay(d, 1)
        }

        /// 旅途中第 1 天，晚上才到：整天都在路上，附近那張都不能按
        private static func nearbyRoad() -> AppState {
            var d: AppState = start()
            d.trip = tripOn(fixedDay("2027-04-15"), 3, d.settings, .eve)
            return onDay(d, 1)
        }

        /// 第 2 天有一站要先訂、但沒有核對資料。資料包裡沒有這種站，拿一家餐廳改掉代號和名字
        private static func noBookTrip(from: Int = 10) -> AppState {
            var d: AppState = start()
            var trip: Trip = makeTrip(from, 5, d.settings)
            clear(&trip, [2])
            let hit: Place? = PLACES.first { (p: Place) -> Bool in p.id == "p33c" }
            if var place = hit, let si = slotAt(trip, 2, .pm) {
                place.id = "uitest-nobook"
                place.n = "測試用的餐廳"
                place.b = true
                place.tip = nil
                trip.slots[si].items.append(planToStop(place, "測試用：要先訂，還沒核對"))
                trip.slots[si].rest = false
            }
            d.trip = trip
            return d
        }

        /// 景福宮和昌德宮都有開的第 2 天，要幾天後出發。
        /// 國立現代美術館那天也要開：下雨換室內會把景福宮換成它（day-adjust），它休館那天換幾站會不一樣
        private static func palaceFrom() -> Int {
            for n in 10..<70 {
                let iso: String = addDays(todayISO(), n + 1)
                if closedWhy("p0", iso) == nil && closedWhy("p6", iso) == nil && closedWhy("p1", iso) == nil {
                    return n
                }
            }
            return 10
        }

        /// 固定日期。快到了（不到十天）就整個往後 52 週，星期幾不變
        static func fixedDay(_ iso: String) -> String {
            var on: String = iso
            while diffDays(todayISO(), on) < 10 {
                on = addDays(on, 364)
            }
            return on
        }

        /// 當成旅途中的第 day 天，不管真的今天是哪天
        static func onDay(_ state: AppState, _ day: Int) -> AppState {
            var d: AppState = state
            d.debugDay = day
            return d
        }

        /* ---------- 組場景用的 ---------- */

        private static func usual() -> Settings {
            var st: Settings = defaultSettings()
            st.play = [.eat: 1, .cafe: 1]
            st.tuned = true
            return st
        }

        /// from 是從今天起幾天後出發，負的是幾天前
        static func makeTrip(_ from: Int, _ days: Int, _ st: Settings) -> Trip {
            return tripOn(addDays(todayISO(), from), days, st)
        }

        /// 指定哪天出發
        static func tripOn(_ start: String, _ days: Int, _ st: Settings, _ arrive: Part = .am) -> Trip {
            let draft: TripDraft = TripDraft(
                city: "seoul", base: .C, start: start, days: days, arrive: arrive, leave: .pm, people: 2)
            var trip: Trip = generate(draft, st)
            trip.planTweaks = []
            return trip
        }

        /// 這幾天的站都拿掉
        static func clear(_ trip: inout Trip, _ days: [Int]) {
            for i in trip.slots.indices where days.contains(trip.slots[i].day) {
                trip.slots[i].items = []
            }
        }

        /// 這幾天的站都當成去過了，每天第一站寫一句
        static func pull(_ trip: inout Trip, _ days: [Int]) {
            var said: Set<Int> = []
            for i in trip.slots.indices {
                let day: Int = trip.slots[i].day
                if !days.contains(day) { continue }
                for j in trip.slots[i].items.indices {
                    trip.slots[i].items[j].status = .pulled
                    if !said.contains(day) {
                        said.insert(day)
                        trip.slots[i].items[j].say = "排了十分鐘，值得"
                    }
                }
            }
        }

        /// 資料包裡的一站變成行程裡的站。先從這趟別的時段拿掉，免得同一站出現兩次
        private static func takeStop(_ trip: inout Trip, _ id: String) -> Stop? {
            let hit: Place? = PLACES.first { (p: Place) -> Bool in p.id == id }
            guard let place = hit else { return nil }
            for i in trip.slots.indices {
                trip.slots[i].items.removeAll { (it: Stop) -> Bool in it.id == id }
            }
            return planToStop(place, place.s == .L ? "這一帶的主要景點" : "這一帶的小地方")
        }

        /// 放進那一天的那個時段
        static func put(_ trip: inout Trip, _ id: String, _ day: Int, _ part: Part) {
            guard let si = slotAt(trip, day, part), let it = takeStop(&trip, id) else { return }
            trip.slots[si].items.append(it)
            trip.slots[si].rest = false
        }

        /// 放在那一天的第一站
        static func putFirst(_ trip: inout Trip, _ id: String, _ day: Int) {
            let found: Int? = trip.slots.firstIndex { (s: Slot) -> Bool in s.day == day && s.off != true }
            guard let si = found, let it = takeStop(&trip, id) else { return }
            trip.slots[si].items.insert(it, at: 0)
            trip.slots[si].rest = false
        }
    }

    /// 攔下要送給 AI 的請求，照 -uitest-ai 回假的。只攔 -uitest-dest 那三個地方，別的網路（地圖）不動
    final class UITestAIProtocol: URLProtocol {
        static var mode: String = "fail"
        /// 排整趟怎麼回：ok、bad、empty、slow，走後端的另外有 quota（沒有次數了）。nil 是沒帶 -uitest-plan，照上面的 mode 回聊天那一種
        static var plan: String?
        private static let hosts: [String] = ["127.0.0.1", "api.anthropic.com", "ai.example.invalid"]

        override class func canInit(with request: URLRequest) -> Bool {
            guard let host = request.url?.host else { return false }
            return hosts.contains(host)
        }

        override class func canonicalRequest(for request: URLRequest) -> URLRequest {
            return request
        }

        override func startLoading() {
            // 通行證那兩條路（/v1/pass/…）不是排整趟，照下面的回
            if let plan = UITestAIProtocol.plan, request.url?.path.hasPrefix("/v1/pass/") != true {
                startPlan(plan)
                return
            }
            // 換一站、重排一天、下雨、附近（UITestScenes+AskOnce.swift）
            if UITestAIProtocol.isAskOnce(UITestAIProtocol.mode), request.url?.path.hasPrefix("/v1/pass/") != true {
                startAskOnce(UITestAIProtocol.mode)
                return
            }
            // slow：一直不回，畫面停在「想一下…」
            if UITestAIProtocol.mode == "slow" { return }
            let ok: Bool = UITestAIProtocol.mode == "ok"
            let status: Int = ok ? 200 : 500
            guard let url = request.url,
                let response = HTTPURLResponse(
                    url: url, statusCode: status, httpVersion: "HTTP/1.1",
                    headerFields: ["Content-Type": "application/json"])
            else {
                client?.urlProtocol(self, didFailWithError: URLError(.badURL))
                return
            }
            let body: Data = ok ? UITestAIProtocol.reply(url) : Data("{}".utf8)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: body)
            client?.urlProtocolDidFinishLoading(self)
        }

        override func stopLoading() {}

        /// 排整趟的假回話。slow 一直不回（停在等待畫面）；bad 回一段不是 JSON 的字；empty 回一站都沒有的；其他回排好的那一份。
        /// 包法照 Chat.swift 的 wholeTextFromClaude、wholeTextFromServer
        private func startPlan(_ how: String) {
            if how == "slow" { return }
            // 走後端的（-uitest-dest endpoint）排整趟送 /v1/plan：照後端真的回的樣子包
            if request.url?.path == "/v1/plan" {
                startServerPlan(how)
                return
            }
            guard let url = request.url,
                let response = HTTPURLResponse(
                    url: url, statusCode: 200, httpVersion: "HTTP/1.1",
                    headerFields: ["Content-Type": "application/json"])
            else {
                client?.urlProtocol(self, didFailWithError: URLError(.badURL))
                return
            }
            var text: String = UITestScenes.wholeReply
            if how == "bad" { text = "抱歉，這次排不出來。" }
            if how == "empty" { text = UITestScenes.wholeEmptyReply }
            var body: Data = UITestAIProtocol.json(["text": text])
            if url.host == "api.anthropic.com" {
                let block: [String: Any] = ["type": "text", "text": text]
                let content: [[String: Any]] = [block]
                body = UITestAIProtocol.json(["stop_reason": "end_turn", "content": content])
            }
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: body)
            client?.urlProtocolDidFinishLoading(self)
        }

        /// 假後端的 /v1/plan（RadishCore/Server.swift 的 serverPlanOut、serverPlanQuota 讀的樣子）。
        /// quota 回 402 plan_quota（免費那次用過了，付費頁的測試用）；bad 回 502 bad_output；empty 回一站都沒有的；其他回排好的那一份。
        /// 排好的不帶 plan_left、redo_left：手機當成後端沒講次數，同一趟接著重排不會被擋
        private func startServerPlan(_ how: String) {
            var status: Int = 200
            var obj: [String: Any] = ["ok": true]
            if how == "quota" {
                status = 402
                obj = [
                    "ok": false, "error": "plan_quota", "reason": "free_used", "plan_left": 0, "redo_left": 0,
                    "message": "免費的排整趟用過了。",
                ]
            } else if how == "bad" {
                status = 502
                obj = ["ok": false, "error": "bad_output", "message": "AI 這次沒回好，再送一次試試。"]
            } else {
                let text: String = how == "empty" ? UITestScenes.wholeEmptyReply : UITestScenes.wholeReply
                let parsed: Any? = try? JSONSerialization.jsonObject(with: Data(text.utf8), options: [])
                let empty: [String: Any] = [:]
                obj["plan"] = parsed ?? empty
            }
            guard let url = request.url,
                let response = HTTPURLResponse(
                    url: url, statusCode: status, httpVersion: "HTTP/1.1",
                    headerFields: ["Content-Type": "application/json"])
            else {
                client?.urlProtocol(self, didFailWithError: URLError(.badURL))
                return
            }
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: UITestAIProtocol.json(obj))
            client?.urlProtocolDidFinishLoading(self)
        }

        /// 第 2 天上午下午對調，晚上多一個 AI 自己提的地方。格式照 Chat.swift 的 brainFromServer、brainFromClaude
        private static func reply(_ url: URL) -> Data {
            if url.path.hasSuffix("/ping") {
                return json(["name": "測試用的電腦"])
            }
            // 綁通行證、查這趟的狀態：當成綁好了，這趟有一張、還能問 AI_PASS_SAYS 句（PassUITests 真的買那一條）
            // 付款前問的那一次（status）還沒買，回 0 句 0 張
            if url.path == "/v1/pass/status" {
                return json(["ok": true, "left": 0, "trial_left": 0, "passes": 0])
            }
            if url.path.hasPrefix("/v1/pass/") {
                return json(["ok": true, "left": AI_PASS_SAYS, "trial_left": 0, "passes": 1])
            }
            let place: [String: Any] = [
                "n": "首爾路 7017", "kr": "서울로 7017", "c": "nature", "s": "S", "tip": "去之前查一下開放時間",
                "lat": 37.5567, "lng": 126.9707,
            ]
            let swap: [String: Any] = ["op": "swapParts", "day": 2, "a": "am", "b": "pm"]
            let add: [String: Any] = ["op": "add", "day": 2, "part": "eve", "place": place]
            let ops: [[String: Any]] = [swap, add]
            let brain: [String: Any] = [
                "reply": "第 2 天上午和下午對調了，晚上多排一個散步的地方。開放時間去之前查一下。",
                "ops": ops,
            ]
            if url.host == "api.anthropic.com" {
                let text: String = String(data: json(brain), encoding: .utf8) ?? "{}"
                let block: [String: Any] = ["type": "text", "text": text]
                let content: [[String: Any]] = [block]
                return json(["stop_reason": "end_turn", "content": content])
            }
            return json(brain)
        }

        private static func json(_ obj: [String: Any]) -> Data {
            let data: Data? = try? JSONSerialization.data(withJSONObject: obj, options: [])
            return data ?? Data("{}".utf8)
        }
    }
#endif
