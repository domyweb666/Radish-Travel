// 旅途中的「下一站」卡：今日分頁和這趟分頁（旅途中的今天）放的同一張。
// 2026-12-15 打底：從 Screens/TripScreenParts.swift 原封不動搬過來，只有挑哪一站改成問 Now.swift 的 nextStopId。
// 對應 mobile/src/screens/TripScreen.tsx 裡的 NextStop。
import SwiftUI

/// 剛拔起來的那一站
private struct PulledStop: Identifiable {
    let id: UUID = UUID()
    let name: String
    let size: StopSize
    let line: String
}

/// 核對狀態短的說法，放在下一站卡那一行後面：「看過官方頁」「二手資料」「未核對」。日期在一站頁
private func sourceWord(_ s: FactStatus) -> String {
    switch s {
    case .official: return "看過官方頁"
    case .second: return "二手資料"
    case .none: return "未核對"
    }
}

/// 旅途中的下一站卡（線框 A2，改版研究 2026-11-28 第 4 項）。「這站不去」在卡的右上角，跟會改行程的按鈕拉開（02-流程 9-1）；
/// 點站名進一站；再來是須知（帶核對狀態）、交通、給司機看和找路兩顆，最下面是拔起來。
/// 那天或那個時段不開、手機又算得出移到哪裡時，找路下面多一塊淡紅區：狀況、修法為什麼可行、移過去那一顆當主鈕，
/// 拔起來退成次要（多米 2026-12-09 決定 1）。卡外面是之後那一站和附近還有什麼
struct TripNextStop: View {
    let trip: Trip
    let day: Int

    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav
    // 剛拔起來的那一站。有值的時候整個畫面是拔蘿蔔的那一下
    @State private var pulled: PulledStop? = nil
    /// 給司機看的那一站。有值的時候是全螢幕的韓文名稱
    @State private var driver: Stop? = nil
    /// 按了「這站不去」、要問只這次還是以後不排的那一站。跟一站頁同一個半頁
    @State private var dropping: Stop? = nil
    /// 半頁收起來之後才做的事。半頁還開著就改行程，這張卡會在收半頁的同時換成下一站，兩個動畫會撞在一起
    @State private var afterDrop: (() -> Void)? = nil

    /// 旅途中的現在。修法不放已經過了的時段，按下去移站時 moveItem 也照這個擋
    private var now: TripNow? {
        guard let phase = store.phase else { return nil }
        return tripNow(chatClock(phase))
    }

    /// 下一站在這天清單裡的位置。挑哪一站問 nextStopId（Now.swift），這張卡自己不挑
    private func nextIndex(_ all: [Found]) -> Int? {
        guard let id = nextStopId(trip, now) else { return nil }
        return all.firstIndex { (x: Found) -> Bool in x.it.id == id }
    }

    var body: some View {
        let all: [Found] = dayStops(trip, day)
        let at: Int? = nextIndex(all)
        let next: Found? = at.map { (i: Int) -> Found in all[i] }
        // 卡外面「之後」那一列：下一站後面第一個還沒拔的
        let after: Found? = at.flatMap { (i: Int) -> Found? in
            all[(i + 1)...].first { (x: Found) -> Bool in x.it.status == .kept }
        }
        return VStack(alignment: .leading, spacing: T.Space.s3) {
            Card {
                if let next {
                    nextStop(next, all)
                } else if all.isEmpty && dayOnRoad(trip, day) {
                    DomyText("今天都在路上", .title2)
                    DomyText("抵達前、離開後的時段不排東西。", .body, tone: .secondary)
                } else if all.isEmpty {
                    // 一站都沒排，沒有東西可以拔，不能說都拔完了
                    DomyText("今天沒有排站", .title2)
                    DomyText("時間是你的。想找地方，看看下面「附近還有什麼」。", .body, tone: .secondary)
                } else {
                    DomyText("今天的都拔完了", .title2)
                    DomyText("剩下的時間是你的。", .body, tone: .secondary)
                }
            }
            .fullScreenCover(item: $driver) { (it: Stop) in
                DriverView(name: it.n, kr: it.kr, addr: factOf(it.id)?.addr)
            }
            .sheet(item: $dropping, onDismiss: runAfterDrop) { (it: Stop) in
                StopDropPane(
                    it: it, choices: learnChoices(it, store.s.settings),
                    onPick: { (choice: LearnChoice?) -> Void in
                        let id: String = it.id
                        afterDrop = { drop(id, choice) }
                        dropping = nil
                    },
                    onClose: { dropping = nil }
                )
                .environment(store)
                .environment(sheets)
                .environment(nav)
                .tint(C.accent)
            }
            if let after {
                afterRow(after)
            }
            DomyButton("附近還有什麼", variant: .secondary, size: .compact) {
                sheets.open(.nearby(day: day))
            }
            .accessibilityIdentifier("next-nearby")
        }
        .fullScreenCover(item: $pulled) { (p: PulledStop) in
            PullMoment(name: p.name, size: p.size, line: p.line) {
                setPulled(nil)
            }
            .presentationBackground(Color.clear)
        }
    }

    /// 拔蘿蔔那一下自己淡入淡出，所以開和關都不要系統的滑入動畫
    private func setPulled(_ next: PulledStop?) {
        var quiet: Transaction = Transaction()
        quiet.disablesAnimations = true
        withTransaction(quiet) {
            pulled = next
        }
    }

    @ViewBuilder
    private func nextStop(_ next: Found, _ all: [Found]) -> some View {
        let it: Stop = next.it
        let fix: StopFix? = stopFix(trip, it.id, now)
        HStack(alignment: .center, spacing: T.Space.s2) {
            DomyText("下一站・\(PART[need: next.s.part])・\(areaOf(it))", .footnote, tone: .secondary)
                .fillLeading()
            Button {
                skip(it)
            } label: {
                DomyText("這站不去", .subheadline, tone: .strong, lines: 1)
                    .frame(minHeight: T.Size.touch)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            // 只縮按鈕的高度：左邊字放大、換行的時候，上下才不會貼到卡邊和站名
            .padding(.vertical, -T.Space.s2)
            .accessibilityIdentifier("next-skip")
        }
        titleButton(it)
        warns(next, fixed: fix != nil)
        tipLine(it)
        DomyText(legText(next, all), .subheadline, tone: .secondary)
        if !it.kr.isEmpty {
            // 給司機看在左、找路在右，跟一站頁同一個順序（多米 2026-12-09 決定 7）。字級放大時兩顆放不下，改成一顆一列
            PairLayout(spacing: T.Space.s2) {
                DomyButton("給司機看", variant: .secondary, size: .compact, fullWidth: true) {
                    driver = it
                }
                .accessibilityIdentifier("next-driver")
                DomyButton("用 Naver 找路", variant: .secondary, size: .compact, fullWidth: true) {
                    openNaver(it.kr)
                }
                .accessibilityIdentifier("next-naver")
            }
        }
        if let fix {
            fixBlock(next, fix)
        }
        DomyButton("去過了，拔起來", variant: fix == nil ? .primary : .secondary, fullWidth: true, haptic: false) {
            pull(it)
        }
        .accessibilityIdentifier("next-pull")
    }

    /// 今天去不了的原因；去得了的話，排的時段不開、今天要注意的，各一行疊在一起。
    /// 算得出修法的時候，不開的那句改寫在下面的淡紅區，這裡只留要注意的
    @ViewBuilder
    private func warns(_ next: Found, fixed: Bool) -> some View {
        let it: Stop = next.it
        let shut: StopShut? = fixed ? nil : stopShut(trip, it, next.s.day, store.phase)
        let partShut: String? = fixed ? nil : stopPartShut(trip, it, next.s, store.phase)
        let caution: String? = stopCaution(trip, it, next.s.day, store.phase)
        if let shut {
            WarnTag(shut.gone ? shut.why : "今天\(kindWords(it.c).shut)：\(shut.why)")
                .accessibilityIdentifier("next-closed")
        } else if partShut != nil || caution != nil {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                if let partShut {
                    WarnTag(partShut)
                        .accessibilityIdentifier("next-part-closed")
                }
                if let caution {
                    WarnTag("今天要注意：\(caution)")
                        .accessibilityIdentifier("next-caution")
                }
            }
        }
    }

    /// 須知一行，放在交通上面，後面帶核對到哪裡（改版研究 R07）。沒有須知就講沒有，灰字、不能按
    @ViewBuilder
    private func tipLine(_ it: Stop) -> some View {
        if let tip = tipOf(it) {
            HStack(alignment: .firstTextBaseline, spacing: T.Space.s2) {
                DomyText(tip.text, .subheadline)
                    .fillLeading()
                DomyText(sourceWord(tip.status), .caption, tone: .secondary, lines: 1)
                    .fixedSize()
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("next-tip")
        } else {
            DomyText("這一站還沒有須知", .subheadline, tone: .secondary)
                .accessibilityIdentifier("next-tip")
        }
    }

    /// 出狀況時的淡紅區：第一行狀況，第二行修法為什麼可行加來源，下面是移過去那一顆（主鈕）和「手機算的」。
    /// 移站本來就能復原，不加確認框
    private func fixBlock(_ next: Found, _ fix: StopFix) -> some View {
        let it: Stop = next.it
        let shut: StopShut? = stopShut(trip, it, next.s.day, store.phase)
        let what: String =
            shut.map { (s: StopShut) -> String in "今天\(kindWords(it.c).shut)：\(s.why)" }
            ?? stopPartShut(trip, it, next.s, store.phase) ?? ""
        let source: String = sourceWord(factOf(it.id)?.status ?? FactStatus.none)
        return VStack(alignment: .leading, spacing: T.Space.s2) {
            HStack(alignment: .firstTextBaseline, spacing: T.Space.s2) {
                Image(systemName: shut == nil ? "clock" : "calendar")
                    .font(T.TypeScale.footnote.font.weight(.semibold))
                    .foregroundStyle(C.destructive)
                    .accessibilityHidden(true)
                DomyText(what, .subheadline, tone: .destructive)
                    .fillLeading()
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(shut == nil ? "next-part-closed" : "next-closed")
            HStack(alignment: .firstTextBaseline, spacing: T.Space.s2) {
                DomyText(fix.why, .subheadline)
                    .fillLeading()
                DomyText(source, .caption, tone: .secondary, lines: 1)
                    .fixedSize()
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("next-fix-why")
            HStack(alignment: .center, spacing: T.Space.s3) {
                DomyButton(fix.title, fullWidth: true) {
                    applyFix(it, fix)
                }
                .accessibilityIdentifier("next-fix")
                DomyText("手機算的", .caption, tone: .secondary, lines: 1)
                    .fixedSize()
            }
        }
        .padding(T.Space.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(C.destructiveSoft, in: RoundedRectangle(cornerRadius: T.Radius.md, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("next-fix-block")
    }

    /// 站名那一塊，點了進一站（S06）
    private func titleButton(_ it: Stop) -> some View {
        Button {
            nav.push(.stop(id: it.id))
        } label: {
            HStack(spacing: T.Space.s3) {
                CatIcon(it)
                VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
                    DomyText(it.n, .title2)
                    if !it.kr.isEmpty {
                        DomyText(it.kr, .subheadline, tone: .secondary)
                    }
                }
                .fillLeading()
                Chevron()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel("下一站，\(it.n)，看這一站")
        .accessibilityIdentifier("next-detail")
    }

    /// 從上一站（第一站是從住的地方）過來怎麼去、大概多久。手機算的，一律帶（估）
    private func legText(_ next: Found, _ all: [Found]) -> String {
        let legs: [Leg?] = dayLegs(trip, store.s.settings, day)
        let found: Int? = all.firstIndex { (x: Found) -> Bool in x.it.id == next.it.id }
        let at: Int = found ?? 0
        let from: String = at == 0 ? "住的地方" : all[at - 1].it.n
        if at < legs.count, let l = legs[at] {
            return "從\(from)・\(l.mode)・\(l.min) 分鐘（估）"
        }
        return "從\(from)過去的距離不明，到時候查地圖"
    }

    /// 下一站之後的那一站，點了進一站
    private func afterRow(_ x: Found) -> some View {
        Button {
            nav.push(.stop(id: x.it.id))
        } label: {
            HStack(spacing: T.Space.s3) {
                DomyText("之後・\(PART[need: x.s.part])・\(x.it.n)", .subheadline)
                    .fillLeading()
                Chevron()
            }
            .padding(.vertical, T.Space.s3)
            .padding(.horizontal, T.Space.s4)
            .frame(minHeight: T.Size.touch)
            .background(C.surface, in: RoundedRectangle(cornerRadius: T.Radius.lg, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityIdentifier("next-after")
    }

    private func pull(_ it: Stop) {
        let id: String = it.id
        let name: String = it.n
        let line: String = PULL_LINES.randomElement() ?? ""
        setPulled(PulledStop(name: name, size: it.s, line: line))
        store.act(undoable: true, animated: false) { (d: inout AppState) -> String? in
            if var trip = d.trip, let x = findItem(trip, id) {
                trip.slots[x.si].items[x.ii].status = .pulled
                d.trip = trip
            }
            return "「\(name)」拔起來了。點那一站可以寫一句、加照片。"
        }
    }

    /// 照算好的修法移過去。跟移到別的時段同一條規則（moveItem），按下那一刻的時段過了就不移，講原因
    private func applyFix(_ it: Stop, _ fix: StopFix) {
        let id: String = it.id
        let name: String = it.n
        let day: Int = fix.day
        let part: Part = fix.part
        let title: String = fix.title
        let at: TripNow? = now
        store.act(undoable: true) { (d: inout AppState) -> String? in
            guard var trip = d.trip else { return nil }
            let err: String? = moveItem(&trip, id, day, part, at)
            d.trip = trip
            if let err { return err }
            return "「\(name)」\(title)了。"
        }
    }

    /// 「這站不去」：跟一站頁右上那一顆同一個動作。有「以後不排」可以選就開同一個半頁問；
    /// 自己加的、AI 加的沒得選，直接放到下次再來，提示條上有復原
    private func skip(_ it: Stop) {
        if learnChoices(it, store.s.settings).isEmpty {
            drop(it.id, nil)
        } else {
            dropping = it
        }
    }

    private func runAfterDrop() {
        let f: (() -> Void)? = afterDrop
        afterDrop = nil
        f?()
    }

    private func drop(_ id: String, _ choice: LearnChoice?) {
        Haptic.impact(.light)
        store.act(undoable: true) { (d: inout AppState) -> String? in
            return dropStop(&d, id, choice)
        }
    }
}
