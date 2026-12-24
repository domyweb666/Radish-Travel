// 牌面場景圖的座標：逛街、體驗、晚上。用腳本產生，不要手改：
// 改 .uiux/13-介面重新規劃-2026-12-23/場景圖/scenes.py，再跑同資料夾的 build.py（預覽圖和這份一起重出）。
import SwiftUI

extension SceneKind {
    /// 兩個大購物袋
    static func shopPieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.yellow),
            ScenePiece(path: sceneRect(0, 86, 100, 14), color: SceneInk.cream),
            ScenePiece(path: sceneLine("M56 34V26Q56 14 67 14T78 26V34", 4), color: SceneInk.brown),
            ScenePiece(path: sceneRect(46, 32, 42, 58), color: SceneInk.brick),
            ScenePiece(path: sceneLine("M24 54V48Q24 38 34 38T44 48V54", 4), color: SceneInk.brown),
            ScenePiece(path: sceneRect(12, 52, 44, 40), color: SceneInk.green),
            ScenePiece(path: sceneRect(12, 62, 44, 8), color: SceneInk.leaf),
        ]
    }

    /// 晚上亮著招牌的街
    static func neonPieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.night),
            ScenePiece(path: sceneRect(0, 20, 26, 80), color: SceneInk.brown),
            ScenePiece(path: sceneRect(76, 10, 24, 90), color: SceneInk.brown),
            ScenePiece(path: svgPath("M34 100L46 66H54L66 100Z"), color: SceneInk.roof),
            ScenePiece(path: sceneLine("M26 26Q50 44 76 20", 2.5), color: SceneInk.roof),
            ScenePiece(path: sceneOval(36, 32, 4, 4), color: SceneInk.yellow),
            ScenePiece(path: sceneOval(50, 34, 4, 4), color: SceneInk.yellow),
            ScenePiece(path: sceneOval(64, 29, 4, 4), color: SceneInk.yellow),
            ScenePiece(path: sceneOval(24, 54, 17, 17), color: SceneInk.brick),
            ScenePiece(path: sceneOval(19, 60, 5, 4), color: SceneInk.cream),
            ScenePiece(path: sceneLine("M23 60V46L31 44V56", 3), color: SceneInk.cream),
            ScenePiece(path: sceneOval(27, 57, 5, 4), color: SceneInk.cream),
            ScenePiece(path: svgPath("M60 42H84V34L98 48L84 62V54H60Z"), color: SceneInk.orange),
            ScenePiece(path: sceneRect(72, 68, 20, 22), color: SceneInk.sky),
            ScenePiece(path: sceneRect(6, 78, 24, 12), color: SceneInk.yellow),
        ]
    }

    /// 兩只戒指和一把小槌子
    static func ringPieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.leaf),
            ScenePiece(path: sceneRect(0, 78, 100, 22), color: SceneInk.brown),
            ScenePiece(path: sceneLine("M60 44L84 20", 6), color: SceneInk.brown),
            ScenePiece(path: sceneLine("M74 12L92 30", 13), color: SceneInk.roof),
            ScenePiece(path: sceneRing(64, 66, 17, 17, 7), color: SceneInk.cream),
            ScenePiece(path: sceneRing(36, 56, 21, 21, 8), color: SceneInk.yellow),
            ScenePiece(path: svgPath("M26 20H46L53 28L36 42L19 28Z"), color: SceneInk.sky),
        ]
    }

    /// 三支應援手燈
    static func kpopPieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.brick),
            ScenePiece(path: sceneLine("M24 56L34 94", 9), color: SceneInk.roof),
            ScenePiece(path: sceneOval(22, 44, 15, 15), color: SceneInk.sky),
            ScenePiece(path: sceneLine("M76 56L66 94", 9), color: SceneInk.roof),
            ScenePiece(path: sceneOval(78, 44, 15, 15), color: SceneInk.leaf),
            ScenePiece(path: sceneLine("M50 60V96", 12), color: SceneInk.cream),
            ScenePiece(path: sceneRect(40, 58, 20, 8), color: SceneInk.roof),
            ScenePiece(path: sceneOval(50, 38, 23, 23), color: SceneInk.yellow),
            ScenePiece(path: svgPath("M50 53Q33 41 38 31Q44 23 50 32Q56 23 62 31Q67 41 50 53Z"), color: SceneInk.brick),
        ]
    }

    /// 雲霄飛車
    static func coasterPieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.sky),
            ScenePiece(path: sceneOval(50, 100, 80, 20), color: SceneInk.leaf),
            ScenePiece(path: sceneLine("M14 47V90M30 26V90M46 49V90M60 66V90M76 56V90M92 43V90", 3), color: SceneInk.cream),
            ScenePiece(path: sceneLine("M-4 78C10 78 14 26 30 26C46 26 44 66 60 66C76 66 80 40 104 40", 6), color: SceneInk.brick),
            ScenePiece(path: svgPath("M25.9 22.4L36.8 23.8L38.1 13.9L27.1 12.5ZM39.7 26.9L45.0 36.5L53.8 31.7L48.4 22.1ZM45.4 38.0L49.0 48.4L58.5 45.1L54.8 34.7Z"), color: SceneInk.night),
            ScenePiece(path: sceneOval(80, 18, 9, 10), color: SceneInk.orange),
            ScenePiece(path: svgPath("M76 26H84L80 32Z"), color: SceneInk.orange),
            ScenePiece(path: sceneLine("M80 32Q76 40 80 46", 2), color: SceneInk.brown),
        ]
    }

    /// 圓頂的汗蒸窯和一疊毛巾
    static func spaPieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.sky),
            ScenePiece(path: svgPath("M10 84V54Q12 12 50 12Q88 12 90 54V84Z"), color: SceneInk.orange),
            ScenePiece(path: sceneLine("M22 44H34M66 44H78M42 26H58M16 62H26M74 62H84", 4), color: SceneInk.brick),
            ScenePiece(path: svgPath("M33 84V64Q33 44 50 44Q67 44 67 64V84Z"), color: SceneInk.brown),
            ScenePiece(path: svgPath("M41 84V66Q41 54 50 54Q59 54 59 66V84Z"), color: SceneInk.yellow),
            ScenePiece(path: sceneRect(0, 82, 100, 18), color: SceneInk.brown),
            ScenePiece(path: sceneLine("M70 89H88", 9), color: SceneInk.cream),
            ScenePiece(path: sceneLine("M70 80H88", 9), color: SceneInk.leaf),
            ScenePiece(path: sceneLine("M70 71H88", 9), color: SceneInk.cream),
            ScenePiece(path: sceneOval(16, 87, 6, 7.5), color: SceneInk.cream),
            ScenePiece(path: sceneOval(29, 88, 6, 7.5), color: SceneInk.cream),
        ]
    }
}
