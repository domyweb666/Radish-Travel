// 牌面場景圖的座標：老房子與古蹟。用腳本產生，不要手改：
// 改 .uiux/13-介面重新規劃-2026-12-23/場景圖/scenes.py，再跑同資料夾的 build.py（預覽圖和這份一起重出）。
import SwiftUI

extension SceneKind {
    /// 兩間矮房子掛著燈籠
    static func streetPieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.sky),
            ScenePiece(path: sceneRect(6, 54, 40, 46), color: SceneInk.brick),
            ScenePiece(path: sceneRect(54, 46, 40, 54), color: SceneInk.brown),
            ScenePiece(path: sceneRoof(2, 56, 48, rise: 12, inset: 8), color: SceneInk.roof),
            ScenePiece(path: sceneRoof(50, 48, 48, rise: 12, inset: 8), color: SceneInk.roof),
            ScenePiece(path: sceneOval(26, 76, 7, 7), color: SceneInk.yellow),
            ScenePiece(path: sceneOval(74, 72, 7, 7), color: SceneInk.yellow),
        ]
    }

    /// 一排瓦屋頂
    static func hanokPieces() -> [ScenePiece] {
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
    }

    /// 兩層屋頂的磚紅宮殿
    static func palacePieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.sky),
            ScenePiece(path: sceneRect(30, 32, 40, 16), color: SceneInk.brick),
            ScenePiece(path: sceneRoof(18, 36, 64, rise: 18, inset: 14), color: SceneInk.roof),
            ScenePiece(path: sceneRect(14, 58, 72, 34), color: SceneInk.brick),
            ScenePiece(path: sceneRoof(4, 62, 92, rise: 18, inset: 14), color: SceneInk.roof),
            ScenePiece(path: sceneRect(42, 72, 16, 20), color: SceneInk.brown),
            ScenePiece(path: sceneRect(0, 92, 100, 8), color: SceneInk.cream),
        ]
    }

    /// 石頭城牆和城門樓
    static func fortPieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.sky),
            ScenePiece(path: sceneOval(50, 62, 76, 22), color: SceneInk.green),
            ScenePiece(path: sceneRect(32, 38, 36, 18), color: SceneInk.brick),
            ScenePiece(path: sceneRoof(22, 42, 56, rise: 16, inset: 12), color: SceneInk.roof),
            ScenePiece(path: sceneRect(0, 62, 100, 30), color: SceneInk.cream),
            ScenePiece(path: sceneRect(-3, 54, 10, 9), color: SceneInk.cream),
            ScenePiece(path: sceneRect(13, 54, 10, 9), color: SceneInk.cream),
            ScenePiece(path: sceneRect(29, 54, 10, 9), color: SceneInk.cream),
            ScenePiece(path: sceneRect(45, 54, 10, 9), color: SceneInk.cream),
            ScenePiece(path: sceneRect(61, 54, 10, 9), color: SceneInk.cream),
            ScenePiece(path: sceneRect(77, 54, 10, 9), color: SceneInk.cream),
            ScenePiece(path: sceneRect(93, 54, 10, 9), color: SceneInk.cream),
            ScenePiece(path: svgPath("M39 92V80Q39 69 50 69Q61 69 61 80V92Z"), color: SceneInk.brown),
            ScenePiece(path: sceneRect(0, 92, 100, 8), color: SceneInk.leaf),
            ScenePiece(path: sceneLine("M87 54V26", 3), color: SceneInk.brown),
            ScenePiece(path: svgPath("M87 25L73 31L87 38Z"), color: SceneInk.orange),
        ]
    }

    /// 掛起來的一套韓服
    static func hanbokPieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.leaf),
            ScenePiece(path: sceneLine("M50 18V13Q50 7 55 8", 3), color: SceneInk.brown),
            ScenePiece(path: svgPath("M36 44H64L86 92Q50 101 14 92Z"), color: SceneInk.brick),
            ScenePiece(path: svgPath("M40 20H60L94 46Q90 58 80 60L65 48V52H35V48L20 60Q10 58 6 46Z"), color: SceneInk.cream),
            ScenePiece(path: svgPath("M41 20H59L50 36Z"), color: SceneInk.yellow),
            ScenePiece(path: sceneLine("M50 40L43 72M50 40L58 64", 5), color: SceneInk.green),
            ScenePiece(path: sceneOval(50, 40, 6, 5), color: SceneInk.green),
        ]
    }
}
