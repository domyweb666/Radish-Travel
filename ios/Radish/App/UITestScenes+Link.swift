// UI 測試的場景：貼連結、住宿位置。名字對不上回 nil，UITestScenes.swift 會再問下一個檔。
// -uitest-paste <一段字>：打開「自己加一站」時當成剛貼上這段字。用鍵盤打網址會被自動改字，貼上又會跳系統選單，所以從這裡給。
// 換行寫成 ⏎：啟動參數裡放真的換行，app 只收得到第一行（2026-12-23 CI 截圖看到的）。
#if DEBUG
    import Foundation

    extension UITestScenes {
        static func sceneLink(_ name: String) -> AppState? {
            return nil
        }

        static var pasted: String? {
            let args: [String] = ProcessInfo.processInfo.arguments
            guard let at = args.firstIndex(of: "-uitest-paste"), at + 1 < args.count else { return nil }
            return args[at + 1].replacingOccurrences(of: "⏎", with: "\n")
        }
    }
#endif
