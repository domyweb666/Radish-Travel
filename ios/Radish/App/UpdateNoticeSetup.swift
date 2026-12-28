// 蘿蔔旅行接上更新提示（Packages/UpdateNotice，跟白菜記帳同一份，裡面的檔不單獨改）的地方：
// bundle id、國家、存檔鍵的前綴、蘿蔔旅行的顏色和字型。每一版的新功能文字在 WhatsNew.swift。
// 掛在外殼的 TabView 上（RadishApp.swift）；「產品更新」開關在「我」，測試開關在「我 → 開發測試用」（MeScreen.swift）。
import SwiftUI
import UpdateNotice

enum UpdateNoticeSetup {
    static let keyPrefix: String = "radish.updateNotice"

    /// 「產品更新」開關讀寫的鍵。沒存過算開著
    static let enabledKey: String = UpdateNoticeStore.enabledKey(prefix: keyPrefix)

    static let config = UpdateNoticeConfig(
        bundleID: "org.domyweb.radish",
        country: "tw",
        appName: "黑桃旅行",
        keyPrefix: keyPrefix,
        whatsNew: notes
    )

    /// 顏色、字型都接 C 和 T，不寫色碼
    static let style = UpdateNoticeStyle(
        canvas: C.canvas,
        surface: C.surface,
        accent: C.accent,
        onAccent: C.onAccent,
        textPrimary: C.textPrimary,
        textSecondary: C.textSecondary,
        titleFont: T.TypeScale.title2.font,
        bodyFont: T.TypeScale.body.font,
        buttonFont: T.TypeScale.headline.font,
        footnoteFont: T.TypeScale.footnote.font,
        cardRadius: T.Radius.xl,
        buttonHeight: T.Size.button
    )

    /// 整個 app 共用的一份。UI 測試不連 App Store
    @MainActor static let center = UpdateNoticeCenter(config: config, checksOnline: !inUITest)

    /// 有沒有存過檔：有就是用過的人。沒有「上次打開的版本」紀錄時，靠它分出全新安裝和從舊版更新上來的
    static var hasSavedFile: Bool {
        FileManager.default.fileExists(atPath: AppStore.defaultURL().path)
    }

    /// UI 測試預設整個不掛，別的測試才不會被升起來的視窗蓋到；要看帶 -uitest-updates
    static var isOn: Bool {
        #if DEBUG
            return !inUITest || ProcessInfo.processInfo.arguments.contains("-uitest-updates")
        #else
            return true
        #endif
    }

    private static var inUITest: Bool {
        #if DEBUG
            return ProcessInfo.processInfo.arguments.contains("-uitest")
        #else
            return false
        #endif
    }

    /// 這一版的新功能，一條一句。沒寫就是空的，「我」也不放「新功能」那一列
    static var newsLines: [String] {
        return UpdateNoticeLogic.notes(for: UpdateNoticeEnvironment.currentVersion, in: config.whatsNew) ?? []
    }

    /// 每一版的新功能文字。UI 測試時這一版還沒寫的話放示範文字，測試不用每次發版跟著改
    private static var notes: [String: [String]] {
        var out: [String: [String]] = WhatsNew.notes
        let current: String = UpdateNoticeEnvironment.currentVersion
        if inUITest, UpdateNoticeLogic.notes(for: current, in: out) == nil {
            out[current] = UpdateNoticeText.sampleLines
        }
        return out
    }

    #if DEBUG
        /// UI 測試：從空白開始時，開關和紀錄也回到剛裝好的樣子。要在外殼畫出來之前叫
        static func prepareForUITests(_ args: [String]) {
            guard args.contains("-uitest-reset") else { return }
            UpdateNoticeStore(prefix: keyPrefix).clearAll()
        }
    #endif
}

extension View {
    /// 掛在外殼：打開時決定要不要顯示新功能頁、查有沒有新版本，等沒有別的視窗開著才升起來
    @ViewBuilder
    func updateNotices() -> some View {
        if UpdateNoticeSetup.isOn {
            updateNoticeHost(
                UpdateNoticeSetup.center,
                style: UpdateNoticeSetup.style,
                hasExistingData: { UpdateNoticeSetup.hasSavedFile }
            )
        } else {
            self
        }
    }
}
