// UI 測試的場景：貼連結、住宿位置。名字對不上回 nil，UITestScenes.swift 會再問下一個檔。
#if DEBUG
    import Foundation

    extension UITestScenes {
        static func sceneLink(_ name: String) -> AppState? {
            return nil
        }
    }
#endif
