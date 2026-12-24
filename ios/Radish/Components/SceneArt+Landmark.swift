// 牌面場景圖的座標：高的地方、大建築、表演。用腳本產生，不要手改：
// 改 .uiux/13-介面重新規劃-2026-12-23/場景圖/scenes.py，再跑同資料夾的 build.py（預覽圖和這份一起重出）。
import SwiftUI

extension SceneKind {
    /// 山頂上的觀景塔
    static func towerPieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.sky),
            ScenePiece(path: sceneLine("M50 22V5", 3), color: SceneInk.brick),
            ScenePiece(path: svgPath("M46 38H54L57 80H43Z"), color: SceneInk.cream),
            ScenePiece(path: sceneRect(42, 17, 16, 9), color: SceneInk.cream),
            ScenePiece(path: svgPath("M34 25H66L61 42H39Z"), color: SceneInk.roof),
            ScenePiece(path: sceneRect(35, 29, 30, 5), color: SceneInk.yellow),
            ScenePiece(path: sceneOval(50, 100, 72, 30), color: SceneInk.green),
            ScenePiece(path: sceneOval(18, 84, 16, 12), color: SceneInk.green),
            ScenePiece(path: sceneOval(84, 84, 18, 13), color: SceneInk.green),
        ]
    }

    /// 夜裡很高的一棟塔樓
    static func skyPieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.night),
            ScenePiece(path: sceneOval(20, 20, 8, 8), color: SceneInk.yellow),
            ScenePiece(path: svgPath("M35 100Q39 40 47 7L49 17H51L53 7Q61 40 65 100Z"), color: SceneInk.cream),
            ScenePiece(path: svgPath("M50 17H51L53 7Q61 40 65 100H50Z"), color: SceneInk.sky),
            ScenePiece(path: sceneRect(0, 72, 18, 28), color: SceneInk.roof),
            ScenePiece(path: sceneRect(18, 82, 14, 18), color: SceneInk.brown),
            ScenePiece(path: sceneRect(68, 78, 14, 22), color: SceneInk.brown),
            ScenePiece(path: sceneRect(82, 66, 18, 34), color: SceneInk.roof),
            ScenePiece(path: sceneRect(5, 78, 7, 6), color: SceneInk.yellow),
            ScenePiece(path: sceneRect(22, 88, 6, 5), color: SceneInk.yellow),
            ScenePiece(path: sceneRect(72, 84, 6, 5), color: SceneInk.yellow),
            ScenePiece(path: sceneRect(87, 73, 7, 6), color: SceneInk.yellow),
            ScenePiece(path: sceneRect(87, 85, 7, 6), color: SceneInk.yellow),
        ]
    }

    /// 方正的建築和柱子
    static func museumPieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.sky),
            ScenePiece(path: sceneRect(0, 84, 100, 16), color: SceneInk.leaf),
            ScenePiece(path: sceneRect(8, 34, 84, 50), color: SceneInk.cream),
            ScenePiece(path: sceneRect(18, 48, 64, 36), color: SceneInk.brown),
            ScenePiece(path: sceneRect(28, 48, 6, 36), color: SceneInk.cream),
            ScenePiece(path: sceneRect(47, 48, 6, 36), color: SceneInk.cream),
            ScenePiece(path: sceneRect(66, 48, 6, 36), color: SceneInk.cream),
        ]
    }

    /// 夜裡彎彎的銀白色建築
    static func ddpPieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.night),
            ScenePiece(path: svgPath("M-2 84V58Q14 28 50 32Q86 36 102 52V84Z"), color: SceneInk.cream),
            ScenePiece(path: svgPath("M-2 84V74Q24 52 52 62Q80 70 102 62V84Z"), color: SceneInk.roof),
            ScenePiece(path: svgPath("M34 84Q38 68 54 70Q70 72 72 84Z"), color: SceneInk.yellow),
            ScenePiece(path: sceneLine("M14 50Q42 34 84 48", 3), color: SceneInk.sky),
            ScenePiece(path: sceneRect(0, 84, 100, 16), color: SceneInk.leaf),
        ]
    }

    /// 一整面高高的書架
    static func booksPieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.brown),
            ScenePiece(path: sceneRect(8, 8, 11, 22), color: SceneInk.brick),
            ScenePiece(path: sceneRect(21, 12, 9, 18), color: SceneInk.yellow),
            ScenePiece(path: sceneRect(32, 8, 12, 22), color: SceneInk.sky),
            ScenePiece(path: sceneRect(58, 10, 10, 20), color: SceneInk.green),
            ScenePiece(path: sceneRect(70, 8, 9, 22), color: SceneInk.orange),
            ScenePiece(path: sceneRect(81, 13, 11, 17), color: SceneInk.cream),
            ScenePiece(path: sceneRect(8, 41, 9, 20), color: SceneInk.leaf),
            ScenePiece(path: sceneRect(19, 38, 12, 23), color: SceneInk.orange),
            ScenePiece(path: sceneRect(46, 38, 10, 23), color: SceneInk.cream),
            ScenePiece(path: sceneRect(58, 42, 12, 19), color: SceneInk.brick),
            ScenePiece(path: sceneRect(72, 38, 9, 23), color: SceneInk.yellow),
            ScenePiece(path: sceneRect(83, 40, 9, 21), color: SceneInk.sky),
            ScenePiece(path: sceneRect(8, 70, 12, 22), color: SceneInk.yellow),
            ScenePiece(path: sceneRect(22, 74, 9, 18), color: SceneInk.cream),
            ScenePiece(path: sceneRect(33, 69, 10, 23), color: SceneInk.brick),
            ScenePiece(path: sceneRect(45, 73, 12, 19), color: SceneInk.sky),
            ScenePiece(path: sceneRect(76, 69, 16, 23), color: SceneInk.green),
            ScenePiece(path: svgPath("M60 92L66 70L74 72L68 94Z"), color: SceneInk.orange),
            ScenePiece(path: sceneRect(4, 30, 92, 4), color: SceneInk.cream),
            ScenePiece(path: sceneRect(4, 61, 92, 4), color: SceneInk.cream),
            ScenePiece(path: sceneRect(4, 92, 92, 4), color: SceneInk.cream),
        ]
    }

    /// 拉開的布幕和聚光燈
    static func stagePieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.night),
            ScenePiece(path: svgPath("M45 8H55L70 82H30Z"), color: SceneInk.yellow),
            ScenePiece(path: sceneRect(0, 80, 100, 20), color: SceneInk.orange),
            ScenePiece(path: sceneOval(50, 82, 20, 5), color: SceneInk.cream),
            ScenePiece(path: svgPath("M0 0H28Q28 36 10 54Q18 66 18 90H0Z"), color: SceneInk.brick),
            ScenePiece(path: svgPath("M100 0H72Q72 36 90 54Q82 66 82 90H100Z"), color: SceneInk.brick),
            ScenePiece(path: sceneLine("M3 54H11M97 54H89", 5), color: SceneInk.yellow),
            ScenePiece(path: sceneOval(10, 8, 13, 13), color: SceneInk.brick),
            ScenePiece(path: sceneOval(30, 8, 13, 13), color: SceneInk.cream),
            ScenePiece(path: sceneOval(50, 8, 13, 13), color: SceneInk.brick),
            ScenePiece(path: sceneOval(70, 8, 13, 13), color: SceneInk.cream),
            ScenePiece(path: sceneOval(90, 8, 13, 13), color: SceneInk.brick),
            ScenePiece(path: sceneRect(0, 0, 100, 9), color: SceneInk.brown),
        ]
    }
}
