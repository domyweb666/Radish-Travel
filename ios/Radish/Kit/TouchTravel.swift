import SwiftUI
import UIKit
import UIKit.UIGestureRecognizerSubclass

/// 手指從按下到現在上下走了多遠。只看不擋，捲動、拉半頁、點按都照系統原本的。
/// 為什麼要有：把半頁往上拉的時候，按鈕跟著手指一起往上，手指一直壓在同一顆上，系統偶爾會當成點了它
/// （2026-12-27 重複拖 24 次中 2 次，「附近還有什麼」那張會直接多排一站）
@MainActor
final class TouchTravel {
    static let shared: TouchTravel = TouchTravel()
    private var startY: CGFloat = 0
    private var far: CGFloat = 0
    /// 手指離開的時間。nil 是還按著
    private var endedAt: TimeInterval?

    private init() {}

    /// 這一下其實是在拉，不是點。按鈕動作的第一行問這個，是就不做。
    /// 離開超過一秒的不算：之後用 VoiceOver 或鍵盤按的，跟前一次拉沒有關係
    static var dragged: Bool {
        let one: TouchTravel = shared
        guard one.far > T.Space.s4 else { return false }
        guard let end = one.endedAt else { return true }
        return ProcessInfo.processInfo.systemUptime - end < 1  // 等按鈕收到這一下的時間，不是動畫
    }

    func began(_ y: CGFloat) {
        startY = y
        far = 0
        endedAt = nil
    }

    func moved(_ y: CGFloat) {
        far = max(far, abs(y - startY))
    }

    func ended() {
        endedAt = ProcessInfo.processInfo.systemUptime
    }
}

/// 包住按鈕的動作：手指是在拉的時候放開，就不做
@MainActor
func steady(_ action: @escaping () -> Void) -> @MainActor () -> Void {
    return {
        if TouchTravel.dragged { return }
        action()
    }
}

/// 掛在視窗上旁聽手指。自己永遠不成立，也不擋別人、不被別人擋
private final class TravelRecognizer: UIGestureRecognizer {
    private weak var finger: UITouch?

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        // 只看第一根手指
        guard finger == nil, let touch = touches.first else { return }
        finger = touch
        TouchTravel.shared.began(touch.location(in: nil).y)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let finger, touches.contains(finger) else { return }
        TouchTravel.shared.moved(finger.location(in: nil).y)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        finish(touches)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        finish(touches)
    }

    private func finish(_ touches: Set<UITouch>) {
        guard let finger, touches.contains(finger) else { return }
        TouchTravel.shared.moved(finger.location(in: nil).y)
        TouchTravel.shared.ended()
        state = .failed
    }

    override func reset() {
        super.reset()
        finger = nil
    }

    override func canPrevent(_ preventedGestureRecognizer: UIGestureRecognizer) -> Bool {
        return false
    }

    override func canBePrevented(by preventingGestureRecognizer: UIGestureRecognizer) -> Bool {
        return false
    }
}

/// 看不見的一塊，進到視窗時把旁聽的掛上去。外殼（RootView）放一個就好，半頁在同一個視窗裡
struct TouchTravelProbe: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let view: ProbeView = ProbeView()
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {}

    private final class ProbeView: UIView {
        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard let window else { return }
            let there: Bool = (window.gestureRecognizers ?? []).contains { (r: UIGestureRecognizer) -> Bool in
                return r is TravelRecognizer
            }
            if there { return }
            let ear: TravelRecognizer = TravelRecognizer()
            ear.cancelsTouchesInView = false
            ear.delaysTouchesBegan = false
            ear.delaysTouchesEnded = false
            window.addGestureRecognizer(ear)
        }
    }
}
