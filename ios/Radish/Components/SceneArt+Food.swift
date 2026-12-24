// 牌面場景圖的座標：吃的喝的。用腳本產生，不要手改：
// 改 .uiux/13-介面重新規劃-2026-12-23/場景圖/scenes.py，再跑同資料夾的 build.py（預覽圖和這份一起重出）。
import SwiftUI

extension SceneKind {
    /// 橘色棚子下的小吃
    static func marketPieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.cream),
            ScenePiece(path: sceneRoof(2, 42, 96, rise: 26, inset: 10), color: SceneInk.orange),
            ScenePiece(path: sceneRect(8, 74, 84, 26), color: SceneInk.brown),
            ScenePiece(path: sceneOval(26, 64, 10, 10), color: SceneInk.yellow),
            ScenePiece(path: sceneOval(74, 64, 10, 10), color: SceneInk.yellow),
            ScenePiece(path: sceneOval(50, 64, 10, 10), color: SceneInk.brick),
        ]
    }

    /// 晚上亮著燈的小吃推車
    static func stallPieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.night),
            ScenePiece(path: sceneRect(14, 34, 72, 30), color: SceneInk.yellow),
            ScenePiece(path: sceneRect(12, 34, 5, 34), color: SceneInk.brown),
            ScenePiece(path: sceneRect(83, 34, 5, 34), color: SceneInk.brown),
            ScenePiece(path: sceneLine("M34 44V64", 3), color: SceneInk.brown),
            ScenePiece(path: sceneOval(34, 48, 5, 5), color: SceneInk.brick),
            ScenePiece(path: sceneOval(34, 57, 5, 5), color: SceneInk.orange),
            ScenePiece(path: sceneLine("M50 44V64", 3), color: SceneInk.brown),
            ScenePiece(path: sceneOval(50, 48, 5, 5), color: SceneInk.brick),
            ScenePiece(path: sceneOval(50, 57, 5, 5), color: SceneInk.orange),
            ScenePiece(path: sceneLine("M66 44V64", 3), color: SceneInk.brown),
            ScenePiece(path: sceneOval(66, 48, 5, 5), color: SceneInk.brick),
            ScenePiece(path: sceneOval(66, 57, 5, 5), color: SceneInk.orange),
            ScenePiece(path: sceneRect(8, 14, 14, 20), color: SceneInk.brick),
            ScenePiece(path: sceneRect(22, 14, 14, 20), color: SceneInk.cream),
            ScenePiece(path: sceneRect(36, 14, 14, 20), color: SceneInk.brick),
            ScenePiece(path: sceneRect(50, 14, 14, 20), color: SceneInk.cream),
            ScenePiece(path: sceneRect(64, 14, 14, 20), color: SceneInk.brick),
            ScenePiece(path: sceneRect(78, 14, 14, 20), color: SceneInk.cream),
            ScenePiece(path: sceneOval(15, 34, 7, 7), color: SceneInk.brick),
            ScenePiece(path: sceneOval(29, 34, 7, 7), color: SceneInk.cream),
            ScenePiece(path: sceneOval(43, 34, 7, 7), color: SceneInk.brick),
            ScenePiece(path: sceneOval(57, 34, 7, 7), color: SceneInk.cream),
            ScenePiece(path: sceneOval(71, 34, 7, 7), color: SceneInk.brick),
            ScenePiece(path: sceneOval(85, 34, 7, 7), color: SceneInk.cream),
            ScenePiece(path: sceneRect(8, 64, 84, 20), color: SceneInk.brick),
            ScenePiece(path: sceneOval(28, 88, 9, 9), color: SceneInk.roof),
            ScenePiece(path: sceneOval(72, 88, 9, 9), color: SceneInk.roof),
            ScenePiece(path: sceneOval(28, 88, 3, 3), color: SceneInk.cream),
            ScenePiece(path: sceneOval(72, 88, 3, 3), color: SceneInk.cream),
        ]
    }

    /// 一鍋紅通通的炒年糕
    static func tteokPieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.sky),
            ScenePiece(path: sceneLine("M6 58H94", 9), color: SceneInk.roof),
            ScenePiece(path: sceneOval(50, 58, 40, 32), color: SceneInk.roof),
            ScenePiece(path: sceneOval(50, 55, 34, 25), color: SceneInk.brick),
            ScenePiece(path: sceneLine("M30 48L42 42M52 40L66 45M28 62L40 66M62 58L74 52M50 72L64 68", 8), color: SceneInk.cream),
            ScenePiece(path: sceneOval(50, 56, 8, 7), color: SceneInk.cream),
            ScenePiece(path: sceneOval(50, 56, 4, 4), color: SceneInk.yellow),
            ScenePiece(path: sceneLine("M40 54L36 56M62 50L58 49M44 76L42 73M70 63L73 62", 3), color: SceneInk.leaf),
        ]
    }

    /// 冒著熱氣的一鍋湯
    static func soupPieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.orange),
            ScenePiece(path: sceneRect(0, 82, 100, 18), color: SceneInk.cream),
            ScenePiece(path: sceneLine("M36 28Q30 22 36 16T36 6M50 28Q44 22 50 16T50 6M64 28Q58 22 64 16T64 6", 4), color: SceneInk.cream),
            ScenePiece(path: sceneLine("M8 54H92", 9), color: SceneInk.brown),
            ScenePiece(path: svgPath("M14 48H86Q86 90 62 90H38Q14 90 14 48Z"), color: SceneInk.brown),
            ScenePiece(path: sceneOval(50, 48, 36, 12), color: SceneInk.roof),
            ScenePiece(path: sceneOval(50, 48, 30, 8), color: SceneInk.cream),
            ScenePiece(path: sceneOval(40, 47, 9, 5), color: SceneInk.yellow),
            ScenePiece(path: sceneOval(58, 50, 6, 3), color: SceneInk.brick),
            ScenePiece(path: sceneOval(54, 44, 5, 2.5), color: SceneInk.green),
            ScenePiece(path: sceneOval(68, 47, 4, 2.5), color: SceneInk.green),
        ]
    }

    /// 烤網上的肉
    static func grillPieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.cream),
            ScenePiece(path: sceneOval(50, 50, 44, 44), color: SceneInk.roof),
            ScenePiece(path: sceneOval(50, 50, 36, 36), color: SceneInk.orange),
            ScenePiece(path: sceneLine("M26 30V70M38 20V80M50 17V83M62 20V80M74 30V70", 4), color: SceneInk.roof),
            ScenePiece(path: svgPath("M24 36L50 26L55 41L29 51Z"), color: SceneInk.brick),
            ScenePiece(path: svgPath("M48 50L76 40L81 55L53 65Z"), color: SceneInk.brick),
            ScenePiece(path: svgPath("M26 61L46 54L51 69L31 76Z"), color: SceneInk.brick),
            ScenePiece(path: sceneLine("M29 41L49 33.5M53 55L75 47M31 66L45 61", 4), color: SceneInk.cream),
            ScenePiece(path: sceneOval(66, 72, 8, 6), color: SceneInk.green),
        ]
    }

    /// 擺滿小菜的一桌
    static func feastPieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.brown),
            ScenePiece(path: sceneOval(18, 20, 13, 13), color: SceneInk.cream),
            ScenePiece(path: sceneOval(18, 20, 8, 8), color: SceneInk.green),
            ScenePiece(path: sceneOval(50, 15, 13, 13), color: SceneInk.cream),
            ScenePiece(path: sceneOval(50, 15, 8, 8), color: SceneInk.yellow),
            ScenePiece(path: sceneOval(82, 20, 13, 13), color: SceneInk.cream),
            ScenePiece(path: sceneOval(82, 20, 8, 8), color: SceneInk.brick),
            ScenePiece(path: sceneOval(15, 52, 13, 13), color: SceneInk.cream),
            ScenePiece(path: sceneOval(15, 52, 8, 8), color: SceneInk.orange),
            ScenePiece(path: sceneOval(18, 84, 13, 13), color: SceneInk.cream),
            ScenePiece(path: sceneOval(18, 84, 8, 8), color: SceneInk.yellow),
            ScenePiece(path: sceneOval(50, 87, 13, 13), color: SceneInk.cream),
            ScenePiece(path: sceneOval(50, 87, 8, 8), color: SceneInk.brick),
            ScenePiece(path: sceneOval(48, 51, 20, 20), color: SceneInk.sky),
            ScenePiece(path: sceneOval(48, 51, 14, 14), color: SceneInk.cream),
            ScenePiece(path: sceneLine("M78 56V90", 4), color: SceneInk.yellow),
            ScenePiece(path: sceneOval(78, 50, 6, 9), color: SceneInk.yellow),
            ScenePiece(path: sceneLine("M88 44V90M94 44V90", 3), color: SceneInk.orange),
        ]
    }

    /// 一桶炸雞腿
    static func chickenPieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.yellow),
            ScenePiece(path: sceneLine("M50 30V10M26 34L14 16M74 34L86 16", 5), color: SceneInk.cream),
            ScenePiece(path: sceneOval(47, 8, 4, 4), color: SceneInk.cream),
            ScenePiece(path: sceneOval(53, 8, 4, 4), color: SceneInk.cream),
            ScenePiece(path: sceneOval(11, 17, 4, 4), color: SceneInk.cream),
            ScenePiece(path: sceneOval(16, 12, 4, 4), color: SceneInk.cream),
            ScenePiece(path: sceneOval(89, 17, 4, 4), color: SceneInk.cream),
            ScenePiece(path: sceneOval(84, 12, 4, 4), color: SceneInk.cream),
            ScenePiece(path: svgPath("M46 22H54Q56 30 66 38V60H34V38Q44 30 46 22Z"), color: SceneInk.brick),
            ScenePiece(path: svgPath("M17 26L23 21Q30 27 42 32Q50 44 46 60H26Q14 42 17 26Z"), color: SceneInk.orange),
            ScenePiece(path: svgPath("M83 26L77 21Q70 27 58 32Q50 44 54 60H74Q86 42 83 26Z"), color: SceneInk.orange),
            ScenePiece(path: svgPath("M18 54H82L75 94H25Z"), color: SceneInk.green),
            ScenePiece(path: svgPath("M31 54H43L45 94H35Z"), color: SceneInk.cream),
            ScenePiece(path: svgPath("M57 54H69L65 94H55Z"), color: SceneInk.cream),
        ]
    }

    /// 銀蓋子蓋著的一盤菜
    static func finePieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.green),
            ScenePiece(path: sceneRect(0, 78, 100, 22), color: SceneInk.brown),
            ScenePiece(path: svgPath("M16 72Q16 30 50 30Q84 30 84 72Z"), color: SceneInk.cream),
            ScenePiece(path: sceneOval(50, 26, 6, 6), color: SceneInk.yellow),
            ScenePiece(path: sceneLine("M28 62Q30 46 42 41", 4), color: SceneInk.sky),
            ScenePiece(path: sceneLine("M10 75H90", 7), color: SceneInk.yellow),
        ]
    }

    /// 一杯熱咖啡
    static func cafePieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.leaf),
            ScenePiece(path: sceneRect(0, 76, 100, 24), color: SceneInk.brown),
            ScenePiece(path: sceneLine("M38 32Q32 26 38 20T38 8M54 32Q48 26 54 20T54 8", 4), color: SceneInk.cream),
            ScenePiece(path: sceneLine("M70 50Q86 48 84 58T66 70", 6), color: SceneInk.cream),
            ScenePiece(path: svgPath("M20 44H74Q74 80 58 82H36Q20 80 20 44Z"), color: SceneInk.cream),
            ScenePiece(path: sceneOval(47, 44, 27, 8), color: SceneInk.cream),
            ScenePiece(path: sceneOval(47, 44, 22, 5.5), color: SceneInk.brown),
            ScenePiece(path: sceneOval(47, 85, 36, 5), color: SceneInk.orange),
        ]
    }

    /// 兩杯滿滿的啤酒
    static func beerPieces() -> [ScenePiece] {
        return [
            ScenePiece(path: sceneRect(0, 0, 100, 100), color: SceneInk.brown),
            ScenePiece(path: sceneLine("M40 48H48V72H40", 5), color: SceneInk.yellow),
            ScenePiece(path: sceneRect(12, 38, 29, 48), color: SceneInk.yellow),
            ScenePiece(path: sceneRect(18, 50, 5, 28), color: SceneInk.orange),
            ScenePiece(path: sceneRect(29, 50, 5, 28), color: SceneInk.orange),
            ScenePiece(path: sceneOval(16, 36, 8, 8), color: SceneInk.cream),
            ScenePiece(path: sceneOval(26, 31, 10, 10), color: SceneInk.cream),
            ScenePiece(path: sceneOval(37, 36, 8, 8), color: SceneInk.cream),
            ScenePiece(path: sceneRect(12, 36, 29, 8), color: SceneInk.cream),
            ScenePiece(path: sceneLine("M80 48H88V72H80", 5), color: SceneInk.yellow),
            ScenePiece(path: sceneRect(52, 38, 29, 48), color: SceneInk.yellow),
            ScenePiece(path: sceneRect(58, 50, 5, 28), color: SceneInk.orange),
            ScenePiece(path: sceneRect(69, 50, 5, 28), color: SceneInk.orange),
            ScenePiece(path: sceneOval(56, 36, 8, 8), color: SceneInk.cream),
            ScenePiece(path: sceneOval(66, 31, 10, 10), color: SceneInk.cream),
            ScenePiece(path: sceneOval(77, 36, 8, 8), color: SceneInk.cream),
            ScenePiece(path: sceneRect(52, 36, 29, 8), color: SceneInk.cream),
            ScenePiece(path: sceneRect(0, 86, 100, 14), color: SceneInk.orange),
        ]
    }
}
