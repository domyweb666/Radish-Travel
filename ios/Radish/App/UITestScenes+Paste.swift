// UI 測試的場景：貼文字行程。名字對不上回 nil，UITestScenes.swift 會再問下一個檔。
// 東京那一份是 paste-tokyo（UITestScenes+Tokyo.swift）。
// 貼的字用 -uitest-paste 給（UITestScenes+Link.swift 的 pasted）。
#if DEBUG
    import Foundation

    extension UITestScenes {
        static func scenePaste(_ name: String) -> AppState? {
            switch name {
            case "seoul-paste": return pasteScene()
            default: return nil
            }
        }

        /// 首爾，十天後出發，第 2 天只有晚上一站 p29。景福宮（p0）整趟都沒有，貼進來才會加
        private static func pasteScene() -> AppState {
            var d: AppState = seoulPlan()
            guard var trip = d.trip else { return d }
            for i in trip.slots.indices {
                trip.slots[i].items.removeAll { (it: Stop) -> Bool in it.id == "p0" }
            }
            clear(&trip, [2])
            put(&trip, "p29", 2, .eve)
            d.trip = trip
            return d
        }
    }
#endif
