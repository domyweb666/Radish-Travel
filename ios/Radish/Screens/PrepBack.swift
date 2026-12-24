// 「行前」的第三段，回程：行李怎麼裝、哪些不能帶、買什麼回去。
// 對應 mobile/src/screens/PrepScreen.tsx 的 Back。
// 2026-12-15：「裝行李箱之前」排到伴手禮上面（不能帶的先看）；整段還沒核對改成每段標題下面一行，不再用警告框和每列的「未核對」。
// 2026-12-23：中間多一段退稅單怎麼分（seoul-checked.json 的 refund，核對過的）。資料沒寫就沒有這一段。
import SwiftUI

/// 回程：行李怎麼裝、哪些不能帶、退稅單怎麼分、買什麼回去。退稅單以外都還沒核對，每段標題下面講清楚
struct PrepBack: View {
    private var refund: [RefundKind] {
        return SeoulChecked.shared.refund ?? []
    }

    private var refundFooter: String {
        var names: [String] = []
        for r in refund {
            if let s = r.source, !s.isEmpty, !names.contains(s) { names.append(s) }
        }
        let head: String = "東西不要先拆、先用，買了 3 個月內離境才退得到。"
        return names.isEmpty ? head : head + "來源：\(names.joined(separator: "、"))。"
    }

    /// 一疊退稅單：樣子跟一站頁的 StopInfoRow 一樣，這裡的句子長，多黏幾個詞（「海／關」「確／認」）
    private func refundRow(_ r: RefundKind) -> some View {
        let text: String = fullStop(r.text)
        return VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
            HStack(spacing: T.Space.s2) {
                FieldLabel(r.name)
                if r.status != FactStatus.official {
                    Tag(bookStatusWord(r.status))
                }
            }
            DomyText(prepGlued(text), .body)
                .accessibilityLabel(text)
        }
        .padding(.vertical, T.Space.s3)
        .fillLeading()
        .accessibilityElement(children: .combine)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s6) {
            PrepSection(
                "裝行李箱之前", hint: "先整理的提醒，還沒核對。",
                footer: "入境規定會改，回程前請看農業部動植物防疫檢疫署和財政部關務署的官方頁。"
            ) {
                ForEach(Array(GIFT_RULES.enumerated()), id: \.offset) { _, r in
                    prepTextRow(r)
                }
            }
            if !refund.isEmpty {
                PrepSection(refund.count == 3 ? "退稅單分三疊" : "退稅單先分好", footer: refundFooter) {
                    ForEach(refund, id: \.name) { (r: RefundKind) in
                        refundRow(r)
                    }
                }
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("back-refund")
            }
            PrepPickList(title: "伴手禮", items: GIFTS, hint: "先整理的清單，還沒核對，價錢和在哪買自己查。")
        }
    }
}
