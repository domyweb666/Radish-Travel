// 牌面上的場景圖（介面重新規劃片 10，畫面規格「牌的長相」）：扁平的色塊，一張三到五塊，不畫人。
// 圖是內容，不是介面：顏色是場景自己的，淺色深色用同一組，所以這個檔跟 RadishShape 一樣不過 check-hardcoded。
// 座標照畫布的 100×100 格子寫（.uiux/13-介面重新規劃-2026-12-23/project/CardSwap.dc.html 的三張 SVG）。
// 現在只畫了三張樣張：老街、韓屋、市場。其他場景等多米看過樣張才畫，還沒畫的 SceneKind 認不得，牌面就不放圖。
// 哪個地點用哪一張在 RadishCore/CardScenes.swift（Resources/scenes.json）。
import SwiftUI

/// 已經畫好的場景。rawValue 就是 scenes.json 裡的場景代號，加一張圖就加一個 case 和下面的 pieces
enum SceneKind: String, CaseIterable {
    /// 兩間矮房子掛著燈籠（仁寺洞）
    case street
    /// 一排瓦屋頂（北村、益善洞）
    case hanok
    /// 橘色棚子下的小吃（通仁市場那幾個市場）
    case market

    /// 這個地點的牌面有沒有畫好的圖。對不到、還沒畫的是 nil
    init?(placeId: String) {
        guard let key = sceneOf(placeId), let kind = SceneKind(rawValue: key) else { return nil }
        self = kind
    }

    /// 給讀螢幕軟體念的
    var label: String {
        switch self {
        case .street: return "兩間矮房子掛著燈籠"
        case .hanok: return "一排瓦屋頂"
        case .market: return "橘色棚子下的小吃"
        }
    }
}

/// 場景的顏色，照畫面規格列的那幾個
private enum SceneInk {
    static let sky = Color(domyLight: 0x9DD3E8, domyDark: 0x9DD3E8)
    static let yellow = Color(domyLight: 0xFFD257, domyDark: 0xFFD257)
    static let orange = Color(domyLight: 0xFF9A3D, domyDark: 0xFF9A3D)
    static let brick = Color(domyLight: 0xC4553A, domyDark: 0xC4553A)
    static let green = Color(domyLight: 0x3F7D4E, domyDark: 0x3F7D4E)
    static let cream = Color(domyLight: 0xFFF4E0, domyDark: 0xFFF4E0)
    static let brown = Color(domyLight: 0x3A1A04, domyDark: 0x3A1A04)
    static let roof = Color(domyLight: 0x4A4A50, domyDark: 0x4A4A50)
}

/// 一塊色塊：100×100 格子裡的一個形狀
private struct ScenePiece {
    let path: Path
    let color: Color
}

private func sceneRect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> Path {
    return Path(CGRect(x: x, y: y, width: w, height: h))
}

private func sceneOval(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
    return Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2))
}

/// 幾個點連起來的多邊形
private func scenePoly(_ pts: [CGPoint]) -> Path {
    var path: Path = Path()
    guard let first = pts.first else { return path }
    path.move(to: first)
    for p in pts.dropFirst() {
        path.addLine(to: p)
    }
    path.closeSubpath()
    return path
}

/// 屋頂：上窄下寬的梯形。x 是下緣左邊，y 是下緣，上緣比下緣高 rise、左右各縮 inset
private func sceneRoof(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, rise: CGFloat, inset: CGFloat) -> Path {
    return scenePoly([
        CGPoint(x: x, y: y), CGPoint(x: x + inset, y: y - rise),
        CGPoint(x: x + w - inset, y: y - rise), CGPoint(x: x + w, y: y),
    ])
}

/// 每一張由下往上疊的色塊
private func scenePieces(_ kind: SceneKind) -> [ScenePiece] {
    switch kind {
    case .street:
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.sky),
            ScenePiece(path: sceneRect(6, 54, 40, 46), color: SceneInk.brick),
            ScenePiece(path: sceneRect(54, 46, 40, 54), color: SceneInk.brown),
            ScenePiece(path: sceneRoof(2, 56, 48, rise: 12, inset: 8), color: SceneInk.roof),
            ScenePiece(path: sceneRoof(50, 48, 48, rise: 12, inset: 8), color: SceneInk.roof),
            ScenePiece(path: sceneOval(26, 76, 7, 7), color: SceneInk.yellow),
            ScenePiece(path: sceneOval(74, 72, 7, 7), color: SceneInk.yellow),
        ]
    case .hanok:
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.sky),
            ScenePiece(path: sceneOval(50, 50, 70, 22), color: SceneInk.green),
            ScenePiece(path: sceneRect(0, 64, 100, 36), color: SceneInk.cream),
            ScenePiece(path: sceneRoof(-4, 66, 42, rise: 16, inset: 10), color: SceneInk.roof),
            ScenePiece(path: sceneRoof(30, 66, 42, rise: 16, inset: 10), color: SceneInk.roof),
            ScenePiece(path: sceneRoof(64, 66, 42, rise: 16, inset: 10), color: SceneInk.roof),
            ScenePiece(path: sceneRect(12, 78, 10, 22), color: SceneInk.brown),
            ScenePiece(path: sceneRect(46, 78, 10, 22), color: SceneInk.brown),
            ScenePiece(path: sceneRect(80, 78, 10, 22), color: SceneInk.brown),
        ]
    case .market:
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.cream),
            ScenePiece(path: sceneRoof(2, 42, 96, rise: 26, inset: 10), color: SceneInk.orange),
            ScenePiece(path: sceneRect(8, 74, 84, 26), color: SceneInk.brown),
            ScenePiece(path: sceneOval(26, 64, 10, 10), color: SceneInk.yellow),
            ScenePiece(path: sceneOval(74, 64, 10, 10), color: SceneInk.yellow),
            ScenePiece(path: sceneOval(50, 64, 10, 10), color: SceneInk.brick),
        ]
    }
}

/// 一張正方形的場景圖。給多大就畫多大；圓角由外面裁（牌面 PlaceCard）
struct SceneArt: View {
    /// 畫布的格子邊長
    private static let box: CGFloat = 100
    let kind: SceneKind

    var body: some View {
        Canvas { (context: inout GraphicsContext, size: CGSize) in
            // 不是正方形時照長邊放大到蓋滿、置中，超出去的由外面裁掉
            let scale: CGFloat = max(size.width, size.height) / SceneArt.box
            let fit: CGAffineTransform = CGAffineTransform(
                translationX: (size.width - SceneArt.box * scale) / 2,
                y: (size.height - SceneArt.box * scale) / 2
            ).scaledBy(x: scale, y: scale)
            for piece in scenePieces(kind) {
                context.fill(piece.path.applying(fit), with: .color(piece.color))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(kind.label)
        .accessibilityAddTraits(.isImage)
    }
}
