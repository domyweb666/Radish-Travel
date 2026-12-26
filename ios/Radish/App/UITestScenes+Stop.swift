// UI 測試的場景：一站頁（介面重新規劃片 7）。名字對不上回 nil，UITestScenes.swift 會再問下一個檔。
//   stop-own  十天後出發的東京五天，第 2 天只有一站：自己加的、只記名字（沒有位置、沒有核對資料、不用先訂）。
//             代號是當場取的（m 開頭），測試用名字找那一列
//   seoul-stop-own  同樣的一站放在首爾那趟：叫不到 AI 時手機從全首爾挑
#if DEBUG
    import Foundation

    extension UITestScenes {
        static func sceneStop(_ name: String) -> AppState? {
            switch name {
            case "stop-own": return ownStopScene(tokyoPlan())
            case "seoul-stop-own": return ownStopScene(seoulPlan())
            default: return nil
            }
        }

        private static func ownStopScene(_ state: AppState) -> AppState {
            var d: AppState = state
            guard var trip = d.trip else { return d }
            clear(&trip, [2])
            // 排不進去的話 addOwn 會放進下次再來，所以 seeds 也要存回去
            var seeds: [Seed] = d.seeds
            _ = addOwn(&trip, &seeds, "測試用的小店", 2, part: .am)
            d.trip = trip
            d.seeds = seeds
            return d
        }
    }
#endif
