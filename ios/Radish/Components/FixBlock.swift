// 出狀況時的修法那一塊：這趟頁（這天有站不開）、下一站卡、一站頁共用，改字改樣子只改這裡。
// 第一行狀況（紅字，前面一個小圖），第二行為什麼這樣修可行，下面一顆照修法做的按鈕，按鈕右邊寫誰算的（例「手機算的」）。
// 2026-12-15 打底先做好、還沒接到畫面。長相和用法在 .uiux/07-實用與體驗-2026-12-15/介面約定.md，接的人不改這個檔。
import SwiftUI

/// 修法那一塊：淡紅底（C.destructiveSoft）、圓角 md、內距 s3。
/// actionTitle 和 action 都有才畫按鈕；沒按鈕時，誰算的那幾個字接在最後一行。
/// 識別碼都是有給才掛：identifier 掛整塊，titleId、whyId、actionId 掛狀況、為什麼、按鈕（UI 測試照這幾個找）
struct FixBlock: View {
    /// 狀況：「第 2 天下午廣藏市場不開」
    let title: String
    /// 為什麼這樣修可行：「晚上有開，第 2 天晚上還空著」。nil 不畫這一行
    let why: String?
    /// 誰算的：「手機算的」
    let source: String
    /// 按鈕的字：「移到第 2 天晚上」
    let actionTitle: String?
    /// 按了做什麼。會改行程的要包在 store.act(undoable: true) 裡
    let action: (() -> Void)?
    /// true 主鈕（實心產品色），false 次要鈕
    let primary: Bool
    /// 整塊的識別碼（例 day-closed-2、next-fix-block、stop-fix-block）
    let identifier: String?
    /// 狀況那一行的識別碼（例 next-part-closed、next-closed）
    let titleId: String?
    /// 為什麼那一行的識別碼（例 next-fix-why）
    let whyId: String?
    /// 按鈕的識別碼（例 next-fix）
    let actionId: String?
    /// 狀況前面的小圖，SF Symbols 的名字。整天不開用 calendar、時段不開用 clock（照下一站卡原本的）
    let icon: String

    init(
        title: String, why: String? = nil, source: String,
        actionTitle: String? = nil, action: (() -> Void)? = nil, primary: Bool = true,
        identifier: String? = nil, titleId: String? = nil, whyId: String? = nil, actionId: String? = nil,
        icon: String = "exclamationmark.circle"
    ) {
        self.title = title
        self.why = why
        self.source = source
        self.actionTitle = actionTitle
        self.action = action
        self.primary = primary
        self.identifier = identifier
        self.titleId = titleId
        self.whyId = whyId
        self.actionId = actionId
        self.icon = icon
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            HStack(alignment: .firstTextBaseline, spacing: T.Space.s2) {
                Image(systemName: icon)
                    .font(T.TypeScale.footnote.font.weight(.semibold))
                    .foregroundStyle(C.destructive)
                    .accessibilityHidden(true)
                // 「每週二休」不從中間斷行。念的照原字
                DomyText(sentenceGlued(title), .subheadline, tone: .destructive)
                    .accessibilityLabel(title)
                    .fillLeading()
            }
            .accessibilityElement(children: .combine)
            .fixBlockId(titleId)
            if let why {
                DomyText(why, .subheadline)
                    .fillLeading()
                    .fixBlockId(whyId)
            }
            if let actionTitle, let action {
                HStack(alignment: .center, spacing: T.Space.s3) {
                    DomyButton(actionTitle, variant: primary ? .primary : .secondary, fullWidth: true, action: action)
                        .fixBlockId(actionId)
                    sourceText
                }
                // 上面的字到按鈕 12
                .padding(.top, T.Space.s3 - T.Space.s2)
            } else {
                sourceText
            }
        }
        .padding(T.Space.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(C.destructiveSoft, in: RoundedRectangle(cornerRadius: T.Radius.md, style: .continuous))
        .accessibilityElement(children: .contain)
        .fixBlockId(identifier)
    }

    /// 誰算的那幾個字。跟按鈕同一排時不換行
    private var sourceText: some View {
        DomyText(source, .caption, tone: .secondary, lines: 1)
            .fixedSize()
    }
}

private extension View {
    /// 有給識別碼才掛，nil 不掛（不掛空字串）
    @ViewBuilder
    func fixBlockId(_ id: String?) -> some View {
        if let id {
            accessibilityIdentifier(id)
        } else {
            self
        }
    }
}
