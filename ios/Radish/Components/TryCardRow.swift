// 今日（旅途中）的一列「今天試試看」（2026-12-24 介面重新規劃片 11，畫面規格的 TodayCard）：
// 白卡一整張能點，左邊一張小牌背，中間兩行字，右邊箭頭；點了開半頁（Sheets/TryCardSheet.swift）。
// 放在今日「今晚」下面；白天沒有「今晚」，就直接接在「記一筆／附近還有什麼」下面。出發前、回來後沒有這一列。
// 不做成癮機制：這一列不放紅點、不寫張數、不寫連續幾天，也不發通知叫人來翻。
// 半頁自己開（不走 Sheets 總管）：它不改行程，沒有別的畫面要打開它。
import SwiftUI

/// 牌背、大牌只用在這裡的尺寸
enum TryLook {
    static let markWidth: CGFloat = 36  // domy-ignore: 小牌背的寬，照畫面規格 TodayCard
    static let markHeight: CGFloat = 46  // domy-ignore: 小牌背的高，照畫面規格 TodayCard
    static let frameLine: CGFloat = 2  // domy-ignore: 牌背裡那一圈白框，照畫面規格「牌的長相」
    static let cardHeight: CGFloat = 200  // domy-ignore: 大牌最少多高。牌背和翻開一樣高，翻的時候下面的按鈕不會跳
}

/// 小牌背：橘底、裡面一圈白框。不放蘿蔔人（多米明講不要）。
/// 牌是內容不是介面，白框淺深色都用同一個白（RadishColors.big）
struct TryBackMark: View {
    var body: some View {
        RoundedRectangle(cornerRadius: T.Radius.sm, style: .continuous)
            .fill(C.bright)
            .frame(width: TryLook.markWidth, height: TryLook.markHeight)
            .overlay {
                RoundedRectangle(cornerRadius: T.Radius.sm / 2, style: .continuous)
                    .strokeBorder(RadishColors.big, lineWidth: TryLook.frameLine)
                    .padding(T.Space.s1)
            }
            .accessibilityHidden(true)
    }
}

struct TryCardRow: View {
    private let trip: Trip

    @Environment(AppStore.self) private var store
    @State private var showing: Bool = false

    init(trip: Trip) {
        self.trip = trip
    }

    var body: some View {
        // 牌庫讀不到、這趟一張都出不了，就不放這一列
        if !tryCardsFor(trip).isEmpty {
            Button {
                showing = true
            } label: {
                HStack(alignment: .center, spacing: T.Space.s3) {
                    TryBackMark()
                    VStack(alignment: .leading, spacing: T.Space.s1) {
                        DomyText("今天試試看", .headline)
                        DomyText(sentenceGlued("翻一張小事來做，不想做就換"), .footnote, tone: .secondary)
                    }
                    .fillLeading()
                    Chevron()
                }
                .padding(.vertical, T.Space.s3)
                .padding(.horizontal, T.Space.s4)
                .frame(minHeight: T.Size.touch)
                .background(C.surface, in: RoundedRectangle(cornerRadius: T.Radius.xl, style: .continuous))
                .contentShape(Rectangle())
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel("今天試試看，翻一張小事來做，不想做就換")
            .accessibilityIdentifier("today-try")
            .sheet(isPresented: $showing) {
                TryCardSheet(onClose: { showing = false })
                    .environment(store)
                    .tint(C.accent)
            }
        }
    }
}
