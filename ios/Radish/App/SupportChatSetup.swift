// 蘿蔔旅行接上支援對話（Radish/SupportChat/，從豆鍵整包搬來，裡面的檔不改）的地方：
// app 代號、官網網址、蘿蔔旅行的顏色和字型。支援對話那一包不碰這款 App 的型別，值都從這裡傳進去。
// 入口在「我」的「支援對話」那一列（MeScreen.swift），推進頁是 Push.support（Nav.swift）。
import SwiftUI

enum SupportChatSetup {
    /// 官網白名單裡的代號（官網 src/lib/support-apps.ts 的 SUPPORT_APPS 要有這一個）
    static let appSlug: String = "radish"

    /// 網址寫錯時是 nil，「我」就不出現那一列
    static let config: SupportChatConfig? = URL(string: "https://domyweb.org").map { (url: URL) -> SupportChatConfig in
        SupportChatConfig(appSlug: appSlug, baseURL: url, appName: "Deckaway")
    }

    /// 顏色、字型都接 C 和 T，不寫色碼
    static let style = SupportChatStyle(
        canvas: C.canvas,
        surface: C.surface,
        surfaceMuted: C.surfaceMuted,
        separator: C.separator,
        fieldBorder: C.controlBorder,
        accent: C.accent,
        onAccent: C.onAccent,
        textPrimary: C.textPrimary,
        textSecondary: C.textSecondary,
        textDisabled: C.textDisabled,
        destructive: C.destructive,
        titleFont: T.TypeScale.title2.font,
        bodyFont: T.TypeScale.body.font,
        footnoteFont: T.TypeScale.footnote.font
    )

    /// 「我」那一列讀的未讀數
    static let unreadKey: String = SupportChatUnread.storageKey(appSlug: appSlug)

    /// App 打開、回到前景時問一次有沒有新回覆；還沒送過訊息就不連網，失敗就算了
    @MainActor
    static func refreshUnread() async {
        guard let config else {
            return
        }
        await SupportChatUnread.refresh(config: config)
    }
}

/// 推進進來的「我的回報」清單頁（Push.support）。
/// 分頁列是系統的 TabView，不是自己畫的浮動分頁列，對話頁的輸入列會自己停在分頁列上面，所以 onChatVisible 不用接
struct SupportChatPage: View {
    var body: some View {
        if let config = SupportChatSetup.config {
            SupportChatListView(config: config, style: SupportChatSetup.style)
        }
    }
}
