// 一列可以撥號的電話：名字、號碼、一行備註，右邊電話圖示，點了開 tel: 撥出去。
// 緊急電話（須知）、打電話訂位（行李箱那一頁、一站頁的怎麼訂）共用。號碼怎麼轉在 telURL。
// 2026-12-15 打底先做好、還沒接到畫面。用法在 .uiux/07-實用與體驗-2026-12-15/介面約定.md，接的人不改這個檔。
import SwiftUI
import UIKit

/// 放在 DomySection 裡當一列（左右貼齊 DomySection 的內距，跟 CheckRow、SettingsRow 一樣）。
/// 整列一顆按鈕，讀屏念「名字，號碼，備註」
struct CallRow: View {
    /// 打給誰：「報警」「觀光諮詢（中文）」「無窮花」
    let label: String
    /// 照資料寫的號碼，畫面上照這個顯示：「112」「02-700-6277」
    let number: String
    /// 一行備註，例「24 小時，有中文」。nil 或空字串不畫
    let note: String?
    /// 整列的識別碼。nil 不掛
    let identifier: String?

    init(label: String, number: String, note: String? = nil, identifier: String? = nil) {
        self.label = label
        self.number = number
        self.note = note
        self.identifier = identifier
    }

    var body: some View {
        Button {
            call()
        } label: {
            HStack(spacing: T.Space.s3) {
                VStack(alignment: .leading, spacing: T.Space.s1) {
                    DomyText(label, .body)
                    DomyText(number, .subheadline, tone: .strong)
                    if let note, !note.isEmpty {
                        DomyText(note, .footnote, tone: .secondary)
                    }
                }
                .fillLeading()
                Image(systemName: "phone.fill")
                    .font(T.TypeScale.body.font)
                    .foregroundStyle(C.strong)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, T.Space.s3)
            .frame(minHeight: T.Size.row)
            .padding(.horizontal, T.Space.s4)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
        .padding(.horizontal, -T.Space.s4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityHint("點了打電話")
        .accessibilityAddTraits(.isButton)
        .callRowId(identifier)
    }

    private var spoken: String {
        var out: [String] = [label, number]
        if let note, !note.isEmpty {
            out.append(note)
        }
        return out.joined(separator: "，")
    }

    /// 轉不出網址（號碼裡沒有數字）就不做事
    private func call() {
        guard let url = CallRow.telURL(number) else { return }
        UIApplication.shared.open(url)
    }

    /// 號碼轉成撥號的網址。只留數字（空白、連字號、括號都拿掉）：
    /// 112、119、1330 這種短號照撥；開頭是 0 的韓國號碼把 0 換成 +82（用台灣門號漫遊也撥得通），
    /// 例 02-700-6277 → tel:+8227006277；本來就寫 + 的照留。沒有數字是 nil
    nonisolated static func telURL(_ number: String) -> URL? {
        let digits: String = number.filter { (ch: Character) -> Bool in "0123456789".contains(ch) }
        if digits.isEmpty { return nil }
        let plus: Bool = number.trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix("+")
        var dial: String = digits
        if plus {
            dial = "+" + digits
        } else if digits.hasPrefix("0") {
            dial = "+82" + String(digits.dropFirst())
        }
        return URL(string: "tel:" + dial)
    }
}

private extension View {
    /// 有給識別碼才掛，nil 不掛（不掛空字串）
    @ViewBuilder
    func callRowId(_ id: String?) -> some View {
        if let id {
            accessibilityIdentifier(id)
        } else {
            self
        }
    }
}
