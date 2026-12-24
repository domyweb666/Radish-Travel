// 場景圖（介面重新規劃片 10，畫面規格「牌的長相」）：扁平的色塊，不畫人、不寫字、不放商標。
// 圖是內容，不是介面：顏色是場景自己的，淺色深色用同一組，所以這個檔跟 RadishShape 一樣不過 check-hardcoded。
// 這裡只管顏色和畫法。座標在 RadishCore 的 SceneBook.swift（Resources/scene-art.json），
// 哪一站用哪一張在 CardScenes.swift（首爾的對照表）和 ScenePick.swift（照站名配）。
// 改圖改 .uiux/13-介面重新規劃-2026-12-23/場景圖/ 的 scenes*.py，再跑同資料夾的 export_app.py。
import SwiftUI

extension SceneInk {
    /// 色碼照 scenes.py 的 INK，單元測試會對。加顏色三個地方一起加：INK、SceneInk、這裡
    var color: Color {
        switch self {
        case .sky: return Color(domyLight: 0x9DD3E8, domyDark: 0x9DD3E8)
        case .night: return Color(domyLight: 0x2B2F6B, domyDark: 0x2B2F6B)
        case .yellow: return Color(domyLight: 0xFFD257, domyDark: 0xFFD257)
        case .orange: return Color(domyLight: 0xFF9A3D, domyDark: 0xFF9A3D)
        case .brick: return Color(domyLight: 0xC4553A, domyDark: 0xC4553A)
        case .green: return Color(domyLight: 0x3F7D4E, domyDark: 0x3F7D4E)
        case .leaf: return Color(domyLight: 0xA8D5A2, domyDark: 0xA8D5A2)
        case .cream: return Color(domyLight: 0xFFF4E0, domyDark: 0xFFF4E0)
        case .brown: return Color(domyLight: 0x3A1A04, domyDark: 0x3A1A04)
        case .roof: return Color(domyLight: 0x4A4A50, domyDark: 0x4A4A50)
        case .pink: return Color(domyLight: 0xF2A7A3, domyDark: 0xF2A7A3)
        case .purple: return Color(domyLight: 0x9A86C6, domyDark: 0x9A86C6)
        }
    }
}

/// 可以直接畫的一張圖
private struct ScenePicture {
    struct Paint {
        let path: Path
        let color: Color
    }

    let label: String
    let paints: [Paint]

    init(_ drawing: SceneDrawing) {
        label = drawing.label
        paints = drawing.pieces.map { (piece: ScenePiece) -> Paint in
            Paint(path: scenePath(piece.shape), color: piece.ink.color)
        }
    }
}

/// 做好的圖留著：清單捲動、牌翻來翻去時不必再解一次文字
@MainActor
private enum SceneShelf {
    private static var made: [String: ScenePicture] = [:]

    static func picture(_ id: String) -> ScenePicture? {
        if let done = made[id] { return done }
        guard let drawing = sceneDrawing(id) else { return nil }
        let picture: ScenePicture = ScenePicture(drawing)
        made[id] = picture
        return picture
    }
}

private func scenePath(_ shape: SceneShape) -> Path {
    switch shape {
    case .rect(let x, let y, let w, let h):
        return Path(CGRect(x: x, y: y, width: w, height: h))
    case .oval(let cx, let cy, let rx, let ry):
        return sceneOval(cx, cy, rx, ry)
    case .ring(let cx, let cy, let rx, let ry, let width):
        return sceneOval(cx, cy, rx, ry).strokedPath(StrokeStyle(lineWidth: width))
    case .fill(let steps):
        return scenePath(steps)
    case .stroke(let steps, let width):
        return scenePath(steps).strokedPath(StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }
}

private func sceneOval(_ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double) -> Path {
    return Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2))
}

private func scenePath(_ steps: [SceneStep]) -> Path {
    var path: Path = Path()
    for step in steps {
        switch step {
        case .move(let to):
            path.move(to: scenePoint(to))
        case .line(let to):
            path.addLine(to: scenePoint(to))
        case .quad(let to, let control):
            path.addQuadCurve(to: scenePoint(to), control: scenePoint(control))
        case .curve(let to, let control1, let control2):
            path.addCurve(to: scenePoint(to), control1: scenePoint(control1), control2: scenePoint(control2))
        case .close:
            path.closeSubpath()
        }
    }
    return path
}

private func scenePoint(_ p: ScenePoint) -> CGPoint {
    return CGPoint(x: p.x, y: p.y)
}

/// 一張正方形的場景圖。給多大就畫多大；圓角由外面裁（牌面 PlaceCard）。
/// 沒有這張圖、讀不到資料是 nil，外面改放種類圖示。
/// 用法：if let art = SceneArt(scene: sceneOf(place.id)) { art } else { … }；行程裡的站用 stopScene(it, trip)
@MainActor
struct SceneArt: View {
    /// 畫布的格子邊長
    private static let box: CGFloat = 100
    private let picture: ScenePicture

    init?(scene: String?) {
        guard let scene, let picture = SceneShelf.picture(scene) else { return nil }
        self.picture = picture
    }

    var body: some View {
        let paints: [ScenePicture.Paint] = picture.paints
        let box: CGFloat = SceneArt.box
        Canvas { (context: inout GraphicsContext, size: CGSize) in
            // 不是正方形時照長邊放大到蓋滿、置中，超出去的由外面裁掉
            let scale: CGFloat = max(size.width, size.height) / box
            let fit: CGAffineTransform = CGAffineTransform(
                translationX: (size.width - box * scale) / 2,
                y: (size.height - box * scale) / 2
            ).scaledBy(x: scale, y: scale)
            for paint in paints {
                context.fill(paint.path.applying(fit), with: .color(paint.color))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(picture.label)
        .accessibilityAddTraits(.isImage)
    }
}
