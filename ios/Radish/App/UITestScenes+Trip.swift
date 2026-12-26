// UI 測試的場景：首爾的這趟分頁（介面重新規劃片 3、4、5），手機換室內、手機重排、整趟換一版在這裡看。名字對不上回 nil，UITestScenes.swift 會再問下一個檔。
//   seoul-day-adjust  十幾天後出發的首爾五天，第 2 天固定三站：上午景福宮 p0（主要景點、那天有開）、下午首爾林 p25（戶外）、
//                     晚上弘大的夜晚 p21。調整這天半頁的六個動作這一天都做得了。下雨會換掉兩站：景福宮（露天名單上的）和首爾林
//   seoul-day-indoor  同一趟，第 2 天上午國立現代美術館 p1、下午星空圖書館 p31、晚上南大門市場 p12（吃的）：
//                     沒有下雨會想換掉的站，按下雨只講一句、行程不動
#if DEBUG
    import Foundation

    extension UITestScenes {
        static func sceneTrip(_ name: String) -> AppState? {
            switch name {
            case "seoul-day-adjust": return dayAdjustScene()
            case "seoul-day-indoor": return dayIndoorScene()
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
    }
#endif
