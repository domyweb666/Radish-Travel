# L11 批：桃園・新竹・苗栗、台中、南投、嘉義、台南、高雄、屏東的真的地標的場景圖座標。格式、顏色、函式都沿用上一層的 scenes.py（那份不改）。
# 跑法：python scenes_l11.py，重出 預覽-l11-淺色.png、預覽-l11-深色.png。還沒進 app。
# 路徑只用大寫 M L H V Q T C Z，之後可以直接交給 build.py 轉 Swift。
import math
import re
import subprocess
import sys
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from scenes import INK, bg, line, oval, rect, ring, shape  # noqa: E402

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


def arch(x, w, top, bottom, ink):
    """圓拱的門窗，x 是左邊"""
    r = w / 2
    return shape(f"M{n(x)} {n(bottom)}V{n(top + r)}Q{n(x)} {n(top)} {n(x + r)} {n(top)}Q{n(x + w)} {n(top)} {n(x + w)} {n(top + r)}V{n(bottom)}Z", ink)


def dome(cx, w, top, bottom, ink):
    """半圓偏高的圓頂"""
    r = w / 2
    h = bottom - top
    return shape(f"M{n(cx - r)} {n(bottom)}C{n(cx - r)} {n(bottom - h * .62)} {n(cx - r * .55)} {n(top)} {n(cx)} {n(top)}"
                 f"C{n(cx + r * .55)} {n(top)} {n(cx + r)} {n(bottom - h * .62)} {n(cx + r)} {n(bottom)}Z", ink)


def eaves(cx, w, top, bottom, ridge, ink, lift=5):
    """兩邊翹起來的中式屋頂，ridge 是屋脊寬"""
    a, r = w / 2, ridge / 2
    return shape(f"M{n(cx - r)} {n(top)}H{n(cx + r)}Q{n(cx + r + (a - r) * .35)} {n(bottom - lift * .9)} {n(cx + a)} {n(bottom - lift)}"
                 f"L{n(cx + a * .9)} {n(bottom)}H{n(cx - a * .9)}L{n(cx - a)} {n(bottom - lift)}"
                 f"Q{n(cx - r - (a - r) * .35)} {n(bottom - lift * .9)} {n(cx - r)} {n(top)}Z", ink)


# ---------- 桃園・新竹・苗栗 ----------

def broken_pier(cx, w, top, left, right):
    """斷橋的一根橋墩：下面直，上面往兩邊伸出半截拱，left/right 是伸出去多遠"""
    h, a, b = w / 2, cx - left, cx + right
    return [
        shape(f"M{n(cx - h)} 94V{n(top + 38)}Q{n(cx - h)} {n(top + 14)} {n(a)} {n(top + 8)}L{n(a + 3)} {n(top + 4)}L{n(a + 1)} {n(top)}"
              f"H{n(b - 2)}L{n(b - 4)} {n(top + 4)}L{n(b)} {n(top + 8)}Q{n(cx + h)} {n(top + 14)} {n(cx + h)} {n(top + 38)}V94Z", "brick"),
        line(f"M{n(a + 8)} {n(top + 5)}H{n(cx)}M{n(cx + 5)} {n(top + 5)}H{n(b - 8)}M{n(cx - h + 3)} {n(top + 18)}H{n(cx + 1)}M{n(cx)} {n(top + 27)}H{n(cx + h - 3)}M{n(cx - h + 3)} {n(top + 36)}H{n(cx + 1)}", 2, "orange"),
        rect(cx - h - 2, 74, w + 4, 20, "cream"), line(f"M{n(cx - h + 1)} 81H{n(cx + h - 1)}M{n(cx - h + 1)} 87H{n(cx + h - 1)}", 2, "roof"),
        oval(cx - left * .4, top - 1, 8, 4, "green"), oval(cx + right * .5, top, 6, 3.4, "green")]


about("l63_01", "龍騰斷橋", "龍騰斷橋", "龙腾断桥", "魚藤坪斷橋", "Longteng Bridge", "Long Teng Bridge", "Yutengping Bridge")
scene("l63_01", "L11", "山谷裡兩根斷掉的紅磚橋墩，頂上長著草",
      bg("sky"),
      oval(22, 84, 50, 26, "green"), oval(84, 82, 44, 30, "green"), rect(0, 86, 100, 14, "leaf"),
      *broken_pier(24, 17, 16, 28, 23), *broken_pier(76, 17, 16, 21, 28),
      rect(0, 92, 100, 8, "leaf"), oval(50, 93, 11, 5, "green"))

about("l63_02", "大溪老街", "大溪老街", "大溪和平老街", "大溪和平路", "Daxi Old Street", "Daxi Old Town")
scene("l63_02", "L11", "有巴洛克雕花山牆和三個拱門的老街屋",
      bg("yellow"),
      rect(-2, 46, 14, 54, "brick"), rect(88, 46, 14, 54, "brick"),
      shape("M10 40H16V34H28Q31 20 40 19Q42 9 50 9Q58 9 60 19Q69 20 72 34H84V40H90V92H10Z", "cream"),
      shape("M32 36Q35 25 43 24Q45 15 50 15Q55 15 57 24Q65 25 68 36Z", "roof"),
      oval(50, 27, 6, 6, "cream"), oval(50, 27, 3, 3, "brick"),
      *[p for x in (13, 87) for p in (rect(x - 2.5, 30, 5, 10, "roof"), oval(x, 28, 4, 4, "roof"))],
      line("M50 9V5", 3, "roof"),
      rect(8, 39, 84, 5, "roof"), rect(26, 47, 48, 8, "brick"), rect(8, 58, 84, 3.5, "roof"),
      line("M14 51H20M80 51H86", 4, "roof"),
      arch(15, 19, 65, 92, "brown"), arch(40.5, 19, 65, 92, "brown"), arch(66, 19, 65, 92, "brown"),
      line("M24.5 66V72M50 66V72M75.5 66V72", 1.6, "cream"),
      *[p for x in (24.5, 50, 75.5) for p in (oval(x, 76, 4.6, 4.4, "orange"), rect(x - 2.2, 71, 4.4, 1.8, "yellow"), rect(x - 2.2, 79.4, 4.4, 1.8, "yellow"))],
      rect(0, 92, 100, 8, "roof"))

about("l63_03", "新竹東門城", "東門城", "东门城", "迎曦門", "新竹東門", "新竹護城河", "Hsinchu East Gate", "Yingxi Gate", "East Gate Hsinchu")
scene("l63_03", "L11", "圓環中間的石頭城門和兩層翹簷城樓，夜裡車燈繞著跑",
      bg("night"),
      rect(0, 34, 12, 46, "roof"), rect(86, 28, 14, 52, "roof"),
      rect(4, 42, 4, 5, "yellow"), rect(90, 36, 4, 5, "yellow"), rect(90, 48, 4, 5, "yellow"),
      rect(36, 22, 28, 12, "orange"), eaves(50, 50, 9, 24, 26, "brick", 5),
      rect(22, 40, 56, 14, "yellow"),
      *[rect(x, 40, 4, 14, "brick") for x in (24, 35, 48, 61, 72)],
      eaves(50, 76, 28, 43, 42, "brick", 6),
      shape("M18 53H82L86 82H14Z", "cream"), rect(16, 52, 68, 4, "orange"),
      arch(40, 20, 60, 82, "brown"),
      line("M21 64H33M67 64H79M19 73H33M67 73H81", 2, "orange"),
      oval(50, 92, 62, 14, "roof"),
      line("M-4 88Q50 104 104 88", 3.5, "yellow"), line("M-4 81Q50 95 104 81", 3, "orange"))

# ---------- 台中（含彰化） ----------

def turbine(x, y, r, base, turn, ink="cream"):
    blades = "".join(f"M{n(x)} {n(y)}L{n(x + r * math.cos(math.radians(turn + d)))} {n(y + r * math.sin(math.radians(turn + d)))}" for d in (0, 120, 240))
    return [line(f"M{n(x)} {n(y)}V{n(base)}", max(2, r / 7), ink), line(blades, max(2, r / 6), ink)]


about("l64_01", "高美濕地", "高美濕地", "高美湿地", "Gaomei Wetland", "Gaomei Wetlands", "ガオメイ湿地", "가오메이")
scene("l64_01", "L11", "夕陽下的濕地、白色大風車和一條木棧道",
      bg("orange"),
      oval(34, 50, 14, 14, "yellow"), rect(0, 52, 100, 48, "yellow"),
      line("M30 58H42M26 64H44M32 70H40", 3, "cream"),
      rect(0, 50, 100, 4, "brown"),
      *turbine(80, 18, 16, 51, -80), *turbine(56, 30, 11, 51, -60), *turbine(12, 33, 9, 51, -100),
      shape("M0 80Q20 74 44 82Q30 92 0 92Z", "green"), oval(12, 66, 13, 3, "green"), oval(94, 60, 14, 3, "green"),
      shape("M61 54H65L88 100H48Z", "brown"),
      line("M60 61H66M58 68H70M56 76H74M53.5 85H78M51 95H83", 2, "orange"))

def bottle(x, k):
    """台中歌劇院外牆的曲線玻璃，k 是寬度倍數"""
    def p(dx, y): return f"{n(x + dx * k)} {n(y)}"
    return (f"M{p(-7, 24)}C{p(-7, 32)} {p(-14, 34)} {p(-13, 43)}C{p(-12, 52)} {p(-5, 52)} {p(-5, 60)}C{p(-5, 68)} {p(-12, 70)} {p(-13, 80)}H{n(x + 13 * k)}"
            f"C{p(12, 70)} {p(5, 68)} {p(5, 60)}C{p(5, 52)} {p(12, 52)} {p(13, 43)}C{p(14, 34)} {p(7, 32)} {p(7, 24)}Z")


about("l64_02", "臺中國家歌劇院", "臺中國家歌劇院", "台中國家歌劇院", "台中国家歌剧院", "台中歌劇院", "臺中歌劇院", "National Taichung Theater", "National Taichung Theatre", "Taichung Opera House", "台中国家歌劇院")
scene("l64_02", "L11", "方方的外牆上嵌著曲線瓶子形狀的玻璃",
      bg("sky"),
      rect(0, 40, 9, 44, "roof"), rect(90, 30, 10, 54, "roof"),
      rect(5, 20, 90, 64, "cream"),
      *[p for x, k in ((22, 1), (50, 1.05), (78, 1)) for p in (
          shape(bottle(x, k), "night"),
          line(f"M{n(x - 9 * k)} 39H{n(x + 9 * k)}M{n(x - 8 * k)} 46H{n(x + 8 * k)}M{n(x - 7 * k)} 74H{n(x + 7 * k)}", 2, "sky"))],
      rect(5, 80, 90, 4, "orange"),
      rect(0, 84, 100, 16, "green"), oval(50, 93, 34, 5, "sky"),
      line("M34 92Q36 82 40 92M47 92Q50 78 53 92M60 92Q64 82 66 92", 2.4, "cream"))

about("l64_03", "臺中車站舊站", "台中車站", "臺中車站", "台中车站", "台中火車站", "臺中驛鐵道文化園區", "台中驛", "Taichung Station", "Taichung Railway Station", "台中駅")
scene("l64_03", "L11", "紅磚白飾帶的老車站，中間有山牆和小尖塔",
      bg("sky"),
      rect(43, 13, 14, 16, "brick"), rect(43, 18, 14, 3, "cream"), rect(47, 22, 6, 7, "brown"),
      shape("M40 14Q46 11 50 2Q54 11 60 14Z", "roof"),
      shape("M2 48L16 27H84L98 48Z", "roof"),
      rect(5, 47, 90, 37, "brick"), rect(5, 51, 90, 3, "cream"),
      shape("M28 46L34 33H40Q43 24 50 24Q57 24 60 33H66L72 46V84H28Z", "brick"),
      line("M28 46L34 33H40Q43 24 50 24Q57 24 60 33H66L72 46", 3, "cream"),
      arch(40, 20, 34, 54, "cream"), arch(42.5, 15, 37, 54, "night"), line("M50 38V54M43 47H57", 1.8, "cream"),
      *[p for x in (9, 18, 75, 84) for p in (rect(x - .8, 56, 8.6, 13, "cream"), rect(x + .6, 58, 5.8, 11, "night"))],
      shape("M22 62H78L83 69H17Z", "roof"), rect(24, 69, 52, 15, "brown"),
      *[rect(x, 69, 3.5, 15, "cream") for x in (23, 36, 48.2, 60.5, 73.5)],
      rect(5, 72, 18, 3, "cream"), rect(77, 72, 18, 3, "cream"),
      rect(0, 84, 100, 16, "leaf"), shape("M38 84H62L74 100H26Z", "cream"))

def fan_shed():
    out = [shape("M-2 22Q50 38 102 22V58Q50 50 -2 58Z", "cream")]
    xs = [0, 15, 29, 43, 57, 71, 85, 100]
    noses = ["orange", None, "sky", "brick", None, "orange", "sky"]
    for i, c in enumerate(noses):
        a, b = xs[i] + 1.6, xs[i + 1] - 1.6
        def top(x): return 29 + 7 * (1 - ((x - 50) / 50) ** 2)
        def low(x): return 58 - 4 * (1 - ((x - 50) / 50) ** 2)
        out.append(shape(f"M{n(a)} {n(low(a))}V{n(top(a))}L{n(b)} {n(top(b))}V{n(low(b))}Z", "brown"))
        if c:
            m = (a + b) / 2
            out += [rect(m - 4, low(m) - 13, 8, 13, c), rect(m - 2.8, low(m) - 11, 5.6, 4, "night"), oval(m, low(m) - 3.5, 1.4, 1.4, "yellow")]
    out += [rect(x - 1.8, 15 + 7 * (1 - ((x - 50) / 50) ** 2), 3.6, 12, "roof") for x in (7, 22, 36, 50, 64, 78, 93)]
    out.append(line("M-2 23Q50 39 102 23", 3.5, "roof"))
    return out


about("l64_04", "彰化扇形車庫", "扇形車庫", "扇形车库", "彰化機務段", "Changhua Roundhouse", "Fan-Shaped Train Garage", "彰化扇形庫", "扇形機関庫")
scene("l64_04", "L11", "一格一格圍成扇形的火車庫，鐵軌都接到中間的轉盤",
      bg("sky"),
      rect(0, 52, 100, 48, "orange"),
      *fan_shed(),
      line("M6 57L50 84M21 56L50 84M36 55L50 84M50 54V84M64 55L50 84M79 56L50 84M94 57L50 84", 2.6, "brown"),
      oval(50, 84, 35, 15, "roof"), oval(50, 84, 29, 11.5, "leaf"),
      shape("M43 72H57L62 97H38Z", "brown"), line("M46.5 73L43 96M53.5 73L57 96", 2.4, "cream"),
      line("M45 78H55M44 84H56M43 90H57", 1.8, "cream"))

def leaf_wall(s):
    """路思義教堂的一片牆：從地面往上收的弧面，貼菱形磚。s 是 -1 左、1 右"""
    def at(u, t):  # u 由裡到外 0..1，t 由下到上 0..1
        inner, outer = 7.5 - 5.7 * t, 40 * (1 - t) ** 1.25 + 5
        return f"{n(50 + s * (inner + (outer - inner) * u))} {n(90 - 83 * t)}"
    steps = [i / 14 for i in range(15)]
    face = "M" + "L".join([at(0, t) for t in steps] + [at(1, t) for t in reversed(steps)]) + "Z"
    grid = ""
    for k in range(-4, 9):  # 兩個方向的斜線，在牆面自己的格子裡走，不碰到邊
        for way in (1, -1):
            pts = [(.06 + .86 * i / 12, (k + way * i / 3) / 7) for i in range(13)]
            pts = [at(u, t) for u, t in pts if .02 <= t <= .93]
            if len(pts) > 1:
                grid += "M" + "L".join(pts)
    return [shape(face, "yellow" if s > 0 else "orange"), line(grid, 1.6, "brick" if s < 0 else "orange")]


about("l64_06", "東海大學路思義教堂", "路思義教堂", "路思义教堂", "路思義", "東海大學教堂", "東海教堂", "Luce Memorial Chapel", "Luce Chapel", "루체 채플")
scene("l64_06", "L11", "像帳篷一樣往上收的教堂，兩片弧形牆貼滿黃色菱形磚",
      bg("sky"),
      oval(4, 72, 16, 20, "green"), oval(97, 70, 15, 22, "green"),
      rect(0, 84, 100, 16, "leaf"),
      shape("M41 90L47 8H53L59 90Z", "night"), line("M50 14V72M46.5 34H53.5M45 53H55M44 72H56", 1.4, "cream"),
      rect(44, 75, 12, 15, "brown"), line("M50 75V90", 1.4, "yellow"),
      *leaf_wall(-1), *leaf_wall(1),
      shape("M42 90H58L72 102H28Z", "cream"))

# ---------- 南投（日月潭・清境・溪頭） ----------

def sheep(x, y, s):
    """背對或側面的羊，臉只有一塊深色，不畫五官"""
    return [line(f"M{n(x - 5 * s)} {n(y + 4 * s)}V{n(y + 11 * s)}M{n(x + 4 * s)} {n(y + 4 * s)}V{n(y + 11 * s)}", 2.4 * s, "brown"),
            oval(x, y, 10 * s, 7 * s, "cream"), oval(x - 6 * s, y - 4 * s, 5 * s, 4.5 * s, "cream"), oval(x + 2 * s, y - 5 * s, 6 * s, 4.5 * s, "cream"),
            oval(x + 11 * s, y - 3 * s, 3.8 * s, 4.8 * s, "brown")]


about("l65_02", "清境農場", "清境農場", "清境农场", "清境", "觀山牧區", "Cingjing", "Qingjing Farm", "칭징")
scene("l65_02", "L11", "高山草原上的大風車和幾隻綿羊",
      bg("sky"),
      shape("M-2 56L16 34L30 46L52 24L74 44L88 32L102 46V70H-2Z", "purple"),
      shape("M-2 62Q26 44 56 56Q82 48 102 56V100H-2Z", "green"), shape("M-2 76Q40 58 102 78V100H-2Z", "leaf"),
      shape("M66 38H80L85 74H61Z", "cream"), shape("M64 39Q66 27 73 27Q80 27 82 39Z", "brick"), arch(69, 8, 60, 74, "brown"),
      line("M73 37L56 20M73 37L90 20M73 37L56 54M73 37L90 54", 2.4, "brown"),
      shape("M69 29L56 16L52 20L65 33Z", "yellow"), shape("M81 33L94 20L90 16L77 29Z", "yellow"),
      shape("M65 41L52 54L56 58L69 45Z", "yellow"), shape("M77 45L90 58L94 54L81 41Z", "yellow"),
      oval(73, 37, 3.4, 3.4, "brown"),
      *sheep(22, 71, 1.25), *sheep(48, 83, 1), *sheep(82, 84, .8))

about("l65_03", "溪頭大學池", "溪頭", "溪头", "大學池", "溪頭自然教育園區", "Xitou", "Sitou", "Xitou Nature Education Area", "渓頭")
scene("l65_03", "L11", "森林池塘上一座拱得高高的竹橋",
      bg("leaf"),
      *[p for x, w, t in ((8, 12, 2), (28, 11, 10), (72, 11, 8), (92, 13, 0), (50, 10, 14)) for p in (
          shape(f"M{x} {t}L{x + w} {t + 34}H{x + w * .5}L{x + w * 1.2} 58H{n(x - w * 1.2)}L{n(x - w * .5)} {t + 34}H{x - w}Z", "green"),)],
      rect(0, 56, 100, 44, "night"),
      shape("M0 54Q14 50 22 60Q12 68 0 68Z", "green"), shape("M100 54Q86 50 78 60Q88 68 100 68Z", "green"),
      line("M8 67Q50 108 92 67", 6, "purple"),
      line("M7 63Q50 13 93 63", 8, "orange"), line("M7 63Q50 13 93 63", 2, "brown"),
      line("M7 50Q50 0 93 50", 3.4, "yellow"),
      line("M7 63V50M20 50V37M35 41V28M50 38V25M65 41V28M80 50V37M93 63V50", 3.2, "yellow"),
      line("M14 78H34M62 82H88M40 90H60M42 70H58", 2.8, "night"), line("M20 90H34M66 91H82M44 74H56", 2.4, "sky"))

about("l65_04", "合歡山", "合歡山", "合欢山", "武嶺", "石門山步道", "合歡尖山", "合歡主峰", "Hehuanshan", "Hehuan Mountain", "Mount Hehuan", "Wuling Pass")
scene("l65_04", "L11", "雲海上的尖尖草坡山頭，公路彎上去，前面開著杜鵑",
      bg("sky"),
      shape("M-2 46L14 34L28 42L44 30L60 44H-2Z", "purple"), shape("M60 48L82 30L102 42V56H60Z", "purple"),
      oval(12, 50, 18, 6, "cream"), oval(34, 52, 16, 5, "cream"),
      shape("M-2 74Q20 60 32 46Q42 30 52 16Q60 28 72 42Q86 58 102 66V100H-2Z", "leaf"),
      shape("M52 16Q60 28 72 42Q86 58 102 66V100H60Q70 70 58 48Q54 34 52 16Z", "green"),
      line("M40 60Q46 52 62 55Q74 57 90 52", 5, "roof"),
      line("M26 100Q34 88 58 86Q84 84 76 74Q70 67 52 68Q36 68 40 60", 6, "roof"),
      line("M26 100Q34 88 58 86Q84 84 76 74Q70 67 52 68Q36 68 40 60Q46 52 62 55Q74 57 90 52", 1.5, "yellow"),
      oval(94, 53, 13, 6, "cream"), oval(84, 57, 8, 3.6, "cream"),
      *[oval(x, y, r, r * .8, "green") for x, y, r in ((8, 92, 15), (88, 95, 15))],
      *[oval(x, y, 4, 3.6, "pink") for x, y in ((2, 86), (11, 83), (18, 91), (7, 94), (80, 91), (89, 87), (97, 92), (89, 97))])

# ---------- 嘉義（含阿里山） ----------

about("l66_01", "阿里山小火車", "阿里山小火車", "阿里山小火车", "阿里山森林鐵路", "阿里山林鐵", "祝山線", "沼平車站", "奮起湖", "阿里山車站", "Alishan Forest Railway", "Alishan Railway", "阿里山森林鉄路")
scene("l66_01", "L11", "開出森林的紅色小火車，兩旁開著櫻花",
      bg("green"),
      *[rect(x, 0, w, 74, "brown") for x, w in ((6, 6), (22, 4), (76, 4), (89, 7))],
      shape("M0 74H100V100H0Z", "leaf"),
      shape("M38 78H62L82 100H18Z", "roof"), line("M42 80L30 99M58 80L70 99", 3, "cream"), line("M36 86H64M31 94H69", 3, "brown"),
      shape("M27 30Q28 18 50 18Q72 18 73 30V76H27Z", "brick"),
      shape("M27 51L50 63L73 51V59L50 71L27 59Z", "cream"), shape("M31 24Q50 16 69 24", "roof"),
      rect(31, 30, 16, 17, "night"), rect(53, 30, 16, 17, "night"), line("M34 42L41 33M56 42L63 33", 2.4, "sky"),
      oval(50, 23.5, 4, 3, "yellow"), oval(34, 68, 4.4, 4.4, "yellow"), oval(66, 68, 4.4, 4.4, "yellow"),
      rect(24, 74, 52, 6, "roof"),
      *[oval(x, y, r, r * .85, "pink") for x, y, r in ((4, 10, 13), (18, 4, 11), (12, 24, 9), (96, 8, 13), (82, 3, 11), (90, 25, 9), (3, 36, 7), (98, 38, 7))],
      *[oval(x, y, 2, 2, "cream") for x, y in ((6, 9), (17, 5), (12, 24), (94, 10), (83, 4), (90, 25))])

about("l66_02", "阿里山神木", "阿里山神木", "香林神木", "神木車站", "阿里山巨木群", "巨木群棧道", "阿里山國家森林遊樂區", "阿里山", "Alishan Sacred Tree", "Alishan National Forest", "Alishan", "아리산")
scene("l66_02", "L11", "雲霧森林裡一棵粗到塞滿畫面的紅檜",
      bg("leaf"),
      *[rect(x, 0, w, 90, "green") for x, w in ((4, 5), (15, 4), (84, 4), (92, 5))],
      oval(6, 46, 22, 5, "cream"), oval(95, 58, 22, 5, "cream"),
      line("M38 26Q24 22 14 10M62 32Q78 28 88 14M36 40Q26 40 18 34", 6, "brown"),
      *[oval(x, y, rx, ry, "green") for x, y, rx, ry in ((12, 9, 15, 8), (89, 12, 14, 8), (15, 33, 9, 5), (38, 3, 20, 8), (64, 3, 20, 8))],
      shape("M37 6Q34 44 33 60Q31 78 14 92H86Q69 78 67 60Q66 40 63 6Z", "brown"),
      line("M45 12Q43 42 42 62Q40 78 32 88M55 10Q57 40 58 62Q60 78 68 88M50 20Q49 46 50 58Q52 74 46 88M53 66Q56 78 57 88", 3, "orange"),
      rect(0, 90, 100, 10, "green"),
      line("M2 86H98M6 80V94M24 80V94M42 80V94M60 80V94M78 80V94M95 80V94", 3, "yellow"))

about("l66_03", "檜意森活村", "檜意森活村", "桧意森活村", "Hinoki Village", "嘉義檜意", "ヒノキビレッジ")
scene("l66_03", "L11", "黑瓦木板牆的日式老宿舍和石板小路",
      bg("sky"),
      oval(6, 44, 18, 22, "green"), oval(95, 40, 18, 24, "green"),
      shape("M4 50L22 24H78L96 50Z", "roof"), shape("M34 24L50 11L66 24Z", "roof"), shape("M41 23.5L50 16L59 23.5Z", "orange"),
      line("M22 24H78", 4, "night"), line("M32 28L22 47M44 28L40 47M56 28L60 47M68 28L78 47", 1.8, "night"),
      rect(10, 50, 80, 32, "brown"), line("M12 56H36M12 62H36M12 68H36M12 74H36", 1.8, "orange"),
      rect(16, 55, 18, 14, "cream"), line("M25 55V69M16 62H34", 1.8, "brown"),
      rect(66, 54, 20, 28, "cream"), line("M76 54V82M66 63H86M66 72H86", 1.8, "brown"),
      rect(42, 58, 18, 24, "yellow"), line("M51 58V82M42 66H60M42 74H60", 1.8, "brown"),
      shape("M34 58L40 46H62L68 58Z", "roof"), line("M34 58H68", 3, "night"),
      rect(36, 58, 3.6, 24, "orange"), rect(62, 58, 3.6, 24, "orange"),
      rect(0, 82, 100, 18, "leaf"),
      oval(51, 86, 11, 3, "cream"), oval(44, 93, 12, 3.4, "cream"), oval(58, 98.5, 13, 3, "cream"),
      oval(14, 85, 10, 6, "green"), oval(86, 86, 11, 6, "green"))

# ---------- 台南 ----------

def stele(x):
    """石碑立在石龜背上，龜頭朝左"""
    return [arch(x - 4, 8, 63, 84, "roof"), rect(x - 2, 68, 4, 11, "cream"),
            line(f"M{n(x - 5)} 92H{n(x - 3.4)}M{n(x + 3.8)} 92H{n(x + 5.4)}", 2.8, "roof"), oval(x - 8, 88, 3, 2.4, "roof"),
            shape(f"M{n(x - 7.6)} 91Q{n(x - 7)} 82 {n(x)} 82Q{n(x + 7)} 82 {n(x + 7.6)} 91Z", "purple")]


about("l67_01", "赤崁樓", "赤崁樓", "赤嵌樓", "赤崁楼", "赤嵌楼", "普羅民遮城", "Chihkan Tower", "Chikan Tower", "Fort Provintia", "츠칸러우")
scene("l67_01", "L11", "紅磚台基上兩層橘瓦翹簷的樓，前面一排石龜背著石碑",
      bg("sky"),
      oval(4, 50, 14, 24, "green"), oval(97, 48, 14, 26, "green"),
      rect(36, 20, 28, 14, "cream"), rect(42, 24, 16, 8, "brick"), eaves(50, 56, 5, 22, 28, "orange", 6),
      line("M36 5H64", 3.4, "brick"),
      rect(24, 42, 52, 16, "cream"), rect(43, 44, 14, 14, "brown"),
      *[rect(x, 42, 3.6, 16, "brick") for x in (24, 35, 61.4, 72.4)],
      eaves(50, 80, 29, 45, 44, "orange", 6), line("M28 29H72", 3, "brick"),
      rect(14, 57, 72, 28, "brick"), rect(12, 55, 76, 4, "cream"),
      rect(0, 84, 100, 16, "leaf"),
      *[p for x in (13, 32, 51, 70, 89) for p in stele(x)])

about("l67_02", "安平古堡", "安平古堡", "熱蘭遮城", "热兰遮城", "Anping Old Fort", "Anping Fort", "Fort Zeelandia", "安平古堡瞭望台", "안핑")
scene("l67_02", "L11", "紅磚高台上的白色瞭望塔，頂著紅色尖頂",
      bg("sky"),
      shape("M43 24H57V60H43Z", "cream"), rect(49.5, 34, 5, 6, "night"), rect(49.5, 46, 5, 6, "night"),
      rect(36, 18, 28, 13, "cream"), rect(38.5, 20.5, 23, 7, "night"), line("M46 20V28M54 20V28", 2, "cream"),
      shape("M32 19L50 2L68 19Z", "brick"), line("M50 2L52 18", 2, "orange"), rect(34, 30, 32, 3, "roof"),
      rect(64, 48, 28, 14, "cream"), shape("M61 49L67 40H90L96 49Z", "roof"), rect(70, 53, 6, 9, "brown"), rect(81, 53, 6, 6, "night"),
      rect(4, 60, 92, 14, "brick"), rect(2, 58, 96, 4, "orange"),
      rect(-2, 74, 104, 20, "brick"), rect(-2, 73, 104, 3.4, "orange"),
      line("M10 66H20M26 69H34M72 67H82M4 81H16M20 87H32M70 82H80M84 88H94", 2, "orange"),
      shape("M42 60H60L68 94H34Z", "cream"), line("M41 66H61M40 72H62M38 78H64M37 84H65M35 90H67", 2, "roof"),
      rect(0, 94, 100, 6, "green"),
      *[p for x, y, r in ((17, 62, 17), (90, 78, 12)) for p in (rect(x - 2.5, y, 5, 94 - y, "brown"), oval(x, y - 3, r, r * .72, "green"))])

about("l67_03", "奇美博物館", "奇美博物館", "奇美博物馆", "Chimei Museum", "Chi Mei Museum", "奇美美術館", "치메이박물관")
scene("l67_03", "L11", "白色圓頂和長柱廊的西式博物館，前面噴水池",
      bg("purple"),
      line("M50 14V5", 2.6, "yellow"), rect(45, 12, 10, 8, "cream"),
      dome(50, 30, 16, 40, "cream"), line("M43 38Q42 26 47 19M57 38Q58 26 53 19", 2, "roof"),
      rect(33, 38, 34, 8, "cream"), *[rect(x, 40, 3, 6, "night") for x in (36, 42, 48.5, 55, 61)],
      *[p for x in (9, 91) for p in (dome(x, 13, 38, 50, "cream"), line(f"M{x} 38V33", 2, "yellow"))],
      rect(0, 50, 100, 24, "cream"), rect(0, 49, 100, 3, "orange"),
      *[rect(x, 56, 3.6, 14, "night") for x in (3, 10, 17, 24, 73, 80, 87, 94)],
      shape("M28 52L50 41L72 52Z", "cream"), line("M29 52L50 42L71 52", 2, "orange"),
      rect(31, 54, 38, 20, "night"), *[rect(x, 54, 4, 20, "cream") for x in (31, 39.5, 48, 56.5, 65)],
      rect(0, 74, 100, 26, "green"), oval(50, 89, 40, 9, "cream"), oval(50, 89, 36, 6.6, "sky"),
      line("M50 88V64M50 66Q38 66 36 86M50 66Q62 66 64 86", 3, "sky"), line("M20 90H32M68 90H80", 2, "cream"))

about("l67_04", "林百貨", "林百貨", "林百货", "Hayashi Department Store", "Hayashi Department", "ハヤシ百貨店", "하야시 백화점")
scene("l67_04", "L11", "夜裡亮著燈的老百貨大樓，轉角圓弧、樓頂高起一塊",
      bg("night"),
      rect(0, 56, 14, 36, "roof"), rect(4, 62, 5, 5, "yellow"),
      shape("M54 8H76V18H54Z", "orange"), line("M65 8V2", 2.4, "cream"), rect(59, 11, 12, 4, "brown"),
      shape("M16 28H50V16H80V24H92V92H16Z", "orange"), shape("M50 16H80V92H50Z", "brick"),
      *[rect(20, y, 27, 6.5, "brown") for y in (34, 46, 58)], *[rect(83, y, 6, 6.5, "brown") for y in (34, 46, 58)],
      line("M29 33V66M38 33V66", 2.6, "orange"),
      *[p for y in (23, 35, 47, 59) for p in (rect(55, y, 20, 6, "brown"), rect(52, y + 5, 26, 3.4, "cream"))],
      rect(14, 69, 80, 4, "cream"),
      *[arch(x, 10, 76, 92, "yellow") for x in (19, 32, 53, 67, 80.5)],
      *[oval(x, 28, 1.5, 1.5, "yellow") for x in (18, 25, 32, 39, 46)], *[oval(x, 16, 1.5, 1.5, "yellow") for x in (52, 58.5, 65, 71.5, 78)],
      *[oval(x, 71, 1.5, 1.5, "brick") for x in range(18, 94, 8)],
      *[oval(50, y, 1.5, 1.5, "yellow") for y in range(24, 68, 8)], *[oval(80, y, 1.5, 1.5, "yellow") for y in range(24, 68, 8)],
      rect(0, 92, 100, 8, "roof"))

about("l67_05", "四草綠色隧道", "四草綠色隧道", "四草绿色隧道", "四草濕地", "四草", "Sicao Green Tunnel", "Sihcao Green Tunnel")
scene("l67_05", "L11", "紅樹林在水面上搭成一條綠色隧道，膠筏往裡面開",
      bg("green"),
      shape("M20 62Q16 20 50 18Q84 20 80 62Z", "leaf"), shape("M37 60Q36 42 50 41Q64 42 63 60Z", "cream"),
      line("M-2 34Q10 40 14 66M8 14Q24 30 22 66M102 34Q90 40 86 66M92 14Q76 30 78 66M24 6Q44 12 48 24M76 6Q58 12 54 22", 4, "brown"),
      line("M14 50Q6 54 4 66M22 50Q30 56 31 66M86 50Q94 54 96 66M78 50Q70 56 69 66", 3, "brown"),
      *[oval(x, y, 7, 4.6, "leaf") for x, y in ((8, 8), (30, 4), (52, 7), (74, 4), (93, 9), (3, 26), (97, 27))],
      rect(0, 60, 100, 40, "sky"), line("M44 64H56M42 69H58", 2.4, "cream"),
      line("M4 72H18M8 86H22M82 74H96M80 88H94M24 94H36M66 95H78", 3, "green"),
      shape("M32 76H68L74 89H26Z", "orange"), line("M42 77L38 88M50 77V88M58 77L62 88", 2, "brown"),
      line("M26 90H74", 4.4, "brown"),
      line("M32 76V68M68 76V68M32 68H68", 2.4, "brick"))

about("l67_06", "七股鹽山", "七股鹽山", "七股盐山", "台南鹽山", "七股鹽場", "Cigu Salt Mountain", "Qigu Salt Mountain", "치구 소금산")
scene("l67_06", "L11", "一座雪白的鹽山，中間一條階梯走到山頂，腳邊是鹽田",
      bg("orange"),
      oval(17, 24, 9, 9, "yellow"),
      shape("M-4 74Q6 66 14 52Q28 24 42 14Q52 8 62 16Q76 28 88 54Q94 66 104 74V80H-4Z", "cream"),
      shape("M62 16Q76 28 88 54Q94 66 104 74V80H76Q82 58 72 40Q64 28 62 16Z", "sky"),
      line("M18 66L25 57M32 70L37 62M30 40L36 33M88 68L93 73M80 48L84 56", 2.6, "sky"),
      # 階梯和繩索欄杆
      shape("M48 14H54L60 78H42Z", "brown"),
      *[line(f"M{n(48.4 - 5 * t)} {n(17 + 58 * t)}H{n(53.6 + 5 * t)}", 1.4 + 1.4 * t, "yellow") for t in (0, .1, .2, .31, .43, .56, .7, .85, 1)],
      line("M45.6 14Q43 46 38 77M56.4 14Q59 46 64 77", 1.6, "brick"),
      line("M45.6 16V9M43.2 36V28M41 56V47M37.6 78V67M56.4 16V9M58.8 36V28M61 56V47M64.4 78V67", 2.6, "brick"),
      # 鹽田和一堆一堆的鹽
      rect(0, 77, 100, 23, "night"), line("M-2 78H102M30 78L18 102M70 78L82 102", 2.6, "brown"),
      *[shape(f"M{x - 11} {y}Q{x - 4} {y - 13} {x} {y - 13}Q{x + 4} {y - 13} {x + 11} {y}Z", "cream") for x, y in ((9, 94), (50, 96), (92, 94))],
      line("M30 88H36M64 86H70M30 96H34M68 96H73", 1.8, "sky"))

# ---------- 高雄 ----------

def dragon_tiger_tower(cx, base, step, w0):
    out = []
    for i in range(7):   # 由下往上
        w = w0 - i * w0 * .085
        y = base - i * step
        out += [rect(cx - w * .32, y - step, w * .64, step, "yellow"), rect(cx - w * .12, y - step * .62, w * .24, step * .62, "brown"),
                line(f"M{n(cx - w * .36)} {n(y - .8)}H{n(cx + w * .36)}", 1.8, "cream"),
                eaves(cx, w * 1.06, y - step - .6, y - step * .62, w * .7, "brick", 2)]
    top = base - 7 * step
    out += [shape(f"M{n(cx - w0 * .17)} {n(top)}L{n(cx)} {n(top - 8)}L{n(cx + w0 * .17)} {n(top)}Z", "orange"), line(f"M{n(cx)} {n(top - 7)}V{n(top - 10)}", 2, "brick")]
    return out


about("l68_01", "龍虎塔", "龍虎塔", "龙虎塔", "蓮池潭", "莲池潭", "左營蓮池潭", "Dragon and Tiger Pagoda", "Dragon and Tiger Pagodas", "Lotus Pond Kaohsiung", "용호탑")
scene("l68_01", "L11", "湖邊兩座黃牆紅瓦的七層塔，塔前一個張口的龍頭和一個虎頭是入口",
      bg("sky"),
      oval(50, 70, 70, 12, "green"), rect(0, 72, 100, 28, "night"),
      *dragon_tiger_tower(27, 80, 9.6, 40), *dragon_tiger_tower(73, 80, 9.6, 40),
      rect(6, 79, 88, 5, "cream"), rect(6, 84, 88, 4, "brick"),
      line("M24 80Q36 66 47 79", 8, "leaf"), line("M27 74Q36 64 46 73", 2.6, "brick"),
      line("M11 72L5 63M29 72L35 63", 3, "cream"),
      shape("M20 62L25 67L32 65L32 71L39 73L35 78L41 83L36 86L38 92H2L4 86L-1 83L5 78L1 73L8 71L8 65L15 67Z", "green"),
      shape("M7 74L12 68H28L33 74L37 80L32 84L34 92H6L8 84L3 80Z", "leaf"), shape("M12 92V84Q12 78 20 78Q28 78 28 84V92Z", "brown"),
      line("M13 74H27", 2.6, "brick"), shape("M13 81H17L15 86ZM23 81H27L25 86Z", "cream"),
      line("M76 80Q64 66 54 79", 8, "orange"), line("M57 71L60 78M65 69L65 76M72 71L69 77", 2.4, "brown"),
      oval(69, 71, 4.6, 4.6, "orange"), oval(91, 71, 4.6, 4.6, "orange"), oval(80, 81, 14.5, 12, "orange"),
      line("M80 70V75M75 71L76 75M85 71L84 75M67 79H71M67 84H71M89 79H93M89 84H93", 2.4, "brown"),
      shape("M73 93V85Q73 79 80 79Q87 79 87 85V93Z", "brown"), shape("M74.5 82H78L76.2 87ZM82 82H85.5L83.8 87Z", "cream"),
      rect(-2, 92, 104, 10, "night"), line("M8 96H26M42 95H58M72 96H92", 2.4, "sky"))

about("l68_02", "衛武營國家藝術文化中心", "衛武營", "卫武营", "衛武營國家藝術文化中心", "衛武營都會公園", "Weiwuying", "Wei-Wu-Ying", "National Kaohsiung Center for the Arts", "웨이우잉")
scene("l68_02", "L11", "又扁又大的白色波浪屋頂，上面有兩個方形開口，一邊垂到地面",
      bg("sky"),
      *[oval(x, 36, r, r * .8, "green") for x, r in ((4, 13), (22, 11), (42, 12), (62, 11), (80, 12), (98, 13))], rect(0, 36, 100, 64, "leaf"),
      shape("M30 102Q44 90 62 84L102 66V78L70 102Z", "cream"),
      shape("M3 46L46 64V84L3 64Z", "night"), shape("M46 64L97 40V60L46 84Z", "roof"),
      line("M11 53V66M20 57V70M29 61V74M38 64V78", 2, "yellow"), line("M88 48V62M94 46V59", 2, "yellow"),
      shape("M1 43Q12 35 24 37Q34 25 50 27Q62 24 72 31Q86 29 99 38V43Q92 48 87 49Q81 51 80 68L62 76.5Q63 60 56 62Q51 64 46 69Q34 68 26 60Q12 57 1 48Z", "cream"),
      line("M74 53Q69 58 70 68M66 56Q66 60 67 64", 2, "sky"),
      line("M1 48Q12 57 26 60Q34 68 46 69Q51 64 56 62", 2, "roof"), line("M99 43Q92 48 87 49Q81 51 80 68", 2, "roof"),
      shape("M27 45L38 40L48 44L37 50Z", "roof"), shape("M37 50L48 44L45 42.8L33 48Z", "night"),
      shape("M59 41L69 37L78 40.5L68 45Z", "roof"), shape("M68 45L78 40.5L75.4 39.4L64.5 43.4Z", "night"),
      oval(10, 84, 11, 8, "green"), oval(26, 91, 8, 5.6, "green"), oval(92, 86, 10, 7, "green"))

about("l68_03", "旗津（旗後燈塔）", "旗津", "旗後燈塔", "旗后灯塔", "高雄燈塔", "旗津老街", "Cijin", "Qijin", "Cihou Lighthouse", "Kaohsiung Lighthouse", "치진")
scene("l68_03", "L11", "山頂上左右對稱的白色洋樓，正中間長出一座黑頂燈塔",
      bg("orange"),
      oval(84, 20, 9, 9, "yellow"),
      rect(0, 70, 100, 30, "night"),
      line("M4 80H14M86 78H98M88 90H96", 2.6, "sky"),
      line("M50 8V3", 2.4, "roof"), dome(50, 17, 7, 17, "roof"), rect(43, 16, 14, 9, "yellow"), line("M47 16V25M53 16V25", 1.8, "roof"),
      rect(37, 25, 26, 4, "roof"), shape("M42 29H58L60 50H40Z", "cream"), rect(47.5, 35, 5, 8, "night"),
      rect(12, 50, 76, 26, "cream"), rect(9, 47, 82, 5, "cream"), line("M10 53H90", 2, "roof"),
      shape("M36 48Q50 36 64 48V76H36Z", "cream"), line("M36 48Q50 36 64 48", 2.4, "roof"),
      arch(43, 14, 54, 76, "brown"),
      *[rect(x, 58, 6.5, 13, "roof") for x in (17, 27, 66.5, 76.5)],
      shape("M0 80Q14 72 30 75H70Q88 72 100 80V100H0Z", "green"),
      shape("M42 75H58L66 100H34Z", "cream"), line("M41 81H59M39 87H61M37 93H63", 2.2, "roof"),
      oval(14, 78, 9, 7, "leaf"), oval(86, 78, 9, 7, "leaf"))

about("l68_04", "旗山車站", "旗山車站", "旗山车站", "旗山老街", "旗山糖鐵故事館", "Qishan Station", "Cishan Station", "Qishan Old Street", "Cishan Old Street")
scene("l68_04", "L11", "淺藍木牆、斜斜灰屋頂的小車站，左邊是八角尖頂",
      bg("yellow"),
      oval(4, 50, 16, 26, "green"),
      rect(35, 48, 61, 35, "sky"), shape("M32 50L46 28H86L98 50Z", "roof"),
      shape("M50 50L71 22L92 50Z", "sky"), shape("M71 15L98 50.5H90L71 25.5L52 50.5H44Z", "roof"), line("M71 20V14", 2.6, "roof"),
      line("M71 30V50M63 39V50M79 39V50", 2.4, "cream"), rect(50, 50, 42, 3, "cream"),
      rect(55, 56, 13, 16, "night"), rect(74, 56, 13, 16, "night"), line("M61.5 56V72M55 64H68M80.5 56V72M74 64H87", 2, "cream"),
      rect(10, 50, 26, 33, "sky"), shape("M4 52L22 18L40 52Z", "roof"), line("M22 18V12", 2.6, "roof"), line("M22 22L16 50M22 22L28 50", 1.8, "cream"),
      rect(13, 57, 8, 14, "night"), rect(24, 57, 8, 14, "night"), line("M17 57V71M28 57V71", 1.8, "cream"),
      rect(8, 76, 88, 9, "brick"), line("M52 80H60M66 80H74M80 80H88M12 80H20M24 80H30", 1.8, "orange"),
      shape("M30 60H54V66H30Z", "roof"), rect(36, 66, 12, 19, "brown"), rect(31, 66, 4.6, 19, "cream"), rect(48.4, 66, 4.6, 19, "cream"),
      rect(0, 85, 100, 15, "cream"), line("M10 92H24M40 95H58M72 91H88", 2.4, "orange"))

def fgs_pagoda(cx, base, w, tiers, step):
    out = [rect(cx - w * .3, base - tiers * step, w * .6, tiers * step, "yellow")]
    for i in range(tiers):
        y = base - i * step
        k = w * (1 - i * .08)
        out.append(rect(cx - k * .1, y - step * .55, k * .2, step * .55, "brown"))
        out.append(eaves(cx, k, y - step - 1, y - step + step * .45, k * .56, "brick", step * .22))
    t = base - tiers * step
    out += [shape(f"M{n(cx - w * .26)} {n(t)}L{n(cx)} {n(t - step)}L{n(cx + w * .26)} {n(t)}Z", "brick"), line(f"M{n(cx)} {n(t - step)}V{n(t - step - 4)}", 2, "brown")]
    return out


about("l68_05", "佛光山佛陀紀念館", "佛光山", "佛陀紀念館", "佛陀纪念馆", "佛館", "Fo Guang Shan", "Buddha Memorial Center", "Buddha Museum", "불광산")
scene("l68_05", "L11", "大道兩邊一座座高塔，盡頭是黃色的方形高台和白色尖塔",
      bg("sky"),
      oval(50, 62, 70, 16, "green"),
      shape("M50 14Q52 22 56 26V34H44V26Q48 22 50 14Z", "cream"), line("M50 15V10", 2, "yellow"),
      shape("M42 34H58L62 44H38Z", "orange"), shape("M35 44H65L70 56H30Z", "yellow"), shape("M28 56H72L76 68H24Z", "orange"),
      line("M38 44H62M30 56H70", 2.2, "cream"), arch(45, 10, 57, 68, "brown"),
      rect(0, 68, 100, 32, "leaf"), shape("M44 68H56L84 100H16Z", "cream"),
      line("M42 75H58M37 82H63M31 91H69", 1.8, "orange"),
      *fgs_pagoda(31, 72, 13, 4, 6), *fgs_pagoda(69, 72, 13, 4, 6),
      *fgs_pagoda(12, 88, 26, 5, 12), *fgs_pagoda(88, 88, 26, 5, 12))

def warehouse(x, w, top, eave, wall, door):
    m = x + w / 2
    return [shape(f"M{n(x)} 78V{eave}L{n(m)} {top}L{n(x + w)} {eave}V78Z", wall), line(f"M{n(x - 1)} {eave + 1}L{n(m)} {top}L{n(x + w + 1)} {eave + 1}", 4, "roof"),
            rect(m - w * .24, 54, w * .48, 24, door), line(f"M{n(m - w * .24)} 60H{n(m + w * .24)}M{n(m - w * .24)} 66H{n(m + w * .24)}M{n(m - w * .24)} 72H{n(m + w * .24)}", 1.6, "cream"),
            rect(m - 3.4, top + 9, 6.8, 6, "night")]


about("l68_06", "駁二藝術特區", "駁二", "驳二", "駁二藝術特區", "Pier-2", "Pier 2 Art Center", "The Pier-2 Art Center", "보얼예술특구")
scene("l68_06", "L11", "港邊一排山形屋頂的老倉庫，門前草地上有鐵軌",
      bg("sky"),
      rect(70, 12, 8, 40, "purple"), rect(80, 24, 12, 30, "purple"), rect(2, 22, 9, 30, "purple"),
      *warehouse(68, 32, 32, 45, "cream", "green"), *warehouse(34, 33, 32, 45, "orange", "sky"), *warehouse(0, 33, 32, 45, "brick", "yellow"),
      rect(0, 78, 100, 22, "leaf"), shape("M66 78H76L62 100H24Z", "roof"),
      line("M63 82H73M56 87H70M47 92H67M36 97H63", 2.8, "brown"), line("M68 79L32 100M74 79L56 100", 2.4, "cream"),
      oval(10, 90, 9, 5, "green"), oval(88, 90, 9, 5, "green"))

def paper_umbrella():
    """傘頂偏左上，看得出是立體的；整片紅傘面，細細的傘骨，畫一枝牡丹"""
    cx, cy, rx, ry, ax, ay = 49, 43, 45, 37, 43, 33
    def rim(a, k=1.0): return ax + (cx + rx * math.cos(math.radians(a)) - ax) * k, ay + (cy + ry * math.sin(math.radians(a)) - ay) * k
    def loop(k):
        d = "M{} {}".format(*map(n, rim(0, k)))
        for a in range(0, 360, 20):
            m, e = rim(a + 10, k * .985), rim(a + 20, k)
            d += f"Q{n(m[0])} {n(m[1])} {n(e[0])} {n(e[1])}"
        return d + "Z"
    out = [line("M56 60L78 97", 5, "brown"), line("M72 87L78 97", 6, "yellow"), shape(loop(1), "brick"), line(loop(.9), 2.4, "cream")]
    out.append(line("".join(f"M{ax} {ay}L{n(rim(a, .98)[0])} {n(rim(a, .98)[1])}" for a in range(0, 360, 20)), 1.3, "orange"))
    out += [line("M44 68Q56 66 64 54", 2.6, "brown"),
            *[oval(x, y, 5.6, 3.6, "green") for x, y in ((47, 62), (55, 71), (77, 56), (72, 42))]]
    for x, y, r in ((63, 53, 6), (39, 66, 3.8)):
        out += [oval(x + r * math.cos(math.radians(a)), y + r * .9 * math.sin(math.radians(a)), r * .72, r * .68, "pink") for a in range(0, 360, 60)]
        out += [oval(x, y, r * .8, r * .74, "cream"), oval(x, y, r * .36, r * .34, "yellow")]
    out += [oval(ax, ay, 7, 5.6, "cream"), oval(ax, ay - 1, 4, 3.4, "brown")]
    return out


about("l68_07", "美濃（油紙傘）", "美濃", "美浓", "美濃民俗村", "美濃客家", "美濃紙傘", "油紙傘", "Meinong", "Meinung", "메이눙")
scene("l68_07", "L11", "一把撐開的紅色油紙傘，細細的傘骨，傘面畫著牡丹",
      bg("leaf"),
      oval(50, 104, 80, 22, "green"),
      *paper_umbrella())

about("l68_08", "愛河", "愛河", "爱河", "愛之船", "愛河灣", "高雄愛河", "Love River", "Love Pier", "아이허")
scene("l68_08", "L11", "夜晚的河面上一艘亮著燈的遊船，後面是拱橋和河岸的高樓",
      bg("night"),
      rect(4, 18, 13, 30, "brick"), rect(19, 18, 13, 30, "brick"), shape("M3 18L10.5 6L18 18Z", "yellow"), shape("M18 18L25.5 6L33 18Z", "yellow"),
      *[rect(x, y, 3, 3.4, "yellow") for x in (6.5, 11.5, 21.5, 26.5) for y in (22, 29, 36)],
      rect(38, 26, 12, 14, "roof"), rect(80, 14, 15, 26, "roof"), *[rect(x, y, 3, 3.4, "orange") for x in (83, 89) for y in (19, 26, 33)],
      *[oval(x, 45, 8, 5.6, "green") for x in (2, 14, 27, 39)], rect(-2, 46, 48, 6, "green"),
      shape("M44 40H102V52H96Q86 42 76 52H70Q60 42 50 52H44Z", "purple"), line("M44 40H102", 2.6, "pink"),
      line("M4 52H42", 2.4, "cream"), *[oval(x, 47, 2.2, 2.2, "yellow") for x in (6, 16, 26, 36)],
      line("M6 57V65M13 57V62", 2.4, "yellow"),
      line("M52 57H60M66 60H78M84 56H94", 2.4, "purple"),
      line("M22 58H78", 3.6, "yellow"), shape("M20 59H80L84 64H16Z", "orange"),
      line("M24 64V76M37 64V76M50 64V76M63 64V76M76 64V76", 2.4, "cream"),
      *[oval(x, 67, 1.9, 1.9, "yellow") for x in (30.5, 43.5, 56.5, 69.5)],
      shape("M10 74H92L84 87H20Z", "brick"), line("M11 75H91", 3, "cream"),
      line("M20 92H46M54 92H80M32 97H68", 2.6, "orange"), line("M4 82H10M90 88H97M6 94H14", 2.4, "sky"))

# ---------- 屏東（墾丁・小琉球） ----------

about("l69_01", "鵝鑾鼻燈塔", "鵝鑾鼻", "鹅銮鼻", "鵝鑾鼻燈塔", "鵝鑾鼻公園", "Eluanbi", "Oluanpi", "Eluanbi Lighthouse", "ガランピ灯台", "어롼비")
scene("l69_01", "L11", "草地上的白色圓塔燈塔，旁邊是一排拱廊的白房子",
      bg("sky"),
      rect(0, 62, 100, 12, "night"),
      shape("M-2 76Q50 64 102 74V100H-2Z", "leaf"),
      rect(-2, 54, 58, 24, "cream"), rect(-2, 51, 60, 4, "roof"),
      *[arch(x, 8, 59, 74, "night") for x in (3, 15, 27, 39)],
      line("M73 9V3", 2.4, "roof"), dome(73, 17, 7, 17, "roof"), rect(66, 16, 14, 10, "yellow"), line("M70 16V26M76 16V26", 1.8, "roof"),
      rect(60, 25, 26, 4.4, "roof"), rect(63, 29, 20, 5, "cream"), shape("M65 34H81L86 84H60Z", "cream"),
      shape("M75 34H81L86 84H77Z", "pink"), rect(70, 42, 5, 7, "night"), rect(69.6, 56, 5, 7, "night"), arch(68.6, 9, 71, 84, "brown"),
      shape("M64 84H82L92 100H46Z", "cream"), oval(14, 86, 12, 7, "green"), oval(36, 90, 9, 5, "green"), oval(96, 86, 8, 7, "green"))

about("l69_02", "小琉球花瓶岩", "花瓶岩", "花瓶石", "小琉球", "琉球嶼", "Vase Rock", "Xiaoliuqiu", "Liuqiu Island", "Lambai Island", "샤오류추")
scene("l69_02", "L11", "海邊上面寬下面細的珊瑚礁岩，頂上長著草",
      bg("sky"),
      oval(84, 18, 8, 8, "yellow"),
      rect(0, 58, 100, 42, "night"), line("M4 66H20M80 64H96M8 76H22M82 78H94", 2.8, "sky"),
      shape("M38 88Q46 70 40 57Q26 56 20 46L10 40L16 24Q30 14 48 18Q66 12 84 22L90 34L80 48Q74 56 62 58Q58 70 68 88Z", "cream"),
      shape("M54 58Q55 72 60 88H68Q58 70 62 58Q74 56 80 48L90 34L87 28Q78 44 54 48Z", "orange"),
      line("M20 36H29M34 41H44M27 47H36M50 35H57M46 64V72M50 76V82", 2.2, "orange"),
      shape("M14 28L18 17L28 19L36 9L46 14L56 7L66 13L78 12L88 30L76 24L66 29L56 22L44 28L32 23L22 31Z", "green"),
      oval(53, 90, 32, 6, "cream"), oval(24, 92, 13, 4, "cream"), oval(82, 92, 13, 4, "cream"),
      rect(0, 94, 100, 6, "yellow"), oval(53, 88.5, 18, 3, "brown"))

about("l69_03", "龍磐公園", "龍磐公園", "龙磐公园", "龍磐草原", "龍磐", "Longpan Park", "Long Pan Park", "Lungpan")
scene("l69_03", "L11", "紅土崖邊往下看，大草坡一路斜到彎彎的海岸",
      bg("sky"),
      oval(24, 14, 15, 5, "cream"), oval(37, 18, 12, 4, "cream"), oval(82, 22, 11, 3.6, "cream"),
      shape("M-2 40V32Q14 24 32 30Q48 25 62 33Q72 33 80 40Z", "purple"),
      rect(0, 38, 100, 62, "night"),
      line("M66 48H82M76 58H96M70 68H84M86 78H98", 2.6, "sky"),
      shape("M-2 38Q24 36 46 41Q58 46 53 55Q51 62 63 68Q80 76 90 102H-2Z", "cream"),
      shape("M-2 38Q24 36 42 42Q52 47 47 56Q45 64 57 71Q74 80 82 102H-2Z", "leaf"),
      shape("M-2 38Q18 37 30 44Q36 54 24 60Q12 62 -2 58Z", "green"), oval(40, 66, 7, 4, "green"), oval(60, 84, 8, 4.6, "green"),
      shape("M-2 72L8 67L18 70L28 77L38 80L44 90L54 102H-2Z", "brick"),
      shape("M-2 72L8 67L18 70L28 77L38 80L44 90L36 88L26 84L16 77L6 75L-2 80Z", "cream"),
      line("M6 88H16M22 93H34M4 96H12", 2.6, "orange"))


CITIES = {"63": "桃園・新竹・苗栗", "64": "台中（含彰化）", "65": "南投（日月潭・清境・溪頭）", "66": "嘉義（含阿里山）", "67": "台南", "68": "高雄", "69": "屏東（墾丁・小琉球）"}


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
    box_root = HERE.parents[3] / ".claude/tmp/l11"  # C 槽空間少，暫存放專案這邊
    box_root.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=box_root, ignore_cleanup_errors=True) as box:
        tmp = Path(box) / "l11.html"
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
    shoot(page(False), HERE / "預覽-l11-淺色.png", 1200, 1930)
    shoot(page(True), HERE / "預覽-l11-深色.png", 1200, 1930)
    print(len(SCENES), "張")
