# D 區（歐洲）40 種場景圖的座標。格式、顏色、函式都沿用上一層的 scenes.py（那份不改）。
# 跑法：python scenes_d.py，重出「預覽-d-淺色.png」「預覽-d-深色.png」。還沒進 app。
# 路徑只用 M L H V Q T C Z（大寫），之後可以直接交給 build.py 轉 Swift。
import math
import subprocess
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from build import CHROME, svg_piece  # noqa: E402
from scenes import bg, line, oval, rect, ring, shape  # noqa: E402

SCENES, LABELS, FILES, NAMES, WORDS = {}, {}, {}, {}, {}


def scene(key, file, label, *pieces):
    SCENES[key], LABELS[key], FILES[key] = list(pieces), label, file


def r1(v):
    v = round(v, 1)
    return int(v) if v == int(v) else v


def poly(points, ink):
    return shape("M" + "L".join(f"{r1(x)} {r1(y)}" for x, y in points) + "Z", ink)


def arch(x, y, w, h, ink):
    """圓頂的門洞或窗"""
    m = r1(x + w / 2)
    s = r1(y + w / 2)
    return shape(f"M{r1(x)} {r1(y + h)}V{s}Q{r1(x)} {r1(y)} {m} {r1(y)}Q{r1(x + w)} {r1(y)} {r1(x + w)} {s}V{r1(y + h)}Z", ink)


# ---------- 法國 ----------

scene("d_eiffel", "Euro", "黃昏裡的巴黎鐵塔",
      bg("yellow"),
      line("M50 12V4", 3, "brown"),
      shape("M47 10H53Q55 52 88 90H70Q64 70 50 70Q36 70 30 90H12Q45 52 47 10Z", "brown"),
      shape("M47 49H53L58 62H42Z", "yellow"),
      line("M47 50L57 61M53 50L43 61", 2, "brown"),
      line("M35 45H65M24 66H76", 5, "brown"), line("M37 45H63M26 66H74", 1.5, "orange"),
      line("M29 73L21 84M71 73L79 84", 2.5, "orange"),
      rect(0, 89, 100, 11, "green"), oval(4, 88, 12, 9, "green"), oval(96, 88, 12, 9, "green"))
NAMES["d_eiffel"] = "巴黎鐵塔"
WORDS["d_eiffel"] = ["艾菲爾", "埃菲爾", "巴黎鐵塔", "戰神廣場", "Eiffel", "Champ de Mars", "Trocadéro", "Trocadero"]

scene("d_arc", "Euro", "夕陽照進凱旋門的拱門",
      bg("orange"),
      rect(12, 24, 76, 64, "cream"), rect(8, 18, 84, 8, "cream"), rect(8, 38, 84, 4, "brick"),
      *[rect(x, 28, 6, 6, "brick") for x in (17, 29, 41, 53, 65, 77)],
      arch(35, 46, 30, 42, "orange"), oval(50, 72, 11, 11, "yellow"),
      rect(18, 52, 11, 24, "yellow"), rect(71, 52, 11, 24, "yellow"),
      rect(0, 86, 100, 14, "roof"), line("M50 91V97M20 94H34M66 94H80", 3, "cream"))
NAMES["d_arc"] = "凱旋門"
WORDS["d_arc"] = ["凱旋門", "香榭麗舍", "Arc de Triomphe", "Champs-Élysées", "Champs-Elysees"]

scene("d_louvre", "Euro", "宮殿前的玻璃金字塔",
      bg("night"),
      shape("M0 34L6 22H30L36 34ZM64 34L70 22H94L100 34Z", "roof"),
      rect(0, 34, 100, 46, "orange"), *[arch(x, 42, 8, 16, "yellow") for x in (5, 18, 31, 61, 74, 87)],
      rect(0, 80, 100, 20, "roof"),
      shape("M50 20L94 86H6Z", "sky"),
      line("M39 36.5L72 86M28 53L50 86M17 69.5L28 86M61 36.5L28 86M72 53L50 86M83 69.5L72 86", 2, "cream"),
      line("M50 20L94 86H6Z", 3, "cream"),
      rect(43, 74, 14, 12, "night"))
NAMES["d_louvre"] = "玻璃金字塔"
WORDS["d_louvre"] = ["羅浮宮", "盧浮宮", "玻璃金字塔", "Louvre"]

# ---------- 英國 ----------

scene("d_bigben", "Euro", "有大時鐘的倫敦鐘塔",
      bg("sky"),
      rect(62, 74, 38, 26, "yellow"), shape("M64 74L68 64L72 74ZM78 74L82 64L86 74ZM92 74L96 64L100 74Z", "roof"),
      *[rect(x, 80, 4, 12, "brown") for x in (68, 77, 86, 95)],
      rect(32, 56, 28, 44, "orange"), line("M39 64V100M46 64V100M53 64V100", 2.5, "brown"),
      rect(28, 26, 36, 32, "orange"), rect(26, 56, 40, 4, "brown"), rect(26, 24, 40, 4, "brown"),
      oval(46, 42, 13, 13, "brown"), oval(46, 42, 10.5, 10.5, "cream"), line("M46 42V35M46 42L51 45", 2.5, "brown"),
      shape("M29 24L36 15H56L63 24Z", "roof"), rect(37, 11, 18, 5, "yellow"), shape("M37 11L46 1L55 11Z", "roof"))
NAMES["d_bigben"] = "倫敦大笨鐘"
WORDS["d_bigben"] = ["大笨鐘", "大本鐘", "西敏宮", "伊莉莎白塔", "英國國會", "Big Ben", "Elizabeth Tower", "Palace of Westminster"]


def eye(n, r):
    return [(50 + r * math.cos(2 * math.pi * i / n), 42 + r * math.sin(2 * math.pi * i / n)) for i in range(n)]


scene("d_eye", "Euro", "夜裡河邊的大摩天輪",
      bg("night"),
      *[rect(x, y, w, 84 - y, "roof") for x, y, w in ((0, 66, 14), (84, 60, 16))],
      rect(4, 71, 5, 5, "yellow"), rect(88, 65, 4, 5, "yellow"), rect(94, 73, 4, 5, "yellow"),
      line("".join(f"M50 42L{r1(x)} {r1(y)}" for x, y in eye(12, 32)), 1.2, "sky"),
      ring(50, 42, 32, 32, 3, "cream"),
      *[oval(r1(x), r1(y), 4, 4, "yellow" if i % 2 else "sky") for i, (x, y) in enumerate(eye(14, 36))],
      line("M50 42L32 84M50 42L68 84", 5, "cream"), oval(50, 42, 5, 5, "brick"),
      rect(0, 82, 100, 5, "brown"), rect(0, 87, 100, 13, "sky"), line("M18 93H36M56 95H82", 2.5, "cream"))
NAMES["d_eye"] = "倫敦眼"
WORDS["d_eye"] = ["倫敦眼", "London Eye", "千禧之輪"]

scene("d_bus", "Euro", "紅色雙層巴士",
      bg("leaf"),
      rect(0, 80, 100, 20, "roof"),
      shape("M5 80V20Q5 12 13 12H87Q95 12 95 20V80Z", "brick"),
      *[rect(x, 20, 14, 16, "sky") for x in (11, 28, 45, 62)], rect(79, 20, 16, 16, "sky"),
      rect(5, 41, 90, 5, "cream"),
      rect(10, 51, 12, 27, "brown"), *[rect(x, 51, 14, 14, "sky") for x in (28, 45, 62)], rect(81, 51, 14, 17, "sky"),
      rect(89, 72, 6, 5, "yellow"),
      oval(32, 81, 10, 10, "brown"), oval(32, 81, 4, 4, "cream"), oval(74, 81, 10, 10, "brown"), oval(74, 81, 4, 4, "cream"))
NAMES["d_bus"] = "紅色雙層巴士"
WORDS["d_bus"] = ["倫敦雙層巴士", "紅色雙層巴士", "倫敦觀光巴士", "Routemaster", "London bus"]

scene("d_phone", "Euro", "街角的紅色電話亭",
      bg("yellow"),
      rect(0, 88, 100, 12, "roof"),
      shape("M26 22Q28 8 50 7Q72 8 74 22Z", "brick"), rect(22, 20, 56, 72, "brick"), rect(18, 88, 64, 6, "brown"),
      rect(30, 23, 40, 7, "cream"),
      *[rect(x, y, w, 10, "sky") for y in (35, 48, 61, 74) for x, w in ((29, 8), (40, 20), (63, 8))],
      line("M66 56V64", 3, "yellow"))
NAMES["d_phone"] = "紅色電話亭"
WORDS["d_phone"] = ["紅色電話亭", "倫敦電話亭", "red telephone box", "red phone box"]

scene("d_towerbridge", "Euro", "橋面打開的雙塔橋",
      bg("orange"),
      line("M24 36Q14 62 -4 62M76 36Q86 62 104 62", 4, "sky"), line("M14 56V68M6 60V68M86 56V68M94 60V68", 2, "sky"),
      rect(0, 66, 24, 6, "sky"), rect(76, 66, 24, 6, "sky"),
      rect(36, 34, 28, 4, "sky"), rect(36, 41, 28, 4, "sky"),
      line("M36 68L47 53M64 68L53 53", 6, "sky"),
      *[p for x in (21, 63) for p in (
          rect(x, 28, 16, 52, "cream"),
          shape(f"M{x} 28L{x + 8} 8L{x + 16} 28Z", "roof"),
          shape(f"M{x - 3} 28L{x} 18L{x + 3} 28ZM{x + 13} 28L{x + 16} 18L{x + 19} 28Z", "roof"),
          rect(x + 5, 33, 6, 8, "brown"), rect(x + 5, 46, 6, 8, "brown"), arch(x + 4, 60, 8, 12, "brown"),
          rect(x - 3, 74, 22, 12, "roof"))],
      rect(0, 82, 100, 18, "night"), line("M10 90H28M44 93H64M76 89H92", 2.5, "sky"))
NAMES["d_towerbridge"] = "倫敦塔橋"
WORDS["d_towerbridge"] = ["倫敦塔橋", "Tower Bridge"]

# ---------- 義大利 ----------


def colosseum_row(y, xs, bend, h):
    return [arch(x, y + bend * (1 - ((x + 3.5 - 50) / 44) ** 2), 7, h, "brown") for x in xs]


scene("d_colosseum", "Euro", "缺了一角的圓形競技場",
      bg("sky"),
      rect(0, 78, 100, 22, "leaf"),
      shape("M46 34Q78 32 94 44V60H46Z", "brick"),
      shape("M5 34Q22 22 50 21L53 30L60 32L62 42L70 45L94 50V78Q74 90 50 90Q26 90 5 78Z", "orange"),
      line("M6 45Q30 49 58 48M6 61Q50 72 93 62", 3, "cream"),
      *colosseum_row(31, (10, 21, 32, 43), 1, 11), *colosseum_row(50, (10, 21, 32, 43, 54, 65, 76, 86), 5, 11),
      *colosseum_row(66, (10, 21, 32, 43, 54, 65, 76, 86), 8, 12))
NAMES["d_colosseum"] = "圓形競技場"
WORDS["d_colosseum"] = ["羅馬競技場", "圓形競技場", "鬥獸場", "Colosseum", "Colosseo", "維羅納競技場", "Arena di Verona"]


def lean(s, t):
    """斜塔自己的座標：s 左右、t 往上"""
    return 38 + 0.98 * s + 0.19 * t, 88 + 0.19 * s - 0.98 * t


def lean_box(s, t0, t1, ink):
    return poly([lean(-s, t0), lean(s, t0), lean(s, t1), lean(-s, t1)], ink)


def lean_cols(t0, t1, ss):
    return line("".join("M{} {}L{} {}".format(*map(r1, (*lean(s, t0), *lean(s, t1)))) for s in ss), 2.5, "cream")


scene("d_pisa", "Euro", "歪一邊的白色圓塔",
      bg("green"),
      rect(0, 84, 100, 16, "leaf"),
      rect(70, 66, 30, 20, "cream"), shape("M66 68L74 54H100V68Z", "brick"), arch(80, 73, 8, 13, "brown"),
      lean_box(15, -2, 71, "cream"), lean_box(17, -3, 1, "cream"),
      *[lean_box(13, t, t + 7, "brown") for t in (18, 29, 40, 51, 62)],
      *[lean_cols(t, t + 7, (-9, -3, 3, 9)) for t in (18, 29, 40, 51, 62)],
      *[lean_box(17, t, t + 2, "cream") for t in (14, 25, 36, 47, 58, 69)],
      lean_box(4, 0, 9, "brown"),
      lean_box(11, 71, 83, "cream"), lean_box(8, 73, 80, "brown"), lean_cols(73, 80, (-3, 3)), lean_box(12, 82, 85, "brick"))
NAMES["d_pisa"] = "比薩斜塔"
WORDS["d_pisa"] = ["比薩斜塔", "斜塔", "奇蹟廣場", "Leaning Tower", "Torre di Pisa", "Piazza dei Miracoli"]

scene("d_gondola", "Euro", "水巷裡的一艘貢多拉",
      bg("brick"),
      *[p for x in (30, 53, 76) for p in (arch(x - 2, 6, 18, 28, "cream"), arch(x + 1, 10, 12, 24, "brown"))],
      rect(0, 42, 100, 6, "cream"), rect(0, 48, 100, 52, "sky"),
      rect(10, 6, 8, 60, "cream"), *[shape(f"M10 {y}L18 {y - 6}V{y + 1}L10 {y + 7}Z", "night") for y in (16, 30, 44, 58)],
      oval(14, 6, 5, 5, "yellow"),
      shape("M42 62Q42 50 50 50H58Q64 50 64 62V70H42Z", "orange"), rect(42, 60, 26, 8, "yellow"),
      shape("M4 60Q10 68 26 68H72Q88 66 90 42H96Q99 66 88 76Q82 82 70 82H28Q10 82 4 60Z", "brown"),
      line("M93 42V34H98M93 46H99M93 51H99", 3, "brown"),
      line("M24 88H52M64 91H84M10 94H20", 3, "cream"))
NAMES["d_gondola"] = "貢多拉"
WORDS["d_gondola"] = ["貢多拉", "鳳尾船", "威尼斯大運河", "嘆息橋", "里亞托橋", "Gondola", "Canal Grande", "Ponte di Rialto", "Rialto Bridge"]

scene("d_duomo", "Euro", "紅色大圓頂的主教堂",
      bg("yellow"),
      rect(82, 26, 15, 74, "cream"), rect(80, 24, 19, 4, "brown"), rect(87, 34, 5, 12, "brown"),
      rect(87, 52, 5, 10, "brown"), rect(82, 66, 15, 3, "green"), rect(82, 47, 15, 3, "green"),
      rect(38, 6, 8, 12, "cream"), shape("M36 7L42 -2L48 7Z", "brown"),
      shape("M12 54Q14 24 36 17H48Q70 24 72 54Z", "brick"),
      line("M42 18V54M38 18Q26 28 26 54M46 18Q58 28 58 54", 3, "cream"),
      rect(10, 53, 64, 15, "cream"), *[oval(x, 61, 4.5, 4.5, "brown") for x in (22, 42, 62)],
      rect(0, 78, 82, 22, "cream"),
      shape("M2 80Q4 66 18 66Q32 66 34 80ZM50 80Q52 66 66 66Q80 66 82 80Z", "brick"),
      rect(0, 79, 82, 4, "green"), *[arch(x, 87, 8, 13, "brown") for x in (13, 38, 62)])
NAMES["d_duomo"] = "紅色大圓頂"
WORDS["d_duomo"] = ["聖母百花", "佛羅倫斯主教座堂", "佛羅倫斯大教堂", "百花大教堂", "Santa Maria del Fiore", "Duomo di Firenze", "Florence Cathedral"]

scene("d_trevi", "Euro", "丟硬幣許願的噴泉",
      bg("sky"),
      rect(26, 4, 48, 10, "cream"), rect(4, 14, 92, 56, "cream"), rect(2, 12, 96, 5, "orange"),
      arch(35, 21, 30, 46, "brown"),
      line("M29 24V62M71 24V62M9 24V62M91 24V62", 5, "orange"),
      arch(15, 28, 9, 18, "brown"), arch(76, 28, 9, 18, "brown"),
      line("M50 62V32M50 36Q43 32 41 46M50 36Q57 32 59 46M50 48Q45 45 43 58M50 48Q55 45 57 58", 3.5, "sky"),
      shape("M14 72Q20 60 34 62Q50 54 66 62Q80 60 86 72Z", "roof"),
      line("M50 62V76M36 66V76M64 66V76", 5, "sky"),
      rect(0, 72, 100, 28, "night"), line("M42 76H58M28 80H38M62 80H70", 3, "sky"),
      oval(22, 87, 7, 7, "yellow"), oval(78, 85, 7, 7, "yellow"), oval(50, 91, 7, 7, "yellow"),
      *[oval(x, y, 3.5, 3.5, "orange") for x, y in ((22, 87), (78, 85), (50, 91))])
NAMES["d_trevi"] = "許願噴泉"
WORDS["d_trevi"] = ["特雷維噴泉", "特萊維噴泉", "許願池", "許願噴泉", "Trevi", "Fontana di Trevi"]

# ---------- 西班牙、葡萄牙 ----------


def spire(x, w, top, ink, tip):
    m = r1(w * 0.85)
    rows = [y for y in range(top + 20, 70, 9)]
    return [shape(f"M{x - w} 78Q{r1(x - m)} {top + 22} {x} {top}Q{r1(x + m)} {top + 22} {x + w} 78Z", ink),
            line("".join(f"M{x - 2} {y}H{x + 2}" for y in rows), 3, "brown"), oval(x, top + 1, 3.5, 3.5, tip)]


scene("d_sagrada", "Euro", "好多根尖塔的大教堂",
      bg("leaf"),
      *spire(50, 15, 9, "brick", "yellow"), line("M50 8V2M47 5H53", 2, "yellow"),
      *spire(17, 9, 32, "orange", "cream"), *spire(83, 9, 32, "orange", "cream"),
      *spire(35, 9, 20, "orange", "cream"), *spire(65, 9, 20, "orange", "cream"),
      rect(8, 74, 84, 18, "orange"),
      shape("M10 92L22 66L34 92ZM66 92L78 66L90 92Z", "cream"), shape("M32 92L50 58L68 92Z", "cream"),
      shape("M17 92L22 78L27 92ZM73 92L78 78L83 92ZM42 92L50 72L58 92Z", "brown"),
      rect(0, 91, 100, 9, "green"))
NAMES["d_sagrada"] = "多尖塔教堂"
WORDS["d_sagrada"] = ["聖家堂", "聖家宗座", "Sagrada", "Sagrada Família"]

scene("d_lizard", "Euro", "彩色馬賽克拼成的蜥蜴",
      bg("brick"),
      line("M50 66Q50 84 62 88Q78 92 82 80", 9, "sky"), line("M82 80Q85 70 76 70", 5, "sky"),
      line("M42 36L22 40L14 26M58 36L78 40L86 26M44 60L24 60L16 76M56 60L74 58L86 66", 8, "sky"),
      line("M8 27L14 25L18 19M92 27L86 25L82 19M10 74L16 77L18 84M88 60L87 67L93 71", 4, "yellow"),
      shape("M50 26Q68 30 67 48Q66 66 54 74H46Q34 66 33 48Q32 30 50 26Z", "sky"),
      shape("M50 3Q58 5 62 16Q65 26 56 33H44Q35 26 38 16Q42 5 50 3Z", "sky"),
      shape("M46 13H54L56 22L50 27L44 22Z", "orange"), oval(40.5, 19, 2.8, 3.5, "brown"), oval(59.5, 19, 2.8, 3.5, "brown"),
      shape("M50 32L58 40L50 48L42 40Z", "yellow"), shape("M50 51L58 59L50 67L42 59Z", "orange"),
      shape("M39 42L47 50L40 57L36 50ZM61 42L53 50L60 57L64 50Z", "green"),
      line("M50 73V76M53 82L55 84M64 88H68M77 87L79 85", 5, "cream"))
NAMES["d_lizard"] = "馬賽克蜥蜴"
WORDS["d_lizard"] = ["奎爾公園", "桂爾公園", "馬賽克蜥蜴", "Park Güell", "Park Guell", "Parc Güell"]


def fan(r, a0=200, a1=340, cx=50, cy=62, n=18):
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n)))
            for i in range(n + 1)]


scene("d_flamenco", "Euro", "佛朗明哥的扇子和響板",
      bg("orange"),
      poly([*fan(60), (50, 62)], "cream"), poly([*fan(53), (50, 62)], "brick"), poly([*fan(23), (50, 62)], "brown"),
      line("".join(f"M50 62L{r1(x)} {r1(y)}" for x, y in fan(52, n=7)), 2.5, "brown"),
      *[oval(r1(x), r1(y), 3.5, 3.5, "yellow") for x, y in fan(40, 210, 330, n=6)],
      line("M36 74Q42 60 54 66T72 72M54 66Q62 80 52 96", 3.5, "green"),
      line("M29 73L41 70", 8, "brown"), oval(37, 83, 14, 13, "brown"), line("M29 86Q28 78 35 76", 2.5, "orange"),
      line("M66 70L78 73", 8, "brown"), oval(70, 83, 14, 13, "brown"), oval(70, 85, 8.5, 7.5, "night"))
NAMES["d_flamenco"] = "響板與扇子"
WORDS["d_flamenco"] = ["佛朗明哥", "弗拉明戈", "佛拉明哥", "Flamenco", "Tablao"]

# ---------- 荷蘭 ----------


def sail(a):
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))

    def at(r, o):
        return 50 + r * c - o * s, 38 + r * s + o * c
    return [poly([at(9, 0), at(37, 0), at(37, 10), at(9, 10)], "cream"),
            line("".join("M{} {}L{} {}".format(*map(r1, (*at(r, 0), *at(r, 10)))) for r in (18, 27)), 1.8, "brick"),
            line("M50 38L{} {}".format(*map(r1, at(38, 0))), 3.5, "roof")]


scene("d_windmill", "Euro", "草地上的大風車",
      bg("sky"),
      rect(0, 76, 100, 24, "green"), rect(0, 88, 100, 12, "night"), line("M10 94H30M62 95H86", 2.5, "sky"),
      shape("M37 40H63L72 86H28Z", "brick"), shape("M35 42Q36 26 50 26Q64 26 65 42Z", "brown"),
      line("M24 68H76", 4, "brown"), arch(44, 72, 12, 14, "yellow"), rect(46, 53, 8, 8, "yellow"),
      *[p for a in (25, 115, 205, 295) for p in sail(a)], oval(50, 38, 4.5, 4.5, "brown"))
NAMES["d_windmill"] = "風車"
WORDS["d_windmill"] = ["荷蘭風車", "風車村", "小孩堤防", "贊斯堡", "贊斯安斯", "桑斯安斯", "Zaanse Schans", "Kinderdijk", "windmill"]


def tulip(x, y, ink, inner):
    return [line(f"M{x} {y + 8}V100", 5, "green"),
            shape(f"M{x} 98Q{x - 18} 88 {x - 17} {y + 24}Q{x - 3} {y + 34} {x} 98ZM{x} 98Q{x + 18} 90 {x + 17} {y + 30}Q{x + 3} {y + 38} {x} 98Z", "green"),
            shape(f"M{x - 13} {y - 15}Q{x - 4} {y - 10} {x} {y - 18}Q{x + 4} {y - 10} {x + 13} {y - 15}Q{x + 18} {y + 12} {x} {y + 12}Q{x - 18} {y + 12} {x - 13} {y - 15}Z", ink),
            shape(f"M{x} {y - 18}Q{x + 10} {y - 4} {x} {y + 12}Q{x - 10} {y - 4} {x} {y - 18}Z", inner)]


scene("d_tulip", "Euro", "一條一條的鬱金香田",
      bg("sky"),
      rect(0, 34, 100, 66, "leaf"),
      shape("M42 34H46L20 100H-14ZM54 34H58L114 100H80Z", "brick"), shape("M20 34H30L-10 80V52ZM70 34H80L110 52V80Z", "yellow"),
      shape("M48 34H52L66 100H34Z", "orange"),
      *tulip(22, 52, "yellow", "orange"), *tulip(78, 50, "cream", "yellow"), *tulip(50, 34, "brick", "orange"))
NAMES["d_tulip"] = "鬱金香田"
WORDS["d_tulip"] = ["鬱金香", "庫肯霍夫", "Keukenhof", "tulip field", "tulip garden", "Tulpen"]

scene("d_canalhouse", "Euro", "運河邊一排窄窄的房子",
      bg("yellow"),
      shape("M4 78V26H8V20H12V14H20V20H24V26H27V78Z", "brick"),
      shape("M28 78V34Q36 32 35 16Q39 10 43 16Q42 32 50 34V78Z", "brown"),
      shape("M51 78V28H56V16L62 8L68 16V28H73V78Z", "green"),
      shape("M74 78V30L85 14L96 30V78Z", "roof"),
      *[rect(x + dx, y, 6, 9, "cream") for x, ys in ((8, (32, 47)), (32, (40, 53)), (55, (34, 48)), (78, (36, 50)))
        for y in ys for dx in (0, 9)],
      *[rect(x, y, 5, 6, "cream") for x, y in ((13.5, 20), (36.5, 24), (59.5, 18), (82.5, 24))],
      *[rect(x, 64, 7, 14, "cream") for x in (9, 40, 55, 86)],
      rect(0, 77, 100, 5, "orange"), rect(0, 82, 100, 18, "night"),
      line("M10 89H22", 3, "brick"), line("M34 93H44M80 92H92", 3, "sky"), line("M56 88H68", 3, "leaf"))
NAMES["d_canalhouse"] = "運河窄屋"
WORDS["d_canalhouse"] = ["阿姆斯特丹運河", "運河屋", "紳士運河", "王子運河", "安妮之家", "安妮·法蘭克", "Anne Frank", "Herengracht", "Prinsengracht", "Keizersgracht",
                         "哥本哈根新港", "Nyhavn"]

# ---------- 德國、奧地利、捷克、匈牙利 ----------


def cone(x, w, top, base, bottom):
    return [rect(x, base, w, bottom - base, "cream"),
            shape(f"M{x - 2} {base}L{r1(x + w / 2)} {top}L{x + w + 2} {base}Z", "night")]


scene("d_castle", "Euro", "山上的白色城堡",
      bg("sky"),
      shape("M-6 84L18 30L34 52L52 26L76 54L88 40L108 84Z", "green"),
      *cone(60, 11, 2, 22, 80), *cone(22, 9, 22, 38, 80),
      rect(32, 46, 30, 36, "cream"), shape("M29 47L47 24L65 47Z", "night"),
      *cone(74, 8, 34, 48, 80), *cone(44, 7, 14, 28, 34),
      *[rect(x, y, 4, 7, "brown") for x, y in ((37, 52), (45, 52), (53, 52), (37, 64), (45, 64), (53, 64), (63.5, 30), (63.5, 44), (24.5, 46), (76, 56))],
      rect(68, 64, 20, 18, "brick"), arch(74, 70, 8, 12, "brown"),
      shape("M-2 102V82Q20 72 48 78Q78 74 102 84V102Z", "leaf"),
      oval(8, 88, 12, 10, "green"), oval(94, 90, 12, 9, "green"))
NAMES["d_castle"] = "白色城堡"
WORDS["d_castle"] = ["新天鵝堡", "天鵝堡", "Neuschwanstein", "霍亨索倫城堡", "Hohenzollern"]

scene("d_gate", "Euro", "夜裡亮著燈的柱廊城門",
      bg("night"),
      rect(0, 56, 16, 30, "orange"), shape("M-2 56L6 48H16V56Z", "cream"), rect(84, 56, 16, 30, "orange"), shape("M102 56L94 48H84V56Z", "cream"),
      rect(14, 44, 72, 40, "brick"),
      *[rect(x, 44, 7, 42, "cream") for x in (12, 26, 40, 53, 67, 81)],
      rect(9, 36, 82, 9, "cream"), rect(9, 43, 82, 3, "brick"), rect(20, 26, 60, 10, "cream"), rect(26, 29, 48, 4, "brick"),
      rect(32, 22, 36, 5, "leaf"), line("M50 22V9", 3, "leaf"), ring(50, 6, 3.5, 3.5, 2, "yellow"),
      shape("M48 23H37V17L31 18L30 14L37 8L39 5L41 9Q48 14 48 23ZM52 23H63V17L69 18L70 14L63 8L61 5L59 9Q52 14 52 23Z", "leaf"),
      rect(0, 85, 100, 15, "roof"), line("M20 92H40M58 92H80", 2.5, "yellow"))
NAMES["d_gate"] = "柱廊城門"
WORDS["d_gate"] = ["布蘭登堡門", "勃蘭登堡門", "Brandenburg Gate", "Brandenburger Tor"]

PRETZEL = "M29 79C37 62 54 54 62 38C70 18 92 22 90 46C88 72 68 84 50 84C32 84 12 72 10 46C8 22 30 18 38 38C46 54 63 62 71 79"
scene("d_pretzel", "Euro", "撒了粗鹽的椒鹽捲餅",
      bg("green"),
      line(PRETZEL, 16, "brown"), line(PRETZEL, 11, "orange"),
      *[oval(x, y, 2.2, 2.2, "cream") for x, y in ((14, 36), (24, 26), (11, 50), (19, 66), (32, 78), (43, 85), (57, 83), (69, 80),
                                                    (81, 65), (89, 50), (86, 35), (76, 26), (43, 48), (57, 46), (50, 56), (38, 64), (62, 65))])
NAMES["d_pretzel"] = "椒鹽捲餅"
WORDS["d_pretzel"] = ["椒鹽捲餅", "椒鹽脆餅", "德國結", "蝴蝶餅", "鹼水麵包", "Pretzel", "Brezel"]

scene("d_timber", "Euro", "露出木頭骨架的尖屋頂房子",
      bg("leaf"),
      rect(0, 90, 100, 10, "roof"),
      shape("M16 92V44L50 12L84 44V92Z", "cream"),
      line("M18 46V90M82 46V90M18 46H82M18 68H82M50 14V30M34 32H66M50 46V68M20 66L32 48M80 66L68 48", 4, "brown"),
      line("M10 50L50 10L90 50", 9, "brick"),
      *[p for x in (35, 56) for p in (rect(x, 50, 10, 12, "sky"), rect(x - 2, 62, 14, 4, "green"), oval(x + 1, 61, 2.5, 2.5, "orange"),
                                      oval(x + 5, 60, 2.5, 2.5, "brick"), oval(x + 9, 61, 2.5, 2.5, "orange"))],
      rect(46, 35, 8, 8, "sky"),
      arch(42, 72, 16, 20, "green"), rect(24, 74, 12, 10, "sky"), rect(64, 74, 12, 10, "sky"))
NAMES["d_timber"] = "木筋屋"
WORDS["d_timber"] = ["木筋屋", "半木構", "羅騰堡", "羅滕堡", "科爾馬", "小威尼斯", "小法蘭西", "Rothenburg", "Colmar", "Petite France", "Fachwerk"]

scene("d_stonebridge", "Euro", "有塔樓的老石橋",
      bg("orange"),
      oval(24, 24, 9, 9, "yellow"),
      shape("M0 56V46H6V38H12L16 22L20 38H24L28 28L32 38H40V46H50V56Z", "brick"),
      rect(0, 54, 100, 28, "brown"), rect(0, 50, 100, 5, "brown"),
      *[arch(x, 60, 22, 24, "orange") for x in (4, 34)], arch(88, 60, 22, 24, "orange"),
      rect(62, 26, 24, 58, "brown"),
      shape("M60 27L68 4H80L88 27Z", "roof"), shape("M57 28L60 14L63 28ZM85 28L88 14L91 28Z", "roof"),
      arch(69, 32, 10, 13, "yellow"), arch(67, 52, 14, 20, "yellow"), line("M62 48H86", 2.5, "orange"),
      *[p for x in (16, 46) for p in (line(f"M{x} 50V42", 2.5, "brown"), oval(x, 40, 3, 3, "yellow"))],
      rect(0, 80, 100, 20, "night"), line("M12 88H32M44 93H62M74 88H92", 2.5, "sky"))
NAMES["d_stonebridge"] = "石橋與塔樓"
WORDS["d_stonebridge"] = ["查理大橋", "查理士橋", "老城橋塔", "Charles Bridge", "Karlův most", "海德堡老橋"]

scene("d_opera", "Euro", "綠色圓頂的歌劇院",
      bg("brick"),
      shape("M28 34Q30 12 50 11Q70 12 72 34Z", "leaf"), line("M50 12V34M40 14Q36 22 36 34M60 14Q64 22 64 34", 2, "green"),
      rect(46, 5, 8, 7, "yellow"),
      rect(20, 33, 60, 8, "cream"), rect(8, 40, 84, 50, "cream"), rect(6, 39, 88, 4, "yellow"),
      oval(13, 34, 4.5, 5.5, "yellow"), oval(87, 34, 4.5, 5.5, "yellow"),
      *[rect(x, 47, 9, 14, "brown") for x in (14, 30, 45.5, 61, 77)], line("M26.5 47V61M42.5 47V61M57.5 47V61M73.5 47V61", 3, "orange"),
      rect(8, 64, 84, 3, "orange"),
      *[arch(x, 70, 10, 20, "brown") for x in (13.5, 29.5, 45, 60.5, 76.5)],
      rect(2, 89, 96, 4, "cream"), rect(0, 93, 100, 7, "roof"))
NAMES["d_opera"] = "歌劇院"
WORDS["d_opera"] = ["巴黎歌劇院", "加尼葉", "國家歌劇院", "維也納歌劇院", "布達佩斯歌劇院", "Opéra Garnier", "Staatsoper", "Palais Garnier", "Teatro alla Scala", "史卡拉歌劇院"]


def pinnacle(x, top):
    return [rect(x - 3, top + 12, 6, 60 - top, "yellow"), shape(f"M{x - 4} {top + 13}L{x} {top}L{x + 4} {top + 13}Z", "brick")]


scene("d_parliament", "Euro", "河邊亮著燈的國會大廈",
      bg("night"),
      *[p for x, t in ((8, 38), (22, 34), (34, 26), (66, 26), (78, 34), (92, 38)) for p in pinnacle(x, t)],
      rect(4, 54, 92, 20, "yellow"), rect(4, 52, 92, 4, "brick"),
      rect(39, 38, 22, 36, "yellow"), line("M50 18V5", 3, "yellow"),
      shape("M37 39Q38 20 50 16Q62 20 63 39Z", "brick"), line("M50 18V38M43 22Q42 30 43 38M57 22Q58 30 57 38", 2, "orange"),
      *[arch(x, 60, 4, 10, "brown") for x in (8, 15, 22, 29, 67, 74, 81, 88)],
      arch(42, 44, 4, 9, "brown"), arch(48, 44, 4, 9, "brown"), arch(54, 44, 4, 9, "brown"), arch(45, 58, 10, 16, "brown"),
      rect(0, 73, 100, 6, "roof"),
      line("M8 86H24M42 84H58M76 86H92M36 91H50M56 95H66M14 94H28", 3, "orange"))
NAMES["d_parliament"] = "河邊國會"
WORDS["d_parliament"] = ["布達佩斯國會", "匈牙利國會", "多瑙河遊船", "Országház", "Hungarian Parliament", "Budapest Parliament"]

# ---------- 希臘 ----------

scene("d_santorini", "Euro", "海邊的藍頂白屋",
      bg("sky"),
      oval(84, 18, 9, 9, "yellow"),
      rect(0, 54, 100, 46, "night"), line("M76 62H90M82 70H96", 2.5, "sky"),
      rect(22, 44, 40, 20, "cream"), shape("M22 46Q22 18 42 18Q62 18 62 46Z", "night"),
      line("M42 17V7M38 11H46", 3, "cream"), line("M30 40Q30 28 38 25", 3, "sky"),
      *[arch(x, 50, 5, 9, "night") for x in (28, 39.5, 51)],
      shape("M66 72V34Q66 24 74 24Q82 24 82 34V72Z", "cream"), arch(70, 32, 8, 15, "night"), oval(74, 41, 3, 4, "yellow"),
      rect(0, 62, 58, 38, "cream"), rect(46, 70, 54, 30, "cream"), line("M0 63H58M58 71H100", 2, "sky"),
      arch(8, 74, 13, 26, "night"), rect(31, 74, 10, 10, "night"),
      line("M58 98V92H66V86H74V80H82", 3, "sky"), arch(86, 80, 9, 20, "night"),
      oval(4, 62, 12, 8, "green"), *[oval(x, y, 4, 4, "brick") for x, y in ((1, 58), (8, 57), (13, 63), (5, 65), (1, 71))])
NAMES["d_santorini"] = "藍頂白屋"
WORDS["d_santorini"] = ["聖托里尼", "聖多里尼", "米克諾斯", "伊亞小鎮", "藍頂教堂", "Santorini", "Mykonos", "Σαντορίνη"]

scene("d_temple", "Euro", "山丘上的希臘神殿",
      bg("yellow"),
      shape("M-2 102V90L6 78H94L102 88V102Z", "roof"), line("M22 84L18 94M44 86L48 98M68 84L64 92M84 86L88 96", 3, "brown"),
      oval(4, 98, 15, 10, "green"), oval(92, 100, 20, 9, "green"),
      rect(14, 38, 72, 32, "brown"),
      *[rect(x, 38, 7, 32, "cream") for x in (12, 25.8, 39.6, 53.4, 67.2, 81)],
      rect(7, 32, 86, 8, "cream"), *[rect(x, 34, 4, 4, "brick") for x in (13, 27, 41, 55, 69, 83)],
      shape("M5 32L50 9L95 32Z", "cream"), shape("M22 29L50 15L78 29Z", "brick"),
      rect(8, 69, 84, 5, "cream"), rect(4, 75, 92, 6, "cream"))
NAMES["d_temple"] = "希臘神殿"
WORDS["d_temple"] = ["帕德嫩", "帕特農", "雅典衛城", "希臘神殿", "神殿之谷", "Parthenon", "Acropolis", "Ακρόπολη", "Παρθενώνας", "Valle dei Templi"]

# ---------- 瑞士、阿爾卑斯 ----------

scene("d_alptrain", "Euro", "雪山前過橋的紅色火車",
      bg("sky"),
      shape("M-8 56L22 12L42 40L62 16L106 56Z", "roof"),
      shape("M22 12L34 29L27 27L22 34L16 27L10 30ZM62 16L78 31L70 30L64 37L58 29L52 28Z", "cream"),
      rect(0, 50, 100, 50, "green"),
      shape("M-4 34H74Q86 35 92 54H-4Z", "brick"), shape("M76 39Q82 41 85 48H76Z", "sky"),
      *[rect(x, 39, 12, 9, "cream") for x in (2, 18, 38, 54)], line("M33.5 34V54", 2.5, "brown"), line("M-4 52H90", 3, "roof"),
      rect(0, 54, 100, 46, "cream"), rect(0, 54, 100, 4, "orange"),
      *[arch(x, 64, 22, 40, "green") for x in (-14, 14, 42, 70)], rect(98, 64, 2, 36, "green"))
NAMES["d_alptrain"] = "雪山紅色火車"
WORDS["d_alptrain"] = ["伯連納", "伯爾尼納", "冰河列車", "少女峰鐵道", "少女峰火車", "黃金列車", "景觀列車", "Bernina", "Glacier Express", "GoldenPass", "Jungfraubahn",
                       "Landwasser"]

scene("d_matterhorn", "Euro", "清晨尖角被照亮的雪峰",
      bg("night"),
      *[oval(x, y, 1.6, 1.6, "cream") for x, y in ((14, 14), (28, 28), (82, 12), (90, 32), (74, 26), (10, 42))],
      shape("M-6 82L16 60L30 48L42 24Q46 10 54 8Q60 10 62 22L72 44L86 60L106 80Z", "sky"),
      shape("M42 24Q46 10 54 8L52 24L56 40L50 54L56 82H-6L16 60L30 48Z", "cream"),
      shape("M42 24Q46 10 54 8Q60 10 62 22L67 33L60 38L56 32L50 39L46 34L36 38Z", "orange"),
      shape("M42 24Q46 10 54 8L52 24L50 39L46 34L36 38Z", "yellow"),
      line("M30 58L22 68M42 56L38 70M66 52L72 64M78 62L84 70", 3, "roof"),
      rect(0, 80, 100, 20, "green"),
      *[shape(f"M{x - w} 96L{x} {t}L{x + w} 96Z", "brown") for x, w, t in ((10, 8, 66), (24, 7, 74), (88, 9, 64), (74, 6, 76))])
NAMES["d_matterhorn"] = "尖角雪峰"
WORDS["d_matterhorn"] = ["馬特洪峰", "策馬特", "戈爾內格拉特", "Matterhorn", "Zermatt", "Gornergrat", "Cervino"]

# ---------- 俄羅斯、北歐 ----------


def onion(x, y, w, h, ink, stripe):
    n = r1(w * 0.55)
    d = (f"M{r1(x - n)} {y}C{r1(x - w * 1.5)} {r1(y - h * .35)} {r1(x - w * .8)} {r1(y - h * .62)} {x} {y - h}"
         f"C{r1(x + w * .8)} {r1(y - h * .62)} {r1(x + w * 1.5)} {r1(y - h * .35)} {r1(x + n)} {y}Z")
    k = r1(w * .5)
    s = (f"M{x} {y - 1}V{r1(y - h * .75)}M{r1(x - n * .5)} {y - 1}Q{r1(x - k * 1.4)} {r1(y - h * .4)} {r1(x - k * .3)} {r1(y - h * .66)}"
         f"M{r1(x + n * .5)} {y - 1}Q{r1(x + k * 1.4)} {r1(y - h * .4)} {r1(x + k * .3)} {r1(y - h * .66)}")
    return [line(f"M{x} {y - h + 2}V{y - h - 4}", 2, "brown"), shape(d, ink), line(s, 2.2, stripe)]


scene("d_onion", "Euro", "彩色洋蔥頂的教堂",
      bg("sky"),
      shape("M42 60L48 24H52L58 60Z", "brick"), line("M45 44H55M44 52H56", 3, "cream"),
      *onion(50, 25, 6, 14, "yellow", "orange"),
      rect(18, 50, 14, 40, "brick"), rect(68, 50, 14, 40, "brick"),
      *onion(25, 50, 12, 24, "green", "yellow"), *onion(75, 50, 12, 24, "orange", "cream"),
      rect(16, 50, 18, 4, "cream"), rect(66, 50, 18, 4, "cream"),
      rect(34, 60, 32, 30, "brick"),
      rect(3, 68, 14, 24, "brick"), rect(83, 68, 14, 24, "brick"),
      *onion(10, 68, 9, 18, "brick", "cream"), *onion(90, 68, 9, 18, "night", "leaf"),
      rect(1, 67, 18, 4, "cream"), rect(81, 67, 18, 4, "cream"),
      *onion(50, 74, 12, 23, "night", "cream"), rect(40, 73, 20, 4, "cream"),
      *[arch(x, y, 6, 12, "brown") for x, y in ((22, 60), (72, 60), (7, 76), (87, 76))], arch(44, 80, 12, 12, "brown"),
      rect(0, 90, 100, 10, "roof"))
NAMES["d_onion"] = "彩色洋蔥頂"
WORDS["d_onion"] = ["聖瓦西里", "聖巴西爾", "滴血救世主", "滴血教堂", "洋蔥頂", "Saint Basil", "St. Basil", "Василия Блаженного", "Спас на Крови"]

scene("d_aurora", "Euro", "雪地小屋上空的極光",
      bg("night"),
      shape("M-4 26Q14 4 34 14Q56 26 74 10Q84 0 96 -4H104V8Q88 10 76 22Q58 38 34 26Q16 18 -4 40Z", "green"),
      shape("M-4 46Q16 24 36 34Q58 44 74 26Q88 10 104 10V34Q88 36 76 50Q58 66 36 56Q18 48 -4 66Z", "green"),
      shape("M-4 54Q16 34 36 44Q58 54 74 36Q88 20 104 20V32Q88 34 76 48Q58 66 36 56Q18 48 -4 70Z", "leaf"),
      line("M-4 60Q18 42 36 50Q58 59 75 43Q88 28 104 27", 2.5, "yellow"),
      *[oval(x, y, 1.6, 1.6, "cream") for x, y in ((10, 7), (46, 8), (62, 6), (92, 50), (70, 64), (20, 66))],
      shape("M-2 102V80Q26 70 54 76Q80 80 102 72V102Z", "cream"),
      rect(30, 74, 26, 16, "brick"), shape("M25 75L43 62L61 75Z", "cream"), rect(39, 78, 8, 8, "yellow"),
      *[shape(f"M{x - w} {b}L{x} {t}L{x + w} {b}Z", "green") for x, w, t, b in ((12, 9, 66, 88), (74, 8, 68, 86), (90, 9, 64, 88))])
NAMES["d_aurora"] = "極光"
WORDS["d_aurora"] = ["極光", "特羅姆瑟", "Aurora Borealis", "Northern Lights", "Norðurljós", "Tromsø", "Tromso", "羅瓦涅米", "Rovaniemi"]

scene("d_geyser", "Euro", "噴得很高的間歇泉",
      bg("orange"),
      shape("M-4 78L20 60L42 70L70 56L104 76V102H-4Z", "brick"),
      rect(0, 76, 100, 24, "brown"),
      shape("M4 88Q12 78 34 80H66Q90 78 96 88Q86 98 60 95Q30 100 4 88Z", "cream"),
      shape("M14 88Q24 82 40 84H64Q82 82 88 88Q78 93 58 91Q32 94 14 88Z", "sky"),
      shape("M36 88Q42 66 34 24H70Q60 66 66 88Z", "cream"),
      *[oval(x, y, a, b, "cream") for x, y, a, b in ((52, 13, 13, 11), (37, 23, 12, 10), (66, 23, 13, 11), (78, 32, 9, 7), (34, 37, 9, 9),
                                                     (67, 40, 9, 9), (39, 52, 7, 8), (63, 55, 6, 8))],
      line("M50 86Q52 60 47 30M57 86Q56 62 60 44M43 84Q45 72 44 60", 3, "sky"),
      *[oval(x, y, 2.3, 3, "cream") for x, y in ((22, 48), (80, 50), (26, 66), (76, 66))])
NAMES["d_geyser"] = "間歇泉"
WORDS["d_geyser"] = ["間歇泉", "蓋錫爾", "史托克間歇泉", "Geysir", "Strokkur", "geyser"]

scene("d_fjord", "Euro", "峽灣裡的遊船",
      bg("yellow"),
      shape("M24 66L49 22L78 66Z", "sky"), shape("M49 22L60 39L54 37L49 44L45 37L39 40Z", "cream"),
      shape("M-2 68V4L14 8L24 26L30 46L42 68Z", "green"), shape("M102 68V0L84 6L76 24L70 48L58 68Z", "green"),
      shape("M-2 68V30L10 44L20 68ZM102 68V34L90 46L82 68Z", "brown"),
      line("M16 16L20 34L18 50", 3.5, "cream"),
      rect(0, 66, 100, 34, "night"),
      rect(38, 69, 30, 9, "cream"), rect(44, 62, 18, 8, "cream"), rect(55, 53, 8, 10, "brick"),
      *[rect(x, 72, 4, 3, "night") for x in (41, 48, 55, 62)],
      shape("M22 77H80L73 90H31Z", "cream"), shape("M25 83H77L73 90H31Z", "brick"),
      line("M4 80H14M36 95H62M84 90H96", 2.5, "sky"))
NAMES["d_fjord"] = "峽灣遊船"
WORDS["d_fjord"] = ["峽灣", "蓋朗格", "Geiranger", "Sognefjord", "Nærøyfjord", "Naeroyfjord", "Hardangerfjord", "Lysefjord"]

scene("d_tram", "Euro", "老街斜坡上的黃色電車",
      bg("sky"),
      rect(0, 14, 20, 86, "brick"), rect(80, 6, 20, 94, "green"),
      *[rect(x, y, 8, 12, "cream") for x in (5, 87) for y in (24, 44, 64)],
      shape("M20 100L32 70H68L80 100Z", "roof"), rect(0, 86, 20, 14, "cream"), rect(80, 86, 20, 14, "cream"),
      line("M38 100L42 86M62 100L58 86", 2.5, "cream"),
      line("M20 6H80", 2, "roof"), line("M50 20L58 6", 3, "roof"),
      shape("M28 24Q30 16 40 16H60Q70 16 72 24Z", "brown"),
      shape("M26 24H74V80Q74 86 68 86H32Q26 86 26 80Z", "yellow"), rect(26, 28, 48, 28, "cream"),
      rect(30, 31, 10, 22, "night"), rect(43, 31, 14, 22, "night"), rect(60, 31, 10, 22, "night"),
      oval(50, 68, 7, 7, "brown"), oval(50, 68, 4.5, 4.5, "cream"), rect(24, 80, 52, 6, "brown"))
NAMES["d_tram"] = "黃色電車"
WORDS["d_tram"] = ["28 號電車", "28號電車", "里斯本電車", "黃色電車", "Tram 28", "Elétrico 28", "Eléctrico 28"]

# ---------- 英國鄉下與蘇格蘭 ----------


def stone(x, y, w, h):
    return [shape(f"M{x} {y + h}L{x + 1} {y}H{x + w - 1}L{x + w} {y + h}Z", "roof"), rect(x + w - 5, y + 2, 4, h - 2, "brown")]


scene("d_stonehenge", "Euro", "草原上圍成一圈的大石頭",
      bg("yellow"),
      oval(50, 44, 15, 15, "orange"),
      rect(0, 64, 100, 36, "leaf"), oval(50, 80, 52, 14, "green"),
      *stone(38, 46, 8, 24), *stone(54, 46, 8, 24), rect(35, 41, 30, 7, "roof"),
      *stone(4, 38, 12, 44), *stone(23, 38, 12, 44), shape("M1 38L3 28H37L38 38Z", "roof"), rect(1, 36, 37, 2.5, "brown"),
      *stone(66, 38, 12, 44), *stone(85, 38, 12, 44), shape("M63 38L64 28H98L100 38Z", "roof"), rect(63, 36, 37, 2.5, "brown"),
      shape("M42 90L46 80H60L63 90Z", "roof"))
NAMES["d_stonehenge"] = "立石陣"
WORDS["d_stonehenge"] = ["巨石陣", "立石陣", "史前巨石", "Stonehenge", "Avebury"]

scene("d_rockcastle", "Euro", "蓋在岩石上的古堡",
      bg("sky"),
      rect(0, 82, 100, 18, "green"),
      shape("M2 92L8 70L16 62L20 48H82L86 60L94 68L99 92Z", "roof"),
      line("M22 60L16 80M38 58L34 72L38 84M58 56L62 70L56 86M76 60L82 76", 4, "brown"),
      rect(20, 34, 62, 16, "brown"), *[rect(x, 29, 6, 6, "brown") for x in (20, 30, 40, 66, 76)],
      rect(46, 14, 18, 36, "brown"), *[rect(x, 9, 4, 6, "brown") for x in (46, 53, 60)],
      shape("M66 34V26H80V34ZM64 27L73 15L82 27Z", "brick"),
      rect(24, 22, 12, 14, "brown"), shape("M22 23L30 11L38 23Z", "brick"),
      *[rect(x, y, 3.5, 7, "yellow") for x, y in ((28, 27), (51, 20), (57, 20), (51, 32), (57, 32), (71, 29))],
      arch(40, 40, 6, 10, "yellow"), rect(71, 40, 4, 5, "yellow"),
      shape("M-2 102V88Q22 78 44 90Q72 96 102 82V102Z", "leaf"))
NAMES["d_rockcastle"] = "岩上古堡"
WORDS["d_rockcastle"] = ["愛丁堡城堡", "史特靈城堡", "斯特靈城堡", "Edinburgh Castle", "Stirling Castle"]

# ---------- 冬天的歐洲 ----------


def cabin(x):
    return [rect(x, 58, 30, 32, "brick"), rect(x + 3, 62, 24, 14, "yellow"), rect(x - 1, 75, 32, 4, "orange"),
            shape(f"M{x - 5} 60L{x + 3} 44H{x + 27}L{x + 35} 60Z", "cream"),
            *[oval(x + dx, 72, 3, 3, c) for dx, c in ((8, "brick"), (15, "green"), (22, "brick"))]]


scene("d_xmas", "Euro", "聖誕樹和市集小木屋",
      bg("night"),
      *[oval(x, y, 1.8, 1.8, "cream") for x, y in ((8, 12), (22, 24), (34, 8), (70, 10), (84, 22), (94, 8), (12, 36), (90, 38))],
      rect(46, 82, 8, 10, "brown"),
      shape("M50 14L64 38H58L72 60H64L80 84H20L36 60H28L42 38H36Z", "green"),
      line("M42 36Q50 40 58 34M35 58Q50 64 64 54", 3, "yellow"),
      *[oval(x, y, 3, 3, c) for x, y, c in ((50, 27, "brick"), (44, 47, "orange"), (56, 46, "brick"), (50, 54, "sky"))],
      shape("M50 3L53 10L60 11L55 16L56.5 23L50 19.5L43.5 23L45 16L40 11L47 10Z", "yellow"),
      *cabin(2), *cabin(68),
      rect(0, 88, 100, 12, "cream"),
      shape("M42 88V76H56V88Z", "brick"), line("M49 76V88M42 81H56", 2.5, "yellow"))
NAMES["d_xmas"] = "聖誕市集"
WORDS["d_xmas"] = ["聖誕市集", "聖誕市場", "Christmas Market", "Christkindlmarkt", "Christkindlesmarkt", "Weihnachtsmarkt", "Marché de Noël"]

scene("d_chalet", "Euro", "陽台種滿花的山間木屋",
      bg("sky"),
      shape("M-8 66L20 20L38 44L70 8L110 66Z", "roof"), shape("M70 8L86 31L78 29L70 38L62 28L55 25ZM20 20L31 35L25 34L20 40L13 32Z", "cream"),
      rect(0, 64, 100, 36, "leaf"),
      rect(20, 68, 60, 24, "cream"), shape("M20 70V50L50 32L80 50V70Z", "orange"),
      line("M10 54L50 30L90 54", 8, "brown"),
      rect(44, 44, 12, 12, "yellow"), rect(27, 56, 9, 8, "yellow"), rect(64, 56, 9, 8, "yellow"),
      rect(15, 66, 70, 8, "brown"), line("M18 66H82", 6, "green"), *[oval(x, 64, 3, 3, c) for x, c in zip(range(20, 85, 10), ("brick", "cream") * 5)],
      rect(27, 79, 9, 8, "sky"), rect(64, 79, 9, 8, "sky"), arch(44, 77, 12, 15, "brown"),
      shape("M-2 102V90Q50 86 102 92V102Z", "green"))
NAMES["d_chalet"] = "阿爾卑斯木屋"
WORDS["d_chalet"] = ["格林德瓦", "勞特布魯能", "哈修塔特", "哈爾施塔特", "少女峰山區", "阿爾卑斯木屋", "Grindelwald", "Lauterbrunnen", "Hallstatt", "Wengen"]

scene("d_fondue", "Euro", "起司鍋和叉起來的麵包",
      bg("leaf"),
      rect(0, 82, 100, 18, "brown"),
      line("M30 72L22 86M66 72L74 86M22 86H74", 4, "roof"),
      shape("M48 86Q40 80 48 70Q56 80 48 86Z", "yellow"),
      line("M80 52H97", 9, "brick"),
      shape("M12 46H84Q84 74 62 74H34Q12 74 12 46Z", "brick"), oval(48, 46, 36, 12, "brick"), oval(48, 46, 30, 8.5, "yellow"),
      line("M20 50V60M28 53V56", 6, "yellow"),
      line("M56 25L84 4", 4, "roof"), line("M50 34V46", 10, "yellow"),
      shape("M40 18L54 14L62 26L48 32Z", "orange"), shape("M40 18L48 32L46 40L37 26Z", "brown"),
      shape("M39 26L48 32L62 26Q64 34 56 34V42H44V36Q38 36 39 26Z", "yellow"))
NAMES["d_fondue"] = "起司鍋"
WORDS["d_fondue"] = ["起司鍋", "乳酪鍋", "起司火鍋", "Fondue", "Raclette"]


# ---------- 預覽 ----------

def svg(key):
    return '<svg viewBox="0 0 100 100">' + "".join(svg_piece(*p) for p in SCENES[key]) + "</svg>"


def page(dark):
    cells = "".join(
        f'<div class="cell"><div class="card"><div class="art">{svg(k)}</div><b>{NAMES[k]}</b><i>{k}</i></div>'
        f'<div><div class="t64">{svg(k)}</div><div class="t44">{svg(k)}</div></div></div>' for k in SCENES)
    paper, card, ink, sub = ("#000", "#1C1C1E", "#F2F2F2", "#A0A0A6") if dark else ("#F7F4EE", "#fff", "#1D1D1F", "#66666D")
    return f"""<!doctype html><meta charset="utf-8"><style>
body{{margin:0;padding:20px;background:{paper};color:{ink};font-family:"Microsoft JhengHei",sans-serif;width:1160px}}
.grid{{display:grid;grid-template-columns:repeat(6,1fr);gap:18px 12px}}
.cell{{display:grid;grid-template-columns:112px 64px;gap:6px;align-content:start}}
.card{{width:104px;padding:4px;border-radius:14px;background:{card}}}
.art{{width:104px;height:104px;border-radius:10px;overflow:hidden}}
svg{{display:block;width:100%;height:100%}}
b{{display:block;font-size:13px;line-height:17px;padding:5px 6px 0}}
i{{display:block;font-size:11px;padding:0 6px 4px;color:{sub};font-style:normal}}
.t64{{width:64px;height:64px;border-radius:10px;overflow:hidden}}
.t44{{width:44px;height:44px;border-radius:8px;overflow:hidden;margin-top:8px}}
</style><div class="grid">{cells}</div>"""


def shoot(html, png):
    rows = -(-len(SCENES) // 6)
    with tempfile.TemporaryDirectory() as d:
        tmp = Path(d) / "d.html"
        tmp.write_text(html, "utf8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=2",
                        f"--window-size=1200,{rows * 172 + 30}", f"--screenshot={HERE / png}", tmp.as_uri()],
                       check=True, capture_output=True)


if __name__ == "__main__":
    assert set(SCENES) == set(NAMES) == set(WORDS)
    shoot(page(False), "預覽-d-淺色.png")
    shoot(page(True), "預覽-d-深色.png")
    print(f"{len(SCENES)} 種、{sum(map(len, SCENES.values()))} 塊")
