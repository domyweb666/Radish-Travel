// 「行前」的第三段，回程：行李怎麼裝、哪些不能帶、買什麼回去。
// 對應 mobile/src/screens/PrepScreen.tsx 的 Back。
// 2026-12-15：「裝行李箱之前」排到伴手禮上面（不能帶的先看）；整段還沒核對改成每段標題下面一行，不再用警告框和每列的「未核對」。
import SwiftUI

/// 回程：行李怎麼裝、哪些不能帶、買什麼回去。全部還沒核對，每段標題下面講清楚
struct PrepBack: View {
    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s6) {
            PrepSection(
                "裝行李箱之前", hint: "先整理的提醒，還沒核對。",
                footer: "入境規定會改，回程前請看農業部動植物防疫檢疫署和財政部關務署的官方頁。"
            ) {
                ForEach(Array(GIFT_RULES.enumerated()), id: \.offset) { _, r in
                    TextRow(r)
                }
            }
            PrepPickList(title: "伴手禮", items: GIFTS, hint: "先整理的清單，還沒核對，價錢和在哪買自己查。")
        }
    }
}
