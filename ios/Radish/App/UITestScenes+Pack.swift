// UI 測試的場景：資料包、AI 地點查證。名字對不上回 nil，UITestScenes.swift 會再問下一個檔。
#if DEBUG
    import Foundation

    extension UITestScenes {
        static func scenePack(_ name: String) -> AppState? {
            return nil
        }
    }
#endif
