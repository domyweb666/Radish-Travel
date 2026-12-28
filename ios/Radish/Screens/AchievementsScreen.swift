// 成就（2026-12-10 多米：「加入成就系統」）：走到某個里程碑就翻開一張牌。
// 2026-12-28 從文字清單改成一格一張牌：達成的是翻開的牌（框跟旅行牌同一個，圖用場景圖），沒達成的是牌背，
// 下面寫名稱和走到哪。點一張打開半頁，講怎樣算達成。達成的排前面。
// 鐵則「不做成癮機制」：只有里程碑。沒有連續天數、沒有排行榜、沒有稀有度，不寫總共幾個，沒打開也不會掉什麼，也不會跳通知催。
// 全部從存檔算（RadishCore 的 milestones），復原、刪掉之後數字跟著變。
import SwiftUI

struct AchievementsScreen: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize
    /// 點開的那一張
    @State private var open: Milestone?
    /// 一張牌最少多寬。字放大跟著變寬，一排就少放一張
    @ScaledMetric(relativeTo: .subheadline) private var cell: CGFloat = TarotSize.medalMin

    var body: some View {
        let list: [Milestone] = milestonesInOrder(milestones(store.s))
        Screen("成就") {
            DomyText(milestoneLine(list), .subheadline, tone: .secondary)
                .padding(.top, -T.Space.s4)
                .accessibilityIdentifier("achievements-line")
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: T.Space.s5) {
                    ForEach(list) { (m: Milestone) in
                        row(m)
                    }
                }
            } else {
                LazyVGrid(columns: columns, alignment: .leading, spacing: T.Space.s5) {
                    ForEach(list) { (m: Milestone) in
                        tile(m)
                    }
                }
            }
            sentenceText("照你自己的步調來，沒有期限，也不會因為沒打開而少掉什麼。", .footnote, tone: .secondary)
        }
        .sheet(item: $open) { (m: Milestone) in
            MilestoneSheet(m: m, onClose: { open = nil })
                .tint(C.accent)
        }
    }

    private var columns: [GridItem] {
        return [GridItem(.adaptive(minimum: cell), spacing: T.Space.s3, alignment: .top)]
    }

    /// 一格：牌在上，名稱和走到哪在下
    private func tile(_ m: Milestone) -> some View {
        card(m) {
            VStack(spacing: T.Space.s2) {
                MilestoneCard(m: m)
                VStack(spacing: T.Space.s1) {
                    DomyText(m.title, .subheadline, weight: .semibold, align: .center)
                    DomyText(milestoneProgress(m), .footnote, tone: .secondary, align: .center, numeric: true)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    /// 輔助大字：一張一列，牌在左、字在右
    private func row(_ m: Milestone) -> some View {
        card(m) {
            HStack(spacing: T.Space.s3) {
                MilestoneCard(m: m)
                    .frame(width: TarotSize.rowCard)
                VStack(alignment: .leading, spacing: T.Space.s1) {
                    DomyText(m.title, .headline)
                    DomyText(milestoneProgress(m), .subheadline, tone: .secondary, numeric: true)
                }
                .fillLeading()
            }
        }
    }

    private func card<Label: View>(_ m: Milestone, @ViewBuilder label: () -> Label) -> some View {
        let face: Label = label()
        return Button {
            open = m
        } label: {
            face.contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(m.title)，\(milestoneProgress(m))")
        .accessibilityHint("點兩下看怎樣算達成")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("achievement-\(m.id)")
    }
}

/// 一張成就的牌：達成的翻開，沒達成的是牌背。寬由外面給
private struct MilestoneCard: View {
    let m: Milestone

    var body: some View {
        Group {
            if m.done {
                StopFace(card: milestoneFace(m), named: false)
            } else {
                TarotBack()
            }
        }
        .aspectRatio(TarotSize.cardW / TarotSize.cardH, contentMode: .fit)
        .domyElevation(T.Elevation.level1)
        .accessibilityHidden(true)
    }
}

/// 點開的那張半頁：大一點的牌、怎樣算達成、走到哪
private struct MilestoneSheet: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let m: Milestone
    let onClose: () -> Void

    var body: some View {
        SheetScaffold(m.title, onClose: onClose) {
            VStack(spacing: T.Space.s5) {
                MilestoneCard(m: m)
                    .frame(width: TarotSize.medalBig)
                VStack(spacing: T.Space.s2) {
                    DomyText(m.detail, .body, align: .center)
                        .accessibilityIdentifier("achievement-detail")
                    DomyText(milestoneProgress(m), .subheadline, tone: .secondary, align: .center, numeric: true)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .sheetHeights(typeSize.isAccessibilitySize ? [.large] : [.medium, .large])
    }
}

/// 牌面放哪張場景圖（RadishCore 的 scene-art.json，本來就有的圖）。找不到那張圖時放種類圖示
private func milestoneFace(_ m: Milestone) -> VisitedCard {
    let art: (scene: String, icon: IconKey)
    switch m.id {
    case "plan-1": art = ("h_airport", .pin)  // 起飛的飛機
    case "pull-1": art = ("h_station", .sight)  // 車站
    case "pull-30": art = ("mountain", .nature)  // 通往山頂的步道
    case "say-10": art = ("h_stationery", .art)  // 筆記本和鉛筆
    case "photo-1": art = ("g_studio", .art)  // 架好的相機
    case "photo-20": art = ("h_flea", .art)  // 相機和畫框
    case "spend-1": art = ("d_trevi", .market)  // 丟硬幣的噴泉
    case "errand-5": art = ("h_dutyfree", .shop)  // 免稅店的袋子
    case "done-1": art = ("h_ferry", .boat)  // 靠岸的渡輪
    case "done-3": art = ("g_balloon", .fun)  // 熱氣球
    case "city-3": art = ("harbour", .view)  // 港口和高樓
    case "country-3": art = ("l03_04", .view)  // 大地球
    default: art = ("fuji", .pin)
    }
    return VisitedCard(name: m.title, scene: art.scene, icon: art.icon)
}
