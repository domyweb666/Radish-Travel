// 告知卡：一段當地話，點餐前拿給店員看。沒網路也能用。
// app 沒有每家店的食材資料，所以做不到幫你排除，只能幫你把話講清楚。
// 對應 mobile/src/components/AllergyCard.tsx（RadishCore 裡已經有同名的資料型別 AllergyCard，所以畫面叫 AllergyCardView）。
// 版面照線框 .uiux/03-線框/線框/A13-Allergy：當地話單獨一塊（給店員看的時候一眼看完），下面是英文、中文意思、複製、沒人核對過。
// 一站的半頁（S15）、當地須知、平常的我都用這一塊。過敏和吃素都沒設就什麼都不顯示。
// 2026-12-29：每個國家都有（AllergyTalk.swift），多一張吃素的；這趟寫到同行的人過敏，也放進卡裡。
import SwiftUI
import UIKit

struct AllergyCardView: View {
    @Environment(AppStore.self) private var store
    let list: [String]
    /// 複製過的那一段。清單改了，字就不一樣，按鈕要變回「複製」
    @State private var copiedText: String = ""
    /// 吃不吃蛋奶，只有這張卡用。平常的我沒有這一格，選過就記在這支手機
    @AppStorage("vegEggs") private var eggs: VegEggs = .unsaid

    init(list: [String]) {
        self.list = list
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

    private var veg: Bool {
        return eatsVeg(store.s.settings)
    }

    var body: some View {
        let allergy: FoodCard? = foodAllergyCard(words, cc: cc)
        if allergy != nil || veg {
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
            }
        }
    }

    private func vegBlock(_ card: FoodCard) -> some View {
        Card {
            FieldLabel("吃素：蛋和奶")
            ChipRow {
                Chip("可以", selected: eggs == .yes) {
                    eggs = eggs == .yes ? .unsaid : .yes
                }
                .accessibilityIdentifier("veg-eggs-yes")
                Chip("也不吃", selected: eggs == .no) {
                    eggs = eggs == .no ? .unsaid : .no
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
                .accessibilityLabel("\(card.lang.name)告知卡。中文意思：\(card.zh)")
        }
        .padding(.vertical, T.Space.s3)
        .padding(.horizontal, T.Space.s4 - T.Space.s1 / 2)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(C.surfaceMuted, in: RoundedRectangle(cornerRadius: T.Radius.lg, style: .continuous))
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
