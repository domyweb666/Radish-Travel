// UI 測試的場景：鎖住一站、重排一天。名字對不上回 nil，UITestScenes.swift 會再問下一個檔。
#if DEBUG
    import Foundation

    extension UITestScenes {
        static func sceneLock(_ name: String) -> AppState? {
            switch name {
            case "seoul-lock": return lockDayScene()
            default: return nil
            }
        }

        /// 首爾，十天後出發，第 2 天固定三站：上午 p28、下午 p10、晚上 p29。都沒鎖
        private static func lockDayScene() -> AppState {
            var d: AppState = seoulPlan()
            guard var trip = d.trip else { return d }
            clear(&trip, [2])
            put(&trip, "p28", 2, .am)
            put(&trip, "p10", 2, .pm)
            put(&trip, "p29", 2, .eve)
            d.trip = trip
            return d
        }
    }
#endif
