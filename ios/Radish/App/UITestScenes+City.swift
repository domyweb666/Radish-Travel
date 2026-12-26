// UI 測試的場景：沒有整理好資料的城市（東京）。名字對不上回 nil，UITestScenes.swift 會再問下一個檔。
//   tokyo        十天後出發的東京三天。第 2 天上午淺草寺、下午澀谷天空、晚上上野公園，故意來回跑，重排這一天會換順序。沒填住哪
//   tokyo-ai     同一趟，三站都當成 AI 提的：請 AI 換站（下雨、重排一天）時才動得了
//   tokyo-day    同一趟，當成旅途中第 2 天，住的地方查到位置了
//   tokyo-seoul  現在是東京那趟，放一邊的有一趟首爾（代號 uitest-seoul，第 2 天上午 p28、晚上 p29）
#if DEBUG
    import Foundation

    extension UITestScenes {
        static func sceneCity(_ name: String) -> AppState? {
            switch name {
            case "tokyo": return tokyoScene()
            case "tokyo-ai": return tokyoAIScene()
            case "tokyo-day": return tokyoDayScene()
            case "tokyo-seoul": return twoCityScene()
            default: return nil
            }
        }

        private static func tokyoTrip(_ st: Settings) -> Trip? {
            let found: CityInfo? = newCity(
                "東京", cc: "JP", country: "日本", lat: 35.6812, lng: 139.7671, zone: "Asia/Tokyo")
            guard let city = found else { return nil }
            var draft: TripDraft = TripDraft(
                start: addDays(todayISO(), 10), days: 3, arrive: .am, leave: .eve, people: 2)
            draft.setCity(city)
            var trip: Trip = generate(draft, st)
            trip.planTweaks = []
            var seeds: [Seed] = []
            _ = addPlaced(&trip, &seeds, "淺草寺", kr: "", lat: 35.7148, lng: 139.7967, c: .shop, 2, part: .am)
            _ = addPlaced(&trip, &seeds, "澀谷天空", kr: "", lat: 35.6584, lng: 139.7022, c: .shop, 2, part: .pm)
            _ = addPlaced(&trip, &seeds, "上野公園", kr: "", lat: 35.7156, lng: 139.7745, c: .shop, 2, part: .eve)
            return trip
        }

        private static func tokyoScene() -> AppState {
            var d: AppState = start()
            d.trip = tokyoTrip(d.settings)
            return d
        }

        private static func tokyoAIScene() -> AppState {
            var d: AppState = tokyoScene()
            guard var trip = d.trip else { return d }
            for si in trip.slots.indices {
                for ii in trip.slots[si].items.indices {
                    trip.slots[si].items[ii].mine = nil
                    trip.slots[si].items[ii].ai = true
                    trip.slots[si].items[ii].why = "AI 提的，還沒核對過"
                }
            }
            d.trip = trip
            return d
        }

        private static func tokyoDayScene() -> AppState {
            var d: AppState = tokyoScene()
            d.trip?.stayName = "測試旅館"
            d.trip?.staySpot = StaySpot(name: "測試旅館", kr: "", lat: 35.6909, lng: 139.7003, link: nil)
            return onDay(d, 2)
        }

        private static func twoCityScene() -> AppState {
            var d: AppState = plan()
            if var seoul = d.trip {
                clear(&seoul, [2])
                put(&seoul, "p28", 2, .am)
                put(&seoul, "p29", 2, .eve)
                d.trip = seoul
            }
            shelveCurrent(&d)
            for i in d.shelf.indices {
                d.shelf[i].id = "uitest-seoul"
            }
            d.trip = tokyoTrip(d.settings)
            return d
        }
    }
#endif
