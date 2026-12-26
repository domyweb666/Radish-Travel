// UI 測試的場景：傳給旅伴。名字對不上回 nil，UITestScenes.swift 會再問下一個檔。
#if DEBUG
    import Foundation

    extension UITestScenes {
        static func sceneShare(_ name: String) -> AppState? {
            switch name {
            case "share": return shareTripScene()
            default: return nil
            }
        }

        /// 十天後出發，住宿查到位置了：「放上住的地方」的開關要出現
        private static func shareTripScene() -> AppState {
            var d: AppState = tokyoPlan()
            guard var trip = d.trip else { return d }
            trip.stayName = "測試旅館"
            trip.staySpot = tokyoStay()
            d.trip = trip
            return d
        }
    }
#endif
