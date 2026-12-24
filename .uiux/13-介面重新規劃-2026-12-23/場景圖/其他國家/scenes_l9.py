# L9 批：杜拜、巴黎、倫敦、羅馬、布拉格、暹粒 28 個真的地標的場景圖座標。格式、顏色、函式都沿用上一層的 scenes.py（那份不改）。
# 跑法：python scenes_l9.py，重出 預覽-l9-淺色.png、預覽-l9-深色.png。還沒進 app。
# 路徑只用大寫 M L H V Q T C Z，之後可以直接交給 build.py 轉 Swift。
import math
import re
import subprocess
import sys
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from scenes import INK, bg, line, oval, rect, ring, roof, shape  # noqa: E402

SCENES = {}
LABELS = {}   # 給旁白讀的一句話，預覽圖下面也用它
FILES = {}
NAMES = {}    # 地標的中文名
WORDS = {}    # 站名裡有這些字就用這張圖
ALIAS = {}    # 兩筆共用一張圖時才用，這一批沒有


def scene(key, file, label, *pieces):
    SCENES[key] = list(pieces)
    LABELS[key] = label
    FILES[key] = file


def about(key, name, *words):
    NAMES[key] = name
    WORDS[key] = list(words)


def n(v): return f"{round(v, 1):g}"


def n5(v): return round(v, 1)


def arch(x, w, top, bottom, ink):
    """圓拱的門窗，x 是左邊"""
    r = w / 2
    return shape(f"M{n(x)} {n(bottom)}V{n(top + r)}Q{n(x)} {n(top)} {n(x + r)} {n(top)}Q{n(x + w)} {n(top)} {n(x + w)} {n(top + r)}V{n(bottom)}Z", ink)


def gothic(x, w, top, bottom, ink):
    """尖拱的門窗"""
    r = w / 2
    return shape(f"M{n(x)} {n(bottom)}V{n(top + w * .8)}Q{n(x)} {n(top + w * .3)} {n(x + r)} {n(top)}Q{n(x + w)} {n(top + w * .3)} {n(x + w)} {n(top + w * .8)}V{n(bottom)}Z", ink)


def spike(cx, w, top, bottom, ink):
    """尖塔頂"""
    return shape(f"M{n(cx - w / 2)} {n(bottom)}L{n(cx)} {n(top)}L{n(cx + w / 2)} {n(bottom)}Z", ink)


def dome(cx, w, top, bottom, ink):
    """半圓偏高的圓頂"""
    r = w / 2
    h = bottom - top
    return shape(f"M{n(cx - r)} {n(bottom)}C{n(cx - r)} {n(bottom - h * .62)} {n(cx - r * .55)} {n(top)} {n(cx)} {n(top)}"
                 f"C{n(cx + r * .55)} {n(top)} {n(cx + r)} {n(bottom - h * .62)} {n(cx + r)} {n(bottom)}Z", ink)


# ---------- 杜拜（含阿布達比） ----------

scene("l52_03", "L9", "金色的巨大畫框，框裡看得到城市",
      bg("sky"),
      rect(0, 66, 14, 26, "roof"), rect(86, 60, 14, 32, "roof"),
      rect(33, 64, 9, 28, "roof"), rect(41, 71, 8, 21, "night"), rect(60, 67, 8, 25, "roof"),
      shape("M48 92V54L51 46L53.5 27L56 46L59 54V92Z", "night"),
      rect(22, 7, 56, 11, "yellow"), rect(22, 7, 10, 85, "yellow"), rect(68, 7, 10, 85, "yellow"),
      line("M32 18H68M32 18V88M68 18V88", 2.4, "orange"),
      *[ring(x, y, 2, 2, 1.4, "orange") for y in range(24, 84, 8) for x in (26.4, 73.6)],
      *[ring(x, 12, 2, 2, 1.4, "orange") for x in (26.4, 34.3, 42.1, 50, 57.9, 65.7, 73.6)],
      rect(0, 88, 100, 12, "green"), rect(16, 84, 68, 6, "cream"))
about("l52_03", "杜拜之框", "杜拜之框", "杜拜相框", "杜拜畫框", "迪拜之框", "迪拜相框", "Dubai Frame", "برواز دبي")


def palm_fronds():
    out = []
    for i in range(7):
        y0 = 30 + i * 5.2
        a = math.radians(24 + i * 15.5)
        ex, ey = 28.5 * math.sin(a), 47 - 28.5 * math.cos(a)
        for s in (-1, 1):
            out.append(line(f"M50 {n(y0)}Q{n(50 + s * ex * .55)} {n(min(y0, ey) - 1.5)} {n(50 + s * ex)} {n(ey)}", 4, "yellow"))
    return out


def arc_pts(cx, cy, rx, ry, a0, a1, step=8):
    """從正上方算起、順時針的弧，用短直線接"""
    k = max(2, round(abs(a1 - a0) / step))
    pts = [(cx + rx * math.sin(math.radians(a0 + (a1 - a0) * i / k)), cy - ry * math.cos(math.radians(a0 + (a1 - a0) * i / k))) for i in range(k + 1)]
    return "M" + "L".join(f"{n(x)} {n(y)}" for x, y in pts)


scene("l52_04", "L9", "從空中看的棕櫚樹形人工島",
      bg("night"),
      line(arc_pts(50, 47, 41, 40, -128, -52) + arc_pts(50, 47, 41, 40, -40, 40) + arc_pts(50, 47, 41, 40, 52, 128), 6.5, "cream"),
      *palm_fronds(),
      line("M50 18V90", 6.5, "yellow"),
      shape("M0 90Q26 84 50 88Q76 84 100 90V100H0Z", "cream"),
      rect(47.5, 66, 5, 24, "orange"),
      rect(10, 93, 7, 7, "orange"), rect(24, 91, 6, 9, "brick"), rect(68, 91, 7, 9, "orange"), rect(82, 93, 7, 7, "brick"))
about("l52_04", "棕櫚島", "棕櫚島", "朱美拉棕櫚", "棕榈岛", "朱美拉棕榈", "Palm Jumeirah", "The Palm Dubai", "Palm Monorail", "نخلة جميرا")

scene("l52_05", "L9", "立在綠色小丘上的銀色橢圓環形建築",
      bg("night"),
      rect(88, 14, 9, 66, "roof"), shape("M88 14L97 6V16H88Z", "roof"), rect(2, 40, 8, 40, "roof"), rect(91, 22, 3, 4, "yellow"), rect(91, 32, 3, 4, "yellow"), rect(4.5, 48, 3, 4, "yellow"),
      # 橢圓環：橫的、往右上斜，洞偏左邊
      shape("M7 54C4 34 26 19 54 17C80 15 95 28 94 46C93 66 72 80 46 80C24 80 9 70 7 54Z", "cream"),
      shape("M94 46C93 66 72 80 46 80C28 80 15 74 10 64C36 77 78 72 94 46Z", "sky"),
      shape("M18 52C17 39 32 31 50 30C66 29 75 36 74 46C73 58 58 65 43 64C28 64 19 60 18 52Z", "sky"),
      shape("M22 53C22 42 36 36 51 35C64 34 71 39 70 47C69 57 56 62 43 61C30 61 23 58 22 53Z", "night"),
      line("M16 40Q28 25 46 23M55 22Q70 21 80 27M85 32Q89 38 87 47M80 44Q79 55 70 62M12 54Q15 63 25 68M33 70.5Q44 73 56 70", 2.4, "roof"),
      shape("M0 90Q22 73 50 73Q78 73 100 90V100H0Z", "green"),
      line("M18 91Q36 82 56 83", 3, "leaf"), line("M52 93Q70 89 86 94", 3, "leaf"))
about("l52_05", "未來博物館", "未來博物館", "未来博物馆", "Museum of the Future", "متحف المستقبل")


def minaret(x, top, w, bottom, ink="cream"):
    return [rect(n5(x - w / 2), top + 8, w, bottom - top - 8, ink), rect(n5(x - w / 2 - 1.2), n5(top + (bottom - top) * .42), n5(w + 2.4), 3, "yellow"),
            rect(n5(x - w / 2 - 1.2), top + 14, n5(w + 2.4), 2.6, "yellow"), dome(x, w, top + 2, top + 9, ink), line(f"M{n(x)} {top + 3}V{top - 2}", 1.8, "yellow")]


scene("l52_06", "L9", "雪白的圓頂和宣禮塔倒映在水池上",
      bg("night"),
      *minaret(9, 6, 7, 74), *minaret(91, 6, 7, 74), *minaret(23, 26, 4.4, 70), *minaret(77, 26, 4.4, 70),
      *[p for x, w, t, b in ((50, 31, 17, 44), (33, 15, 39, 53), (67, 15, 39, 53))
        for p in (dome(x, w, t, b, "cream"), line(f"M{x} {t + 1}V{t - 5}", 2, "yellow"))],
      rect(38, 43, 24, 8, "sky"), rect(36, 42, 28, 2.6, "yellow"), *[rect(x, 45, 2.6, 7, "cream") for x in (38, 43.4, 48.7, 54, 59.4)],
      rect(27, 52, 12, 5, "sky"), rect(61, 52, 12, 5, "sky"),
      rect(13, 57, 74, 18, "cream"), rect(37, 51, 26, 24, "cream"), line("M13 57H37M63 57H87M37 51H63", 1.8, "yellow"),
      *[arch(x, 6.5, 61, 75, "night") for x in (16.5, 26.5, 67, 77)], arch(43.5, 13, 55, 75, "night"),
      rect(0, 74, 100, 26, "sky"), rect(0, 74, 100, 4, "cream"),
      # 倒影
      shape("M36 81H64Q63 95 50 97Q37 95 36 81Z", "cream"), rect(7, 81, 4.4, 15, "cream"), rect(88.6, 81, 4.4, 15, "cream"),
      line("M20 85H29M71 85H80M44 87H56M24 93H32M68 93H76", 2.2, "night"))
about("l52_06", "謝赫扎耶德大清真寺", "謝赫扎耶德", "扎耶德大清真寺", "謝赫札耶德", "札耶德大清真寺", "阿布達比大清真寺", "阿布扎比大清真寺", "谢赫扎耶德",
      "Sheikh Zayed Grand Mosque", "Sheikh Zayed Mosque", "جامع الشيخ زايد الكبير")

scene("l52_07", "L9", "沙丘上的車輪痕、一台越野車和駱駝",
      bg("yellow"),
      oval(82, 17, 9, 9, "cream"),
      shape("M0 46Q24 28 46 42Q74 58 100 40V100H0Z", "orange"),
      # 遠處的駱駝
      shape("M10 41Q11 29 18 28Q22 19 27 28Q33 29 34 33Q38 33 39 24Q39 20 43 20L48 22.5L46 25.5L43 25Q43 38 35 40V52H32V41H16V52H13V42Z", "brown"),
      shape("M0 72Q30 44 64 52Q88 58 100 50V100H0Z", "brick"),
      shape("M0 78Q30 50 64 57Q40 66 34 100H0Z", "orange"),
      line("M66 62Q48 72 44 98M80 66Q62 76 62 98", 5, "brown"),
      # 越野車
      shape("M54 40L60 28H80L88 38L96 41V55H54Z", "cream"), shape("M61 39L65 32H70V39ZM74 32H78L83 39H74Z", "night"), line("M56 49H95", 2.6, "orange"),
      oval(64, 57, 7, 7, "roof"), oval(87, 57, 7, 7, "roof"), oval(64, 57, 2.6, 2.6, "cream"), oval(87, 57, 2.6, 2.6, "cream"))
about("l52_07", "沙漠衝沙", "沙漠衝沙", "杜拜衝沙", "衝沙", "冲沙", "沙漠獵遊", "沙漠巡航", "Desert Safari", "Dune Bashing", "صحراء دبي", "رحلات السفاري")

# ---------- 巴黎（含諾曼第） ----------

scene("l53_04", "L9", "兩座平頂方塔、圓形花窗和一根細尖塔",
      bg("yellow"),
      spike(50, 7, 3, 36, "roof"), rect(46.5, 30, 7, 10, "roof"),
      rect(16, 14, 26, 78, "cream"), rect(58, 14, 26, 78, "cream"), rect(40, 42, 20, 50, "cream"),
      rect(14, 11, 30, 5, "orange"), rect(56, 11, 30, 5, "orange"),
      *[gothic(x, 7, 19, 40, "brown") for x in (20, 31, 62, 73)],
      rect(14, 42, 72, 4, "orange"),
      oval(50, 56, 9.5, 9.5, "brown"), oval(50, 56, 7, 7, "sky"), oval(50, 56, 2.6, 2.6, "brick"),
      line("M50 49V63M43 56H57M45 51L55 61M55 51L45 61", 1.4, "brown"),
      gothic(24, 10, 49, 64, "brown"), gothic(66, 10, 49, 64, "brown"),
      rect(14, 67, 72, 4, "orange"),
      gothic(21, 16, 73, 92, "brown"), gothic(42, 16, 71, 92, "brown"), gothic(63, 16, 73, 92, "brown"),
      gothic(25, 8, 80, 92, "brick"), gothic(46, 8, 78, 92, "brick"), gothic(67, 8, 80, 92, "brick"),
      rect(0, 92, 100, 8, "green"))
about("l53_04", "巴黎聖母院", "巴黎聖母院", "巴黎圣母院", "Notre-Dame de Paris", "Notre Dame de Paris", "Cathédrale Notre-Dame", "Notre-Dame Cathedral Paris")

scene("l53_05", "L9", "山丘上有長圓頂的白色教堂和長階梯",
      bg("sky"),
      *[p for x in (24, 76) for p in (rect(x - 6, 40, 12, 26, "cream"), dome(x, 14, 22, 42, "cream"), rect(x - 2, 17, 4, 7, "cream"), spike(x, 5, 12, 18, "cream"),
                                      rect(x - 4, 44, 3, 8, "roof"), rect(x + 1, 44, 3, 8, "roof"))],
      dome(50, 32, 13, 42, "cream"), rect(46.5, 8, 7, 8, "cream"), spike(50, 8, 1, 9, "cream"),
      line("M41 38Q42 24 48 17M59 38Q58 24 52 17M50 16V38", 1.8, "sky"),
      rect(35, 40, 30, 12, "cream"), *[rect(x, 43, 3, 7, "roof") for x in (38, 44, 50, 56, 61)],
      rect(16, 54, 68, 20, "cream"), shape("M35 58L50 47L65 58Z", "cream"), line("M35 58L50 47L65 58", 1.8, "yellow"),
      *[arch(x, 7, 61, 74, "roof") for x in (37, 46.5, 56)], *[arch(x, 5, 59, 70, "roof") for x in (21, 28, 67, 74)],
      line("M16 54H34M66 54H84", 2, "yellow"),
      shape("M0 78Q20 70 50 72Q80 70 100 78V100H0Z", "green"),
      shape("M42 72H58L74 100H26Z", "cream"), line("M40 78H60M37 84H63M34 90H66M31 96H69", 2.4, "orange"),
      oval(8, 74, 10, 9, "green"), oval(92, 74, 10, 9, "green"))
about("l53_05", "聖心堂", "聖心堂", "圣心堂", "蒙馬特山丘", "Sacré-Cœur", "Sacre-Coeur", "Sacré-Coeur", "Sacre Coeur", "Montmartre")

scene("l53_06", "L9", "夜裡屋頂上亮著燈的紅色風車",
      bg("night"),
      rect(0, 40, 22, 60, "roof"), rect(80, 34, 20, 66, "roof"), rect(6, 48, 7, 9, "yellow"), rect(87, 44, 7, 9, "yellow"), rect(87, 60, 7, 9, "yellow"),
      shape("M36 68L41 34H59L64 68Z", "brick"), shape("M38 35Q40 22 50 21Q60 22 62 35Z", "brick"), rect(46, 50, 8, 11, "yellow"),
      line("M50 34L24 12M50 34L76 12M50 34L26 58M50 34L74 58", 3, "yellow"),
      *[shape(d, "brick") for d in ("M43 24L25 8L18 16L36 31Z", "M64 31L82 16L75 8L57 24Z", "M36 37L18 53L25 61L43 44Z", "M57 44L75 61L82 53L64 37Z")],
      *[oval(x, y, 1.9, 1.9, "yellow") for x, y in ((24, 13), (30, 18.5), (36, 24), (76, 13), (70, 18.5), (64, 24), (24, 56), (30, 50), (36, 44), (76, 56), (70, 50), (64, 44))],
      oval(50, 34, 4.5, 4.5, "yellow"),
      rect(10, 66, 80, 34, "brick"), rect(6, 64, 88, 6, "orange"),
      *[oval(x, 67, 1.8, 1.8, "cream") for x in range(12, 92, 8)],
      *[arch(x, 14, 76, 100, "yellow") for x in (17, 69)], arch(38, 24, 75, 100, "cream"), line("M50 78V100", 2, "brick"))
about("l53_06", "紅磨坊", "紅磨坊", "红磨坊", "Moulin Rouge")

scene("l53_07", "L9", "左右對稱的長宮殿、金色大門和幾何花園",
      bg("sky"),
      rect(0, 28, 100, 26, "cream"), rect(33, 20, 34, 34, "cream"),
      roof(-6, 29, 41, 9, 4, "roof"), roof(65, 29, 41, 9, 4, "roof"), roof(31, 21, 38, 12, 7, "roof"),
      line("M32 21H68M0 29H32M68 29H100", 2.4, "yellow"),
      *[arch(x, 5, 34, 47, "brick") for x in (4, 13, 22, 73, 82, 91)], *[arch(x, 5.5, 26, 40, "brick") for x in (38, 47.3, 56.5)],
      rect(0, 48, 100, 22, "green"),
      *[line(f"M{x} 68V53", 2, "yellow") for x in (3, 10, 17, 24, 76, 83, 90, 97)], line("M0 57H31M69 57H100M0 68H100", 2, "yellow"),
      # 金色大門
      rect(30, 46, 5, 24, "yellow"), rect(65, 46, 5, 24, "yellow"), oval(32.5, 44, 3.4, 3.4, "orange"), oval(67.5, 44, 3.4, 3.4, "orange"),
      line("M36 54Q50 42 64 54M40 68V54M45 68V51M50 68V49M55 68V51M60 68V54M36 60H64", 2.4, "yellow"), oval(50, 45, 4.6, 4.6, "yellow"), oval(50, 45, 2, 2, "orange"),
      # 花園
      rect(0, 70, 100, 30, "leaf"), shape("M43 70H57L66 100H34Z", "cream"),
      *[p for s in (1, -1) for p in (
          shape(f"M{50 - s * 13} 74H{50 - s * 28}L{50 - s * 34} 96H{50 - s * 20}Z", "green"), shape(f"M{50 - s * 33} 74H{50 - s * 48}L{50 - s * 56} 96H{50 - s * 40}Z", "green"),
          oval(50 - s * 24, 85, 4.4, 4.4, "orange"), oval(50 - s * 44, 85, 4.4, 4.4, "orange"))],
      oval(50, 88, 8.5, 5, "sky"))
about("l53_07", "凡爾賽宮", "凡爾賽宮", "凡尔赛宫", "凡爾賽花園", "Château de Versailles", "Chateau de Versailles", "Palace of Versailles", "Versailles")

scene("l53_08", "L9", "潮間帶上圓錐形的小島，頂端是尖塔修道院",
      bg("yellow"),
      oval(82, 22, 9, 9, "cream"),
      spike(50, 5, 2, 24, "roof"), rect(47, 22, 6, 12, "cream"),
      shape("M34 46V34L39 29H61L66 34V46Z", "cream"), shape("M36 34L41 27H59L64 34Z", "roof"),
      *[arch(x, 4, 37, 46, "brown") for x in (38, 45, 52, 59)],
      shape("M28 58L34 44H66L72 58Z", "orange"), line("M37 46V56M44 46V56M51 46V56M58 46V56M64 46V56", 2, "brown"),
      shape("M10 78Q18 58 32 54Q50 62 68 54Q82 58 90 78Z", "green"),
      *[p for x, y, c in ((20, 66, "cream"), (33, 62, "orange"), (47, 64, "cream"), (60, 62, "orange"), (73, 66, "cream"))
        for p in (rect(x - 5.5, y, 11, 12, c), shape(f"M{x - 7} {y + 1}L{x} {y - 6}L{x + 7} {y + 1}Z", "roof"), rect(x - 1.5, y + 3, 3, 4, "brown"))],
      rect(8, 74, 84, 9, "brown"), rect(6, 70, 9, 13, "brown"), rect(85, 70, 9, 13, "brown"),
      rect(0, 82, 100, 18, "sky"), shape("M0 88Q30 82 56 88Q80 94 100 88V100H0Z", "cream"), line("M14 94H36M58 97H82", 2.6, "sky"))
about("l53_08", "聖米歇爾山", "聖米歇爾山", "圣米歇尔山", "聖米榭山", "Mont-Saint-Michel", "Mont Saint-Michel", "Mont Saint Michel", "Mont St Michel")

# ---------- 倫敦 ----------

scene("l54_04", "L9", "長方形宮殿、黑色鐵柵門和頂著金像的白色紀念碑",
      bg("sky"),
      rect(0, 42, 100, 36, "cream"), rect(0, 39, 100, 4, "orange"),
      shape("M28 40L50 28L72 40Z", "cream"), line("M28 40L50 28L72 40", 2.2, "orange"),
      *[rect(x, 47, 5, 8, "roof") for x in (3, 13, 23, 33, 62, 72, 82, 92)], *[rect(x, 60, 5, 9, "roof") for x in (3, 13, 23, 33, 62, 72, 82, 92)],
      rect(0, 78, 100, 22, "brick"),
      *[line(f"M{x} 84V66", 2, "roof") for x in range(2, 100, 6)], line("M0 71H100M0 83H100", 2.2, "roof"),
      *[oval(x, 65, 1.8, 1.8, "yellow") for x in range(2, 100, 6)],
      # 前面的維多利亞紀念碑，金像高過宮殿
      shape("M22 100Q24 90 50 89Q76 90 78 100Z", "cream"), rect(34, 76, 32, 16, "cream"), shape("M39 77L43 30H57L61 77Z", "cream"),
      line("M39 76L43 31M61 76L57 31M34 77H66M34 91H66", 2, "roof"), line("M44 44H56M43 60H57", 2, "roof"),
      rect(40, 27, 20, 4.4, "yellow"), shape("M46 27L48 14H52L54 27Z", "yellow"), oval(50, 11, 3, 3.2, "yellow"),
      shape("M48 20Q38 16 34 3Q46 7 50 17Q54 7 66 3Q62 16 52 20Z", "yellow"))
about("l54_04", "白金漢宮", "白金漢宮", "白金汉宫", "白金漢宮衛兵", "Buckingham Palace")

scene("l54_05", "L9", "灰白色大圓頂、兩座小鐘塔和兩層石柱的教堂",
      bg("brick"),
      dome(50, 40, 15, 42, "sky"), line("M38 40Q39 26 47 17M62 40Q61 26 53 17M50 16V40", 2, "cream"),
      rect(46, 7, 8, 10, "cream"), oval(50, 6, 3, 3, "yellow"), line("M50 4V1M48.4 2.4H51.6", 1.6, "yellow"),
      rect(31, 40, 38, 14, "cream"), *[rect(x, 42, 3, 10, "roof") for x in (34, 40, 45.5, 51.5, 57, 63)], rect(29, 39, 42, 3, "cream"),
      *[p for x in (16, 84) for p in (rect(x - 9, 50, 18, 42, "cream"), rect(x - 7, 38, 14, 14, "cream"), rect(x - 2.5, 41, 5, 9, "roof"), dome(x, 11, 27, 38, "cream"), line(f"M{x} 28V22", 2, "yellow"),
                                      arch(x - 3.5, 7, 59, 69, "roof"), arch(x - 3.5, 7, 78, 92, "roof"))],
      rect(31, 56, 38, 20, "cream"), shape("M28 58L50 46L72 58Z", "cream"), shape("M37 56L50 49L63 56Z", "orange"), line("M28 58L50 46L72 58", 1.6, "roof"),
      *[rect(x, 61, 4, 12, "roof") for x in (34, 41, 48, 55, 62)],
      rect(25, 73, 50, 19, "cream"), *[rect(n5(28 + i * 8), 78, 4, 14, "roof") for i in range(6)],
      rect(7, 73, 86, 3, "orange"), rect(0, 92, 100, 8, "roof"))
about("l54_05", "聖保羅大教堂", "聖保羅大教堂", "聖保羅座堂", "圣保罗大教堂", "St Paul's Cathedral", "St. Paul's Cathedral", "Saint Paul's Cathedral")

scene("l54_06", "L9", "兩座平頂高方塔夾著尖拱大窗的教堂",
      bg("green"),
      *[p for x in (13, 63) for p in (
          rect(x, 20, 24, 74, "cream"),
          *[spike(cx, 5, 4, 21, "cream") for cx in (x + 2.5, x + 21.5)], *[spike(cx, 4, 11, 21, "cream") for cx in (x + 9, x + 15)],
          gothic(x + 4, 6.5, 25, 46, "roof"), gothic(x + 13.5, 6.5, 25, 46, "roof"), gothic(x + 7, 10, 58, 76, "roof"),
          line(f"M{x} 51H{x + 24}M{x} 81H{x + 24}", 2.4, "orange"))],
      oval(75, 51, 5, 5, "brown"), oval(75, 51, 3.4, 3.4, "yellow"),
      rect(37, 46, 26, 48, "cream"), shape("M37 47L50 30L63 47Z", "cream"), spike(50, 4, 23, 34, "cream"),
      gothic(41, 18, 44, 76, "roof"), line("M47 52V76M53 52V76M42 62H58", 1.8, "cream"),
      gothic(44, 12, 80, 94, "brown"),
      rect(0, 93, 100, 7, "leaf"))
about("l54_06", "西敏寺", "西敏寺", "威斯敏斯特教堂", "威斯敏斯特大教堂", "Westminster Abbey")

scene("l54_08", "L9", "細長的玻璃尖塔，頂端像裂開的碎片",
      bg("orange"),
      rect(0, 62, 14, 30, "brick"), rect(14, 70, 13, 22, "brown"), rect(73, 66, 12, 26, "brown"), rect(85, 58, 15, 34, "brick"),
      rect(4, 68, 5, 5, "yellow"), rect(18, 76, 5, 5, "yellow"), rect(91, 65, 5, 5, "yellow"), rect(77, 73, 5, 5, "yellow"),
      shape("M29 92L45 14L48 19V92Z", "cream"), shape("M46 92L47.6 12L51.4 3L54 92Z", "sky"), shape("M53 92L52.6 9L56 16L71 92Z", "night"),
      line("M40.5 46H47M38 58H46.5M35.5 70H46.5M33 82H46M56 30H57M56.4 44H59.6M56.6 58H62.4M57 72H65M57 85H67.6", 1.8, "sky"),
      line("M51.6 24L52.4 88", 1.4, "cream"),
      rect(0, 88, 100, 12, "night"), line("M8 94H26M42 95H60M76 93H92", 2.6, "sky"))
about("l54_08", "碎片塔", "碎片塔", "碎片大廈", "夏德塔", "碎片大厦", "The Shard", "View from The Shard", "Shard London")

# ---------- 羅馬 ----------

scene("l55_03", "L9", "大圓頂、弧形柱廊和方尖碑",
      bg("orange"),
      dome(50, 32, 11, 32, "sky"), line("M40 31Q41 20 47 13M60 31Q59 20 53 13M50 12V31", 2, "cream"), rect(46.5, 5, 7, 8, "cream"), line("M50 5V1.5", 2, "yellow"),
      rect(35, 30, 30, 7, "cream"), *[rect(x, 31.5, 2.8, 5, "roof") for x in (38, 44, 53, 59)],
      dome(28.5, 9, 26, 36, "sky"), dome(71.5, 9, 26, 36, "sky"),
      rect(21, 36, 58, 25, "cream"), rect(19, 34.5, 62, 3.4, "yellow"), shape("M39 45L50 38.5L61 45Z", "yellow"),
      *[rect(x, 47, 3.6, 14, "brick") for x in (24, 31, 38, 58.4, 65.4, 72.4)], rect(45.5, 47, 9, 14, "brick"),
      rect(0, 60, 100, 40, "yellow"),
      # 兩側往前抱的柱廊：屋簷一條弧、柱子一排、地上一條弧
      *[p for s in (1, -1) for p in (
          line(f"M{50 - s * 30} 58Q{50 - s * 52} 62 {50 - s * 43} 88", 13, "cream"),
          *[line(f"M{n(50 - s * x)} {y}V{y + 5.5}", 2.2, "brown") for x, y in ((31, 56.5), (36, 58), (40.6, 61), (43.8, 66), (45, 72), (44.6, 78), (43, 84))],
          line(f"M{50 - s * 30} 52.4Q{50 - s * 58} 56 {50 - s * 49.4} 88", 2.4, "brick"))],
      oval(50, 90, 24, 6, "orange"), oval(50, 90, 18, 4, "yellow"),
      rect(44.5, 82, 11, 8, "brown"), shape("M46.4 83L48 52L50 47L52 52L53.6 83Z", "brown"), oval(50, 46, 2.2, 2.2, "cream"))
about("l55_03", "聖伯多祿大教堂", "聖伯多祿", "聖彼得大教堂", "聖彼得廣場", "圣伯多禄", "圣彼得大教堂", "圣彼得广场", "Basilica di San Pietro", "Piazza San Pietro",
      "St. Peter's Basilica", "St Peter's Basilica", "St. Peter's Square", "St Peter's Square")

scene("l55_04", "L9", "八根大石柱和三角楣，後面是有圓洞的扁圓頂",
      bg("sky"),
      shape("M8 46Q10 14 50 12Q90 14 92 46Z", "roof"), line("M14 36Q50 18 86 36M22 26Q50 12 78 26", 2, "cream"),
      oval(50, 15, 9, 3.4, "cream"), oval(50, 15, 6.4, 2, "brown"),
      rect(4, 42, 92, 46, "brick"), line("M4 43H96", 3, "orange"),
      shape("M8 52L50 28L92 52Z", "cream"), shape("M22 49L50 33L78 49Z", "orange"),
      rect(10, 52, 80, 6, "cream"),
      rect(12, 58, 76, 32, "brown"), rect(44, 64, 12, 26, "yellow"),
      *[p for i in range(8) for p in (rect(n5(12 + i * 10.1), 60, 5.2, 30, "cream"), rect(n5(11 + i * 10.1), 58, 7.2, 3, "cream"))],
      rect(6, 89, 88, 4, "cream"), rect(0, 93, 100, 7, "roof"))
about("l55_04", "萬神殿", "萬神殿", "万神殿", "羅馬萬神廟", "Pantheon Rome", "Pantheon Roma", "Piazza della Rotonda", "Pantheon")

scene("l55_05", "L9", "弧形的寬石階往上，頂上是雙鐘塔教堂和方尖碑",
      bg("yellow"),
      *[p for x in (34, 66) for p in (rect(x - 7, 14, 14, 30, "cream"), dome(x, 11, 5, 14, "roof"), arch(x - 3, 6, 18, 27, "brown"), rect(x - 8.5, 13, 17, 2.6, "brick"))],
      rect(27, 30, 46, 16, "cream"), rect(25, 29, 50, 2.8, "brick"), arch(46, 8, 34, 46, "brown"),
      shape("M47.6 48L48.8 16L50 12L51.2 16L52.4 48Z", "brick"),
      rect(0, 34, 20, 40, "brick"), rect(80, 34, 20, 40, "brick"), *[rect(x, y, 5, 7, "brown") for x in (5, 90) for y in (42, 56)], roof(-6, 35, 28, 5, 4, "brown"), roof(78, 35, 28, 5, 4, "brown"),
      shape("M24 46H76V54Q70 58 76 64Q90 72 96 100H4Q10 72 24 64Q30 58 24 54Z", "cream"),
      line("M26 51H74M27 57H73M24 64H76M18 71H82M13 78H87M10 85H90M7 92H93", 2.2, "orange"),
      # 階梯兩旁的花
      *[p for x, y in ((21, 65), (79, 65), (13, 77), (87, 77)) for p in (oval(x, y, 6, 4, "green"), oval(x - 3, y - 1.4, 1.6, 1.6, "brick"), oval(x + .4, y + .8, 1.6, 1.6, "brick"), oval(x + 3, y - 1.6, 1.6, 1.6, "brick"))],
      rect(0, 96, 100, 4, "roof"))
about("l55_05", "西班牙階梯", "西班牙階梯", "西班牙台階", "西班牙臺階", "西班牙阶梯", "西班牙台阶", "西班牙廣場階梯", "山上天主聖三", "Scalinata di Trinità dei Monti", "Trinità dei Monti",
      "Spanish Steps", "Piazza di Spagna")

scene("l55_06", "L9", "河邊的圓筒形石堡，前面是有雕像的石橋",
      bg("night"),
      # 圓筒形的城堡：上下緣都是弧的
      shape("M12 66V52Q50 60 88 52V66Z", "brick"),
      shape("M20 58V34Q50 26 80 34V58Q50 66 20 58Z", "orange"), shape("M17 36V30Q50 21 83 30V36Q50 45 17 36Z", "yellow"),
      line("M20 40Q50 49 80 40", 2.4, "brown"), line("M21 52Q50 60 79 52", 2, "brick"),
      *[rect(x, y, 3.4, 5.4, "brown") for x, y in ((28, 44.5), (39, 46.5), (57.6, 46.5), (68.6, 44.5))],
      *[line(f"M{x} {y}V{y + 3}", 2.2, "orange") for x, y in ((23, 30.5), (31, 29), (69, 29), (77, 30.5))],
      shape("M37 31V22Q50 19 63 22V31Q50 35 37 31Z", "orange"), shape("M35 23.6V20Q50 16.6 65 20V23.6Q50 27 35 23.6Z", "brick"),
      # 頂上張開翅膀的天使像
      shape("M45.6 20L48 9H52L54.4 20Z", "cream"), oval(50, 6.4, 2.6, 2.8, "cream"), shape("M49 14Q38 13 36 3Q46 5 50 11Q54 5 64 3Q62 13 51 14Z", "cream"),
      # 橋
      rect(0, 78, 100, 22, "sky"),
      rect(0, 68, 100, 18, "cream"), rect(0, 66, 100, 4, "brown"), *[shape(f"M{x} 90V82Q{x} 73 {x + 11} 73Q{x + 22} 73 {x + 22} 82V90Z", "night") for x in (8, 39, 70)],
      rect(0, 87, 100, 13, "sky"), *[rect(x, 82, 9, 8, "cream") for x in (-1, 30, 61, 92)],
      *[p for x in (3.5, 34.5, 65.5, 96.5) for p in (rect(x - 2.6, 62, 5.2, 6, "cream"), shape(f"M{x - 2} 62L{x - 1.2} 54H{x + 1.2}L{x + 2} 62Z", "cream"))],
      line("M12 94H26M44 95H60M74 94H88", 2.6, "cream"))
about("l55_06", "聖天使堡", "聖天使堡", "聖天使城堡", "聖天使橋", "圣天使堡", "圣天使城堡", "Castel Sant'Angelo", "Castel SantAngelo", "Ponte Sant'Angelo")

scene("l55_07", "L9", "草地上的斷柱，三根柱子還頂著一截石樑",
      bg("sky"),
      oval(20, 66, 34, 16, "green"), oval(82, 68, 34, 18, "green"),
      rect(0, 68, 100, 32, "leaf"),
      shape("M42 14H84L82 24H44Z", "cream"), shape("M45 14L49 8L60 10L68 6L80 14Z", "cream"), line("M44 19H83", 2, "orange"),
      *[p for x in (46, 60, 74) for p in (rect(x, 27, 7.6, 46, "cream"), rect(x - 1.6, 23, 10.8, 5, "cream"), line(f"M{n(x + 2.6)} 31V71M{n(x + 5.2)} 31V71", 1.2, "orange"))],
      rect(40, 72, 50, 6, "cream"), rect(37, 78, 56, 8, "roof"),
      shape("M10 78V46L14 42L17 47L20 44V78Z", "cream"), line("M13.5 50V76M16.6 50V76", 1.2, "orange"), rect(7, 77, 16, 6, "cream"),
      shape("M27 80V63L31 60L36 64V80Z", "cream"), line("M30.4 66V78M33.2 66V78", 1.2, "orange"),
      # 倒在地上的一截
      line("M14 93L34 90", 9, "cream"), oval(36, 89.8, 3, 4.8, "orange"), rect(52, 90, 12, 7, "cream"), rect(74, 91, 8, 6, "cream"))
about("l55_07", "古羅馬廣場", "古羅馬廣場", "古罗马广场", "羅馬廣場遺址", "帕拉提諾山", "帕拉丁山", "Foro Romano", "Roman Forum", "Palatine Hill", "Palatino")

# ---------- 布拉格 ----------

scene("l56_02", "L9", "山丘上的長宮殿，中間冒出哥德式尖塔",
      bg("yellow"),
      # 聖維特大教堂：左邊兩根尖塔、右邊綠頂的塔
      rect(24, 28, 8, 26, "roof"), rect(35, 28, 8, 26, "roof"), spike(28, 9, 6, 29, "roof"), spike(39, 9, 6, 29, "roof"),
      rect(40, 40, 24, 14, "roof"), shape("M40 41L45 32H64V41Z", "roof"),
      *[spike(x, 3, 25, 34, "roof") for x in (47, 53, 59)],
      rect(62, 26, 12, 28, "roof"), rect(65, 30, 6, 9, "yellow"),
      dome(68, 13, 16, 27, "green"), rect(66, 9, 4, 8, "green"), spike(68, 4, 2, 10, "green"),
      *[rect(x, 33, 2.4, 9, "yellow") for x in (26.8, 37.8)],
      # 長宮殿
      rect(2, 52, 96, 16, "cream"), roof(-2, 53, 104, 6, 4, "brick"),
      *[rect(x, 57, 3.4, 6, "brown") for x in range(6, 96, 8)],
      shape("M0 74Q14 64 50 66Q86 64 100 74V100H0Z", "green"),
      *[p for x, y in ((12, 78), (28, 82), (44, 78), (60, 82), (76, 78), (91, 82))
        for p in (rect(x - 6, y, 12, 14, "cream"), shape(f"M{x - 8} {y + 1}L{x} {y - 7}L{x + 8} {y + 1}Z", "brick"), rect(x - 1.5, y + 4, 3, 4, "brown"))],
      rect(0, 91, 100, 9, "night"), line("M12 95.5H30M50 96H68M80 95H92", 2, "sky"))
about("l56_02", "布拉格城堡", "布拉格城堡", "布拉格城堡區", "聖維特", "聖維塔大教堂", "布拉格城堡区", "圣维特", "黃金巷", "Pražský hrad", "Katedrála sv. Víta", "Prague Castle", "St. Vitus", "St Vitus",
      "Hradčany", "Golden Lane")

scene("l56_03", "L9", "石牆上兩個疊在一起的圓盤，上藍下金",
      bg("orange"),
      line("M8 14H22M80 22H94M4 34H14M86 44H98M6 62H16M84 70H96M4 86H14", 3, "brick"),
      rect(20, 0, 60, 100, "brown"), rect(16, 58, 68, 4, "yellow"),
      oval(50, 30, 27, 27, "yellow"), oval(50, 30, 23.5, 23.5, "night"), oval(50, 30, 18, 18, "sky"),
      shape("M33.5 37Q50 26 66.5 37Q62 48 50 48Q38 48 33.5 37Z", "orange"), shape("M38.5 44Q50 37 61.5 44Q57 48 50 48Q43 48 38.5 44Z", "night"),
      *[oval(n5(50 + 20.8 * math.sin(math.radians(a))), n5(30 - 20.8 * math.cos(math.radians(a))), 1.4, 1.4, "yellow") for a in range(0, 360, 30)],
      ring(53, 25, 10.5, 10.5, 2.6, "yellow"),
      line("M50 30L64 15M50 30L41 45", 2.8, "cream"), oval(65, 14, 3.4, 3.4, "yellow"), oval(50, 30, 3, 3, "cream"),
      oval(50, 82, 19, 19, "cream"), oval(50, 82, 16, 16, "yellow"),
      *[oval(n5(50 + 10.8 * math.sin(math.radians(a))), n5(82 - 10.8 * math.cos(math.radians(a))), 2.4, 2.4, "brick") for a in range(0, 360, 30)],
      oval(50, 82, 5.5, 5.5, "night"),
      *[p for x in (24, 76) for p in (rect(x - 2.4, 66, 4.8, 34, "cream"), spike(x, 6, 58, 67, "cream"))])
about("l56_03", "布拉格天文鐘", "天文鐘", "天文钟", "Pražský orloj", "Orloj", "Prague Astronomical Clock")


def tyn_tower(cx):
    out = [rect(cx - 9, 40, 18, 40, "brown"), gothic(cx - 5.5, 4.6, 45, 57, "yellow"), gothic(cx + .9, 4.6, 45, 57, "yellow"),
           spike(cx, 15, 6, 40, "roof"), line(f"M{cx} 8V3", 1.6, "yellow")]
    for dx, top, base in ((-8, 23, 41), (8, 23, 41), (-4.6, 17, 31), (4.6, 17, 31)):
        out += [spike(cx + dx, 4, top, base, "roof"), oval(cx + dx, top, 1.1, 1.1, "yellow")]
    out += [rect(cx - 10, 39, 20, 3, "roof"), oval(cx, 3, 1.6, 1.6, "yellow")]
    return out


scene("l56_04", "L9", "兩座插滿小尖塔的黑色尖塔，前面是彩色房子",
      bg("sky"),
      *tyn_tower(28), *tyn_tower(72),
      rect(36, 54, 28, 30, "brown"), shape("M36 55L50 34L64 55Z", "brown"), oval(50, 47, 3, 3, "yellow"), gothic(45, 10, 55, 72, "yellow"),
      *[p for x, w, y, c, r in ((0, 24, 70, "orange", "brick"), (24, 26, 74, "cream", "orange"), (50, 26, 74, "leaf", "brick"), (76, 24, 70, "yellow", "brick"))
        for p in (rect(x, y, w, 26, c), shape(f"M{x} {y + .5}Q{x + w * .2:g} {y - 2} {x + w * .28:g} {y - 6}Q{x + w / 2:g} {y - 13} {x + w * .72:g} {y - 6}Q{x + w * .8:g} {y - 2} {x + w} {y + .5}Z", r),
                  rect(x + 4, y + 5, 5, 7, "night"), rect(x + w - 9, y + 5, 5, 7, "night"), arch(x + w / 2 - 4, 8, y + 14, 97, "brown"))],
      rect(0, 95, 100, 5, "roof"))
about("l56_04", "提恩教堂", "提恩教堂", "泰恩教堂", "蒂恩教堂", "提恩聖母", "泰恩圣母", "Kostel Matky Boží před Týnem", "Týnský chrám", "Church of Our Lady before Týn", "Our Lady before Tyn", "Tyn Church",
      "Týn Church")

scene("l56_05", "L9", "兩棟靠在一起的樓，一棟是縮腰的玻璃塔",
      bg("yellow"),
      rect(0, 42, 13, 52, "brick"), rect(3, 50, 6, 8, "cream"), rect(3, 66, 6, 8, "cream"),
      # 右邊直的圓塔，頂上一顆金屬網球
      rect(86, 34, 14, 60, "orange"),
      line("M58 20Q70 2 84 20M60 10Q72 24 84 9M64 5Q58 18 68 25M77 4Q84 16 74 25M57 15Q70 10 85 15", 2, "roof"),
      shape("M52 26Q70 20 89 26V94H52Z", "cream"),
      *[rect(x, n5(y + d), 7, 8, "night") for y in (32, 46, 60, 74) for x, d in ((56, 1.8), (67, -1.4), (78, 1.8))],
      line("M53 44.6Q62 39.6 70 43.6T88 42.6M53 58.6Q62 53.6 70 57.6T88 56.6M53 72.6Q62 67.6 70 71.6T88 70.6", 1.8, "orange"),
      *[rect(92, y, 5, 8, "brown") for y in (42, 57, 72)],
      # 左邊往內縮腰、往右靠的玻璃塔
      shape("M17 12H50Q50 28 45 42Q45 58 56 78H20Q33 60 31 42Q24 28 17 12Z", "sky"),
      line("M23 12Q30 30 34.6 42Q36 60 28 78M34 12Q37 28 38 42Q40 60 37 78M44 12Q43 28 41.6 42Q43 60 47 78", 1.7, "night"),
      line("M19.6 21H49.4M23.6 31H48M30.6 42H45M31.6 53H46.6M28 65H50", 1.8, "cream"),
      line("M24 80L17 94M33 80L29 94M43 80L43 94M52 80L57 94", 3.4, "roof"), line("M19 79H57", 3.4, "roof"),
      rect(0, 93, 100, 7, "roof"))
about("l56_05", "跳舞的房子", "跳舞的房子", "跳舞房子", "會跳舞的房子", "Tančící dům", "Tancici dum", "Dancing House", "Ginger and Fred")

scene("l56_06", "L9", "河彎裡的一片橘紅屋頂和粉彩圓塔",
      bg("leaf"),
      oval(84, 20, 34, 18, "green"), oval(14, 24, 30, 14, "green"),
      line("M-6 56Q10 90 50 91Q92 90 106 52", 15, "night"), line("M8 78Q18 86 30 88M70 88Q82 85 90 76", 2.4, "sky"),
      # 一片屋頂
      *[p for x, y, w, c in ((58, 44, 20, "brick"), (76, 48, 20, "orange"), (44, 54, 20, "orange"), (62, 58, 20, "brick"), (80, 62, 16, "orange"), (28, 60, 18, "brick"), (46, 68, 20, "brick"), (66, 72, 18, "orange"), (30, 74, 16, "orange"))
        for p in (rect(x - w / 2 + 1.5, y, w - 3, 10, "cream"), roof(x - w / 2, y + 1, w, 9, 4, c), rect(x - 1.5, y + 4, 3, 4, "brown"))],
      # 城堡圓塔
      shape("M6 62Q10 48 34 48L44 62Z", "roof"), rect(14, 26, 18, 30, "yellow"), *[arch(x, 3.6, 40, 50, "brick") for x in (16.4, 21.2, 26)],
      rect(12, 34, 22, 3, "cream"), rect(12, 24, 22, 3.4, "cream"), *[arch(x, 3.6, 28, 34, "brown") for x in (16.4, 21.2, 26)],
      rect(17, 17, 12, 8, "brick"), dome(23, 14, 10, 18, "green"), rect(21, 5, 4, 6, "green"), line("M23 5V1", 1.8, "yellow"))
about("l56_06", "庫倫洛夫", "庫倫洛夫", "CK 小鎮", "CK小鎮", "克魯姆洛夫", "库伦洛夫", "克鲁姆洛夫", "Český Krumlov", "Cesky Krumlov")

# ---------- 暹粒 ----------


def bayon(cx, w, top, bottom, ink, shade):
    """巴戎寺的石塔：一節一節往上收的圓胖塔，只有輪廓和石縫，不畫臉"""
    h = bottom - top
    r = w / 2

    def p(k, t): return f"{n(cx + r * k)} {n(top + h * t)}"
    right = ((1, 1), (1, .62), (1.12, .52), (1, .4), (.8, .34), (.86, .27), (.7, .2), (.5, .17), (.52, .11), (.26, .08), (0, 0))
    d = "M" + p(*right[0]) + "".join("L" + p(*q) for q in right[1:]) + "".join("L" + p(-a, b) for a, b in right[-2::-1]) + "Z"
    seams = "".join(f"M{p(-k, t)}L{p(k, t)}" for k, t in ((.35, .18), (.62, .33), (.8, .46), (.8, .6)))
    return [shape(d, ink), line(seams, 2 if w > 16 else 1.7, shade)]


scene("l57_02", "L9", "很多座石塔擠在一起的古廟",
      bg("sky"),
      oval(4, 60, 18, 24, "green"), oval(96, 58, 18, 26, "green"), oval(26, 58, 20, 18, "green"), oval(74, 58, 20, 18, "green"),
      *bayon(30, 18, 24, 76, "brown", "roof"), *bayon(70, 18, 24, 76, "brown", "roof"),
      *bayon(50, 27, 5, 76, "roof", "brown"),
      *bayon(13, 17, 42, 80, "roof", "brown"), *bayon(87, 17, 42, 80, "roof", "brown"),
      *bayon(32, 15, 48, 80, "cream", "roof"), *bayon(68, 15, 48, 80, "cream", "roof"),
      rect(3, 76, 94, 8, "brown"), *[rect(x, 78, 4, 6, "yellow") for x in (10, 20, 30, 66, 76, 86)], rect(0, 84, 100, 7, "roof"),
      gothic(42, 16, 60, 91, "brown"), gothic(46, 8, 67, 91, "yellow"),
      rect(0, 90, 100, 10, "leaf"))
about("l57_02", "巴戎寺", "巴戎寺", "巴揚寺", "大吳哥城", "高棉的微笑", "Bayon", "Angkor Thom", "ប្រាសាទបាយ័ន")

scene("l57_03", "L9", "巨大的樹根從上面包住石造廟門",
      bg("leaf"),
      oval(18, 6, 34, 18, "green"), oval(90, 6, 30, 18, "green"),
      rect(4, 50, 92, 42, "roof"), rect(0, 45, 100, 7, "roof"), shape("M8 46L20 33H84L94 46Z", "roof"),
      line("M4 62H34M4 74H34M4 84H34M62 62H96M62 74H96M62 84H96M12 52V62M48 38V45M20 62V74M12 74V84M82 52V62M76 62V74M88 74V84", 1.8, "brown"),
      # 廟門
      shape("M32 58L47 44L62 58Z", "orange"), rect(34, 56, 26, 36, "orange"), rect(39, 62, 16, 30, "brown"), rect(43, 66, 8, 26, "night"),
      # 樹幹站在屋頂上，樹根往兩邊爬再垂到地上
      line("M58 28Q40 26 22 36Q8 42 8 58Q10 76 3 93", 6, "yellow"), line("M58 32Q40 34 30 42Q22 50 24 66Q24 80 17 93", 7, "yellow"),
      line("M60 34Q50 38 40 43Q30 52 31 68Q32 82 28 93", 4, "yellow"),
      line("M66 32Q64 46 66 60Q64 78 67 93", 7.5, "yellow"), line("M72 32Q78 44 77 60Q80 78 80 93", 5, "yellow"), line("M72 28Q90 34 90 52Q90 74 97 93", 7, "yellow"),
      line("M24 64Q16 70 11 82M66 64Q72 70 73 84M78 62Q86 68 89 80", 3, "yellow"),
      shape("M56 0H76Q74 16 80 26Q88 32 92 38Q80 36 74 40L68 46L62 40Q52 34 38 36Q54 28 56 0Z", "yellow"),
      line("M62 2Q62 20 56 30M69 2Q68 22 74 32M65 12V38", 2, "orange"),
      line("M24 52Q23 66 21 80M66 48V72M90 52Q90 66 92 78", 1.8, "orange"),
      rect(0, 91, 100, 9, "brown"))
about("l57_03", "塔普倫寺", "塔普倫寺", "塔普隆寺", "塔布蘿寺", "塔普伦寺", "塔布隆寺", "Ta Prohm", "Tomb Raider Temple", "ប្រាសាទតាព្រហ្ម")


def srei(cx, w, top, base):
    """女王宮的小塔：四層往上縮，每層屋角和中間立著小石尖，塔頂是寶瓶"""
    out = []
    h = (base - top - 5) / 4
    for i in range(3, -1, -1):  # 從上往下疊，下層的小石尖才會蓋在上層前面
        ww = w * (1 - i * .2)
        y = base - (i + 1) * h
        out += [rect(n5(cx - ww / 2 + 1.5), n5(y), n5(ww - 3), n5(h + .6), "brick"), rect(n5(cx - ww / 2), n5(y + h * .62), n5(ww), n5(h * .4), "orange"),
                *[spike(cx + k * (ww / 2 - 1.6), 3.4, y + h * .05, y + h * .66, "orange") for k in (-1, 0, 1)]]
    return [oval(cx, top + 3.4, n5(w * .13), 3.6, "orange"), line(f"M{n(cx)} {n(top + 2)}V{n(top - 2)}", 2, "orange")] + out


scene("l57_04", "L9", "粉紅砂岩的三座小塔，門楣刻滿花紋",
      bg("sky"),
      oval(6, 58, 20, 28, "green"), oval(94, 58, 20, 28, "green"),
      *srei(22, 24, 24, 62), *srei(78, 24, 24, 62), *srei(50, 31, 6, 58),
      *[p for x, w, y in ((22, 22, 60), (78, 22, 60), (50, 29, 56))
        for p in (rect(x - w / 2, y, w, 84 - y, "brick"), rect(x - w * .19, y + 11, w * .38, 84 - y - 11, "brown"),
                  line(f"M{n(x - w * .34)} {y + 13}V82M{n(x + w * .34)} {y + 13}V82", 2, "orange"),
                  shape(f"M{n(x - w * .46)} {y + 10}Q{n(x - w * .54)} {y + 1} {n(x - w * .26)} {y + 1}Q{n(x - w * .2)} {y - 7} {x} {y - 12}Q{n(x + w * .2)} {y - 7} {n(x + w * .26)} {y + 1}Q{n(x + w * .54)} {y + 1} {n(x + w * .46)} {y + 10}Z", "yellow"),
                  shape(f"M{n(x - w * .3)} {y + 7}Q{n(x - w * .12)} {y - 1} {x} {y - 6}Q{n(x + w * .12)} {y - 1} {n(x + w * .3)} {y + 7}Z", "orange"),
                  line(f"M{x} {y - 2}V{y + 5}M{n(x - w * .15)} {y + 3}V{y + 5}M{n(x + w * .15)} {y + 3}V{y + 5}", 1.6, "brick"))],
      rect(4, 83, 92, 8, "orange"), line("M4 87H96", 1.6, "brick"), rect(42, 83, 16, 10, "yellow"), line("M42 87H58", 1.6, "orange"), rect(0, 91, 100, 9, "brown"))
about("l57_04", "女王宮", "女王宮", "女王宫", "班蒂斯蕾", "班蒂絲蕾", "Banteay Srei", "Banteay Srey", "Citadel of Women", "ប្រាសាទបន្ទាយស្រី")


def stilt_house(x, y, w, wall, top, base):
    """高腳屋：x 是左邊、y 是地板高度"""
    legs = "".join(f"M{n(x + 2 + i * (w - 4) / 3)} {y}V{base}" for i in range(4))
    return [line(legs, 2.4, "brown"), line(f"M{n(x + 2)} {y + 5}L{n(x + w - 2)} {base - 4}", 1.6, "brown"),
            rect(x, y - 17, w, 17, wall), shape(f"M{x - 3} {y - 16}L{n(x + w / 2)} {y - 30}L{x + w + 3} {y - 16}Z", top),
            rect(x + 3, y - 12, 6, 12, "brown"), rect(x + w - 9, y - 12, 6, 6, "yellow"), rect(x - 3, y - 1, w + 6, 3, "brown")]


scene("l57_05", "L9", "湖上一排高腳木屋和一艘小船",
      bg("orange"),
      oval(18, 13, 8, 8, "yellow"),
      rect(0, 60, 100, 6, "green"),
      rect(0, 64, 100, 36, "sky"),
      *stilt_house(4, 48, 25, "leaf", "brick", 75), *stilt_house(37, 44, 26, "cream", "roof", 75), *stilt_house(71, 48, 25, "yellow", "brick", 75),
      line("M29 48H37M63 48H71", 2.6, "brown"),
      line("M5 80H18M80 79H95M76 95H92M4 95H16", 2.4, "cream"),
      shape("M18 83Q50 91 84 81Q80 96 62 96H38Q24 96 18 83Z", "brick"), line("M18 83Q50 91 84 81", 2.6, "brown"),
      oval(40, 84.6, 6, 4.4, "yellow"), oval(49, 85.4, 5, 4, "green"), oval(58, 84.6, 5, 4.2, "orange"))
about("l57_05", "洞里薩湖水上村落", "洞里薩湖", "洞里萨湖", "空邦魯", "空邦普魯", "崩必列水上", "Tonle Sap", "Tonlé Sap", "Kampong Phluk", "Kompong Phluk", "Chong Kneas", "Kampong Khleang", "បឹងទន្លេសាប")


# ---------- 預覽 ----------

CITIES = {"52": "杜拜（含阿布達比）", "53": "巴黎（含諾曼第）", "54": "倫敦", "55": "羅馬", "56": "布拉格", "57": "暹粒"}


def svg(pieces):
    from build import svg_piece
    return '<svg viewBox="0 0 100 100">' + "".join(svg_piece(*p) for p in pieces) + "</svg>"


def page(dark):
    body = ""
    for no, city in CITIES.items():
        keys = [k for k in SCENES if k.startswith(f"l{no}_")]
        body += f"<h2>{no} {city}　{len(keys)} 張</h2><div class='grid'>"
        for k in keys:
            art = svg(SCENES[k])
            body += (f'<div class="cell"><div class="card"><div class="art">{art}</div><b>{NAMES[k]}</b><i>{k}</i></div>'
                     f'<div class="side"><div class="t64">{art}</div><div class="t44">{art}</div></div><p>{LABELS[k]}</p></div>')
        body += "</div>"
    paper, card, ink, sub = ("#000", "#1C1C1E", "#F2F2F2", "#A0A0A6") if dark else ("#F7F4EE", "#fff", "#1D1D1F", "#66666D")
    return f"""<!doctype html><meta charset="utf-8"><style>
body{{margin:0;padding:20px;background:{paper};color:{ink};font-family:"Microsoft JhengHei",sans-serif;width:1160px}}
h2{{font-size:16px;line-height:22px;margin:20px 0 10px}}h2:first-child{{margin-top:0}}
.grid{{display:grid;grid-template-columns:repeat(6,1fr);gap:18px 12px}}
.cell{{display:grid;grid-template-columns:112px 64px;gap:6px;align-content:start}}
.card{{width:104px;padding:4px;border-radius:14px;background:{card}}}
.art{{width:104px;height:104px;border-radius:10px;overflow:hidden}}
svg{{display:block;width:100%;height:100%}}
b{{display:block;font-size:13px;line-height:17px;padding:5px 6px 0}}
i{{display:block;font-size:11px;padding:0 6px 4px;color:{sub};font-style:normal}}
.t64{{width:64px;height:64px;border-radius:10px;overflow:hidden}}
.t44{{width:44px;height:44px;border-radius:8px;overflow:hidden;margin-top:8px}}
p{{grid-column:1/3;margin:0;font-size:10px;line-height:14px;color:{sub}}}
</style>{body}"""


def shoot(html, png, w, h, scale=2):
    import tempfile
    from build import CHROME
    box_root = HERE.parents[3] / ".claude/tmp/l9"  # C 槽空間少，暫存放專案這邊
    box_root.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=box_root, ignore_cleanup_errors=True) as box:
        tmp = Path(box) / "l9.html"
        tmp.write_text(html, "utf8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--user-data-dir={Path(box) / 'chrome'}",
                        f"--force-device-scale-factor={scale}", f"--window-size={w},{h}", f"--screenshot={png}", tmp.as_uri()],
                       check=True, capture_output=True)


def check():
    from scenes import SCENES as seoul
    assert not set(SCENES) & set(seoul), "代號跟首爾的撞名"
    assert set(SCENES) == set(NAMES) == set(WORDS), "有圖沒寫名稱或比對字"
    assert all(v in SCENES for v in ALIAS.values()), "共用指到不存在的圖"
    assert all(ink in INK for v in SCENES.values() for _, _, ink in v), "用了色票以外的顏色"
    for k, v in SCENES.items():
        for kind, a, _ in v:
            assert kind not in ("shape", "line") or re.fullmatch(r"[MLHVQTCZ\d\s.\-]+", a[0]), (k, a[0])
    words = [w.lower() for v in WORDS.values() for w in v]
    assert len(words) == len(set(words)), "同一個比對字給了兩張圖"


if __name__ == "__main__":
    check()
    shoot(page(False), HERE / "預覽-l9-淺色.png", 1200, 1450)
    shoot(page(True), HERE / "預覽-l9-深色.png", 1200, 1450)
    print(len(SCENES), "張")
