// UI 測試的場景：今天試試看（介面重新規劃片 11）。名字對不上回 nil，UITestScenes.swift 會再問下一個檔。
//   try-solo  旅途中第 2 天、一個人去的首爾八天，第 1 天去過了。別的場景都是 2 個人（tripOn 寫死），
//             兩個人才有的牌（各買一樣、幫對方點菜那幾張）要在這裡看才看得出不會出
#if DEBUG
    import Foundation

    extension UITestScenes {
        static func sceneTry(_ name: String) -> AppState? {
            switch name {
            case "try-solo": return soloTripScene()
            default: return nil
            }
        }

        /// 跟 onTrip 同一個排法（昨天出發、八天），只差人數是 1。不設過敏、不指定下一站：這個場景只看牌
        private static func soloTripScene() -> AppState {
            var d: AppState = start()
            let draft: TripDraft = TripDraft(
                city: "seoul", base: .C, start: addDays(todayISO(), -1), days: 8, arrive: .am, leave: .pm, people: 1)
            var trip: Trip = generate(draft, d.settings)
            trip.planTweaks = []
            pull(&trip, [1])
            d.trip = trip
            return d
        }
    }
#endif
