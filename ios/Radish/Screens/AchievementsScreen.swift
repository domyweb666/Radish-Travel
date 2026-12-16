// 成就（2026-12-10 多米：「加入成就系統」）：走到某個里程碑就亮起來。
// 鐵則「不做成癮機制」：只有里程碑。沒有連續天數、沒有排行榜、沒有稀有度，沒打開也不會掉什麼，也不會跳通知催。
// 全部從存檔算（RadishCore 的 milestones），復原、刪掉之後數字跟著變。
import SwiftUI

struct AchievementsScreen: View {
    @Environment(AppStore.self) private var store

    private var list: [Milestone] { milestones(store.s) }

    var body: some View {
        Screen("成就") {
            DomyText(milestoneLine(list), .subheadline, tone: .secondary)
                .padding(.top, -T.Space.s4)
                .accessibilityIdentifier("achievements-line")
            let done: [Milestone] = list.filter { $0.done }
            let left: [Milestone] = list.filter { !$0.done }
            if !done.isEmpty {
                DomySection("達成了") {
                    ForEach(done) { (m: Milestone) in
                        row(m)
                    }
                }
            }
            if !left.isEmpty {
                DomySection("還沒", footer: "照你自己的步調來，沒有期限，也不會因為沒打開而少掉什麼。") {
                    ForEach(left) { (m: Milestone) in
                        row(m)
                    }
                }
            }
        }
    }

    /// 達成的寫一般黑字加打勾，不用產品色（產品色留給能按的）；還沒的寫走到哪
    private func row(_ m: Milestone) -> some View {
        TextRow(m.title, note: m.detail) {
            if m.done {
                HStack(spacing: T.Space.s1) {
                    Image(systemName: "checkmark")
                        .font(T.TypeScale.footnote.font.weight(.semibold))
                        .foregroundStyle(C.textPrimary)
                        .accessibilityHidden(true)
                    DomyText("達成", .subheadline)
                }
            } else {
                DomyText("\(min(m.have, m.goal)) / \(m.goal)", .subheadline, tone: .secondary, numeric: true)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("achievement-\(m.id)")
    }
}
