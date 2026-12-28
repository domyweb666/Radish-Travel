// 拿到新貼紙時，從畫面上面滑下來的一條：「拿到新貼紙：腿好痠」。幾秒後自己收，往上撥也收，點了打開成就頁那一張。
// 掛在外殼（RadishApp.swift），一個 app 一份。哪幾張是新的由 AppStore 記（freshStickers）。
// 到站那一下、半頁、對話框、排整趟的等待頁開著時先等，收掉了才出來。不發系統通知；提示條在下面，兩個不會疊到。
import Accessibility
import SwiftUI
import UIKit

/// 要不要跳。正式版一律會；UI 測試（帶 -uitest）預設不跳，別的測試才不會被蓋到，帶 -uitest-stickers 才跟正式版一樣
enum StickerGate {
    static var on: Bool {
        #if DEBUG
            let args: [String] = ProcessInfo.processInfo.arguments
            if args.contains("-uitest") && !args.contains("-uitest-stickers") { return false }
        #endif
        return true
    }

    /// 停幾秒才自己收。開著 VoiceOver 要先聽完再滑過去，停久一點；UI 測試的雲端機器慢，跟提示條一樣停 30 秒
    @MainActor static var stay: Double {
        #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-uitest-notice-long") { return 30 }
        #endif
        return UIAccessibility.isVoiceOverRunning ? 15 : 5
    }

    /// 做完那個動作之後先等一下：到站那一下、半頁要這時候才升起來
    static let settle: Double = 0.8
    /// 有東西開著時，隔多久再看一次
    static let poll: Double = 0.4
}

struct StickerBanner: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav
    @Environment(\.accessibilityReduceMotion) private var reduceMotion: Bool
    /// 現在這一條講的那幾張。空的就是沒有
    @State private var shown: [Milestone] = []

    var body: some View {
        ZStack(alignment: .top) {
            if let first = shown.first {
                card(first)
                    .padding(.horizontal, T.Size.screenMargin)
                    .padding(.top, T.Space.s2)
                    .transition(way)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .task(id: store.freshStickers) {
            await next()
        }
        .task(id: shown) {
            await fold()
        }
        // 按了復原、清掉重來：已經沒有的那幾張不再講
        .onChange(of: store.s.stickers) { (_: [String: StickerMark]?, now: [String: StickerMark]?) in
            let left: [Milestone] = shown.filter { (m: Milestone) -> Bool in now?[m.id] != nil }
            if left.count != shown.count { change(left) }
        }
    }

    private var way: AnyTransition {
        if reduceMotion { return AnyTransition.opacity }
        return AnyTransition.move(edge: .top).combined(with: .opacity)
    }

    private func card(_ first: Milestone) -> some View {
        let text: String = stickerNews(shown)
        return HStack(spacing: T.Space.s3) {
            StickerArt(m: first)
                .frame(width: T.Size.button, height: T.Size.button)
            DomyText(text, .headline, color: C.surface)
                .fillLeading()
            Chevron(color: C.surface)
        }
        .padding(.vertical, T.Space.s2)
        .padding(.horizontal, T.Space.s3)
        .background(C.textPrimary, in: RoundedRectangle(cornerRadius: T.Radius.lg, style: .continuous))
        .domyElevation(T.Elevation.level2)
        .contentShape(Rectangle())
        .onTapGesture { open() }
        .gesture(swipeUp)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
        .accessibilityHint("點兩下看貼紙")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { open() }
        .accessibilityIdentifier("sticker-banner")
    }

    private var swipeUp: some Gesture {
        DragGesture(minimumDistance: T.Space.s3)
            .onEnded { (drag: DragGesture.Value) in
                if drag.translation.height < 0 { change([]) }
            }
    }

    /// 等沒有東西蓋著才拿出來講
    private func next() async {
        guard StickerGate.on, !store.freshStickers.isEmpty else { return }
        try? await Task.sleep(for: .seconds(StickerGate.settle))
        while !Task.isCancelled && covered {
            try? await Task.sleep(for: .seconds(StickerGate.poll))
        }
        if Task.isCancelled { return }
        let list: [Milestone] = store.takeStickers()
        if list.isEmpty { return }
        change(list)
        AccessibilityNotification.Announcement(stickerNews(list)).post()
    }

    private func fold() async {
        if shown.isEmpty { return }
        try? await Task.sleep(for: .seconds(StickerGate.stay))
        if Task.isCancelled { return }
        change([])
    }

    private func change(_ list: [Milestone]) {
        withAnimation(Motion.transition) {
            shown = list
        }
    }

    /// 一張就直接開那一張，好幾張開成就頁自己挑
    private func open() {
        let only: String? = shown.count == 1 ? shown.first?.id : nil
        if shown.isEmpty { return }
        change([])
        nav.showStickers(only)
    }

    /// 現在有沒有別的東西蓋著：半頁、全螢幕、對話框、排整趟的等待頁
    private var covered: Bool {
        if store.wholeCovering { return true }
        let scenes: [UIWindowScene] = UIApplication.shared.connectedScenes.compactMap { (x: UIScene) -> UIWindowScene? in
            x as? UIWindowScene
        }
        return scenes.contains { (scene: UIWindowScene) -> Bool in
            scene.windows.contains { (w: UIWindow) -> Bool in w.rootViewController?.presentedViewController != nil }
        }
    }
}
