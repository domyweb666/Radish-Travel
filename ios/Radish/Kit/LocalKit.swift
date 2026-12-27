// App 本地的小元件，全部用 T 和 C 組起來。對應 mobile/src/components/ui.tsx。
// 規矩：兩款以上的 App 都要用，才搬進 Domy Design。
import SwiftUI

enum CardTone {
    case surface, tint
}

/// 白底卡片。裡面的東西直向排、間距 s3
struct Card<Content: View>: View {
    var tone: CardTone = .surface
    @ViewBuilder var content: Content

    init(tone: CardTone = .surface, @ViewBuilder content: () -> Content) {
        self.tone = tone
        self.content = content()
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: T.Radius.xl, style: .continuous)
        VStack(alignment: .leading, spacing: T.Space.s3) {
            content
        }
        .padding(T.Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tone == .tint ? C.tint : C.surface, in: shape)
        .overlay(shape.strokeBorder(tone == .tint ? C.soft : Color.clear, lineWidth: T.Size.hairline))
    }
}

/// 分段切換：同一頁裡換內容用。options 是（值, 顯示的字）
struct Segmented<K: Hashable>: View {
    let value: K
    let options: [(K, String)]
    let onChange: (K) -> Void

    init(value: K, options: [(K, String)], onChange: @escaping (K) -> Void) {
        self.value = value
        self.options = options
        self.onChange = onChange
    }

    var body: some View {
        HStack(spacing: T.Space.s1 / 2) {
            ForEach(options.indices, id: \.self) { index in
                let option: (K, String) = options[index]
                let isOn: Bool = option.0 == value
                Button {
                    if TouchTravel.dragged { return }
                    onChange(option.0)
                } label: {
                    // 字放大時排兩行、格子跟著長高，不截成「檢查...」
                    DomyText(
                        option.1, .subheadline, tone: isOn ? .primary : .secondary, weight: .semibold, lines: 2,
                        align: .center
                    )
                        .padding(.horizontal, T.Space.s1)
                        .frame(maxWidth: .infinity, minHeight: T.Size.pickerHeight)
                        .frame(maxHeight: .infinity)
                        .background(
                            isOn ? C.segmentOn : Color.clear,
                            in: RoundedRectangle(cornerRadius: T.Radius.sm, style: .continuous)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? [.isSelected] : [])
            }
        }
        // 一格排成兩行時，其他格跟著一樣高
        .fixedSize(horizontal: false, vertical: true)
        .padding(T.Space.s1 / 2)
        .background(C.surfaceMuted, in: RoundedRectangle(cornerRadius: T.Radius.md, style: .continuous))
    }
}

/// 選項膠囊：每顆一圈能按的框，選到的用 Soft 底＋Strong 字、前面加小勾。onSurface 是放在白卡上時用灰底。
/// 小勾的位置從左右留白裡讓出來，選到和沒選到一樣寬：點了之後旁邊幾顆不會移動，也不會多換一排。
/// 停用的、只顯示不能按的不畫框
struct Chip: View {
    let label: String
    var selected: Bool = false
    var onSurface: Bool = false
    var disabled: Bool = false
    var action: (() -> Void)?
    /// 小勾多大，跟著字級放大
    @ScaledMetric(relativeTo: .callout) private var mark: CGFloat = T.Space.s2 + T.Space.s1 / 2
    @Environment(\.dynamicTypeSize) private var typeSize: DynamicTypeSize

    init(
        _ label: String,
        selected: Bool = false,
        onSurface: Bool = false,
        disabled: Bool = false,
        action: (() -> Void)? = nil
    ) {
        self.label = label
        self.selected = selected
        self.onSurface = onSurface
        self.disabled = disabled
        self.action = action
    }

    var body: some View {
        let tone: TextTone = disabled ? .disabled : (selected ? .strong : .primary)
        let fill: Color = selected ? C.soft : (onSurface ? C.surfaceMuted : C.surface)
        // 小勾加上它後面的空，左右各讓一半。字放大後小勾變大，留白跟著加，選到時離邊至少還有 s2
        let half: CGFloat = (mark + T.Space.s1) / 2
        let side: CGFloat = max(T.Space.s4, T.Space.s2 + half)
        Button {
            if TouchTravel.dragged { return }
            action?()
        } label: {
            HStack(spacing: T.Space.s1) {
                if selected {
                    // 不念：選到了由 isSelected 講，膠囊的名字維持原字
                    Image(systemName: "checkmark")
                        .resizable()
                        .scaledToFit()
                        .fontWeight(.bold)
                        .frame(width: mark, height: mark)
                        .foregroundStyle(tone.color)
                        .accessibilityHidden(true)
                }
                // 輔助大字時一顆可能比整列還寬，讓它折行，不截成「…」
                DomyText(label, .callout, tone: tone, lines: typeSize.isAccessibilitySize ? nil : 1)
            }
                .padding(.horizontal, selected ? side - half : side)
                .controlPad()
                .frame(minHeight: T.Size.buttonCompact)
                .background(fill, in: Capsule())
                .controlFrame(Capsule(), on: !disabled && action != nil)
                // 換行排的兩排之間靠這裡的空，字放大長高之後才不會黏在一起
                .padding(.vertical, T.Space.s1)
                .frame(minHeight: T.Size.touch)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .disabled(disabled || action == nil)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}

/// 常駐入口膠囊：前面一個小圖示，白底細框（這趟標題下面的行李箱那一頁、須知）。
/// 看起來跟選項膠囊不一樣，點了是推進一頁，不是選一個值
struct EntryChip: View {
    let label: String
    let icon: String
    let action: () -> Void

    init(_ label: String, icon: String, action: @escaping () -> Void) {
        self.label = label
        self.icon = icon
        self.action = action
    }

    var body: some View {
        Button(action: steady(action)) {
            HStack(spacing: T.Space.s1 + T.Space.s1 / 2) {
                LineIcon(icon, size: IconPaths.chipSize)
                DomyText(label, .subheadline, weight: .semibold, lines: 1)
            }
            .padding(.horizontal, T.Space.s4 - T.Space.s1 / 2)
            .controlPad()
            .frame(minHeight: T.Size.buttonCompact)
            .background(C.surface, in: Capsule())
            .overlay(Capsule().strokeBorder(C.separator, lineWidth: T.Size.hairline))
            .padding(.vertical, T.Space.s1)
            .frame(minHeight: T.Size.touch)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityAddTraits(.isButton)
    }
}

/// 會自動換行的橫排（RN 的 flexWrap）。一個就比整列寬的（大字時的長標籤），給它整列寬讓它自己換行，不會凸出去
struct FlowLayout: Layout {
    var spacing: CGFloat = T.Space.s2
    var lineSpacing: CGFloat = 0

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews: subviews)
        return rows.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {
        let rows = arrange(width: bounds.width, subviews: subviews)
        for (index, point) in rows.points.enumerated() {
            let origin = CGPoint(x: bounds.minX + point.x, y: bounds.minY + point.y)
            subviews[index].place(at: origin, anchor: .topLeading, proposal: rows.proposals[index])
        }
    }

    private func arrange(
        width: CGFloat, subviews: Subviews
    ) -> (points: [CGPoint], proposals: [ProposedViewSize], size: CGSize) {
        var points: [CGPoint] = []
        var proposals: [ProposedViewSize] = []
        var cursorX: CGFloat = 0
        var cursorY: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxX: CGFloat = 0
        for sub in subviews {
            var proposal: ProposedViewSize = .unspecified
            var size: CGSize = sub.sizeThatFits(proposal)
            if width.isFinite && size.width > width {
                proposal = ProposedViewSize(width: width, height: nil)
                size = sub.sizeThatFits(proposal)
            }
            // 差不到 0.5 點算放得下：量高度和擺放時的寬度會差一點點小數，擺的時候多換一排就掉出卡片外
            if cursorX > 0 && cursorX + size.width > width + 0.5 {
                cursorX = 0
                cursorY += rowHeight + lineSpacing
                rowHeight = 0
            }
            points.append(CGPoint(x: cursorX, y: cursorY))
            proposals.append(proposal)
            cursorX += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            maxX = max(maxX, cursorX - spacing)
        }
        return (points, proposals, CGSize(width: maxX, height: cursorY + rowHeight))
    }
}

/// 兩顆一樣寬的按鈕並排；字放大到有一顆放不下，就一顆一列往下排
struct PairLayout: Layout {
    var spacing: CGFloat = T.Space.s2

    /// 並排而且每顆的字都放得下，最少要多寬
    private func needed(_ subviews: Subviews) -> CGFloat {
        var widest: CGFloat = 0
        for sub in subviews {
            widest = max(widest, sub.sizeThatFits(.unspecified).width)
        }
        let count: CGFloat = CGFloat(subviews.count)
        return widest * count + spacing * max(0, count - 1)
    }

    private func columnWidth(_ width: CGFloat, _ count: Int) -> CGFloat {
        let n: CGFloat = CGFloat(max(1, count))
        return max(0, (width - spacing * (n - 1)) / n)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize {
        if subviews.isEmpty { return .zero }
        let need: CGFloat = needed(subviews)
        var width: CGFloat = need
        if let given = proposal.width, given.isFinite { width = given }
        let stacked: Bool = need > width
        let each: CGFloat = stacked ? width : columnWidth(width, subviews.count)
        var tallest: CGFloat = 0
        var total: CGFloat = 0
        for sub in subviews {
            let h: CGFloat = sub.sizeThatFits(ProposedViewSize(width: each, height: nil)).height
            tallest = max(tallest, h)
            total += h
        }
        let gaps: CGFloat = spacing * CGFloat(subviews.count - 1)
        return CGSize(width: width, height: stacked ? total + gaps : tallest)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {
        if subviews.isEmpty { return }
        let stacked: Bool = needed(subviews) > bounds.width
        let each: CGFloat = stacked ? bounds.width : columnWidth(bounds.width, subviews.count)
        let offer: ProposedViewSize = ProposedViewSize(width: each, height: nil)
        var x: CGFloat = bounds.minX
        var y: CGFloat = bounds.minY
        for sub in subviews {
            let h: CGFloat = sub.sizeThatFits(offer).height
            sub.place(at: CGPoint(x: x, y: y), anchor: .topLeading, proposal: offer)
            if stacked {
                y += h + spacing
            } else {
                x += each + spacing
            }
        }
    }
}

/// 一排膠囊，放不下會換行
struct ChipRow<Content: View>: View {
    @ViewBuilder var content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        FlowLayout(spacing: T.Space.s2) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

enum TagTone {
    case neutral, accent, warn
}

/// 小標籤：只放一眼要看到的狀態
struct Tag: View {
    let label: String
    var tone: TagTone = .neutral

    init(_ label: String, tone: TagTone = .neutral) {
        self.label = label
        self.tone = tone
    }

    var body: some View {
        let fill: Color = tone == .neutral ? C.surfaceMuted : (tone == .accent ? C.soft : C.destructiveSoft)
        let text: TextTone = tone == .neutral ? .secondary : (tone == .accent ? .strong : .destructive)
        DomyText(label, .caption, tone: text)
            .padding(.horizontal, T.Space.s2)
            .padding(.vertical, T.Space.s1 / 2)
            .background(fill, in: Capsule())
    }
}

/// 要注意的小標籤，字可能很長（例：歇業的原因）。會換行，所以用圓角方塊，不放進 TagRow
struct WarnTag: View {
    let label: String

    init(_ label: String) {
        self.label = label
    }

    var body: some View {
        // 「公布」這種詞不從中間斷。念的照原字
        DomyText(sentenceGlued(label), .caption, tone: .destructive)
            .accessibilityLabel(label)
            .padding(.horizontal, T.Space.s2)
            .padding(.vertical, T.Space.s1)
            .background(C.destructiveSoft, in: RoundedRectangle(cornerRadius: T.Radius.sm, style: .continuous))
    }
}

/// 一排小標籤，放不下會換行
struct TagRow<Content: View>: View {
    @ViewBuilder var content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        FlowLayout(spacing: T.Space.s2, lineSpacing: T.Space.s2) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 一段要讓人注意的話，可以帶一顆按鈕
struct Banner: View {
    let text: String
    var actionTitle: String?
    var action: (() -> Void)?
    /// 平常是次要文字色。要他去辦的事用主要文字色
    var tone: TextTone = .secondary

    init(_ text: String, actionTitle: String? = nil, tone: TextTone = .secondary, action: (() -> Void)? = nil) {
        self.text = text
        self.actionTitle = actionTitle
        self.tone = tone
        self.action = action
    }

    var body: some View {
        Card(tone: .tint) {
            DomyText(sentenceGlued(text), .subheadline, tone: tone)
                .accessibilityLabel(text)
            if let actionTitle, let action {
                DomyButton(actionTitle, variant: .secondary, size: .compact, action: action)
            }
        }
    }
}

/// 打勾的圓圈。沒打勾是 2 點的能按框（C.controlBorder，改版研究 R31），打勾了是實心產品色。
/// 兩種狀態的圓都畫在背景、外徑一樣；符號自己的圓比它的外框小一圈，只用來放勾和撐出大小
struct CheckCircle: View {
    let checked: Bool
    static let ring: CGFloat = 2  // domy-ignore: 沒打勾圓圈的框線，照改版研究 R31

    var body: some View {
        Image(systemName: "checkmark.circle.fill")
            .font(T.TypeScale.title2.font)
            .symbolRenderingMode(.palette)
            .foregroundStyle(C.onAccent, C.accent)
            .opacity(checked ? 1 : 0)
            .background {
                if checked {
                    Circle().fill(C.accent)
                } else {
                    Circle().strokeBorder(C.controlBorder, lineWidth: CheckCircle.ring)
                }
            }
            .accessibilityHidden(true)
    }
}

/// 打勾的列：檢查表、行李。放在 DomySection 或 Card 裡。要先訂的另外用 BookCard（PrepBefore.swift）
struct CheckRow: View {
    let checked: Bool
    let title: String
    var note: String?
    /// 比別條急：還沒打勾的時候字用警告色
    var warn: Bool = false
    let action: () -> Void

    init(
        checked: Bool, title: String, note: String? = nil, warn: Bool = false, action: @escaping () -> Void
    ) {
        self.checked = checked
        self.title = title
        self.note = note
        self.warn = warn
        self.action = action
    }

    private var titleTone: TextTone {
        if checked { return .secondary }
        return warn ? .destructive : .primary
    }

    var body: some View {
        Button(action: steady(action)) {
            HStack(alignment: .top, spacing: T.Space.s3) {
                CheckCircle(checked: checked)
                VStack(alignment: .leading, spacing: T.Space.s1) {
                    // 大字換行時不從詞中間斷開（「公／告」「免／費」），念的在下面照原字
                    DomyText(prepGlued(title), .body, tone: titleTone)
                    if let note {
                        DomyText(note, .footnote, tone: .secondary)
                    }
                }
                .fillLeading()
            }
            .padding(.vertical, T.Space.s3)
            .frame(minHeight: T.Size.row)
            .padding(.horizontal, T.Space.s4)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
        .padding(.horizontal, -T.Space.s4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(checked ? "已打勾" : "還沒打勾")
        .accessibilityAddTraits(.isButton)
    }
}

/// 卡片裡的小標（ui.tsx 的 Label；SwiftUI 已經有 Label，所以改名）
struct FieldLabel: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        DomyText(text, .footnote, tone: .secondary)
    }
}

/// 列裡的一段文字（給 DomySection 當一列用），右邊可以放東西
struct TextRow<Right: View>: View {
    let title: String
    var note: String?
    @ViewBuilder var right: Right

    init(_ title: String, note: String? = nil, @ViewBuilder right: () -> Right) {
        self.title = title
        self.note = note
        self.right = right()
    }

    var body: some View {
        HStack(spacing: T.Space.s3) {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                DomyText(title, .body)
                if let note, !note.isEmpty {
                    DomyText(note, .footnote, tone: .secondary)
                }
            }
            .fillLeading()
            right
        }
        .padding(.vertical, T.Space.s3)
        .frame(minHeight: T.Size.row)
    }
}

extension TextRow where Right == EmptyView {
    init(_ title: String, note: String? = nil) {
        self.init(title, note: note) { EmptyView() }
    }
}

/* ---------- 能按的框（App 本地，套件沒有這個代號） ---------- */

extension View {
    /// 能按的東西外面那一圈 1 點框，用 C.controlBorder（改版研究第 9 項、R31，多米 2026-12-09 決定 11）。
    /// 次要按鈕（DomyButton 的 secondary）、選項膠囊（Chip）、加照片那顆從這裡接，套件的 API 不用改；
    /// 之後 controlBorder 進套件，把這一處換成套件的寫法就好。on 是 false（例：停用）就不畫
    func controlFrame<S: InsettableShape>(_ shape: S, on: Bool = true) -> some View {
        overlay {
            if on {
                shape.strokeBorder(C.controlBorder, lineWidth: T.Size.hairline)
            }
        }
    }
}
