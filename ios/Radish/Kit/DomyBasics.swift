// Domy Design 的基本元件（SwiftUI 版）：文字、按鈕、圓鈕、按下回饋、震動。
// 照 @domy/design 的 DomyText、DomyButton、DomyIconButton 做，數值全部來自 T。
import SwiftUI
import UIKit

enum TextVariant {
    case largeTitle, title1, title2, title3, headline, body, callout, subheadline, footnote, caption

    var style: DomyTypeStyle {
        switch self {
        case .largeTitle: return T.TypeScale.largeTitle
        case .title1: return T.TypeScale.title1
        case .title2: return T.TypeScale.title2
        case .title3: return T.TypeScale.title3
        case .headline: return T.TypeScale.headline
        case .body: return T.TypeScale.body
        case .callout: return T.TypeScale.callout
        case .subheadline: return T.TypeScale.subheadline
        case .footnote: return T.TypeScale.footnote
        case .caption: return T.TypeScale.caption
        }
    }
}

enum TextTone {
    case primary, secondary, strong, destructive, onAccent, disabled

    var color: Color {
        switch self {
        case .primary: return C.textPrimary
        case .secondary: return C.textSecondary
        case .strong: return C.strong
        case .destructive: return C.destructive
        case .onAccent: return C.onAccent
        case .disabled: return C.textDisabled
        }
    }
}

/// 「不」「沒」「未」跟後面的字一起換行，「不會」「沒有」這種連同再後面一個字，
/// 免得單看下一行意思相反（「用了就不／能換到別趟」）。沒有這幾個字就回 nil。
/// 放在 DomyText 裡，每一頁的字都有，不用一句一句補
private func heldNegatives(_ text: String) -> String? {
    guard text.contains(where: { (ch: Character) -> Bool in ch == "不" || ch == "沒" || ch == "未" }) else { return nil }
    return text
        .replacingOccurrences(
            of: "([不沒未])\u{2060}?([會能用要有])\u{2060}?(?=\\p{Han})", with: "$1\u{2060}$2\u{2060}",
            options: .regularExpression)
        .replacingOccurrences(of: "([不沒未])(?=\\p{Han})", with: "$1\u{2060}", options: .regularExpression)
}

/// 拿掉黏字用的 U+2060、U+00A0，念給 VoiceOver 的用
private func unglued(_ text: String) -> String {
    return text
        .replacingOccurrences(of: "\u{2060}", with: "")
        .replacingOccurrences(of: "\u{00A0}", with: " ")
}

/// 所有畫面上的字都用這個。用法：`DomyText("標題", .title2)`、`DomyText("說明", .footnote, tone: .secondary)`
struct DomyText: View {
    let text: String
    var variant: TextVariant = .body
    var tone: TextTone = .primary
    var weight: Font.Weight?
    var lines: Int?
    var align: TextAlignment = .leading
    var color: Color?
    /// 這段字是會變的數字（金額、計數）：換值時每一位數滾過去，不是直接跳
    var numeric: Bool = false

    init(
        _ text: String,
        _ variant: TextVariant = .body,
        tone: TextTone = .primary,
        weight: Font.Weight? = nil,
        lines: Int? = nil,
        align: TextAlignment = .leading,
        color: Color? = nil,
        numeric: Bool = false
    ) {
        self.text = text
        self.variant = variant
        self.tone = tone
        self.weight = weight
        self.lines = lines
        self.align = align
        self.color = color
        self.numeric = numeric
    }

    var body: some View {
        if let held = heldNegatives(text) {
            // 黏字只給畫面用，念的照原字
            words(held).accessibilityLabel(unglued(text))
        } else {
            words(text)
        }
    }

    private func words(_ shown: String) -> some View {
        Text(shown)
            .contentTransition(numeric ? .numericText() : .identity)
            .font(variant.style.font.weight(weight ?? variant.style.weight))
            .lineSpacing(variant.style.lineSpacing)
            .foregroundStyle(color ?? tone.color)
            .multilineTextAlignment(align)
            .lineLimit(lines)
            .fixedSize(horizontal: false, vertical: true)
    }
}

extension View {
    /// 讓一段字往左靠、佔滿整列寬（等於 RN 的 flex: 1）
    func fillLeading() -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 震動。全部走這裡，之後要調手感只改一個地方
enum Haptic {
    static func select() {
        UISelectionFeedbackGenerator().selectionChanged()
    }

    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    static func notify(_ kind: UINotificationFeedbackGenerator.FeedbackType) {
        UINotificationFeedbackGenerator().notificationOccurred(kind)
    }
}

/// 膠囊按鈕、選項的字離上下框的空，跟著系統字級一起變大。一般字級時比最小高度小，看起來跟固定高度一樣；
/// 字放大後膠囊跟著長高，字不會貼到框
private struct ControlPad: ViewModifier {
    @ScaledMetric(relativeTo: .callout) private var gap: CGFloat = T.Space.s1 + T.Space.s1 / 2

    func body(content: Content) -> some View {
        content.padding(.vertical, gap)
    }
}

extension View {
    /// 膠囊的字上下留的空。後面接 `.frame(minHeight:)`，不要用固定的 height
    func controlPad() -> some View {
        modifier(ControlPad())
    }
}

/// 按下時的回饋：一般縮小一點；系統開了「減少動態」就改成變淡，不做縮放
struct PressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? T.Motion.pressScale : 1)
            .opacity(configuration.isPressed && reduceMotion ? T.Motion.pressedOpacity : 1)
            .animation(Motion.press, value: configuration.isPressed)
    }
}

/// 列的按下回饋：整列底色變灰
struct RowPressStyle: ButtonStyle {
    var selected: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(selected ? C.soft : (configuration.isPressed ? C.surfaceMuted : Color.clear))
    }
}

enum ButtonVariant {
    case primary, secondary, plain, destructive
}

enum ButtonSize {
    case regular, compact
}

/// 一個畫面最多一顆 primary。危險操作用 destructive，不用產品色。
/// 停用時請換字（例：「整理中…」），不要只靠顏色變淡。
struct DomyButton: View {
    @Environment(\.dynamicTypeSize) private var typeSize: DynamicTypeSize
    let title: String
    var variant: ButtonVariant = .primary
    var size: ButtonSize = .regular
    var disabled: Bool = false
    var fullWidth: Bool = false
    var haptic: Bool?
    var label: String?
    let action: () -> Void

    init(
        _ title: String,
        variant: ButtonVariant = .primary,
        size: ButtonSize = .regular,
        disabled: Bool = false,
        fullWidth: Bool = false,
        haptic: Bool? = nil,
        label: String? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.variant = variant
        self.size = size
        self.disabled = disabled
        self.fullWidth = fullWidth
        self.haptic = haptic
        self.label = label
        self.action = action
    }

    private var background: Color {
        if disabled { return C.surfaceMuted }
        switch variant {
        case .primary: return C.accent
        case .secondary: return C.surfaceMuted
        case .plain: return Color.clear
        case .destructive: return C.destructiveSoft
        }
    }

    private var foreground: Color {
        if disabled { return C.textDisabled }
        switch variant {
        case .primary: return C.onAccent
        case .secondary: return C.textPrimary
        case .plain: return C.strong
        case .destructive: return C.destructive
        }
    }

    var body: some View {
        let height: CGFloat = size == .compact ? T.Size.buttonCompact : T.Size.button
        let style: DomyTypeStyle = size == .compact ? T.TypeScale.callout : T.TypeScale.headline
        Button {
            if TouchTravel.dragged { return }
            if haptic ?? false { Haptic.select() }
            action()
        } label: {
            Text(title)
                .font(style.font)
                .foregroundStyle(foreground)
                // 輔助大字時一行放不下「都不要，再找三個」，讓它折成兩行，不截成「…」；一般字級照舊一行
                .lineLimit(typeSize.isAccessibilitySize ? 2 : 1)
                .multilineTextAlignment(.center)
                .padding(.horizontal, size == .compact ? T.Space.s4 : T.Space.s6)
                .frame(maxWidth: fullWidth ? .infinity : nil)
                .controlPad()
                .frame(minHeight: height)
                .background(background, in: Capsule())
                // App 本地：次要按鈕只有一種樣子，淡底加 1 點能按的框（LocalKit.swift 的 controlFrame）
                .controlFrame(Capsule(), on: variant == .secondary && !disabled)
                // 小顆的上下各讓 4：一般字級剛好湊滿點擊高度，字放大長高之後跟旁邊的還有空
                .padding(.vertical, size == .compact ? T.Space.s1 : 0)
                .frame(minHeight: T.Size.touch)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .disabled(disabled)
        .accessibilityLabel(label ?? title)
    }
}

/// 導覽列兩側的白底圓鈕。給 title 是文字膠囊（例：「關閉」）；給 icon（SVG path）是圓鈕，label 一定要給
struct DomyIconButton: View {
    var title: String?
    var icon: String?
    let label: String
    var neutral: Bool = false
    let action: () -> Void

    init(
        title: String? = nil,
        icon: String? = nil,
        label: String,
        neutral: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.label = label
        self.neutral = neutral
        self.action = action
    }

    var body: some View {
        let color: Color = neutral ? C.textPrimary : (title == nil ? C.accent : C.strong)
        Button(action: steady(action)) {
            Group {
                if let title {
                    Text(title).font(T.TypeScale.callout.font).foregroundStyle(color)
                        .lineLimit(1)
                        .padding(.horizontal, T.Space.s4)
                        .controlPad()
                } else if let icon {
                    LineIcon(icon, color: color)
                }
            }
            .frame(minWidth: T.Size.iconButton, minHeight: T.Size.iconButton)
            .background(C.surface, in: Capsule())
            .domyElevation(T.Elevation.level1)
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(label)
    }
}

/// 1px 分隔線
struct Hairline: View {
    var body: some View {
        Rectangle().fill(C.separator).frame(height: T.Size.hairline)
    }
}
