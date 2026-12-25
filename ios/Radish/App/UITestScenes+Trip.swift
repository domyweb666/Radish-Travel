// UI 測試的場景：這趟分頁（介面重新規劃片 3、4、5）。名字對不上回 nil，UITestScenes.swift 會再問下一個檔。
//   day-adjust  十幾天後出發的首爾五天，第 2 天固定三站：上午景福宮 p0（主要景點、那天有開）、下午首爾林 p25（戶外）、
//               晚上弘大的夜晚 p21。調整這天半頁的六個動作這一天都做得了。下雨會換掉兩站：景福宮（露天名單上的）和首爾林
//   day-indoor  同一趟，第 2 天上午國立現代美術館 p1、下午星空圖書館 p31、晚上南大門市場 p12（吃的）：
//               沒有下雨會想換掉的站，按下雨只講一句、行程不動
//   day-booked  同一趟，第 2 天上午昌德宮與後苑 p6（要先訂、標訂好了）、下午景福宮 p0：排輕一點不能拿走訂好的 p6
//   pool-done   回來三天了，順路清單還有三個地方：清單改從這趟的設定看（set-pool）
#if DEBUG
    import Foundation

    extension UITestScenes {
        static func sceneTrip(_ name: String) -> AppState? {
            switch name {
            case "day-adjust": return dayAdjustScene()
            case "day-booked": return dayBookedScene()
            case "day-indoor": return dayIndoorScene()
            case "pool-done": return poolDoneScene()
            default: return nil
            }
        }

        private static func dayAdjustScene() -> AppState {
            var d: AppState = palace(shut: false)
            guard var trip = d.trip else { return d }
            clear(&trip, [2])
            put(&trip, "p0", 2, .am)
            put(&trip, "p25", 2, .pm)
            put(&trip, "p21", 2, .eve)
            d.trip = trip
            return d
        }

        private static func dayBookedScene() -> AppState {
            var d: AppState = palace(shut: false)
            guard var trip = d.trip else { return d }
            clear(&trip, [2])
            put(&trip, "p6", 2, .am)
            put(&trip, "p0", 2, .pm)
            d.trip = trip
            d.checks[bookKey("p6")] = true
            return d
        }

        private static func dayIndoorScene() -> AppState {
            var d: AppState = palace(shut: false)
            guard var trip = d.trip else { return d }
            clear(&trip, [2])
            put(&trip, "p1", 2, .am)
            put(&trip, "p31", 2, .pm)
            put(&trip, "p12", 2, .eve)
            d.trip = trip
            return d
        }

        /// 跟 done 同一個排法（八天前出發、五天，去過前三天），多了順路清單
        private static func poolDoneScene() -> AppState {
            var d: AppState = start()
            var trip: Trip = makeTrip(-8, 5, d.settings)
            pull(&trip, [1, 2, 3])
            d.trip = trip
            _ = addToPool(&d, "望遠市場")
            _ = addToPool(&d, "弘大那間二手書店")
            _ = addToPool(&d, "漢江公園吃泡麵")
            return d
        }
    }
#endif
