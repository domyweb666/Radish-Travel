// 「我」的「外觀」：跟著系統、淺色、深色。存在 UserDefaults，外殼（RadishApp.swift）讀同一個鍵。
// 顏色本來就有深淺兩套（Kit/Theme.swift），這裡只決定用哪一套。
import SwiftUI

enum LookMode: String, CaseIterable {
    case system, light, dark

    static let key: String = "radish.look"

    var title: String {
        switch self {
        case .system: return "跟著手機"
        case .light: return "淺色"
        case .dark: return "深色"
        }
    }

    /// nil 是跟著系統
    var scheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}
