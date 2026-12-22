// UI 測試的場景：備份檔。名字對不上回 nil，UITestScenes.swift 會再問下一個檔。
#if DEBUG
    import Foundation

    extension UITestScenes {
        static func sceneBackup(_ name: String) -> AppState? {
            return nil
        }
    }
#endif
