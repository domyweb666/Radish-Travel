// UI 測試的場景：小提醒、下雨換室內。名字對不上回 nil，UITestScenes.swift 會再問下一個檔。
#if DEBUG
    import Foundation

    extension UITestScenes {
        static func sceneHints(_ name: String) -> AppState? {
            switch name {
            case "seoul-rain": return rainScene()
            case "seoul-night": return nightScene()
            default: return nil
            }
        }

        /// 首爾，十天後出發，第 2 天上午石村湖、下午首爾林（都在戶外），晚上弘大（不在戶外，不會被換）
        private static func rainScene() -> AppState {
            var d: AppState = seoulPlan()
            guard var trip = d.trip else { return d }
            clear(&trip, [2])
            put(&trip, "p29", 2, .am)
            put(&trip, "p25", 2, .pm)
            put(&trip, "p21", 2, .eve)
            d.trip = trip
            return d
        }

        /// 旅途中第 2 天，晚上在梨泰院，要搭地鐵回明洞。配 -uitest-hour 20 看末班
        private static func nightScene() -> AppState {
            var d: AppState = seoulTrip()
            guard var trip = d.trip else { return d }
            clear(&trip, [2])
            put(&trip, "p46", 2, .eve)
            d.trip = trip
            return d
        }
    }
#endif
