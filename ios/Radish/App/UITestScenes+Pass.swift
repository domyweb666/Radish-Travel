// UI 測試的場景：這趟通行證和 AI 句數（Sheets/PassSheet.swift）。都要配 -uitest-dest endpoint，只有走後端的才算句數。
//   pass-trial   剛排好的一趟，試用還剩 12 句：問 AI 最上面有一行「這趟還能問 AI 12 句。」
//   pass-has     同一趟，買過一張通行證，還剩 87 句
// 句數用完的是 UITestScenes.swift 的 quota。
// 付費頁的各種狀態另外用啟動參數 -uitest-pass <名字> 放（AppStore+Pass.swift 的 passFake）。
#if DEBUG
    import Foundation

    extension UITestScenes {
        static func scenePass(_ name: String) -> AppState? {
            switch name {
            case "pass-trial": return passScene(left: 12, trial: 12, passes: 0)
            case "pass-has": return passScene(left: 87, trial: 0, passes: 1)
            default: return nil
            }
        }

        /// 剛排好的一趟，後端上次講的狀態先寫進 PassStore 會讀的那一格
        private static func passScene(left: Int, trial: Int, passes: Int) -> AppState {
            var d: AppState = tokyoPlan()
            // 句數是照這趟的代號記的，先補上代號
            syncAIUsed(&d)
            if let id = d.trip?.id {
                var book: PassBook = PassBook()
                book.account = aiAccount ?? ""
                passNote(&book, id, ServerLeft(left: left, trialLeft: trial, passes: passes), at: Date().timeIntervalSince1970)
                PassDisk.saveBook(book)
            }
            return d
        }
    }
#endif
