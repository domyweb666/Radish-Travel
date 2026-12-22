// UI 測試的場景：小提醒、下雨換室內。名字對不上回 nil，UITestScenes.swift 會再問下一個檔。
#if DEBUG
    import Foundation

    extension UITestScenes {
        static func sceneHints(_ name: String) -> AppState? {
            return nil
        }
    }
#endif
