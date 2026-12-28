// 使用說明（Push.help）和新功能（Push.news），都從「我」進來。一頁白話短說明，只講 app 真的有的功能。
// 「」裡的字要跟畫面上的按鈕、列一字不差，改了按鈕記得回來改這裡。
import SwiftUI
import UpdateNotice

private struct HelpItem: Identifiable {
    let id: String
    let title: String
    let text: String
}

private let HELP_ITEMS: [HelpItem] = [
    HelpItem(
        id: "start", title: "開一趟",
        text: "到「這趟」分頁，照著選去哪、哪幾天、跟誰去。已經有一趟了，就按「我」的「開新的一趟」，原本那趟會放在「我的旅行」。"),
    HelpItem(
        id: "ai", title: "請 AI 排",
        text: "開一趟的最後一步按「幫我排」，AI 會把每一天排好。不滿意就在「這趟」按「請 AI 重排」，鎖住、去過、訂好的站不會動，按之前會再講一次哪些會動。"),
    HelpItem(
        id: "card", title: "旅行牌",
        text: "五題各選一張牌，AI 會照你選的排。想改就到「我」的「平常的我」，點那張牌。"),
    HelpItem(
        id: "edit", title: "改一站",
        text: "按那一站右邊的「改」，可以換一個、移到別天，或這站不去。要動一整天，按那天標題旁邊的「調整這天」。改錯了按「復原」。"),
    HelpItem(
        id: "been", title: "去過了收起來",
        text: "旅途中在「今日」按「去過了，收起來」，那一站會翻成一張牌，收進行李箱。整趟收起來之後，在「我」的「去過的地方」看得到。"),
    HelpItem(
        id: "stickers", title: "成就",
        text: "去玩、放照片、寫一句，走到一個就拿到一張貼紙，貼在「我」的「成就」那只行李箱上。點開一張，可以用手指轉一轉。"),
    HelpItem(
        id: "backup", title: "備份",
        text: "行程和照片存在這支手機裡。到「我」的「備份」按「存一份備份檔」，換手機時在新手機按「用備份檔換回來」。"),
]

struct HelpScreen: View {
    var body: some View {
        Screen("使用說明") {
            DomySection {
                ForEach(HELP_ITEMS) { (item: HelpItem) in
                    row(item)
                }
            }
        }
    }

    private func row(_ item: HelpItem) -> some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            DomyText(item.title, .headline)
                .accessibilityAddTraits(.isHeader)
            sentenceText(item.text, .subheadline, tone: .secondary)
        }
        .fillLeading()
        .padding(.vertical, T.Space.s4)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("help-\(item.id)")
    }
}

/// 這一版的新功能，更新後看過了還能再看。字跟更新後第一次跳出來的那一頁同一份（App/WhatsNew.swift）
struct NewsScreen: View {
    var body: some View {
        let lines: [String] = UpdateNoticeSetup.newsLines
        Screen(UpdateNoticeText.whatsNewTitle) {
            DomySection {
                ForEach(Array(lines.enumerated()), id: \.offset) { (i: Int, line: String) in
                    sentenceText(line, .body)
                        .fillLeading()
                        .padding(.vertical, T.Space.s4)
                        .accessibilityIdentifier("news-\(i)")
                }
            }
        }
    }
}
