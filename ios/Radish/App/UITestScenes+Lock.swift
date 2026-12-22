// UI 測試的場景：鎖住一站、重排一天。名字對不上回 nil，UITestScenes.swift 會再問下一個檔。
#if DEBUG
    import Foundation

    extension UITestScenes {
        static func sceneLock(_ name: String) -> AppState? {
            return nil
        }
    }
#endif
