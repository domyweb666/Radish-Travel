// Domy Design 的分組與列（SwiftUI 版）：DomySection、設定列、內容列、輸入框、空狀態。
// 照 @domy/design 的同名元件做，數值全部來自 T。
import SwiftUI

/// 分組：標題＋一張白卡，卡裡的列之間自動加 1px 分隔線。
/// 相關的列放進同一個 Section，不要每列各包一張卡。
struct DomySection<Content: View>: View {
    var title: String?
    var footer: String?
    @ViewBuilder var content: Content

    init(_ title: String? = nil, footer: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.footer = footer
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            if let title {
                DomyText(title, .title3, numeric: true)
                    .padding(.horizontal, T.Space.s1)
                    .accessibilityAddTraits(.isHeader)
            }
            VStack(alignment: .leading, spacing: 0) {
                Group(subviews: content) { subviews in
                    ForEach(subviews) { sub in
                        if sub.id != subviews.first?.id {
                            Hairline()
                        }
                        sub
                    }
                }
            }
            .padding(.horizontal, T.Space.s4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(C.surface)
            .clipShape(RoundedRectangle(cornerRadius: T.Radius.xl, style: .continuous))
            if let footer {
                DomyText(sentenceGlued(footer), .footnote, tone: .secondary)
                    .accessibilityLabel(footer)
                    .padding(.horizontal, T.Space.s4)
            }
        }
    }
}

/// 向右的小箭頭
struct Chevron: View {
    var color: Color = C.chevron

    var body: some View {
        Image(systemName: "chevron.right")
            .font(T.TypeScale.footnote.font.weight(.semibold))
            .foregroundStyle(color)
            .accessibilityHidden(true)
    }
}

/// 設定列：右邊灰字＋箭頭，點了進下一頁。沒給 action 就只是顯示。列本身保持中性。
/// 值在右邊一行放得下就放右邊；放不下（值長、字放大）就放到標題下面，靠左，不在右邊折成兩行。
struct SettingsRow: View {
    let label: String
    var value: String?
    /// 值排不下、換到標題下面時，日期黏成一段，「（四）」不會自己掉到下一行。念的照原字
    var glued: Bool = false
    var destructive: Bool = false
    var action: (() -> Void)?

    init(
        _ label: String, value: String? = nil, glued: Bool = false, destructive: Bool = false,
        action: (() -> Void)? = nil
    ) {
        self.label = label
        self.value = value
        self.glued = glued
        self.destructive = destructive
        self.action = action
    }

    private func name(lines: Int? = nil) -> some View {
        return DomyText(label, .body, tone: destructive ? .destructive : .primary, lines: lines).fillLeading()
    }

    /// 標題和值。ViewThatFits 拿一行排完要多寬來比，所以橫排那支兩段字都只准一行
    @ViewBuilder private var words: some View {
        if let value {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: T.Space.s3) {
                    name(lines: 1)
                    DomyText(value, .body, tone: .secondary, lines: 1, align: .trailing)
                        .fixedSize(horizontal: true, vertical: false)
                }
                VStack(alignment: .leading, spacing: T.Space.s1) {
                    name()
                    DomyText(glued ? nameGlued(value) : value, .body, tone: .secondary).fillLeading()
                }
            }
        } else {
            name()
        }
    }

    private var row: some View {
        HStack(spacing: T.Space.s3) {
            words
            if action != nil {
                Chevron()
            }
        }
        .padding(.vertical, T.Space.s2)
        .frame(minHeight: T.Size.row)
        .padding(.horizontal, T.Space.s4)
        .contentShape(Rectangle())
    }

    var body: some View {
        Group {
            if let action {
                Button(action: steady(action)) { row }
                    .buttonStyle(RowPressStyle())
            } else {
                row
            }
        }
        .padding(.horizontal, -T.Space.s4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(value.map { "\(label)，\($0)" } ?? label)
        .accessibilityAddTraits(action == nil ? [] : .isButton)
    }
}

/// 設定列：開關，開啟時用黑（C.switchOn），產品色只留給要按的那顆。icon 是 SF Symbol 的名字，沒給就不畫
struct ToggleRow: View {
    let label: String
    var icon: String?
    @Binding var isOn: Bool
    var disabled: Bool = false

    init(_ label: String, icon: String? = nil, isOn: Binding<Bool>, disabled: Bool = false) {
        self.label = label
        self.icon = icon
        self._isOn = isOn
        self.disabled = disabled
    }

    var body: some View {
        Toggle(isOn: $isOn) {
            HStack(spacing: T.Space.s3) {
                if let icon {
                    Image(systemName: icon)
                        .font(T.TypeScale.body.font)
                        .foregroundStyle(C.textPrimary)
                        .accessibilityHidden(true)
                }
                DomyText(label, .body)
            }
        }
        .tint(C.switchOn)
        .disabled(disabled)
        .padding(.vertical, T.Space.s2)
        .frame(minHeight: T.Size.row)
    }
}

/// 設定列：產品色膠囊（Soft 底＋Strong 字），點了開選單。menu 裡放 Button
struct PickerRow<MenuItems: View>: View {
    let label: String
    let value: String
    @ViewBuilder var menu: MenuItems

    init(_ label: String, value: String, @ViewBuilder menu: () -> MenuItems) {
        self.label = label
        self.value = value
        self.menu = menu()
    }

    var body: some View {
        HStack(spacing: T.Space.s3) {
            DomyText(label, .body).fillLeading()
            Menu {
                menu
            } label: {
                HStack(spacing: T.Space.s2) {
                    DomyText(value, .callout, tone: .strong, lines: 1)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(T.TypeScale.caption.font)
                        .foregroundStyle(C.strong)
                }
                .padding(.horizontal, T.Space.s3)
                .controlPad()
                .frame(minHeight: T.Size.pickerHeight)
                .background(C.soft, in: Capsule())
                .frame(minHeight: T.Size.touch)
                .contentShape(Rectangle())
            }
            .accessibilityLabel("\(label)：\(value)")
            .accessibilityHint("點兩下更改")
        }
        .padding(.vertical, T.Space.s2)
        .frame(minHeight: T.Size.row)
    }
}

/// 內容列：上面一行次要資訊（日期、時長），下面是內容，最多兩行。
/// pick 是單選清單的一列（按了就選好、不會再進一頁）：右邊不畫箭頭，選中的那列畫打勾
struct DomyListRow: View {
    var meta: String?
    let title: String
    var lines: Int = 2
    var selected: Bool = false
    var pick: Bool = false
    /// 念給 VoiceOver 的。沒給就念標題和上面那行
    var label: String?
    var action: (() -> Void)?

    init(
        meta: String? = nil,
        title: String,
        lines: Int = 2,
        selected: Bool = false,
        pick: Bool = false,
        label: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.meta = meta
        self.title = title
        self.lines = lines
        self.selected = selected
        self.pick = pick
        self.label = label
        self.action = action
    }

    private var spoken: String {
        if let label { return label }
        guard let meta else { return title }
        return "\(title)，\(meta)"
    }

    private var row: some View {
        HStack(spacing: T.Space.s3) {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                if let meta {
                    DomyText(meta, .footnote, tone: .secondary)
                }
                DomyText(title, .body, lines: lines)
            }
            .fillLeading()
            if pick {
                // 沒選中的也留著位置，字的寬度才一樣
                Image(systemName: "checkmark")
                    .font(T.TypeScale.body.font.weight(.semibold))
                    .foregroundStyle(C.strong)
                    .opacity(selected ? 1 : 0)
                    .accessibilityHidden(true)
            } else if action != nil {
                Chevron()
            }
        }
        .padding(.vertical, T.Space.s3)
        .frame(minHeight: T.Size.row)
        .padding(.horizontal, T.Space.s4)
        .contentShape(Rectangle())
    }

    var body: some View {
        Group {
            if let action {
                Button(action: steady(action)) { row }
                    .buttonStyle(RowPressStyle(selected: selected))
            } else {
                row.background(selected ? C.soft : Color.clear)
            }
        }
        .padding(.horizontal, -T.Space.s4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityAddTraits(action == nil ? [] : .isButton)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// 有標籤的輸入框。標籤一定在框外，不拿 placeholder 當標籤。
/// error 有值時框變紅、下方顯示紅字＋圖示；錯誤訊息要說清楚怎麼改。
/// autoFocus：這一格一出現就開鍵盤（半頁裡為了打這一格才打開的，例：記一筆的金額）。
/// showDone：正在打的時候，標籤那排右邊多一顆「收鍵盤」（數字鍵盤沒有完成鍵，呼叫的地方自己打開）。
struct DomyTextField: View {
    let label: String
    @Binding var text: String
    var placeholder: String = ""
    var helper: String?
    var error: String?
    var keyboard: UIKeyboardType = .default
    var multiline: Bool = false
    var submitLabel: SubmitLabel = .done
    var autoFocus: Bool = false
    var showDone: Bool = false
    var onSubmit: (() -> Void)?
    @FocusState private var focused: Bool

    init(
        _ label: String,
        text: Binding<String>,
        placeholder: String = "",
        helper: String? = nil,
        error: String? = nil,
        keyboard: UIKeyboardType = .default,
        multiline: Bool = false,
        submitLabel: SubmitLabel = .done,
        autoFocus: Bool = false,
        showDone: Bool = false,
        onSubmit: (() -> Void)? = nil
    ) {
        self.label = label
        self._text = text
        self.placeholder = placeholder
        self.helper = helper
        self.error = error
        self.keyboard = keyboard
        self.multiline = multiline
        self.submitLabel = submitLabel
        self.autoFocus = autoFocus
        self.showDone = showDone
        self.onSubmit = onSubmit
    }

    var body: some View {
        // App 本地：沒在打字時的框用能按的框色（C.controlBorder，改版研究 R31），fieldBorder 對白卡只有 1.5:1
        let border: Color = error != nil ? C.destructive : (focused ? C.accent : C.controlBorder)
        let width: CGFloat = (error != nil || focused) ? T.Size.hairline * 1.5 : T.Size.hairline
        VStack(alignment: .leading, spacing: T.Space.s2) {
            HStack(alignment: .center, spacing: T.Space.s2) {
                DomyText(label, .subheadline, weight: .semibold)
                    .fillLeading()
                // 照開一趟「想怎麼玩」那一格的做法（TripForm.swift 的 WishField）：按鈕比字高，上下縮回去，不把標籤那排撐高
                if showDone && focused {
                    DomyButton("收鍵盤", variant: .plain, size: .compact) {
                        focused = false
                    }
                    .padding(.vertical, -T.Space.s3)
                    .padding(.trailing, -T.Space.s4)
                    .accessibilityIdentifier("field-done")
                }
            }
            TextField(
                "", text: $text,
                prompt: Text(placeholder).foregroundStyle(C.textSecondary),
                axis: multiline ? .vertical : .horizontal
            )
            .font(T.TypeScale.body.font)
            .foregroundStyle(C.textPrimary)
            .tint(C.accent)
            .keyboardType(keyboard)
            .submitLabel(submitLabel)
            .focused($focused)
            .onSubmit { onSubmit?() }
            .padding(.horizontal, T.Space.s4)
            .padding(.vertical, T.Space.s3)
            .frame(minHeight: T.Size.field)
            .background(C.surface, in: RoundedRectangle(cornerRadius: T.Radius.md, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: T.Radius.md, style: .continuous)
                    .strokeBorder(border, lineWidth: width)
            )
            .accessibilityLabel(label)
            .accessibilityHint(error ?? helper ?? "")
            if let error {
                HStack(spacing: T.Space.s2) {
                    Image(systemName: "exclamationmark.circle")
                        .font(T.TypeScale.footnote.font)
                        .foregroundStyle(C.destructive)
                        .accessibilityHidden(true)
                    DomyText(error, .footnote, tone: .destructive).fillLeading()
                }
            } else if let helper {
                DomyText(helper, .footnote, tone: .secondary)
            }
        }
        // 半頁還在滑上來的時候設了常常沒反應，等它滑完（一個轉場的時間再多一點）才設
        .task {
            guard autoFocus else { return }
            try? await Task.sleep(for: .seconds(T.Motion.transition * 2))
            if Task.isCancelled { return }
            focused = true
            // 手機慢的時候半頁還沒停好，鍵盤出來又會自己收掉（2026-12-24 截圖看到）。再等一次，沒留住就補設一次，只補這一次
            try? await Task.sleep(for: .seconds(T.Motion.transition * 2))
            if Task.isCancelled || focused { return }
            focused = true
        }
    }
}

/// 空狀態：說清楚「這裡會出現什麼」和「下一步按哪裡」，一顆按鈕直接帶過去。icon 是 SVG path
struct DomyEmptyState: View {
    var icon: String?
    let title: String
    var message: String?
    var actionTitle: String?
    var action: (() -> Void)?

    init(
        icon: String? = nil,
        title: String,
        message: String? = nil,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.icon = icon
        self.title = title
        self.message = message
        self.actionTitle = actionTitle
        self.action = action
    }

    var body: some View {
        VStack(spacing: T.Space.s3) {
            if let icon {
                LineIcon(icon, color: C.accent)
                    .frame(width: T.Size.emptyIcon, height: T.Size.emptyIcon)
                    .background(C.soft, in: Circle())
            }
            DomyText(title, .title3, align: .center)
            if let message {
                DomyText(message, .subheadline, tone: .secondary, align: .center)
            }
            if let actionTitle, let action {
                DomyButton(actionTitle, size: .compact, action: action)
                    .padding(.top, T.Space.s1)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, T.Space.s8)
        .padding(.horizontal, T.Space.s6)
    }
}
