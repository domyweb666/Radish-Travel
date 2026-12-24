// 先辦這幾件：出發前最多三列，每列寫做什麼、哪天。左邊圓圈標成辦好了，右邊點了看那一件。
// 2026-12-24 介面重新規劃片 1：從檢查這趟最上面那張白卡搬出來，放在準備最上層；片 8 的今日也用這一份。
// 哪幾件、順序、哪天都是 RadishCore/JourneyPrep.swift 的 prepSteps 算的，這裡只管畫和打勾。
// 不數還有幾件、不寫做了幾成（產品鐵則：不做成癮機制）。出發之後、都辦好了就整塊不出現。
import SwiftUI

/// 先辦這幾件的那一份，照急迫排好。準備最上層和今日（出發前）都從這裡拿，兩邊才不會對不起來。只有出發前才有。
/// 沒有整理好資料的城市不查核對資料：那份是首爾的，站的代號撞到的話會寫出別的地方的開賣日。查不到就照實寫「出發前」
@MainActor
func prepStepsNow(_ store: AppStore, _ trip: Trip) -> [PrepStep] {
    guard case .plan? = store.phase else { return [] }
    if trip.hasPack {
        return prepSteps(trip, store.s.checks, store.tripToday, now: store.tripNowDate)
    }
    return prepSteps(
        trip, store.s.checks, store.tripToday, now: store.tripNowDate,
        fact: { (_: String) -> PlaceFact? in nil })
}

struct PrepNextList: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav
    let trip: Trip
    /// 剛標成辦好了、提示條還在：畫面上那幾列先留在原位（圓圈打了勾），按錯了再點一次就退回去；
    /// 提示條收掉才換成後面的事。不留的話一點下去那一列就不見，下一列補到手指底下
    @State private var held: [PrepStep]? = nil

    /// 一列多高：線框 Prep 的 64
    private static let rowHeight: CGFloat = T.Size.row + T.Space.s3

    /// 還沒辦的全部。只有出發前才有
    private var all: [PrepStep] {
        return prepStepsNow(store, trip)
    }

    /// 畫面上那幾列
    private var rows: [PrepStep] {
        return held ?? Array(all.prefix(PREP_STEPS_SHOWN))
    }

    var body: some View {
        let shown: [PrepStep] = rows
        if !shown.isEmpty {
            VStack(alignment: .leading, spacing: T.Space.s2) {
                DomyText("先辦這幾件", .headline)
                    .padding(.horizontal, T.Space.s1)
                    .accessibilityAddTraits(.isHeader)
                DomySection(footer: hasMore(shown) ? "其他的在「行李箱」裡。" : nil) {
                    ForEach(shown, id: \.id) { (x: PrepStep) in
                        row(x)
                    }
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("check-next")
            .onChange(of: store.notice?.id) { (_: Int?, now: Int?) in
                // 提示條收掉了，剛標的那幾列才換掉
                if now == nil && held != nil {
                    withAnimation(Motion.change) {
                        held = nil
                    }
                }
            }
            .onChange(of: trip.id) { (_: String?, _: String?) in
                // 換了一趟：留著的是上一趟的事
                held = nil
            }
        }
    }

    /// 這幾列以外還有沒辦的。只講有，不講幾件
    private func hasMore(_ shown: [PrepStep]) -> Bool {
        return all.contains { (a: PrepStep) -> Bool in
            !shown.contains { (r: PrepStep) -> Bool in r.id == a.id }
        }
    }

    /// 這一件是要先訂的站的話，是哪一站。要辦的事、行李是 nil
    private func bookStop(_ x: PrepStep) -> Stop? {
        return allItems(trip).first { (f: Found) -> Bool in bookKey(f.it.id) == x.id }?.it
    }

    private func isDone(_ x: PrepStep) -> Bool {
        return store.s.checks[x.id] == true
    }

    /* ---------- 一列 ---------- */

    /// 左邊圓圈只管標成辦好了，右邊整塊進去看那一件。兩顆分開，點圓圈不會跳頁
    private func row(_ x: PrepStep) -> some View {
        let done: Bool = isDone(x)
        return HStack(alignment: .center, spacing: 0) {
            Button {
                mark(x)
            } label: {
                CheckCircle(checked: done)
                    .padding(.leading, T.Space.s4)
                    .padding(.trailing, T.Space.s3)
                    .frame(minHeight: PrepNextList.rowHeight)
                    .frame(maxHeight: .infinity)
                    .contentShape(Rectangle())
            }
            .buttonStyle(RowPressStyle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(x.title)，標成辦好了")
            .accessibilityValue(done ? "辦好了" : "還沒辦")
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("check-next-mark-\(x.id)")
            Button {
                open(x)
            } label: {
                HStack(spacing: T.Space.s3) {
                    VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
                        DomyText(x.title, .headline, tone: done ? .secondary : .primary)
                        DomyText(x.when, .footnote, tone: .secondary)
                    }
                    .fillLeading()
                    Chevron()
                }
                .padding(.vertical, T.Space.s3)
                .frame(minHeight: PrepNextList.rowHeight)
                .padding(.trailing, T.Space.s4)
                .contentShape(Rectangle())
            }
            .buttonStyle(RowPressStyle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(x.title)，\(x.when)")
            .accessibilityHint(bookStop(x) == nil ? "打開檢查這趟" : "打開這一站")
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("check-next-\(x.id)")
        }
        // 字放大、右邊折成好幾行時，圓圈那一格跟著一樣高，按下去的底色才是整列
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, -T.Space.s4)
    }

    /* ---------- 動作 ---------- */

    /// 點圓圈。要先訂的站走 markBooked（提示條有復原）；要辦的事、行李打勾，跟檢查這趟裡那個勾是同一個。
    /// 勾是使用者自己打的，提示條只講標了，不講成 app 確認過
    private func mark(_ x: PrepStep) {
        let was: Bool = isDone(x)
        if held == nil {
            held = rows
        }
        if let stop = bookStop(x) {
            store.markBooked(stop.id, stop.n)
            return
        }
        let key: String = x.id
        let title: String = x.title
        store.act { (d: inout AppState) -> String? in
            d.checks[key] = !was
            return was ? "改回還沒辦：\(title)。" : "標成辦好了：\(title)。"
        }
    }

    /// 點右邊：要先訂的站進那一站（怎麼訂在那裡），其他的進檢查這趟（整張清單和官方頁在那裡）
    private func open(_ x: PrepStep) {
        if let stop = bookStop(x) {
            nav.push(.stop(id: stop.id))
        } else {
            nav.push(.check)
        }
    }
}
