// 「行前」的第二段，在當地：緊急電話、跟台灣不一樣的、當地人的地雷、吃什麼。
// 對應 mobile/src/screens/PrepScreen.tsx 的 There。
// 2026-12-15（.uiux/07-實用與體驗 P7）：緊急電話搬到最前面（過敏卡下面），每列點了就撥；吃的兩段收成一列。
// 2026-12-23：多一列現場取號，收著，點了才展開（RadishCore/Hints.swift 的 QUEUE_FACTS）。
import SwiftUI
import UIKit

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

    private var allergySection: some View {
        FoodCardSection()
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

/* ---------- 給店員看的卡（每個城市都有） ---------- */

/// 過敏、吃素、坐輪椅、懷孕的卡。這趟那句寫到同行的人也算。都沒有就不佔位置
struct FoodCardSection: View {
    @Environment(AppStore.self) private var store

    private var words: [String] {
        guard let trip = store.s.trip else { return store.s.settings.allergy }
        return tripAllergyWords(trip, store.s.settings)
    }

    private var title: String {
        let list: [String] = words
        // 沒有人過敏：還有別的卡（同行的人吃素、坐輪椅、懷孕）就不能只寫你吃素
        if list.isEmpty { return onlyVeg ? "你吃素" : "給店員看的卡" }
        let mine: [String] = store.s.settings.allergy
        let own: Bool = list.allSatisfy { (x: String) -> Bool in mine.contains(x) }
        return "\(own ? "你有過敏" : "這趟有人過敏")：\(allergyList(list))"
    }

    private var chair: Bool {
        return store.s.settings.body.contains(.wheelchair)
    }

    /// 只有自己吃素那一張
    private var onlyVeg: Bool {
        let pregnant: Bool = store.s.trip.map { (x: Trip) -> Bool in tripPregnant(x) } ?? false
        return eatsVeg(store.s.settings) && !chair && !pregnant
    }

    /// 跟一站頁那張（StopAllergyEntry）同一個講法：吃的講食材，坐輪椅講階梯
    private var footer: String {
        var out: [String] = []
        if eatWarnText(store.s.trip, store.s.settings) != nil {
            out.append("我不知道每家店用了哪些食材，沒辦法幫你排除。點餐前拿給店員看，自己確認。")
        }
        if chair { out.append("入口有沒有階梯、有沒有電梯，app 沒查過。可以拿卡給店員看，先問。") }
        return out.joined(separator: "\n")
    }

    var body: some View {
        if tripHasCards(store.s.trip, store.s.settings) {
            VStack(alignment: .leading, spacing: T.Space.s2) {
                DomyText(title, .title3)
                    .padding(.horizontal, T.Space.s1)
                    .accessibilityAddTraits(.isHeader)
                AllergyCardView(list: words)
                PrepFooter(text: footer)
            }
        }
    }
}

/* ---------- 首爾以外的當地須知 ---------- */

/// 首爾以外：給店員看的卡、緊急電話、插座和錢、出發前要先填的、簽證去哪裡查（RadishCore/LocalFacts.swift）。
/// 沒整理的國家只有第一塊，直說還沒有資料
struct LocalNotes: View {
    @Environment(AppStore.self) private var store
    let trip: Trip

    var body: some View {
        // 插座、入境照從哪裡出發講（HomeFrom）。這裡讀一次，在「我」改了，開著的這一頁才會跟著換
        let _: String? = store.s.home
        FoodCardSection()
        if let f = localFacts(trip.cityNow.cc) {
            sos(f)
            basics(f)
            entry(f)
            PrepSourcesButton(title: "\(f.country)這一段的來源", facts: localSources(f, trip))
        } else {
            DomyText("\(NO_PACK_TEXT)。緊急電話、插座、要不要先填入境資料，出發前自己查。", .body, tone: .secondary)
                .accessibilityIdentifier("notes-no-pack")
        }
    }

    private func sos(_ f: LocalFacts) -> some View {
        PrepSection("緊急電話", hint: f.cc == HomeFrom.now ? nil : "只能上網的 eSIM 打不了一般電話。") {
            ForEach(localSos(f), id: \.number) { (x: SosCall) in
                LocalCallRow(label: x.label, number: x.number)
            }
            if let missing = localSosMissing(f) {
                prepTextRow(missing)
            }
            // 台灣外交部的專線，別的護照用不到
            if f.cc != "TW" && HomeFrom.taiwan {
                OutLinkRow(
                    "在國外出事找外交部", link: HELP_LINK, host: bookHost(HELP_LINK), note: "旅外國人急難救助的電話在這一頁，先存起來",
                    identifier: "sos-mofa")
            }
        }
    }

    private func basics(_ f: LocalFacts) -> some View {
        PrepSection("插座和錢") {
            prepTextRow(plugLine(f))
            prepTextRow(coinLine(f))
            if let tax = stayTaxLine(f.cc) {
                prepTextRow(tax.text)
            }
        }
    }

    @ViewBuilder private func entry(_ f: LocalFacts) -> some View {
        // 在自己住的地方玩就沒有入境；從香港、新加坡去台灣的有。人已經到了也不用再看
        if f.cc != HomeFrom.now && !entryOver(trip, store.phase) {
            PrepSection("入境", footer: "規定會改，出發前到官方頁再看一次。") {
                ForEach(localForms(trip), id: \.id) { (x: LocalForm) in
                    prepTextRow(x.text)
                }
                if let line = localFormsNote(f.cc) {
                    prepTextRow(line)
                }
                if HomeFrom.taiwan {
                    prepTextRow("要不要簽證、能待幾天會變，先查外交部領事事務局。")
                }
            }
            EntryLinks(trip: trip)
        }
    }
}

/// 官方頁的連結，一條一列。沒有就不佔位置。當地須知和行李箱都用
struct EntryLinks: View {
    @Environment(AppStore.self) private var store
    let trip: Trip

    var body: some View {
        // 列哪幾條照從哪裡出發，改了要跟著重畫（同 LocalNotes）
        let _: String? = store.s.home
        let list: [(name: String, url: String)] = entryLinks(trip)
        if !list.isEmpty {
            DomySection("官方頁") {
                ForEach(list.indices, id: \.self) { (i: Int) in
                    let link: String = list[i].url
                    OutLinkRow(list[i].name, link: link, host: bookHost(link), identifier: "entry-link-\(i)")
                }
            }
        }
    }
}

/// 點了就撥的一列。首爾那種（CallRow）會把 0 開頭的換成韓國的 +82，澳洲的 000 不能用它
private struct LocalCallRow: View {
    let label: String
    let number: String

    var body: some View {
        Button {
            let digits: String = number.filter { (ch: Character) -> Bool in ch.isNumber }
            guard !digits.isEmpty, let url = URL(string: "tel:\(digits)") else { return }
            UIApplication.shared.open(url)
        } label: {
            HStack(spacing: T.Space.s3) {
                VStack(alignment: .leading, spacing: T.Space.s1) {
                    DomyText(label, .body)
                    DomyText(number, .subheadline, tone: .strong)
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
        .accessibilityLabel("\(label)，\(number)")
        .accessibilityHint("點了打電話")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("sos-\(number)")
    }
}
