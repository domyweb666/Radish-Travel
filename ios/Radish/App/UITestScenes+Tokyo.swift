// UI 測試的主場景：東京固定行程（2026-12-26）。名字對不上回 nil，UITestScenes.swift 會再問下一個檔。
// 畫面測試平常看的是這幾個；首爾靠資料包才有的（休館、訂票頁、末班車、手機發牌…）在 seoul- 開頭的場景。
//   plan        十天後出發的五天，照下面 TOKYO_FIVE 那張表。沒填住哪
//   lock、route 就是 plan：第 2 天上午淺草寺、下午澀谷、晚上上野，故意來回跑，手機算得出改法
//   trip        旅途中第 2 天的八天，照 TOKYO_EIGHT 那張表。第 1 天去過了，設了過敏，住的地方查到位置
//   path        同 trip，今天第一站（築地）去過了
//   trip-body   同 trip，自己坐輪椅、這趟有人懷孕，沒有過敏
//   pool        同 trip，順路清單有三個地方
//   done        回來三天了的五天，去過前三天；pool-done 多了順路清單
//   trips       去過的一趟東京（代號 uitest）、收起來的一趟東京、放一邊的「跟媽媽的首爾」、現在這趟 plan
//   world       去過三趟東京，加上 plan
//   full        plan 的第 2 天換成三個主要景點
//   day-adjust  plan 的第 2 天換成淺草寺（主要景點）、上野公園、新宿黃金街
//   day-booked  plan 的第 2 天換成澀谷天空（標訂好了）、淺草寺，兩站都是主要景點
//   try-solo    旅途中第 2 天、一個人去的八天，第 1 天去過了。別的場景都是兩個人
//   paste-tokyo plan 拿掉淺草寺，第 2 天只剩晚上的上野公園
// 全部是測試用的假資料：地名、當地名是真的，座標 2026-12-26 在 OpenStreetMap 查過（取到小數四位）；
// 店名（烤雞肉串、咖啡店、逛街）是編的，位置放在那一帶。怎麼去、幾分鐘、哪天去也都是編的，不能拿去當內容。
// 站標成 AI 加的，不是自己加的：自己加的不算主要景點、沒有建議停留，請 AI 換站時也不會動。
// 代號固定，用 tk- 開頭：m 開頭是自己加的、ai 開頭是當場請 AI 加的、p 加數字會查到首爾的核對資料，都不要用。
#if DEBUG
    import Foundation

    private struct TokyoPlace {
        let id: String
        let n: String
        let kr: String
        let c: Cat
        let s: StopSize
        let lat: Double
        let lng: Double
    }

    private struct TokyoSpot {
        let day: Int
        let part: Part
        let id: String
    }

    private let TOKYO_PLACES: [TokyoPlace] = [
        TokyoPlace(id: "tk-ginza", n: "銀座逛街", kr: "銀座", c: .shop, s: .S, lat: 35.6712, lng: 139.7662),
        TokyoPlace(id: "tk-yurakucho", n: "有樂町烤雞肉串", kr: "有楽町", c: .eat, s: .S, lat: 35.6750, lng: 139.7630),
        TokyoPlace(id: "tk-asakusa", n: "淺草寺", kr: "浅草寺", c: .sight, s: .L, lat: 35.7134, lng: 139.7955),
        TokyoPlace(id: "tk-shibuya", n: "澀谷逛街", kr: "渋谷", c: .shop, s: .S, lat: 35.6601, lng: 139.6995),
        TokyoPlace(id: "tk-ueno", n: "上野公園", kr: "上野恩賜公園", c: .nature, s: .S, lat: 35.7140, lng: 139.7739),
        TokyoPlace(id: "tk-meiji", n: "明治神宮", kr: "明治神宮", c: .sight, s: .L, lat: 35.6748, lng: 139.6996),
        TokyoPlace(id: "tk-harajuku", n: "原宿竹下通", kr: "竹下通り", c: .shop, s: .S, lat: 35.6712, lng: 139.7050),
        TokyoPlace(id: "tk-cafe", n: "表參道咖啡店", kr: "表参道", c: .cafe, s: .S, lat: 35.6673, lng: 139.7079),
        TokyoPlace(id: "tk-golden", n: "新宿黃金街", kr: "新宿ゴールデン街", c: .night, s: .S, lat: 35.6940, lng: 139.7047),
        TokyoPlace(id: "tk-toyosu", n: "豐洲市場", kr: "豊洲市場", c: .eat, s: .S, lat: 35.6441, lng: 139.7813),
        TokyoPlace(id: "tk-art", n: "國立新美術館", kr: "国立新美術館", c: .art, s: .L, lat: 35.6653, lng: 139.7264),
        TokyoPlace(id: "tk-station", n: "東京車站買伴手禮", kr: "東京駅", c: .shop, s: .S, lat: 35.6811, lng: 139.7650),
        TokyoPlace(id: "tk-tsukiji", n: "築地場外市場", kr: "築地場外市場", c: .eat, s: .S, lat: 35.6654, lng: 139.7705),
        TokyoPlace(id: "tk-skytree", n: "晴空塔", kr: "東京スカイツリー", c: .sight, s: .L, lat: 35.7101, lng: 139.8107),
        TokyoPlace(id: "tk-kichijoji", n: "吉祥寺", kr: "吉祥寺", c: .shop, s: .S, lat: 35.7021, lng: 139.5798),
        TokyoPlace(id: "tk-daikan", n: "代官山", kr: "代官山", c: .shop, s: .S, lat: 35.6481, lng: 139.7032),
        TokyoPlace(id: "tk-sky", n: "澀谷天空", kr: "渋谷スカイ", c: .sight, s: .L, lat: 35.6583, lng: 139.7023),
    ]

    /// 五天那一趟。第 1 天上午、第 5 天下午起在路上。同一個時段兩站的在第 3 天下午
    private let TOKYO_FIVE: [TokyoSpot] = [
        TokyoSpot(day: 1, part: .pm, id: "tk-ginza"),
        TokyoSpot(day: 1, part: .eve, id: "tk-yurakucho"),
        TokyoSpot(day: 2, part: .am, id: "tk-asakusa"),
        TokyoSpot(day: 2, part: .pm, id: "tk-shibuya"),
        TokyoSpot(day: 2, part: .eve, id: "tk-ueno"),
        TokyoSpot(day: 3, part: .am, id: "tk-meiji"),
        TokyoSpot(day: 3, part: .pm, id: "tk-harajuku"),
        TokyoSpot(day: 3, part: .pm, id: "tk-cafe"),
        TokyoSpot(day: 3, part: .eve, id: "tk-golden"),
        TokyoSpot(day: 4, part: .am, id: "tk-toyosu"),
        TokyoSpot(day: 4, part: .pm, id: "tk-art"),
        TokyoSpot(day: 5, part: .am, id: "tk-station"),
    ]

    /// 八天那一趟。後面的天每天上午一站，不要空著
    private let TOKYO_EIGHT: [TokyoSpot] = [
        TokyoSpot(day: 1, part: .pm, id: "tk-ginza"),
        TokyoSpot(day: 1, part: .eve, id: "tk-yurakucho"),
        TokyoSpot(day: 2, part: .am, id: "tk-tsukiji"),
        TokyoSpot(day: 2, part: .pm, id: "tk-shibuya"),
        TokyoSpot(day: 2, part: .eve, id: "tk-ueno"),
        TokyoSpot(day: 3, part: .am, id: "tk-meiji"),
        TokyoSpot(day: 3, part: .pm, id: "tk-harajuku"),
        TokyoSpot(day: 3, part: .pm, id: "tk-cafe"),
        TokyoSpot(day: 3, part: .eve, id: "tk-golden"),
        TokyoSpot(day: 4, part: .am, id: "tk-toyosu"),
        TokyoSpot(day: 4, part: .pm, id: "tk-art"),
        TokyoSpot(day: 5, part: .am, id: "tk-skytree"),
        TokyoSpot(day: 6, part: .am, id: "tk-kichijoji"),
        TokyoSpot(day: 7, part: .am, id: "tk-daikan"),
        TokyoSpot(day: 8, part: .am, id: "tk-station"),
    ]

    extension UITestScenes {
        static func sceneTokyo(_ name: String) -> AppState? {
            switch name {
            case "plan", "lock", "route": return tokyoPlan()
            case "trip": return tokyoOnTrip()
            case "trip-body": return tokyoBody()
            case "path": return tokyoPath()
            case "pool": return withTokyoPool(tokyoOnTrip())
            case "done": return tokyoDone()
            case "pool-done": return withTokyoPool(tokyoDone())
            case "trips": return tokyoManyTrips()
            case "world": return tokyoWorld()
            case "stickers": return tokyoStickers()
            case "full":
                return tokyoDayTwo([
                    TokyoSpot(day: 2, part: .am, id: "tk-asakusa"),
                    TokyoSpot(day: 2, part: .pm, id: "tk-sky"),
                    TokyoSpot(day: 2, part: .pm, id: "tk-art"),
                ])
            case "day-adjust":
                return tokyoDayTwo([
                    TokyoSpot(day: 2, part: .am, id: "tk-asakusa"),
                    TokyoSpot(day: 2, part: .pm, id: "tk-ueno"),
                    TokyoSpot(day: 2, part: .eve, id: "tk-golden"),
                ])
            case "day-booked": return tokyoBooked()
            case "try-solo": return tokyoSolo()
            case "paste-tokyo": return tokyoPaste()
            default: return nil
            }
        }

        /* ---------- 組行程 ---------- */

        static func tokyoCity() -> CityInfo {
            let found: CityInfo? = newCity(
                "東京", cc: "JP", country: "日本", lat: 35.6812, lng: 139.7671, zone: "Asia/Tokyo")
            guard let city = found else { fatalError("[uitest-scene] 東京建不起來") }
            return city
        }

        /// 上面那張表裡的一站。代號打錯直接停掉
        static func tokyoStop(_ id: String) -> Stop {
            let hit: TokyoPlace? = TOKYO_PLACES.first { (p: TokyoPlace) -> Bool in p.id == id }
            guard let p = hit else { fatalError("[uitest-scene] 東京的表上沒有這一站：\(id)") }
            var it: Stop = Stop(
                id: p.id, n: p.n, kr: p.kr, a: nil, s: p.s, c: p.c, lat: p.lat, lng: p.lng,
                status: .kept, swaps: 0, why: WHOLE_AI_WHY, ai: true)
            // AI 寫的「從上一站怎麼來」：前一站是淺草寺才顯示，換了就退回手機估的
            if id == "tk-shibuya" {
                it.go = "地鐵約 35 分鐘（估）"
                it.goFrom = "tk-asakusa"
            }
            return it
        }

        /// 放進那一天的那個時段，先從這趟別的時段拿掉。那個時段在路上就不放
        static func putTokyo(_ trip: inout Trip, _ id: String, _ day: Int, _ part: Part) {
            guard let si = slotAt(trip, day, part) else { return }
            let it: Stop = tokyoStop(id)
            for i in trip.slots.indices {
                trip.slots[i].items.removeAll { (x: Stop) -> Bool in x.id == id }
            }
            trip.slots[si].items.append(it)
        }

        /// 五天以內的一趟，照 TOKYO_FIVE 排，上午到、下午走、兩個人。from 是幾天後出發，負的是幾天前
        static func tokyoTripOf(_ from: Int, _ days: Int) -> Trip {
            return tokyoFill(from, days, people: 2, TOKYO_FIVE)
        }

        private static func tokyoFill(_ from: Int, _ days: Int, people: Int, _ spots: [TokyoSpot]) -> Trip {
            var draft: TripDraft = TripDraft(
                start: addDays(todayISO(), from), days: days, arrive: .am, leave: .pm, people: people)
            draft.setCity(tokyoCity())
            var trip: Trip = blankTrip(draft)
            trip.planTweaks = []
            for x in spots where x.day <= days {
                putTokyo(&trip, x.id, x.day, x.part)
            }
            return trip
        }

        /// 住的地方，查到位置的。名字和地址是假的，位置在新宿站旁邊
        static func tokyoStay() -> StaySpot {
            return StaySpot(name: "測試旅館", kr: "東京都新宿区西新宿1丁目", lat: 35.6909, lng: 139.7003, link: nil)
        }

        /* ---------- 場景 ---------- */

        /// 十天後出發，五天
        static func tokyoPlan() -> AppState {
            var d: AppState = start()
            d.trip = tokyoTripOf(10, 5)
            return d
        }

        /// plan 的第 2 天換成這幾站
        private static func tokyoDayTwo(_ spots: [TokyoSpot]) -> AppState {
            var d: AppState = tokyoPlan()
            guard var trip = d.trip else { return d }
            clear(&trip, [2])
            for x in spots {
                putTokyo(&trip, x.id, x.day, x.part)
            }
            d.trip = trip
            return d
        }

        /// 旅途中第 2 天，第 1 天去過了。下一站是有當地名的吃的站，設了過敏
        private static func tokyoOnTrip() -> AppState {
            var d: AppState = start()
            let names: [String] = ALLERGENS.prefix(2).map { (a: Allergen) -> String in a.n }
            d.settings.allergy = names
            var trip: Trip = tokyoFill(-1, 8, people: 2, TOKYO_EIGHT)
            pull(&trip, [1])
            trip.stayName = "測試旅館"
            trip.staySpot = tokyoStay()
            d.trip = trip
            return d
        }

        /// 坐輪椅是平常的我選的（連不爬階梯一起，Prefs.swift 也是這樣補），懷孕只記在這一趟。不設過敏，當地須知第一張就是輪椅那張
        private static func tokyoBody() -> AppState {
            var d: AppState = tokyoOnTrip()
            d.settings.allergy = []
            d.settings.body = [.stairs, .wheelchair]
            d.trip?.tweaks = [.pregnant]
            d.trip?.planTweaks = [.pregnant]
            return d
        }

        /// 今天第一站已經去過：小路上有去過的、下一站（澀谷）、還沒到的（上野）
        private static func tokyoPath() -> AppState {
            var d: AppState = tokyoOnTrip()
            guard var trip = d.trip, let x = findItem(trip, "tk-tsukiji") else { return d }
            trip.slots[x.si].items[x.ii].status = .pulled
            d.trip = trip
            return d
        }

        private static func withTokyoPool(_ state: AppState) -> AppState {
            var d: AppState = state
            _ = addToPool(&d, "谷中銀座")
            _ = addToPool(&d, "神保町那間二手書店")
            _ = addToPool(&d, "隅田川邊散步")
            return d
        }

        /// 回來三天了，去過前三天的站
        private static func tokyoDone() -> AppState {
            var d: AppState = start()
            var trip: Trip = tokyoTripOf(-8, 5)
            pull(&trip, [1, 2, 3])
            d.trip = trip
            return d
        }

        /// 去過的一趟（有花費、有沒去的站、有順路清單）、收起來的一趟、放一邊的一趟首爾、現在這趟（講過一句）
        private static func tokyoManyTrips() -> AppState {
            var d: AppState = start()
            var old: Trip = tokyoTripOf(-40, 5)
            pull(&old, [1, 2, 3])
            _ = addSpend(&old, 260, "淺草寺", 2, cur: .twd)
            _ = addSpend(&old, 820, "烤雞肉串", 3, cur: .twd)
            old.flight = 9800
            d.trip = old
            _ = addToPool(&d, "谷中銀座")
            _ = archiveTrip(&d)
            for i in d.baskets.indices {
                d.baskets[i].id = "uitest"
            }
            var closed: Trip = tokyoTripOf(60, 4)
            closed.name = "不去了的那趟"
            d.trip = closed
            _ = archiveTrip(&d)
            var other: Trip = makeTrip(30, 6, d.settings)
            other.name = "跟媽媽的首爾"
            d.trip = other
            shelveCurrent(&d)
            d.trip = tokyoTripOf(10, 5)
            let ask: String = "有哪些要先訂"
            if let answer = phoneAnswer(ask, d, 1, nil, nil) {
                d.chat.append(ChatMsg(r: .me, t: ask, day: 1))
                d.chat.append(ChatMsg(r: .ai, t: answer, day: 1, local: true, at: Date().timeIntervalSince1970))
            }
            return d
        }

        /// 去過的三趟都在東京，加上現在排好、還沒出發的一趟
        private static func tokyoWorld() -> AppState {
            var d: AppState = start()
            for (i, ago) in [-400, -200, -40].enumerated() {
                var old: Trip = tokyoTripOf(ago, 4)
                pull(&old, [1, 2])
                d.trip = old
                _ = archiveTrip(&d)
                if !d.baskets.isEmpty { d.baskets[0].id = "uitest-\(i)" }
            }
            d.trip = tokyoTripOf(10, 5)
            return d
        }

        /// 成就頁：旅途中第 2 天，去過 29 站，再收一站就拿到「腿好痠」。先拿到 6 張，「第一張照片」還沒看過。
        /// 另外有一趟放在其他排好的，「我」那一列才會寫一共幾趟
        private static func tokyoStickers() -> AppState {
            var d: AppState = start()
            for (i, ago) in [-400, -200, -40].enumerated() {
                var old: Trip = tokyoTripOf(ago, 5)
                pull(&old, [1, 2, 3])
                if i == 0 {
                    old.errands = (1...5).map { (n: Int) -> Errand in
                        Errand(id: "uitest-e\(n)", who: "媽媽", what: "藥妝 \(n)", qty: 1, note: nil, done: true)
                    }
                }
                d.trip = old
                _ = archiveTrip(&d)
                if !d.baskets.isEmpty { d.baskets[0].id = "uitest-\(i)" }
            }
            // 只有檔名，沒有真的照片：成就頁只數幾張
            if !d.baskets.isEmpty && !d.baskets[0].items.isEmpty {
                d.baskets[0].items[0].photos = ["uitest-sticker.jpg"]
            }
            d.trip = makeTrip(30, 6, d.settings)
            shelveCurrent(&d)
            var trip: Trip = tokyoFill(-1, 8, people: 2, TOKYO_EIGHT)
            pull(&trip, [1])
            d.trip = trip
            // 當成四十天前拿到的：第一次是安靜補記，先放一份空的才會寫日期
            var lost: [String: StickerMark] = [:]
            d.stickers = [:]
            for id in syncStickers(&d, today: addDays(todayISO(), -40), quiet: false, lost: &lost) where id != "photo-1" {
                d.stickers?[id]?.seen = true
            }
            return d
        }

        /// 上午澀谷天空標訂好了，下午淺草寺：排輕一點不能拿走訂好的
        private static func tokyoBooked() -> AppState {
            var d: AppState = tokyoDayTwo([
                TokyoSpot(day: 2, part: .am, id: "tk-sky"),
                TokyoSpot(day: 2, part: .pm, id: "tk-asakusa"),
            ])
            // 要先訂的站打了勾才算訂好（stopBooked），東京的站沒有資料會說要先訂，這裡自己標
            if var t = d.trip, let x = findItem(t, "tk-sky") {
                t.slots[x.si].items[x.ii].b = true
                d.trip = t
            }
            d.checks[bookKey("tk-sky")] = true
            return d
        }

        /// 跟 trip 同一張表，只差人數是 1。不設過敏、沒填住哪：這個場景只看牌
        private static func tokyoSolo() -> AppState {
            var d: AppState = start()
            var trip: Trip = tokyoFill(-1, 8, people: 1, TOKYO_EIGHT)
            pull(&trip, [1])
            d.trip = trip
            return d
        }

        /// 整趟都沒有淺草寺，貼進來才會加
        private static func tokyoPaste() -> AppState {
            return tokyoDayTwo([TokyoSpot(day: 2, part: .eve, id: "tk-ueno")])
        }
    }
#endif
