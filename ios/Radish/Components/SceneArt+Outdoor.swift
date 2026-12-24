// 牌面場景圖的座標：戶外。用腳本產生，不要手改：
// 改 .uiux/13-介面重新規劃-2026-12-23/場景圖/scenes.py，再跑同資料夾的 build.py（預覽圖和這份一起重出）。
import SwiftUI

extension SceneKind {
    /// 樹和一條小路
    static func parkPieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.sky),
            ScenePiece(path: sceneOval(80, 18, 9, 9), color: SceneInk.yellow),
            ScenePiece(path: sceneOval(50, 92, 90, 34), color: SceneInk.leaf),
            ScenePiece(path: svgPath("M46 60H54Q58 78 78 100H26Q48 78 46 60Z"), color: SceneInk.cream),
            ScenePiece(path: sceneRect(20, 52, 6, 26), color: SceneInk.brown),
            ScenePiece(path: sceneOval(23, 42, 18, 20), color: SceneInk.green),
            ScenePiece(path: sceneRect(78, 54, 5, 18), color: SceneInk.brown),
            ScenePiece(path: sceneOval(80, 48, 13, 15), color: SceneInk.green),
        ]
    }

    /// 河上的大橋
    static func riverPieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.yellow),
            ScenePiece(path: sceneOval(72, 24, 10, 10), color: SceneInk.orange),
            ScenePiece(path: sceneRect(0, 54, 100, 46), color: SceneInk.night),
            ScenePiece(path: sceneLine("M-14 50Q3 14 20 50Q42 14 64 50Q86 14 108 50", 4), color: SceneInk.brick),
            ScenePiece(path: sceneRect(16, 50, 8, 20), color: SceneInk.roof),
            ScenePiece(path: sceneRect(60, 50, 8, 20), color: SceneInk.roof),
            ScenePiece(path: sceneRect(0, 48, 100, 6), color: SceneInk.roof),
            ScenePiece(path: sceneLine("M34 66H48M76 74H90M40 80H54", 3), color: SceneInk.sky),
            ScenePiece(path: svgPath("M0 82Q40 82 100 96V100H0Z"), color: SceneInk.green),
        ]
    }

    /// 水面上一艘小船
    static func boatPieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.sky),
            ScenePiece(path: sceneOval(50, 58, 62, 12), color: SceneInk.green),
            ScenePiece(path: sceneRect(0, 58, 100, 42), color: SceneInk.night),
            ScenePiece(path: svgPath("M30 74H70L64 84H36Z"), color: SceneInk.brown),
            ScenePiece(path: svgPath("M52 44V72H68Z"), color: SceneInk.cream),
        ]
    }
}
