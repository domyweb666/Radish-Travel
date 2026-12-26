// UI 測試的場景：開一趟的三步（介面重新規劃片 6）。名字對不上回 nil，UITestScenes.swift 會再問下一個檔。
//   seoul-start-wanted  還沒有這趟、平常的我設過了，「下次再來」放了一站資料包裡的（國立中央博物館 p44）。
//                 開一趟第三步最上面要講這趟會先排，排完提示條講排進去了
// 第一趟（還沒設過平常的我）不用場景，從空白開就是；第二趟起用原本的 start。
#if DEBUG
    import Foundation

    extension UITestScenes {
        static func sceneStart(_ name: String) -> AppState? {
            switch name {
            case "seoul-start-wanted": return startWantedScene()
            default: return nil
            }
        }

        /// p44 整年只有少數幾天休館、白天去的主要景點，五天的行程排得進去（RadishCoreTests/WantedStopsTests.swift）
        private static func startWantedScene() -> AppState {
            var d: AppState = start()
            let hit: Place? = PLACES.first { (p: Place) -> Bool in p.id == "p44" }
            guard let place = hit else { return d }
            let it: Stop = planToStop(place, "測試用：放在下次再來")
            d.seeds = [Seed(id: "uitest-want", n: it.n, a: areaOf(it), why: "你說有空再去", stop: it)]
            return d
        }
    }
#endif
