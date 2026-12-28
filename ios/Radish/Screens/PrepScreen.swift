// 原本「行前」分頁的四段共用的小元件。四段現在拆到推進頁（TripPages.swift）：
// 出發前 → 行李箱那一頁（PrepBefore）、在當地 → 當地須知（PrepThere）、回程 → 回程和退稅（PrepBack）、花費 → 花費（PrepCost）。
// 2026-12-24 介面重新規劃片 1：過了公告期限要再查的那幾條（PrepLateBanners）抽到這裡，準備最上層和行李箱那一頁共用。
// 每一條只留一行短的核對狀態；完整的來源收在「看每一條的來源」。
// 2026-12-15：還沒核對的不再一條一條寫「未核對」，改成段落標題下面一行（PREP_UNCHECKED_HINT），進來第一眼就看得到。
// 對應 mobile/src/screens/PrepScreen.tsx。
import SwiftUI

/// 還沒核對的：沒寫核對日期，或狀態就是未核對（別的城市那份有寫整理的日期，那不是核對日期）
private func prepUnchecked(_ f: Fact) -> Bool {
    return f.checked.isEmpty || f.status == "未核對"
}

/// 列上只放短的：二手資料 2026/11/14，或是未核對。日期帶年份，跟一站頁的 factLabel 同一種寫法
func prepFactShort(_ f: Fact) -> String {
    if prepUnchecked(f) { return "未核對" }
    return "\(statusWord(f.status)) \(factYearDay(f.checked))"
}

/// 還沒核對的那幾條共用的一句，放在段落標題下面第一行
let PREP_UNCHECKED_HINT: String = "沒寫來源的是先整理的提醒，還沒核對。"

/// 列上的小字：核對過的寫「二手資料 2026/11/14」，還沒核對的不寫（那一段標題下面統一講）
func prepRowNote(_ f: Fact) -> String? {
    if prepUnchecked(f) { return nil }
    return prepFactShort(f)
}

/// 這一段要不要放 PREP_UNCHECKED_HINT：裡面有還沒核對的才放
func prepMixedHint(_ facts: [Fact]) -> String? {
    let blank: Int = facts.filter { (f: Fact) -> Bool in prepUnchecked(f) }.count
    return blank > 0 ? PREP_UNCHECKED_HINT : nil
}

func prepFactFull(_ f: Fact) -> String {
    if f.checked.isEmpty { return "還沒核對過，沒有來源" }
    return "\(prepFactShort(f))・來源：\(f.source)"
}

/// 檢查表、地雷的每一條在 TS 都是 Fact 多幾欄；Swift 是不同的型別，要一起列來源時先轉成 Fact
/// 檢查表的字跟著出發日期走，核對狀態和來源跟著換。start 是這趟到的那天，沒有這趟就用原本的
func prepFact(_ r: CheckItem, _ start: String? = nil) -> Fact {
    let plain: Fact = Fact(text: r.text, status: r.status, checked: r.checked, source: r.source)
    return datedFact(r.id, plain, start)
}

func prepFact(_ r: TabooFact) -> Fact {
    return Fact(text: r.text, status: r.status, checked: r.checked, source: r.source)
}

/// TS 的 TextRow 碰到空字串的 note 不會畫；Swift 的 TextRow 只看是不是 nil，所以空的先轉成 nil
func prepNote(_ text: String?) -> String? {
    guard let text, !text.isEmpty else { return nil }
    return text
}

/// 這幾頁的長句裡，截圖看到從中間斷開的詞（「財／政部」「海／關」「確／認」）。長的排前面，先黏了短的就對不到長的
private let PREP_WORDS: [String] = [
    "財政部關務署", "電子入境卡", "入境卡", "官網", "行李箱", "訂票頁", "訂位頁", "行李", "海關", "確認", "公告", "維護", "註冊",
]

/// 準備這幾頁的字：照 sentenceGlued 黏，再黏住日期的「1/7（四）」、金額的「NT$ 25,920」和 PREP_WORDS。
/// 只給畫面用，念給 VoiceOver 的照原字
func prepGlued(_ text: String) -> String {
    var out: String = sentenceGlued(text)
    for word in PREP_WORDS {
        out = out.replacingOccurrences(of: word, with: nameGlued(word))
    }
    return out
        .replacingOccurrences(of: "NT$ ", with: "NT$\u{00A0}")
        .replacingOccurrences(
            of: "([0-9])（([一二三四五六日])）", with: "$1\u{2060}（\u{2060}$2\u{2060}）", options: .regularExpression)
}

/// 這幾頁只有字的一列。畫面上的字黏過，念的照原字
@MainActor
func prepTextRow(_ text: String, note: String? = nil) -> some View {
    var spoken: String = text
    if let note { spoken += "，" + note }
    return TextRow(prepGlued(text), note: note.map { (n: String) -> String in prepGlued(n) })
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
}

/// 過了公告期限、要再查的事：一條一張，用資料的原句，有官方頁才給按鈕。沒有就不佔位置。
/// 入境卡、K-ETA 是韓國的，沒有整理好資料的城市不講
struct PrepLateBanners: View {
    @Environment(AppStore.self) private var store
    let trip: Trip

    var body: some View {
        ForEach(trip.hasPack ? lateChecks(trip.start, store.s.checks) : [], id: \.id) { (x: LateCheck) in  // city-ok: 要再查一次期限的那幾條是韓國的
            banner(x)
        }
    }

    private func banner(_ x: LateCheck) -> some View {
        var action: (() -> Void)? = nil
        if let link = x.url, bookHost(link) != nil {
            action = { openWeb(link) }
        }
        return Banner(x.text, actionTitle: action == nil ? nil : "打開官方頁", tone: .primary, action: action)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("check-late-\(x.id)")
    }
}

private struct PrepSources: View {
    let title: String
    let facts: [Fact]
    let onClose: () -> Void

    var body: some View {
        SheetScaffold(title, onClose: onClose) {
            DomyText(
                "「看過官方頁」是直接讀過官方頁。「二手資料」是從旅遊媒體交叉對過，沒有直接讀官方頁。「來源較舊」是找到的資料比較舊，可能已經變了。「未核對」是還沒查。入境規定出發前請回官方頁再看一次。",
                .subheadline, tone: .secondary)
            DomySection {
                ForEach(Array(facts.enumerated()), id: \.offset) { _, f in
                    prepTextRow(f.text, note: prepNote(prepFactFull(f)))
                }
            }
        }
    }
}

/// 每一段最下面那顆「看每一條的來源」
struct PrepSourcesButton: View {
    let title: String
    let facts: [Fact]
    @State private var open: Bool = false

    init(title: String, facts: [Fact]) {
        self.title = title
        self.facts = facts
    }

    var body: some View {
        DomyButton("看每一條的來源", variant: .plain, fullWidth: true) {
            open = true
        }
        .accessibilityIdentifier("prep-sources")
        .sheet(isPresented: $open) {
            PrepSources(title: title, facts: facts) {
                open = false
            }
            .tint(C.accent)
        }
    }
}

/// 旅程須知裡的一段：標題、標題下面一行小字（hint，nil 不畫）、一張白卡。
/// DomySection 的小字只能放在卡片下面；還沒核對這種要先講的放標題下面，所以包一層
struct PrepSection<Content: View>: View {
    let title: String
    let hint: String?
    let footer: String?
    @ViewBuilder var content: Content

    init(_ title: String, hint: String? = nil, footer: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.hint = hint
        self.footer = footer
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            DomyText(title, .title3, numeric: true)
                .padding(.horizontal, T.Space.s1)
                .accessibilityAddTraits(.isHeader)
            if let hint {
                DomyText(prepGlued(hint), .footnote, tone: .secondary)
                    .accessibilityLabel(hint)
                    .padding(.horizontal, T.Space.s1)
            }
            DomySection {
                content
            }
            if let footer {
                PrepFooter(text: footer)
            }
        }
    }
}

/// 白卡下面那行小字，跟 DomySection 的 footer 同一個樣子，只是不從詞中間斷行
struct PrepFooter: View {
    let text: String

    var body: some View {
        DomyText(prepGlued(text), .footnote, tone: .secondary)
            .accessibilityLabel(text)
            .padding(.horizontal, T.Space.s4)
    }
}

/// 收起來的一列：左邊一句，右邊「展開」（打開之後是「收起」）。放在 DomySection 裡當一列。
/// 展開會推動下面一整片，action 裡用 withAnimation(Motion.expand)
struct PrepFoldRow: View {
    let line: String
    let open: Bool
    let identifier: String
    let action: () -> Void

    init(_ line: String, open: Bool, identifier: String, action: @escaping () -> Void) {
        self.line = line
        self.open = open
        self.identifier = identifier
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: T.Space.s3) {
                DomyText(prepGlued(line), .body).fillLeading()
                DomyText(open ? "收起" : "展開", .body, tone: .strong, lines: 1)
                    .fixedSize()
            }
            .padding(.vertical, T.Space.s3)
            .frame(minHeight: T.Size.row)
            .padding(.horizontal, T.Space.s4)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
        .padding(.horizontal, -T.Space.s4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(line)
        .accessibilityValue(open ? "已展開" : "收起來了")
        .accessibilityHint(open ? "收起來" : "展開")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(identifier)
    }
}

struct PrepFactList: View {
    let title: String
    let facts: [Fact]
    var footer: String?

    init(title: String, facts: [Fact], footer: String? = nil) {
        self.title = title
        self.facts = facts
        self.footer = footer
    }

    var body: some View {
        PrepSection(title, hint: prepMixedHint(facts), footer: footer) {
            ForEach(Array(facts.enumerated()), id: \.offset) { _, r in
                prepTextRow(r.text, note: prepRowNote(r))
            }
        }
    }
}

/// 吃的、買的一段。hint 是標題下面那一行（例：整段都還沒核對）；沒有標題就只有一張白卡
struct PrepPickList: View {
    let title: String?
    let items: [Tip]
    var hint: String?
    var footer: String?

    init(title: String? = nil, items: [Tip], hint: String? = nil, footer: String? = nil) {
        self.title = title
        self.items = items
        self.hint = hint
        self.footer = footer
    }

    private func name(_ p: Tip) -> String {
        if let kr = otherName(p.kr, than: p.n) {
            return "\(p.n)　\(kr)"
        }
        return p.n
    }

    var body: some View {
        if let title {
            PrepSection(title, hint: hint, footer: footer) {
                rows
            }
        } else {
            DomySection(footer: footer) {
                rows
            }
        }
    }

    @ViewBuilder private var rows: some View {
        ForEach(Array(items.enumerated()), id: \.offset) { _, p in
            prepTextRow(name(p), note: prepNote(p.note))
        }
    }
}

/* ---------- 自己加一條 ---------- */

/// 自己加一條要辦的事或行李。加了就排進上面「要辦的事」「行李要帶的」的最後面，下面「自己加的」也列出來，可以打勾、拿掉。
/// 旅途中上面那兩段收在「出發前的事」裡，看得到的就是這裡（2026-12-29），兩邊是同一個勾
struct OwnCheckAdd: View {
    @Environment(AppStore.self) private var store
    @State private var text: String = ""
    @State private var group: CheckGroup = .todo

    private let groups: [(CheckGroup, String)] = [(CheckGroup.todo, "要辦的事"), (CheckGroup.pack, "行李")]

    private var mine: [CheckItem] {
        return store.s.trip?.ownChecks ?? []
    }

    private var blank: Bool {
        return text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s5) {
            Card {
                DomyText("自己加一條", .headline)
                Segmented(value: group, options: groups) { (g: CheckGroup) in
                    group = g
                }
                DomyTextField("要記什麼", text: $text, placeholder: "例如：帶常備的眼藥水", onSubmit: { add() })
                    .accessibilityIdentifier("own-check-text")
                    .onChange(of: text) { (_: String, now: String) in
                        if now.count > OWN_CHECK_MAX { text = String(now.prefix(OWN_CHECK_MAX)) }
                    }
                DomyButton("加進去", variant: .secondary, size: .compact, disabled: blank, fullWidth: true) {
                    add()
                }
                .accessibilityIdentifier("own-check-add")
            }
            if !mine.isEmpty {
                DomySection("自己加的") {
                    ForEach(mine, id: \.id) { (r: CheckItem) in
                        row(r)
                    }
                }
            }
        }
    }

    private func row(_ r: CheckItem) -> some View {
        let done: Bool = store.s.checks[r.id] == true
        return HStack(spacing: 0) {
            CheckRow(checked: done, title: r.text, note: r.group == .todo ? "要辦的事" : "行李") {
                store.markCheck(r.id, r.text)
            }
            // CheckRow 左右各往外伸 s4，右邊收回來，不要伸到「拿掉」底下
            .padding(.trailing, T.Space.s4)
            .accessibilityIdentifier("own-check-\(r.id)")
            DomyButton("拿掉", variant: .plain, size: .compact, label: "拿掉：\(r.text)") {
                drop(r)
            }
            .padding(.trailing, -T.Space.s4)
            .accessibilityIdentifier("own-check-drop-\(r.id)")
        }
    }

    private func add() {
        if blank { return }
        let line: String = text
        let to: CheckGroup = group
        store.act(undoable: true) { (d: inout AppState) -> String? in
            guard var trip = d.trip else { return nil }
            guard addOwnCheck(&trip, line, to) else { return "這一條已經加過了。" }
            d.trip = trip
            return "加好了，在下面「自己加的」。"
        }
        text = ""
    }

    private func drop(_ r: CheckItem) {
        store.act(undoable: true) { (d: inout AppState) -> String? in
            guard var trip = d.trip, dropOwnCheck(&trip, r.id) != nil else { return nil }
            d.trip = trip
            return "拿掉了：\(r.text)。"
        }
    }
}
