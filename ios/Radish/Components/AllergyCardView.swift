// 告知卡：一段當地話，點餐前拿給店員看。沒網路也能用。
// app 沒有每家店的食材資料，所以做不到幫你排除，只能幫你把話講清楚。
// 對應 mobile/src/components/AllergyCard.tsx（RadishCore 裡已經有同名的資料型別 AllergyCard，所以畫面叫 AllergyCardView）。
// 版面照線框 .uiux/03-線框/線框/A13-Allergy：當地話單獨一塊（給店員看的時候一眼看完），下面是英文、中文意思、複製、沒人核對過。
// 一站的半頁（S15）、當地須知、平常的我都用這一塊。四種卡（過敏、吃素、坐輪椅、懷孕）都用不到就什麼都不顯示。
// 2026-12-29：每個國家都有（AllergyTalk.swift），多一張吃素的；這趟寫到同行的人過敏、吃素、懷孕，也放進卡裡。
import SwiftUI
import UIKit

/// 開這幾張卡的半頁叫什麼。沒有人過敏的（吃素、坐輪椅、懷孕）不叫過敏告知卡
func foodCardTitle(_ t: Trip?, _ st: Settings) -> String {
    let words: [String] = t.map { (x: Trip) -> [String] in tripAllergyWords(x, st) } ?? st.allergy
    return words.isEmpty ? "給店員看的卡" : "過敏告知卡"
}

struct AllergyCardView: View {
    @Environment(AppStore.self) private var store
    let list: [String]
    /// 要不要放坐輪椅、懷孕那兩張。平常的我「過敏和不吃的」只講吃的，不放
    let bodies: Bool
    /// 複製過的那一段。清單改了，字就不一樣，按鈕要變回「複製」
    @State private var copiedText: String = ""

    init(list: [String], bodies: Bool = true) {
        self.list = list
        self.bodies = bodies
    }

    /// 吃不吃蛋奶。存在設定裡，備份帶得走，也會送給 AI
    private var eggs: VegEggs {
        return store.s.settings.vegEggs ?? .unsaid
    }

    /// 再點一次選著的就是不說
    private func pickEggs(_ v: VegEggs) {
        let next: VegEggs = eggs == v ? .unsaid : v
        store.setSettings { (s: inout Settings) in
            s.vegEggs = next
        }
    }

    /// 這趟在哪一國。還沒有這趟的時候，看得到卡的地方只有韓國的須知
    private var cc: String? {
        guard let trip = store.s.trip else { return SEOUL_CITY.cc }  // city-ok: 沒有這趟時，會放卡的只有首爾的須知
        return trip.cityNow.cc
    }

    /// 傳進來的，加上這趟那句寫到的
    private var words: [String] {
        guard let trip = store.s.trip else { return list }
        let more: [String] = allergyWords(in: trip.wish ?? "")
        return list + more.filter { (x: String) -> Bool in !list.contains(x) }
    }

    /// 自己吃素，或這趟有人吃素
    private var veg: Bool {
        return tripVeg(store.s.trip, store.s.settings)
    }

    /// 坐輪椅是平常的我選的；懷孕只跟著這一趟
    private var bodyKinds: [BodyCard] {
        if !bodies { return [] }
        var out: [BodyCard] = []
        if store.s.settings.body.contains(.wheelchair) { out.append(.wheelchair) }
        if let trip = store.s.trip, tripPregnant(trip) { out.append(.pregnant) }
        return out
    }

    var body: some View {
        let allergy: FoodCard? = foodAllergyCard(words, cc: cc)
        let kinds: [BodyCard] = bodyKinds
        if allergy != nil || veg || !kinds.isEmpty {
            VStack(alignment: .leading, spacing: T.Space.s5) {
                if let allergy {
                    Card {
                        face(allergy, copyId: "allergy-copy")
                        DomyText(note(allergy, sick: true), .footnote, tone: .secondary)
                    }
                }
                if veg {
                    vegBlock(vegCard(eggs, cc: cc))
                }
                ForEach(kinds, id: \.self) { (k: BodyCard) in
                    bodyBlock(k, bodyCard(k, cc: cc))
                }
            }
        }
    }

    private func bodyBlock(_ k: BodyCard, _ card: FoodCard) -> some View {
        Card {
            FieldLabel(k == .wheelchair ? "坐輪椅" : "懷孕")
            face(card, copyId: "\(k.rawValue)-copy")
            DomyText(note(card, sick: false), .footnote, tone: .secondary)
        }
    }

    private func vegBlock(_ card: FoodCard) -> some View {
        Card {
            FieldLabel("吃素：蛋和奶")
            ChipRow {
                Chip("可以", selected: eggs == .yes) {
                    pickEggs(.yes)
                }
                .accessibilityIdentifier("veg-eggs-yes")
                Chip("也不吃", selected: eggs == .no) {
                    pickEggs(.no)
                }
                .accessibilityIdentifier("veg-eggs-no")
            }
            face(card, copyId: "veg-copy")
            DomyText(note(card, sick: false), .footnote, tone: .secondary)
        }
    }

    /// 給店員看的字、英文、中文意思、複製
    @ViewBuilder
    private func face(_ card: FoodCard, copyId: String) -> some View {
        local(card)
        if let en = card.en {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                FieldLabel("英文，一起給店員看")
                DomyText(en, .body)
                    .accessibilityLabel(spoken(en, .en))
            }
        }
        if !card.lang.chinese {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                FieldLabel("中文意思")
                DomyText(card.zh, .body)
            }
        }
        DomyButton(
            copiedText == card.text ? "複製了" : "複製\(card.lang.name)", variant: .secondary, size: .compact, fullWidth: true
        ) {
            UIPasteboard.general.string = card.text
            copiedText = card.text
        }
        .accessibilityIdentifier(copyId)
    }

    private func local(_ card: FoodCard) -> some View {
        VStack(alignment: .leading, spacing: T.Space.s1) {
            FieldLabel("給店員看（\(card.lang.name)）")
            DomyText(card.text, .title2)
                .accessibilityLabel(spoken(card.text, card.lang))
        }
        .padding(.vertical, T.Space.s3)
        .padding(.horizontal, T.Space.s4 - T.Space.s1 / 2)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(C.surfaceMuted, in: RoundedRectangle(cornerRadius: T.Radius.lg, style: .continuous))
    }

    /// 開著 VoiceOver 時用那個語言念，店員用聽的也懂。中文意思在下面另外一段
    private func spoken(_ text: String, _ lang: CardLang) -> Text {
        var words: AttributedString = AttributedString(text)
        words.languageIdentifier = cardSpeech(lang)
        return Text(words)
    }

    /// 沒人核對過就直說
    private func note(_ card: FoodCard, sick: Bool) -> String {
        var out: String = ""
        if card.lang.chinese {
            out = "給店員看完，還是要問清楚。"
        } else if card.en != nil {
            out = "這段\(card.lang.name)是 app 翻的，沒有當地人核對過。給店員看的時候，英文也一起給他看。"
        } else {
            out = "這段英文是 app 寫的，沒有當地人核對過。店員不一定看得懂英文，可以再用翻譯 app 講一次。"
        }
        if sick { out += "過敏嚴重的話，出發前請找懂當地話的人確認，或帶醫師開的說明。" }
        return out
    }
}
