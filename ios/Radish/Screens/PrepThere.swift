// 「行前」的第二段，在當地：緊急電話、跟台灣不一樣的、當地人的地雷、吃什麼。
// 對應 mobile/src/screens/PrepScreen.tsx 的 There。
// 2026-12-15（.uiux/07-實用與體驗 P7）：緊急電話搬到最前面（過敏卡下面），每列點了就撥；吃的兩段收成一列。
// 2026-12-23：多一列現場取號，收著，點了才展開（RadishCore/Hints.swift 的 QUEUE_FACTS）。
import SwiftUI

/// 在當地：緊急電話、跟台灣不一樣的、當地人的地雷、現場取號、吃什麼
struct PrepThere: View {
    @Environment(AppStore.self) private var store
    /// 吃的那兩段展開了
    @State private var openEats: Bool = false
    /// 現場取號那一段展開了
    @State private var openQueue: Bool = false

    private let levels: [Int] = [3, 2, 1]  // domy-ignore: 地雷的等級，不是版面數值

    private var allFacts: [Fact] {
        let taboo: [Fact] = TABOO.map { (r: TabooFact) -> Fact in prepFact(r) }
        return SOS + DIFF + taboo + QUEUE_FACTS
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s6) {
            allergySection
            sosSection
            PrepFactList(title: "跟台灣不一樣的地方", facts: DIFF)
            ForEach(levels, id: \.self) { (lv: Int) in
                tabooSection(lv)
            }
            queueSection
            eatsSection
            PrepSourcesButton(title: "在當地這一段的來源", facts: allFacts)
        }
    }

    @ViewBuilder private var allergySection: some View {
        let allergy: [String] = store.s.settings.allergy
        if !allergy.isEmpty {
            DomySection(
                "你有過敏：\(allergy.joined(separator: "、"))",
                footer: "我不知道每家店用了哪些食材，沒辦法幫你排除。點餐前拿給店員看，自己確認。"
            ) {
                AllergyCardView(list: allergy)
            }
        }
    }

    /* ---------- 緊急電話 ---------- */

    /// 每列點了就撥。號碼從資料的原句拆出來（sosCall），拆不出來的照原句列
    private var sosSection: some View {
        PrepSection("緊急電話", hint: "只能上網的 eSIM 打不了一般電話。") {
            ForEach(Array(SOS.enumerated()), id: \.offset) { _, f in
                sosRow(f)
            }
        }
    }

    @ViewBuilder private func sosRow(_ f: Fact) -> some View {
        if let call = sosCall(f.text) {
            CallRow(
                label: call.label, number: call.number, note: sosNote(call.note, f),
                identifier: "sos-\(call.number)")
        } else {
            prepTextRow(f.text, note: prepRowNote(f))
        }
    }

    /// 號碼下面的小字：原句後面補充的那句，再一行核對狀態
    private func sosNote(_ text: String?, _ f: Fact) -> String? {
        var out: [String] = []
        if let text, !text.isEmpty { out.append(text) }
        if let status = prepRowNote(f) { out.append(status) }
        return out.isEmpty ? nil : out.joined(separator: "\n")
    }

    /* ---------- 地雷、吃的 ---------- */

    private func tabooSection(_ lv: Int) -> some View {
        let rows: [TabooFact] = TABOO.filter { (r: TabooFact) -> Bool in r.level == lv }
        return DomySection("當地人的地雷：\(TABOO_LEVEL[need: lv])") {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, r in
                prepTextRow(r.text, note: prepNote(r.result))
            }
        }
    }

    /// 現場要取號的店怎麼辦。平常收著，排隊的時候才用得到
    private var queueSection: some View {
        DomySection {
            PrepFoldRow("現場要取號的店", open: openQueue, identifier: "there-queue-fold") {
                withAnimation(Motion.expand) {
                    openQueue.toggle()
                }
            }
            if openQueue {
                ForEach(Array(QUEUE_FACTS.enumerated()), id: \.offset) { _, f in
                    prepTextRow(f.text, note: prepRowNote(f))
                }
            }
        }
    }

    /// 吃的兩段收成一列，展開才列。這兩段是先整理的清單，沒有逐條核對，寫在那一列上
    @ViewBuilder private var eatsSection: some View {
        DomySection {
            PrepFoldRow(
                "常見的菜 \(EATS.count + DISHES.count) 樣（先整理的，還沒核對）", open: openEats,
                identifier: "there-eats-fold"
            ) {
                withAnimation(Motion.expand) {
                    openEats.toggle()
                }
            }
        }
        if openEats {
            PrepPickList(title: "到首爾多半會吃的", items: EATS)
            PrepPickList(title: "比較特別、敢吃再試的", items: DISHES, footer: "店家和價格去之前自己查。")
        }
    }
}
