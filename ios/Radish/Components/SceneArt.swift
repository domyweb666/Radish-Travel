// 牌面上的場景圖（介面重新規劃片 10，畫面規格「牌的長相」）：扁平的色塊，不畫人、不寫字、不放商標。
// 圖是內容，不是介面：顏色是場景自己的，淺色深色用同一組，所以這個檔跟 RadishShape 一樣不過 check-hardcoded。
// 這裡放種類、顏色、畫法；每一張的座標在 SceneArt+Old／Landmark／Food／Fun／Outdoor.swift，那五個檔是腳本產生的：
// 改圖改 .uiux/13-介面重新規劃-2026-12-23/場景圖/scenes.py，再跑同資料夾的 build.py（預覽圖和座標一起重出，也會對這個檔）。
// 哪個地點用哪一張在 RadishCore/CardScenes.swift（Resources/scenes.json）。首爾每一站都有圖；別的城市沒有，牌面放種類圖示。
import SwiftUI

/// 畫好的場景。rawValue 就是 scenes.json 裡的場景代號，兩邊要一樣多
enum SceneKind: String, CaseIterable {
    case street
    case hanok
    case palace
    case fort
    case hanbok
    case tower
    case sky
    case museum
    case ddp
    case books
    case stage
    case market
    case stall
    case tteok
    case soup
    case grill
    case feast
    case chicken
    case fine
    case cafe
    case beer
    case shop
    case neon
    case ring
    case kpop
    case coaster
    case spa
    case park
    case river
    case boat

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
        case .palace: return "兩層屋頂的磚紅宮殿"
        case .fort: return "石頭城牆和城門樓"
        case .hanbok: return "掛起來的一套韓服"
        case .tower: return "山頂上的觀景塔"
        case .sky: return "夜裡很高的一棟塔樓"
        case .museum: return "方正的建築和柱子"
        case .ddp: return "夜裡彎彎的銀白色建築"
        case .books: return "一整面高高的書架"
        case .stage: return "拉開的布幕和聚光燈"
        case .market: return "橘色棚子下的小吃"
        case .stall: return "晚上亮著燈的小吃推車"
        case .tteok: return "一鍋紅通通的炒年糕"
        case .soup: return "冒著熱氣的一鍋湯"
        case .grill: return "烤網上的肉"
        case .feast: return "擺滿小菜的一桌"
        case .chicken: return "一桶炸雞腿"
        case .fine: return "銀蓋子蓋著的一盤菜"
        case .cafe: return "一杯熱咖啡"
        case .beer: return "兩杯滿滿的啤酒"
        case .shop: return "兩個大購物袋"
        case .neon: return "晚上亮著招牌的街"
        case .ring: return "兩只戒指和一把小槌子"
        case .kpop: return "三支應援手燈"
        case .coaster: return "雲霄飛車"
        case .spa: return "圓頂的汗蒸窯和一疊毛巾"
        case .park: return "樹和一條小路"
        case .river: return "河上的大橋"
        case .boat: return "水面上一艘小船"
        }
    }

    /// 這一張的色塊，由下往上疊
    fileprivate var pieces: [ScenePiece] {
        switch self {
        case .street: return SceneKind.streetPieces()
        case .hanok: return SceneKind.hanokPieces()
        case .palace: return SceneKind.palacePieces()
        case .fort: return SceneKind.fortPieces()
        case .hanbok: return SceneKind.hanbokPieces()
        case .tower: return SceneKind.towerPieces()
        case .sky: return SceneKind.skyPieces()
        case .museum: return SceneKind.museumPieces()
        case .ddp: return SceneKind.ddpPieces()
        case .books: return SceneKind.booksPieces()
        case .stage: return SceneKind.stagePieces()
        case .market: return SceneKind.marketPieces()
        case .stall: return SceneKind.stallPieces()
        case .tteok: return SceneKind.tteokPieces()
        case .soup: return SceneKind.soupPieces()
        case .grill: return SceneKind.grillPieces()
        case .feast: return SceneKind.feastPieces()
        case .chicken: return SceneKind.chickenPieces()
        case .fine: return SceneKind.finePieces()
        case .cafe: return SceneKind.cafePieces()
        case .beer: return SceneKind.beerPieces()
        case .shop: return SceneKind.shopPieces()
        case .neon: return SceneKind.neonPieces()
        case .ring: return SceneKind.ringPieces()
        case .kpop: return SceneKind.kpopPieces()
        case .coaster: return SceneKind.coasterPieces()
        case .spa: return SceneKind.spaPieces()
        case .park: return SceneKind.parkPieces()
        case .river: return SceneKind.riverPieces()
        case .boat: return SceneKind.boatPieces()
        }
    }
}

/// 場景的顏色，照畫面規格列的那幾個
enum SceneInk {
    static let sky = Color(domyLight: 0x9DD3E8, domyDark: 0x9DD3E8)
    static let night = Color(domyLight: 0x2B2F6B, domyDark: 0x2B2F6B)
    static let yellow = Color(domyLight: 0xFFD257, domyDark: 0xFFD257)
    static let orange = Color(domyLight: 0xFF9A3D, domyDark: 0xFF9A3D)
    static let brick = Color(domyLight: 0xC4553A, domyDark: 0xC4553A)
    static let green = Color(domyLight: 0x3F7D4E, domyDark: 0x3F7D4E)
    static let leaf = Color(domyLight: 0xA8D5A2, domyDark: 0xA8D5A2)
    static let cream = Color(domyLight: 0xFFF4E0, domyDark: 0xFFF4E0)
    static let brown = Color(domyLight: 0x3A1A04, domyDark: 0x3A1A04)
    static let roof = Color(domyLight: 0x4A4A50, domyDark: 0x4A4A50)
}

/// 一塊色塊：100×100 格子裡的一個形狀
struct ScenePiece {
    let path: Path
    let color: Color
}

func sceneRect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> Path {
    return Path(CGRect(x: x, y: y, width: w, height: h))
}

func sceneOval(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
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
func sceneRoof(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, rise: CGFloat, inset: CGFloat) -> Path {
    return scenePoly([
        CGPoint(x: x, y: y), CGPoint(x: x + inset, y: y - rise),
        CGPoint(x: x + w - inset, y: y - rise), CGPoint(x: x + w, y: y),
    ])
}

/// 圈：中間是空的，width 是圈的粗細
func sceneRing(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ width: CGFloat) -> Path {
    return sceneOval(cx, cy, rx, ry).strokedPath(StrokeStyle(lineWidth: width))
}

/// 粗線：d 是 SVG 的 path 字串（跟 svgPath 同一種），兩頭和轉角都是圓的
func sceneLine(_ d: String, _ width: CGFloat) -> Path {
    return svgPath(d).strokedPath(StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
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
            for piece in kind.pieces {
                context.fill(piece.path.applying(fit), with: .color(piece.color))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(kind.label)
        .accessibilityAddTraits(.isImage)
    }
}
