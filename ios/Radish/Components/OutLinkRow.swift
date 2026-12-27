// 會跳出 app 開瀏覽器的一列：「打開訂票頁」「打開官方頁」，下面一行小字寫網站名，右邊是外開記號（不用 ›）。
// 行李箱那一頁的要先訂卡、檢查項的官方頁共用。2026-12-15 從 PrepBefore.swift 的 linkRow 抽出來。
import SwiftUI

/// 外開連結的一列。inRow 是 true 時放在 DomySection 裡當一列（左右貼齊 DomySection 的內距，跟 CheckRow 一樣）；
/// false 時不加左右內距，外面自己排（要先訂卡縮排的那一段）
struct OutLinkRow: View {
    /// 「打開官方頁」「打開訂票頁」
    let title: String
    /// 要開的網址。只開 http、https（openWeb 會擋）
    let link: String
    /// 網站名小字：「k-eta.go.kr」。nil 不畫
    let host: String?
    /// 再一行小字（例：外國人訂不訂得到）。nil 或空的不畫
    let note: String?
    /// 讀屏念的整句。nil 就念「title，host」
    let spoken: String?
    /// 整列的識別碼。nil 不掛
    let identifier: String?
    let inRow: Bool

    init(
        _ title: String, link: String, host: String? = nil, note: String? = nil, spoken: String? = nil,
        identifier: String? = nil, inRow: Bool = true
    ) {
        self.title = title
        self.link = link
        self.host = host
        self.note = note
        self.spoken = spoken
        self.identifier = identifier
        self.inRow = inRow
    }

    private var label: String {
        if let spoken { return spoken }
        guard let host else { return title }
        return "\(title)，\(host)"
    }

    /// 信箱一行放不下時，系統會從中間斷開還補一個「-」，照抄會寄錯。在 @ 和 . 後面放看不見的斷行點，就不補了
    private func breakable(_ text: String) -> String {
        if !text.contains("@") { return text }
        return text.replacingOccurrences(of: "@", with: "@\u{200B}").replacingOccurrences(of: ".", with: ".\u{200B}")
    }

    private var side: CGFloat {
        return inRow ? T.Space.s4 : 0
    }

    var body: some View {
        Button {
            if TouchTravel.dragged { return }
            openWeb(link)
        } label: {
            HStack(spacing: T.Space.s3) {
                VStack(alignment: .leading, spacing: T.Space.s1) {
                    DomyText(title, .body, tone: .strong)
                    if let host {
                        DomyText(breakable(host), .footnote, tone: .secondary)
                    }
                    if let note, !note.isEmpty {
                        DomyText(note.contains("@") ? breakable(note) : prepGlued(note), .footnote, tone: .secondary)
                    }
                }
                .fillLeading()
                Image(systemName: "arrow.up.right")
                    .font(T.TypeScale.footnote.font.weight(.semibold))
                    .foregroundStyle(C.strong)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, T.Space.s3)
            .frame(minHeight: T.Size.row)
            .padding(.horizontal, side)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
        .padding(.horizontal, -side)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityHint("會打開瀏覽器")
        .accessibilityAddTraits([.isButton, .isLink])
        .outLinkId(identifier)
    }
}

private extension View {
    /// 有給識別碼才掛，nil 不掛（不掛空字串）
    @ViewBuilder
    func outLinkId(_ id: String?) -> some View {
        if let id {
            accessibilityIdentifier(id)
        } else {
            self
        }
    }
}
