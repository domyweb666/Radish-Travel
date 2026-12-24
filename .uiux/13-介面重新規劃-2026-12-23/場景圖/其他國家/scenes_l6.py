# L6 批：高松、廣島宮島、宮古島、重慶、成都、雲南、紐約 38 個真地標的座標。格式、顏色、函式都沿用上一層的 scenes.py（那份不改）。
# 跑法：python scenes_l6.py，重出 預覽-l6-淺色.png、預覽-l6-深色.png。還沒進 app。
# 路徑只用 M L H V Q C Z（大寫），之後可以直接交給 build.py 轉 Swift。
import math
import subprocess
import sys
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from build import CHROME, ROOT, svg_piece  # noqa: E402
from scenes import INK, bg, line, oval, rect, ring, roof, shape  # noqa: E402

TMP = ROOT / ".claude/tmp/l6"
SCENES, LABELS, FILES = {}, {}, {}
NAMES = {}  # 地標的中文名
WORDS = {}  # 站名裡出現這些字就用這張圖（英文比對時不分大小寫）
ALIAS = {}  # 共用別張圖的地標（這一批沒有）


def scene(key, name, words, label, *pieces):
    SCENES[key], NAMES[key], WORDS[key], LABELS[key], FILES[key] = list(pieces), name, words, label, "L" + key[1:3]


def n(v):
    return f"{round(v, 1):g}"


def path(pts, close=False):
    return "M" + "L".join(f"{n(x)} {n(y)}" for x, y in pts) + ("Z" if close else "")


def poly(pts, ink):
    return shape(path(pts, True), ink)


def eave(cx, y, half, rise, top, ink="roof", lift=3):
    """兩端翹起來的瓦屋頂：y 是簷口，half 是半寬，top 是頂上半寬"""
    return shape(f"M{n(cx - top)} {n(y - rise)}H{n(cx + top)}Q{n(cx + top + 2)} {n(y - 2)} {n(cx + half)} {n(y - lift)}"
                 f"L{n(cx + half - 3)} {n(y + 1.5)}H{n(cx - half + 3)}L{n(cx - half)} {n(y - lift)}Q{n(cx - top - 2)} {n(y - 2)} {n(cx - top)} {n(y - rise)}Z", ink)


def wave(x, y, w=12, ink="cream", t=2.4):
    return line(f"M{n(x)} {n(y)}H{n(x + w)}", t, ink)


def taxi(x, y, k=1.0):
    """計程車側面，x 是左邊、y 是輪子底"""
    return [shape(f"M{n(x + 5 * k)} {n(y - 9 * k)}L{n(x + 9 * k)} {n(y - 15 * k)}H{n(x + 20 * k)}L{n(x + 25 * k)} {n(y - 9 * k)}Z", "night"),
            line(f"M{n(x + 5 * k)} {n(y - 9 * k)}L{n(x + 9 * k)} {n(y - 15 * k)}H{n(x + 20 * k)}L{n(x + 25 * k)} {n(y - 9 * k)}", 2 * k, "yellow"),
            rect(x, y - 10 * k, 30 * k, 7.5 * k, "yellow"),
            oval(x + 7 * k, y - 2.5 * k, 3.4 * k, 3.4 * k, "brown"), oval(x + 23 * k, y - 2.5 * k, 3.4 * k, 3.4 * k, "brown")]


# ---------- 32 高松 ----------

scene("l32_01", "栗林公園", ["栗林公園", "栗林公园", "栗林庭園", "偃月橋", "Ritsurin"], "大池上的拱形木橋和修剪過的松樹",
      bg("cream"),
      shape("M-2 58V38Q22 10 50 24Q76 6 102 32V58Z", "leaf"),
      rect(0, 54, 100, 9, "green"), rect(0, 61, 100, 39, "sky"),
      line("M14 62V72M32 54V72M50 51V72M68 54V72M86 62V72", 3, "brown"),
      line("M0 66Q50 32 100 66", 7, "brown"), line("M2 55Q50 21 98 55", 2.6, "orange"),
      line("M10 50V61M23 43V54M36.5 39V50M50 38V48M63.5 39V50M77 43V54M90 50V61", 2.6, "orange"),
      line("M24 82Q50 74 76 82M34 90H66", 2.6, "cream"),
      shape("M56 100Q72 84 102 84V100Z", "green"),
      line("M88 92Q78 76 88 62Q92 52 84 42", 5, "brown"), line("M85 70L74 66", 3.5, "brown"),
      oval(84, 38, 15, 6.5, "green"), oval(71, 63, 12, 5.5, "green"), oval(93, 55, 12, 5.5, "green"))

scene("l32_02", "小豆島橄欖公園", ["小豆島橄欖公園", "橄欖公園", "オリーブ公園", "Olive Park", "小豆島オリーブ", "希臘風車"], "山坡上的白色希臘風車、海和橄欖枝",
      bg("sky"),
      shape("M-2 60V54Q20 42 40 52Q64 46 102 56V62H-2Z", "green"), rect(0, 58, 100, 14, "night"),
      shape("M-2 80Q40 60 102 68V100H-2Z", "leaf"),
      shape("M47 80L51 38H77L81 80Z", "cream"), shape("M46 39L64 22L82 39Z", "roof"),
      rect(66, 64, 8, 16, "brown"),
      *[p for i in range(10) for a in [math.radians(i * 36 + 8)] for c, s in [(math.cos(a), math.sin(a))] for p in (
          line(path([(46, 38), (46 + 31 * c, 38 + 31 * s)]), 1.7, "brown"),
          poly([(46 + 31 * c, 38 + 31 * s), (46 + 17 * c, 38 + 17 * s), (46 + 27 * c - 9 * s, 38 + 27 * s + 9 * c)], "cream"))],
      oval(46, 38, 3.2, 3.2, "brown"),
      line("M-2 98Q18 92 34 78", 2.6, "brown"),
      *[shape(f"M{x} {y}Q{n(x + dx / 2 - dy * .35)} {n(y + dy / 2 + dx * .35)} {x + dx} {y + dy}Q{n(x + dx / 2 + dy * .35)} {n(y + dy / 2 - dx * .35)} {x} {y}Z", "green")
        for x, y, dx, dy in ((34, 78, 9, -9), (28, 84, -4, -14), (18, 91, -7, -14), (24, 87, 14, 4), (12, 94, 14, 5))],
      oval(30, 93, 4, 5, "brown"), oval(8, 86, 4, 5, "brown"))

scene("l32_03", "天使之路（小豆島）", ["天使之路", "天使的散步道", "エンジェルロード", "Angel Road", "Angel's Road"], "退潮露出的沙路連到幾座小島",
      bg("orange"),
      oval(24, 18, 9, 9, "yellow"),
      rect(0, 32, 100, 68, "sky"),
      shape("M-2 34Q24 22 52 32V35H-2Z", "night"),
      line("M80 50Q88 44 84 38", 6, "yellow"),
      shape("M66 36L70 30H98L102 36Q84 41 66 36Z", "brown"), shape("M68 32Q70 18 82 20Q96 12 100 32Q84 36 68 32Z", "green"),
      shape("M18 102Q74 88 58 72Q46 60 60 52H78Q64 62 74 72Q92 90 66 102Z", "yellow"),
      line("M12 100Q62 86 51 73Q40 61 53 51M76 102Q100 88 82 71Q74 62 84 53", 2.6, "cream"),
      shape("M50 57L55 49H88L94 57Q72 63 50 57Z", "brown"), shape("M53 52Q54 34 68 36Q84 28 91 52Q72 57 53 52Z", "green"),
      shape("M4 76L8 67H34L39 76Q22 82 4 76Z", "brown"), shape("M6 70Q6 52 20 54Q33 48 37 70Q22 75 6 70Z", "green"),
      wave(6, 44), wave(36, 42, 10), wave(88, 68, 9), wave(4, 90, 9))

scene("l32_05", "金刀比羅宮", ["金刀比羅宮", "金刀比罗宫", "金毘羅", "こんぴらさん", "琴平宮", "Kotohira-gu", "Kotohiragu", "Konpira"], "很長的石階，頂上是大屋頂的社殿",
      bg("sky"),
      shape("M-2 60Q14 20 50 14Q86 20 102 60V100H-2Z", "green"),
      shape("M43 44H57L78 100H22Z", "cream"),
      *[line(f"M{n(50 - h)} {y}H{n(50 + h)}", t, "roof") for y, h, t in ((50, 8.5, 1.5), (56, 11, 1.7), (63, 13.5, 1.9), (71, 16.5, 2.2), (80, 20, 2.5), (90, 23.5, 2.8))],
      rect(34, 32, 32, 13, "orange"), rect(45, 34, 10, 11, "brown"),
      shape("M24 34Q36 28 40 12H60Q64 28 76 34V37H24Z", "brown"), shape("M36 35L50 20L64 35Z", "yellow"), shape("M42 35L50 26L58 35Z", "brown"),
      line("M39 12H61M42 12L38 6M58 12L62 6", 3, "brown"),
      *[p for s in (-1, 1) for p in (
          poly([(50 + s * 52, 58), (50 + s * 30, 66), (50 + s * 33, 100), (50 + s * 52, 100)], "brick"),
          poly([(50 + s * 52, 50), (50 + s * 24, 64), (50 + s * 25, 70), (50 + s * 52, 62)], "roof"),
          poly([(50 + s * 47, 68), (50 + s * 33, 71), (50 + s * 34, 82), (50 + s * 47, 82)], "night"),
          line(f"M{50 + s * 42.5} 70V81M{50 + s * 38} 71V81", 1.6, "cream"),
          line(f"M{n(50 + s * 19)} 62V56", 3, "cream"), rect(50 + s * 19 - 3, 50, 6, 6, "yellow"), roof(50 + s * 19 - 5, 50.5, 10, 4, 3, "cream"))])

scene("l32_06", "高松城跡（玉藻公園）", ["高松城", "玉藻公園", "玉藻公园", "Takamatsu Castle", "Tamamo Park"], "海水護城河邊的白色三層城樓，水裡有鯛魚",
      bg("yellow"),
      oval(8, 50, 20, 22, "green"), oval(26, 58, 14, 14, "green"),
      shape("M36 74L42 54H102V74Z", "brown"), rect(0, 66, 40, 9, "brown"),
      line("M48 60H56M64 60H74M82 60H92M44 67H50M58 67H68M76 67H84", 2.4, "orange"),
      shape("M42 55L47 43H93L98 55Z", "cream"), rect(52, 28, 36, 12, "cream"), rect(58, 14, 24, 11, "cream"),
      eave(70, 43, 30, 7, 18), eave(70, 28, 24, 6, 13), eave(70, 14, 18, 8, 7),
      shape("M61 43L70 33L79 43Z", "cream"),
      *[rect(x, 18, 4, 4, "brown") for x in (63, 73)], *[rect(x, 48, 4, 4, "brown") for x in (53, 68, 83)],
      rect(0, 73, 100, 27, "night"),
      shape("M16 86Q28 74 46 86L56 79V95L46 88Q28 98 16 86Z", "brick"), shape("M26 80Q34 72 40 81Z", "brick"),
      oval(23, 85, 1.8, 1.8, "cream"), line("M31 81Q34 86 31 90", 1.8, "orange"),
      wave(66, 82, 14, "sky"), wave(76, 91, 16, "sky"), wave(4, 80, 8, "sky"))

# ---------- 33 廣島・宮島 ----------

scene("l33_01", "嚴島神社大鳥居", ["嚴島神社", "厳島神社", "严岛神社", "宮島大鳥居", "海上鳥居", "Itsukushima", "Miyajima torii"], "立在海裡、六隻腳的大紅鳥居",
      bg("sky"),
      shape("M-2 62V48Q16 30 36 42Q58 22 80 40Q92 34 102 44V62Z", "leaf"),
      rect(0, 60, 100, 40, "night"),
      line("M15 48V79M41 48V79M59 48V79M85 48V79", 5.5, "orange"),
      line("M11 56H45M55 56H89M12 70H44M56 70H88", 4, "orange"),
      shape("M24 28H33L34 82H21Z", "brick"), shape("M67 28H76L79 82H66Z", "brick"),
      line("M16 36H84", 6, "brick"), rect(46, 24, 8, 14, "brick"),
      shape("M2 10Q50 24 98 10L94 26Q50 32 6 26Z", "brick"), shape("M0 7Q50 20 100 7L98 15Q50 26 2 15Z", "brown"),
      line("M20 89H36M64 89H80", 4, "brick"), line("M10 84H16M42 84H58M84 84H92", 2.4, "sky"), line("M28 96H40M60 96H74", 2.4, "sky"))

scene("l33_02", "原爆圓頂館", ["原爆圓頂", "原爆ドーム", "原爆圆顶", "原爆遺址", "Atomic Bomb Dome", "A-Bomb Dome", "Genbaku Dome"], "河邊的殘牆和只剩鐵骨的圓頂",
      bg("cream"),
      oval(6, 68, 20, 16, "leaf"), oval(96, 66, 20, 18, "leaf"),
      shape("M10 78V56L15 53V48L24 50V46H36V78Z", "roof"), shape("M64 78V46H74L77 52L84 50V58L91 62V78Z", "roof"),
      rect(34, 36, 32, 42, "roof"), rect(31, 34, 38, 4.5, "brown"),
      line("M35 34Q35 10 50 10Q65 10 65 34M43 34Q42 14 50 10Q58 14 57 34M50 10V34M37 24H63M41 15.5H59", 2.2, "brown"),
      *[rect(x, y, 4.5, 8, "cream") for y in (43, 57) for x in (38, 47.8, 57.5)],
      *[rect(x, 60, 5, 8, "cream") for x in (15, 25, 70, 80)],
      rect(26, 50, 5, 5, "cream"), rect(68, 51, 5, 5, "cream"),
      rect(0, 77, 100, 8, "orange"), line("M10 81H22M34 81H48M60 81H72M84 81H94", 1.8, "brown"),
      rect(0, 85, 100, 15, "sky"), wave(14, 92, 18), wave(58, 95, 20))

scene("l33_03", "廣島城", ["廣島城", "広島城", "广岛城", "Hiroshima Castle"], "深色木板外牆的五層天守",
      bg("orange"),
      oval(6, 74, 20, 18, "green"), oval(95, 74, 18, 18, "green"),
      shape("M16 92L22 76H78L84 92Z", "roof"), line("M28 82H36M46 82H56M66 82H72M24 88H34M44 88H52M62 88H74", 2, "cream"),
      *[p for y, w, h in ((66, 27, 11), (52, 22.5, 9), (39, 18, 8), (27, 13.5, 7), (15, 9.5, 8)) for p in (
          rect(50 - w, y, 2 * w, h, "brown"), rect(50 - w, y, 2 * w, 3.5, "cream"))],
      eave(50, 66, 35, 6, 23), eave(50, 52, 30, 6, 19), eave(50, 39.5, 25, 5, 15), eave(50, 27.5, 20, 5, 11), eave(50, 15, 15.5, 8, 5),
      shape("M39 66L50 55L61 66Z", "cream"), shape("M43.5 66L50 59.5L56.5 66Z", "brown"),
      rect(0, 91, 100, 9, "night"), wave(10, 95.5, 14, "sky"), wave(60, 95.5, 18, "sky"))

scene("l33_04", "和平紀念公園", ["平和記念公園", "和平紀念公園", "和平纪念公园", "原爆死沒者慰靈碑", "Peace Memorial Park", "平和記念資料館", "Peace Memorial Museum"], "馬鞍形石拱，中間看得到遠處的圓頂館",
      bg("sky"),
      oval(4, 52, 24, 22, "green"), oval(96, 52, 24, 22, "green"), rect(0, 62, 100, 20, "leaf"),
      shape("M14 82Q16 14 50 14Q84 14 86 82H70Q68 36 50 36Q32 36 30 82Z", "cream"),
      shape("M24 82Q28 28 50 28Q72 28 76 82H70Q68 36 50 36Q32 36 30 82Z", "roof"),
      rect(41, 58, 18, 10, "brown"), rect(46, 53, 8, 15, "brown"), line("M46.5 53Q46.5 46 50 46Q53.5 46 53.5 53M50 46V53", 1.6, "brown"),
      rect(38, 74, 24, 8, "roof"),
      rect(6, 80, 88, 5, "cream"), rect(0, 85, 100, 15, "night"), wave(16, 92, 18, "sky"), wave(62, 93, 20, "sky"),
      *[oval(x, 79, 3.5, 3.5, c) for x, c in ((33, "yellow"), (39.8, "orange"), (46.6, "yellow"), (53.4, "orange"), (60.2, "yellow"), (67, "orange"))])

scene("l33_05", "錦帶橋（岩國）", ["錦帶橋", "錦帯橋", "锦带桥", "岩國城", "岩国城", "Kintai"], "五個連續拱形的木橋，山上有小城",
      bg("yellow"),
      shape("M-2 62V42Q26 8 56 20Q84 26 102 48V62Z", "green"),
      rect(43, 14, 14, 9, "cream"), roof(39, 15, 22, 5, 5), rect(46, 6, 8, 5, "cream"), roof(43, 7, 14, 5, 4),
      rect(0, 60, 100, 40, "sky"),
      *[poly([(x - 4, 60), (x + 4, 60), (x + 6, 85), (x - 6, 85)], "roof") for x in (18, 39.3, 60.7, 82)],
      line("M-2 62Q8 50 18 62Q28.6 36 39.3 62Q50 36 60.7 62Q71.4 36 82 62Q92 50 102 62", 6.5, "brown"),
      line("M-2 55.5Q8 43.5 17 54.5M19 54.5Q28.6 29.5 38.3 54.5M40.3 54.5Q50 29.5 59.7 54.5M61.7 54.5Q71.4 29.5 81 54.5M83 54.5Q92 43.5 102 55.5", 2.4, "orange"),
      shape("M-2 92Q40 84 102 94V100H-2Z", "cream"), wave(24, 76, 9), wave(45.5, 80, 9), wave(67, 76, 9), wave(2, 78, 8), wave(90, 80, 8))

scene("l33_06", "彌山", ["彌山", "弥山", "Mount Misen", "Mt. Misen", "獅子岩展望台"], "山頂的大岩石群和瞭望台，下面是小島",
      bg("sky"),
      rect(0, 44, 100, 56, "night"),
      shape("M56 50Q66 34 76 42Q86 35 94 50Z", "green"), shape("M80 62Q90 53 104 62Z", "green"), shape("M52 58Q58 52 66 58Z", "green"),
      wave(76, 55, 12, "sky"), wave(70, 68, 12, "sky"),
      shape("M-2 70Q40 62 62 78Q84 80 102 88V100H-2Z", "green"),
      poly([(-2, 90), (-2, 50), (6, 42), (26, 40), (40, 46), (44, 62), (40, 90)], "cream"), poly([(-2, 66), (10, 60), (24, 64), (30, 90), (-2, 90)], "roof"),
      poly([(30, 92), (32, 68), (42, 58), (58, 60), (66, 72), (66, 92)], "cream"), poly([(48, 92), (46, 76), (56, 70), (66, 74), (66, 92)], "roof"),
      poly([(64, 96), (66, 84), (76, 77), (88, 80), (94, 96)], "cream"), poly([(80, 96), (79, 86), (88, 81), (94, 96)], "roof"),
      line("M20 48L24 56L34 58M40 68L44 76", 2.2, "roof"),
      rect(4, 24, 34, 17, "brown"), rect(7, 27, 28, 8, "yellow"), line("M14 26V36M21 26V36M28 26V36", 2.2, "brown"), roof(-2, 25, 46, 10, 13, "roof"), line("M0 38H42", 3, "orange"))

# ---------- 34 宮古島 ----------

scene("l34_01", "伊良部大橋", ["伊良部大橋", "伊良部大桥", "Irabu Bridge", "Irabu Ohashi"], "在藍綠色海上彎曲、中間隆起的長橋",
      bg("yellow"),
      rect(0, 34, 100, 66, "sky"), rect(0, 34, 100, 7, "night"),
      shape("M-2 64Q18 56 40 64Q58 72 34 78Q14 84 -2 78Z", "leaf"), shape("M102 84Q84 82 72 92Q70 98 76 102H102Z", "leaf"),
      shape("M-2 36Q12 22 36 35V38H-2Z", "green"),
      line("M50 42V52M60 44V60M71 48V68", 3.6, "brown"), line("M38 43V49M86 60V80", 3, "brown"), line("M74 82V94M54 88V100M30 92V102", 4, "brown"),
      line("M14 39Q32 45 42 41Q54 28 68 42Q104 62 90 72Q74 84 26 92L-6 96", 7.5, "cream"),
      line("M14 39Q32 45 42 41Q54 28 68 42Q104 62 90 72Q74 84 26 92L-6 96", 2, "roof"),
      wave(8, 52, 14), wave(20, 70, 12), wave(56, 70, 10), wave(4, 84, 12), wave(84, 50, 10))

scene("l34_03", "東平安名崎", ["東平安名崎", "东平安名崎", "東平安名岬", "平安名埼灯台", "Higashi-Hennazaki", "Higashihennazaki"], "伸進海裡的細長海岬和白色燈塔",
      bg("sky"),
      rect(0, 40, 100, 60, "night"),
      shape("M-2 74Q24 58 44 62Q60 52 76 56Q92 54 93 62L88 70Q70 68 58 76Q36 82 26 102H-2Z", "cream"),
      shape("M-2 70Q24 54 44 58Q60 48 76 52Q90 50 90 57Q86 62 74 62Q60 64 50 72Q28 76 16 102H-2Z", "leaf"),
      line("M-2 90Q18 70 46 65Q58 58 72 57", 3, "cream"),
      rect(62, 50, 16, 7, "cream"), shape("M71 57L73 22H83L85 57Z", "cream"), rect(69, 19, 18, 4.5, "roof"), rect(74, 11, 8, 9, "yellow"), roof(71, 12, 14, 6, 5, "roof"),
      rect(76, 32, 4, 6, "night"), rect(76, 44, 4, 6, "night"),
      *[oval(x, y, a, b, "brown") for x, y, a, b in ((48, 86, 5, 3), (62, 90, 6, 3.5), (76, 80, 4.5, 2.8), (90, 88, 5, 3), (10, 50, 5, 2.5), (28, 50, 4, 2.2))],
      line("M42 91H54M56 96H70M71 85H82M85 93H97M5 54H16", 2, "sky"))

scene("l34_04", "池間大橋", ["池間大橋", "池间大桥", "Ikema Bridge", "Ikema Ohashi"], "筆直的長橋跨過藍綠色珊瑚礁海",
      bg("cream"),
      oval(70, 16, 13, 5, "sky"), oval(80, 12, 10, 6, "sky"),
      rect(0, 34, 100, 66, "sky"), rect(0, 34, 100, 9, "night"),
      shape("M-2 36Q10 26 34 30Q42 32 46 36Z", "green"),
      shape("M4 58Q20 50 40 58Q48 66 30 68Q8 68 4 58ZM60 94Q76 86 102 90V102H62Z", "leaf"),
      *[poly([(x - w, y), (x + w, y), (x + w * .5, y + h * .45), (x + w * .5, y + h), (x - w * .5, y + h), (x - w * .5, y + h * .45)], "brown")
        for x, y, w, h in ((33, 40, 2, 6), (42, 44, 2.6, 9), (53, 49, 3.5, 13), (67, 56, 5, 18), (87, 66, 7, 26))],
      shape("M20 35L102 62V76L20 38Z", "roof"), shape("M20 33L102 52V64L20 36.5Z", "cream"), line("M24 34.5L102 57.5", 1.6, "orange"),
      shape("M-2 78Q18 66 36 78Q52 84 58 102H-2Z", "green"), shape("M-2 92Q20 84 42 102H-2Z", "leaf"),
      wave(8, 50, 12), wave(62, 82, 12), wave(48, 72, 9), wave(76, 46, 14))

scene("l34_05", "砂山海灘", ["砂山海灘", "砂山海滩", "砂山ビーチ", "Sunayama Beach"], "白沙灘上的天然石拱門，拱門裡是海",
      bg("sky"),
      rect(0, 46, 100, 36, "night"), rect(0, 62, 100, 20, "sky"), wave(88, 54, 10, "sky"), wave(42, 56, 14, "sky"), wave(90, 68, 9),
      shape("M-2 86V22Q24 8 54 14Q82 14 88 34Q92 60 86 86H66Q72 66 62 54Q52 46 42 54Q32 64 36 86Z", "orange"),
      line("M8 50Q14 60 10 74M22 44Q28 48 24 60M44 36Q56 30 66 38M78 48Q82 60 78 74", 3, "brown"),
      shape("M-2 40V14Q14 4 32 9Q52 2 68 10Q92 12 92 38Q84 44 80 32Q72 36 66 24Q58 30 50 22Q42 34 34 24Q26 40 18 30Q10 48 -2 40Z", "green"),
      shape("M-2 82Q30 74 58 82Q80 76 102 82V100H-2Z", "cream"),
      line("M38 72Q52 68 66 72", 2.6, "cream"), line("M20 92Q34 88 46 92M62 93Q74 89 86 93", 2.4, "yellow"))

# ---------- 35 重慶 ----------

scene("l35_03", "長江索道", ["長江索道", "长江索道", "Yangtze River Cableway", "Yangtze Cableway"], "跨過江面的方形紅色車廂",
      bg("cream"),
      rect(0, 38, 14, 40, "roof"), rect(10, 24, 13, 54, "night"), rect(22, 46, 11, 32, "brown"),
      rect(88, 32, 14, 46, "night"), rect(78, 20, 12, 58, "roof"), rect(68, 44, 11, 34, "brown"),
      *[rect(x, y, 3, 3.5, "yellow") for x, y in ((3, 46), (3, 56), (13, 32), (13, 42), (18, 52), (25, 54), (82, 28), (82, 38), (92, 42), (92, 54), (72, 52))],
      rect(0, 62, 100, 14, "green"), rect(0, 74, 100, 26, "orange"), wave(6, 82, 14, "yellow", 2.8), wave(78, 84, 16, "yellow", 2.8), wave(12, 93, 20, "yellow", 2.8), wave(66, 94, 16, "yellow", 2.8),
      line("M-2 6L102 18M-2 12L102 24", 2.2, "brown"),
      line("M42 14H60M51 15L42 34M51 15L60 34", 3.5, "brown"),
      rect(26, 34, 50, 34, "brick"), rect(26, 34, 50, 5, "yellow"),
      *[rect(x, 43, 9.5, 12, "sky") for x in (30, 41.5, 53, 64)], rect(26, 60, 50, 3, "cream"))

scene("l35_04", "來福士廣場", ["來福士", "来福士", "Raffles City", "朝天門", "朝天门"], "船帆形高樓群，頂上橫著一條玻璃空橋",
      bg("night"),
      *[shape(f"M{a} 80Q{b} 50 {c} {t}L{d} {t + 3}Q{e} 52 {f} 80Z", ink) for a, b, c, d, e, f, t, ink in (
          (36, 34, 39, 45, 44, 45, 36, "roof"), (55, 56, 55, 61, 66, 64, 36, "roof"),
          (3, 1, 8, 15, 14, 14, 40, "sky"), (18, 16, 22, 30, 29, 29, 34, "sky"))],
      shape("M97 80Q99 50 92 40L85 43Q86 52 86 80Z", "sky"), shape("M82 80Q84 50 78 34L70 37Q71 52 71 80Z", "sky"),
      line("M20 32H80", 8, "yellow"), line("M20 32H80", 2, "orange"),
      shape("M34 80Q30 40 40 9L48 14Q46 46 48 80Z", "cream"), shape("M66 80Q70 40 60 9L52 14Q54 46 52 80Z", "cream"),
      line("M40 26L45.5 28M38 40L45 41M37 54H45M37 67H45M60 26L54.5 28M62 40L55 41M63 54H55M63 67H55", 2, "orange"),
      line("M7 52H12M6 64H11M21 48H27M21 62H26M93 52H88M94 64H89M79 48H73M79 62H74", 1.8, "night"),
      rect(0, 78, 100, 7, "yellow"), rect(0, 85, 100, 15, "orange"), shape("M-2 85H50L44 102H-2Z", "green"),
      wave(8, 92, 14, "leaf"), wave(24, 97, 10, "leaf"), wave(64, 92, 18, "yellow"))

scene("l35_05", "解放碑", ["解放碑", "Jiefangbei", "People's Liberation Monument", "Liberation Monument"], "百貨高樓中間的八角碑塔，頂端有鐘",
      bg("sky"),
      rect(4, 18, 22, 72, "night"), rect(76, 8, 20, 82, "night"), rect(-2, 44, 32, 46, "roof"), rect(70, 40, 32, 50, "roof"),
      rect(2, 50, 23, 15, "orange"), rect(75, 46, 22, 16, "leaf"), rect(75, 68, 22, 9, "yellow"), rect(2, 71, 23, 8, "brick"),
      shape("M36 88L40 34H60L64 88Z", "cream"),
      line("M45.5 42L43.5 82M54.5 42L56.5 82", 4, "brick"),
      rect(34, 31, 32, 5, "brown"), rect(38, 15, 24, 17, "cream"), oval(50, 23.5, 6.5, 6.5, "yellow"), line("M50 19.5V23.5L53 25", 1.8, "brown"),
      roof(35, 16, 30, 5, 6, "brown"), rect(46, 6, 8, 6, "cream"), line("M50 6V1", 2, "brown"),
      rect(28, 84, 44, 6, "cream"), rect(0, 89, 100, 11, "yellow"), rect(22, 89, 56, 5, "roof"))

scene("l35_06", "大足石刻", ["大足石刻", "大足石窟", "寶頂山", "宝顶山", "Dazu Rock"], "木簷下整排的彩色石刻立像",
      bg("sky"),
      shape("M-2 18Q20 4 50 10Q82 2 102 16V40H-2Z", "green"),
      rect(0, 26, 100, 66, "orange"),
      *[p for x in (33.3, 66.7) for y in (44, 58, 72) for p in (oval(x, y, 4.8, 5.5, "brown"), oval(x, y - 1.5, 1.7, 1.9, "yellow"), oval(x, y + 3, 3, 2.5, "yellow"))],
      *[p for x, robe, halo, trim in ((16.5, "green", "yellow", "yellow"), (50, "brick", "leaf", "yellow"), (83.5, "night", "yellow", "sky")) for p in (
          oval(x, 42, 11.5, 11.5, halo), oval(x, 42, 8, 8, "brown"),
          shape(f"M{n(x - 5)} 50H{n(x + 5)}Q{n(x + 11)} 52 {n(x + 11)} 62L{n(x + 9)} 88H{n(x - 9)}L{n(x - 11)} 62Q{n(x - 11)} 52 {n(x - 5)} 50Z", robe),
          oval(x, 35, 4, 3.5, "orange"), oval(x, 42.5, 5, 6.5, "cream"),
          line(f"M{n(x - 5)} 54Q{n(x)} 66 {n(x + 5)} 54M{n(x - 4)} 70V86M{n(x + 4)} 70V86", 2, trim))],
      shape("M-2 14H102V25L98 28H2L-2 25Z", "roof"), line("M8 17V25M20 17V25M32 17V25M44 17V25M56 17V25M68 17V25M80 17V25M92 17V25", 2, "brown"),
      line("M0 29H100", 3, "brown"),
      rect(0, 88, 100, 12, "roof"), line("M0 88H100", 3, "yellow"))

scene("l35_07", "磁器口古鎮", ["磁器口", "Ciqikou", "瓷器口"], "木造老屋夾著石板坡道，通到江邊",
      bg("sky"),
      shape("M20 44Q36 28 50 36Q66 26 82 44Z", "leaf"), rect(20, 42, 60, 14, "orange"), wave(42, 47, 14, "yellow", 2),
      shape("M42 53H58L106 104H-6Z", "cream"),
      line("M39 60H61M34 68H66M29 77H71M23 88H77M50 53V60M44 60V68M57 60V68M50 68V77M38 77L36 88M62 77L64 88M50 88V100", 1.8, "roof"),
      *[p for s in (-1, 1) for p in (
          poly([(50 + s * 52, 22), (50 + s * 10, 40), (50 + s * 10, 56), (50 + s * 52, 104)], "cream"),
          line(path([(50 + s * 46, 20), (50 + s * 46, 96)]) + path([(50 + s * 33, 28), (50 + s * 33, 82)]) + path([(50 + s * 22, 34), (50 + s * 22, 69)]) + path([(50 + s * 12, 38), (50 + s * 12, 58)]) + path([(50 + s * 52, 52), (50 + s * 10, 48)]), 3.4, "brown"),
          poly([(50 + s * 44.5, 56), (50 + s * 35, 55), (50 + s * 35, 80), (50 + s * 44.5, 91)], "brown"),
          poly([(50 + s * 31, 54), (50 + s * 24, 53), (50 + s * 24, 68), (50 + s * 31, 76)], "brown"),
          poly([(50 + s * 52, 6), (50 + s * 6, 34), (50 + s * 6, 40), (50 + s * 52, 25)], "roof"),
          poly([(50 + s * 52, 46), (50 + s * 14, 45.5), (50 + s * 14, 49), (50 + s * 52, 56)], "roof"))],
      line("M79 57V60M22 57V60", 2, "yellow"), rect(74.5, 60, 9, 13, "brick"), rect(17.5, 60, 9, 13, "brick"),
      shape("M40 47H60L56 52H44Z", "brown"))

# ---------- 36 成都 ----------

scene("l36_02", "寬窄巷子", ["寬窄巷子", "宽窄巷子", "寬巷子", "窄巷子", "Kuanzhai"], "青灰磚牆的門樓前擺著竹椅和蓋碗茶",
      bg("leaf"),
      rect(0, 26, 100, 54, "roof"), rect(0, 22, 100, 6, "cream"),
      line("M4 36H14M20 36H30M10 46H22M2 56H12M4 66H14M88 36H98M92 46H100M86 56H96M92 66H100", 2, "cream"),
      rect(34, 18, 48, 62, "cream"), rect(40, 34, 36, 46, "brown"), rect(43, 42, 14, 38, "brick"), rect(59, 42, 14, 38, "brick"),
      line("M50 46V60M43 53H57M66 46V60M59 53H73", 1.8, "yellow"), rect(42, 36, 32, 5, "yellow"),
      line("M39 25L43 30L47 25L51 30L55 25L59 30L63 25L67 30L71 25L75 30", 2, "roof"),
      eave(58, 18, 34, 10, 22, "brown", 5), line("M34 7H82", 3.5, "orange"),
      rect(0, 80, 100, 20, "cream"),
      # 竹椅
      line("M10 48Q24 42 36 50M10 48L13 92M36 50L38 92M13 72H46V93M38 72L46 72M11 60H37", 4.2, "yellow"),
      line("M18 47L19 71M25 46.5V71M31 48V71", 2.6, "orange"), line("M12 72H47", 5.5, "orange"),
      # 小桌和蓋碗
      rect(60, 78, 34, 5, "brown"), line("M65 82L63 97M89 82L91 97", 4, "brown"),
      oval(77, 77, 11, 2.6, "sky"), shape("M68 66H86Q85 76 77 76Q69 76 68 66Z", "cream"), line("M72 71H82", 2, "night"), shape("M69 65Q77 57 85 65Z", "sky"), oval(77, 60, 2.2, 2, "night"))

scene("l36_03", "錦里、武侯祠", ["錦里", "锦里", "武侯祠", "Jinli", "Wuhou Shrine", "Wuhou Temple"], "紅色長牆、竹子和一串紅燈籠",
      bg("leaf"),
      shape("M40 58H60L84 102H16Z", "cream"), line("M37 66H63M32 76H68M25 89H75", 1.8, "roof"),
      *[line(f"M{x} {y}Q{x + d} 20 {x + 2 * d} -4", w, "green") for x, y, d, w in ((44, 60, 1, 3), (50, 58, 0, 3), (56, 60, -1, 3), (36, 56, 2, 4), (64, 56, -2, 4), (24, 50, 3, 4.5), (76, 50, -3, 4.5))],
      *[shape(f"M{x} {y}Q{x + dx * .5 + 3:g} {y + dy * .5 - 5:g} {x + dx} {y + dy}Q{x + dx * .5 - 2:g} {y + dy * .5 + 3:g} {x} {y}Z", "green")
        for x, y, dx, dy in ((26, 30, -16, 5), (28, 38, 14, 7), (74, 30, 16, 5), (72, 38, -14, 7), (50, 44, 12, 6), (50, 48, -12, 6))],
      shape("M-2 34L40 52V62L-2 100Z", "brick"), shape("M102 34L60 52V62L102 100Z", "brick"),
      shape("M-2 26L41 49V54L-2 40Z", "roof"), shape("M102 26L59 49V54L102 40Z", "roof"),
      line("M-2 92L40 60M102 92L60 60", 2.5, "brown"),
      line("M-2 6Q50 26 102 6", 2, "brown"),
      *[p for x, y, r in ((13, 21, 9), (37.5, 26, 9), (62.5, 26, 9), (87, 21, 9)) for p in (
          line(f"M{x} {n(y - r - 5)}V{n(y + r + 6)}", 2, "yellow"), oval(x, y, r, r * .9, "brick"), line(f"M{n(x - 4)} {n(y - r * .85)}H{n(x + 4)}M{n(x - 4)} {n(y + r * .85)}H{n(x + 4)}", 2.6, "yellow"),
          line(f"M{x} {n(y - 5)}V{n(y + 5)}", 2, "orange"))])

scene("l36_05", "樂山大佛", ["樂山大佛", "乐山大佛", "Leshan Giant Buddha", "Leshan Buddha"], "江邊紅色岩壁裡的大佛輪廓、棧道和小船",
      bg("sky"),
      # 岩壁中間往內鑿的凹龕
      rect(18, 12, 64, 78, "brown"),
      # 大佛：跟岩壁同一塊紅石、同樣高，雙手放膝的坐姿輪廓，不畫臉
      shape("M43 26H57V34Q71 35 76 46L80 62H20L24 46Q29 35 43 34Z", "brick"),
      shape("M21 90V64Q21 54 33 54Q46 54 46 64V74H54V64Q54 54 67 54Q79 54 79 64V90H56V84H44V90Z", "brick"),
      rect(37.5, 18, 4, 15, "brick"), rect(58.5, 18, 4, 15, "brick"), oval(50, 21, 10, 11.5, "brick"),
      shape("M38.5 20Q37 9 44 7Q46 3 50 3Q54 3 56 7Q63 9 61.5 20Q57 13.5 50 13.5Q43 13.5 38.5 20Z", "roof"),
      line("M40 37Q50 52 60 37M33 44Q31 50 32 55M67 44Q69 50 68 55M33 66V84M67 66V84", 2, "orange"),
      # 兩側岩壁和崖頂的樹
      shape("M-2 90V12Q10 6 22 12L19 40L23 62L18 90Z", "orange"), shape("M102 90V12Q90 6 78 12L81 40L77 62L82 90Z", "orange"),
      *[oval(x, y, rx, ry, "green") for x, y, rx, ry in ((4, 10, 16, 11), (21, 6, 12, 9), (96, 10, 16, 11), (79, 6, 12, 9))],
      # 左邊岩層，右邊之字棧道
      line("M2 34H12M5 48H15M2 62H12M4 76H13", 2.4, "brick"),
      line("M98 28L87 36L98 44L87 52L98 60L87 68L98 76L88 84", 2.6, "cream"),
      rect(0, 88, 100, 12, "night"), line("M8 94H24M74 95H90", 2.4, "sky"),
      shape("M42 93H58L56 97.5H44Z", "cream"), rect(46, 90, 8, 3.4, "yellow"))

scene("l36_06", "都江堰", ["都江堰", "Dujiangyan", "安瀾橋", "安澜桥", "安瀾索橋", "魚嘴分水堤"], "江中魚嘴形的分水堤和長吊橋",
      bg("leaf"),
      shape("M-2 40V22Q18 4 40 18Q62 2 102 22V40Z", "green"),
      shape("M-2 36H102V102H-2Z", "sky"),
      shape("M-2 58Q8 70 8 102H-2ZM102 58Q92 70 92 102H102Z", "leaf"),
      shape("M24 40H76Q80 60 68 76Q58 90 50 90Q42 90 32 76Q20 60 24 40Z", "roof"),
      shape("M30 40H70Q74 58 63 71Q55 80 50 80Q45 80 37 71Q26 58 30 40Z", "leaf"),
      oval(40, 62, 6, 7, "green"), oval(60, 62, 6, 7, "green"), oval(50, 69, 6, 7, "green"),
      line("M27 80Q38 97 50 97Q62 97 73 80", 3.5, "cream"),
      line("M15 58Q14 72 20 86M85 58Q86 72 80 86", 2.6, "cream"),
      line("M2 24Q26 50 50 34Q74 50 98 24", 2.6, "brown"), line("M2 42Q26 56 50 46Q74 56 98 42", 5.5, "brick"),
      line("M10 31V44M18 37V48M26 40V50M34 40V50M66 40V50M74 40V50M82 37V48M90 31V44", 2, "brown"),
      *[p for x, y, k in ((3, 46, 1), (50, 50, 1.15), (97, 46, 1)) for p in (rect(x - 7 * k, y - 20 * k, 14 * k, 22 * k, "cream"), rect(x - 3.5 * k, y - 13 * k, 7 * k, 15 * k, "brown"), eave(x, y - 19 * k, 14 * k, 9 * k, 3 * k, "brown", 3))])

scene("l36_07", "安順廊橋", ["安順廊橋", "安顺廊桥", "安順橋", "Anshun Bridge"], "三個拱的石橋，上面是亮金燈的兩層樓閣",
      bg("night"),
      rect(4, 22, 13, 40, "roof"), rect(84, 16, 12, 46, "roof"), *[rect(x, y, 3, 3, "yellow") for x, y in ((7, 28), (12, 36), (87, 23), (91, 32))],
      rect(18, 42, 64, 11, "orange"), rect(30, 26, 40, 10, "orange"),
      *[rect(x, 43, 5, 9, "yellow") for x in (22, 31, 40, 55, 64, 73)], *[rect(x, 28, 5, 8, "yellow") for x in (34, 43, 52, 61)], rect(47, 43, 6, 10, "brown"),
      eave(50, 42, 42, 7, 28, "brick", 4), eave(50, 27, 28, 8, 15, "brick", 4), line("M35 18.5H65M23 35.5H77", 2.8, "yellow"),
      shape("M-2 60Q14 52 30 52H70Q86 52 102 60V78H-2Z", "cream"),
      shape("M4 78Q6 62 16.5 62Q27 62 29 78Z", "night"), shape("M34 78Q36 58 50 58Q64 58 66 78Z", "night"), shape("M71 78Q73 62 83.5 62Q94 62 96 78Z", "night"),
      line("M4 78Q6 62 16.5 62Q27 62 29 78M34 78Q36 58 50 58Q64 58 66 78M71 78Q73 62 83.5 62Q94 62 96 78", 2.2, "yellow"),
      rect(0, 78, 100, 22, "night"),
      line("M22 84H42M58 84H78M34 90H66M44 96H56M4 88H14M86 88H96", 2.8, "orange"), line("M46 84H54M20 95H30M72 95H82", 2.8, "yellow"))

# ---------- 37 雲南 ----------

scene("l37_01", "麗江古城", ["麗江古城", "丽江古城", "大研古鎮", "大研古城", "束河古鎮", "Old Town of Lijiang", "Lijiang Old Town", "Lijiang Ancient Town"], "雪山下的灰瓦木屋、水車和小水渠",
      bg("sky"),
      shape("M-2 50L16 24L26 32L46 6L60 24L70 16L102 50Z", "night"),
      shape("M46 6L60 24L55 31L49 25L43 32L36 26L33 23ZM70 16L82 28L75 33L69 27L64 29L60 24ZM16 24L26 32L19 37L15 32L9 34Z", "cream"),
      rect(0, 46, 100, 36, "green"),
      rect(0, 52, 40, 30, "brick"), rect(4, 60, 32, 22, "brown"), *[rect(x, 63, 7, 13, "yellow") for x in (7, 16.5, 26)],
      shape("M-2 36H34L48 52L45 56H-2Z", "roof"), line("M-2 36H34", 3.5, "cream"), line("M10 40V52M20 40V52M30 41L33 52", 1.8, "brown"),
      rect(66, 50, 36, 32, "brick"), rect(88, 60, 12, 22, "brown"),
      shape("M102 34H72L58 50L61 54H102Z", "roof"), line("M72 34H102", 3.5, "cream"), line("M94 38V50M84 38V50M75 39L72 50", 1.8, "brown"),
      rect(0, 80, 100, 20, "cream"), line("M4 87H16M10 95H20", 2.2, "roof"),
      shape("M40 80H102V95Q64 92 48 102H24Q32 86 40 80Z", "sky"), line("M52 87Q42 91 36 99M96 89Q80 86 68 91", 2.4, "cream"),
      ring(68, 66, 19, 19, 4.5, "brown"), ring(68, 66, 11, 11, 2.4, "yellow"),
      line("".join(path([(68 + 4 * math.cos(a), 66 + 4 * math.sin(a)), (68 + 21 * math.cos(a), 66 + 21 * math.sin(a))]) for a in [math.radians(i * 45 + 10) for i in range(8)]), 3, "yellow"),
      oval(68, 66, 4, 4, "yellow"))

scene("l37_02", "玉龍雪山", ["玉龍雪山", "玉龙雪山", "藍月谷", "蓝月谷", "Jade Dragon Snow Mountain", "Blue Moon Valley", "雲杉坪"], "一排尖雪峰，前面是藍色梯狀水池",
      bg("orange"),
      shape("M-4 58L8 36L16 42L30 18L38 28L48 8L60 28L68 20L80 38L88 32L104 58Z", "night"),
      shape("M48 8L60 28L55 34L50 26L46 36L41 28L38 28ZM30 18L38 28L34 38L30 30L24 38L20 35ZM68 20L80 38L74 40L70 32L66 38L60 28ZM8 36L16 42L10 48L5 44ZM88 32L97 46L92 48L87 42L82 41Z", "cream"),
      shape("M-2 60Q10 50 24 56Q40 48 56 55Q76 48 102 58V70H-2Z", "green"),
      rect(0, 62, 100, 38, "leaf"),
      *[p for x, y, a, b in ((30, 68, 24, 6), (74, 69, 24, 6), (4, 80, 22, 7), (50, 81, 27, 7.5), (98, 81, 22, 7), (24, 95, 28, 8), (80, 95, 28, 8)) for p in (
          oval(x, y + 3.5, a, b, "cream"), oval(x, y, a, b, "sky"))],
      line("M20 68H34M66 70H78M42 81H58M14 94H30M72 95H86", 2, "cream"),
      shape("M2 74L9 52L16 74Z", "green"), shape("M86 74L92 54L99 74Z", "green"))

scene("l37_03", "崇聖寺三塔（大理）", ["崇聖寺三塔", "崇圣寺三塔", "大理三塔", "崇聖寺", "崇圣寺", "Three Pagodas", "Chongsheng"], "中間高、兩旁矮的三座白塔",
      bg("orange"),
      shape("M-2 60L10 40Q22 28 34 38Q50 20 66 36Q82 24 102 46V80H-2Z", "night"),
      shape("M42 80V68L40.5 40Q42 18 47 12H53Q58 18 59.5 40L58 68V80Z", "cream"),
      *[line(f"M{n(50 - w)} {y}H{n(50 + w)}", 1.7, "orange") for y, w in ((15, 4), (19, 6), (23, 7.2), (27, 8), (31, 8.8), (35, 9.3), (39, 9.7), (43, 9.7), (47, 9.7), (51, 9.5), (55, 9.2), (59, 9), (63, 8.6), (67, 8.3))],
      line("M50 12V4", 2.6, "brown"), oval(50, 7, 2.4, 2.4, "yellow"), rect(47, 72, 6, 8, "brown"),
      *[p for x in (16, 84) for p in (
          shape(f"M{x - 5} 80L{x - 6} 56Q{x - 5} 40 {x - 2} 36H{x + 2}Q{x + 5} 40 {x + 6} 56L{x + 5} 80Z", "cream"), line(f"M{x} 36V29", 2.2, "brown"),
          *[line(f"M{n(x - w)} {y}H{n(x + w)}", 1.7, "orange") for y, w in ((40, 3.5), (45, 5), (50, 6), (55, 6.5), (60, 6.5), (65, 6.3), (70, 6))])],
      rect(0, 80, 100, 20, "leaf"), oval(30, 80, 9, 7, "green"), oval(70, 80, 9, 7, "green"), oval(2, 80, 7, 6, "green"), oval(98, 80, 7, 6, "green"),
      shape("M42 80H58L66 100H34Z", "cream"))

scene("l37_04", "洱海", ["洱海", "雙廊古鎮", "双廊古镇", "雙廊", "双廊", "喜洲古鎮", "喜洲古镇", "Erhai"], "大湖邊的白牆灰瓦房子，後面是長長的蒼山",
      bg("yellow"),
      shape("M-2 50V28Q10 18 22 24Q36 10 50 20Q64 10 78 20Q90 14 102 24V50Z", "green"),
      line("M-2 37Q16 32 34 37M28 40Q56 34 74 38M66 34Q84 31 102 35", 4.5, "cream"),
      rect(0, 48, 100, 52, "night"),
      wave(8, 55, 16, "sky"), wave(36, 56, 12, "sky"), wave(18, 65, 10, "sky"), wave(4, 74, 12, "sky"), wave(28, 74, 9, "sky"),
      shape("M34 102Q42 86 102 84V102Z", "leaf"),
      rect(46, 70, 26, 21, "cream"), rect(50, 73, 20, 3, "sky"), rect(53, 80, 7, 11, "brown"), eave(57, 70, 17, 8, 10, "roof", 5),
      rect(68, 60, 34, 32, "cream"), eave(88, 60, 25, 10, 15, "roof", 5),
      rect(72, 65, 30, 4, "sky"), rect(74, 73, 7, 7, "brown"), rect(92, 73, 7, 7, "brown"), rect(83, 78, 7.5, 14, "brick"),
      shape("M4 88H32L27 95H9Z", "orange"), shape("M9 88Q18 76 27 88Z", "brick"))

scene("l37_05", "石林", ["石林風景區", "石林风景区", "昆明石林", "雲南石林", "石林景區", "阿诗玛", "阿詩瑪", "石林", "Stone Forest", "Shilin Stone"], "一大片直立的灰色尖石柱",
      bg("cream"),
      *[poly(p, "sky") for p in (((0, 60), (2, 34), (8, 28), (13, 36), (16, 60)), ((28, 60), (30, 26), (36, 20), (41, 30), (44, 60)), ((60, 60), (61, 30), (66, 22), (72, 30), (74, 60)), ((82, 60), (84, 32), (92, 24), (100, 34), (102, 60)))],
      rect(0, 56, 100, 30, "sky"),
      *[p for x, w, t in ((-4, 20, 44), (17, 14, 26), (32, 17, 38), (50, 13, 16), (64, 18, 36), (83, 21, 28)) for p in (
          poly([(x, 92), (x + 1, t + 16), (x + w * .22, t + 5), (x + w * .5, t), (x + w * .66, t + 8), (x + w * .86, t + 11), (x + w, t + 24), (x + w + 1, 92)], "roof"),
          line(path([(x + w * .36, t + 16), (x + w * .33, 82)]) + path([(x + w * .68, t + 24), (x + w * .7, 74)]), 1.9, "cream"))],
      *[p for x, w, t in ((6, 15, 62), (26, 12, 56), (44, 16, 60), (74, 14, 60)) for p in (
          poly([(x, 96), (x + 1, t + 12), (x + w * .4, t), (x + w * .75, t + 7), (x + w, t + 18), (x + w, 96)], "night"),
          line(path([(x + w * .5, t + 14), (x + w * .48, 88)]), 1.9, "sky"))],
      shape("M-2 92Q10 82 22 90Q36 82 48 91Q64 82 78 90Q90 82 102 90V102H-2Z", "green"),
      oval(14, 94, 6, 4, "brick"), oval(66, 95, 7, 4, "brick"))

scene("l37_06", "香格里拉松贊林寺", ["松贊林寺", "松赞林寺", "噶丹松贊林", "噶丹松赞林", "Songzanlin", "Sumtseling"], "湖邊山坡上層層的藏寺，屋頂是金色",
      bg("sky"),
      shape("M-2 62V44Q22 20 50 22Q78 20 102 44V62Z", "leaf"),
      rect(38, 20, 24, 24, "brick"), rect(18, 28, 18, 20, "brick"), rect(64, 28, 18, 20, "brick"),
      rect(38, 34, 24, 12, "cream"), rect(18, 40, 18, 9, "cream"), rect(64, 40, 18, 9, "cream"),
      eave(50, 20, 17, 9, 8, "yellow", 4), eave(27, 28, 13, 7, 6, "yellow", 3), eave(73, 28, 13, 7, 6, "yellow", 3),
      line("M50 11V5", 2.6, "orange"),
      *[rect(x, y, 3.5, 5, "brown") for x, y in ((42, 38), (48.2, 38), (54.5, 38), (22, 43), (29, 43), (68, 43), (75, 43))],
      *[p for x, y, w, h in ((4, 48, 17, 20), (24, 50, 15, 18), (42, 48, 16, 20), (61, 50, 15, 18), (79, 48, 17, 20), (-4, 60, 16, 12), (14, 60, 15, 12), (32, 61, 16, 11), (52, 61, 15, 11), (70, 60, 16, 12), (88, 60, 16, 12)) for p in (
          rect(x, y, w, h, "cream"), rect(x, y, w, 2.6, "brick"), rect(x + 3, y + 5, 3, 4, "brown"), rect(x + w - 6, y + 5, 3, 4, "brown"))],
      rect(0, 71, 100, 5, "green"), rect(0, 75, 100, 25, "night"),
      line("M40 80H60M26 85H44M56 85H74", 3, "yellow"), line("M10 82H20M80 82H90M36 91H64", 2.6, "cream"),
      shape("M-2 102V92Q12 86 26 102ZM102 102V90Q88 88 78 102Z", "green"))


def gull(x, y, k, flip=1):
    """飛的紅嘴鷗"""
    def p(dx, dy):
        return f"{n(x + dx * k * flip)} {n(y + dy * k)}"
    return [shape(f"M{p(-3, 0)}Q{p(-12, -16)} {p(-26, -13)}Q{p(-16, -6)} {p(-9, 5)}Z", "cream"), shape(f"M{p(-26, -13)}L{p(-18, -13.5)}L{p(-19, -9)}Z", "brown"),
            shape(f"M{p(1, 0)}Q{p(4, -20)} {p(19, -24)}Q{p(14, -10)} {p(9, 3)}Z", "cream"), shape(f"M{p(19, -24)}L{p(11, -20.5)}L{p(15.5, -15)}Z", "brown"),
            shape(f"M{p(-14, 8)}Q{p(-4, -3)} {p(12, -2)}Q{p(18, -3)} {p(18, 2)}Q{p(12, 8)} {p(-14, 8)}Z", "cream"),
            shape(f"M{p(17, -1)}L{p(24, 2)}L{p(17, 3.5)}Z", "brick")]


scene("l37_07", "滇池海鷗", ["滇池", "海埂大壩", "海埂大坝", "海埂公園", "海埂公园", "紅嘴鷗", "红嘴鸥", "Dianchi", "Dian Lake"], "湖邊石堤上的紅嘴鷗",
      bg("sky"),
      shape("M-2 52Q14 40 28 46Q44 32 58 42Q76 34 102 48V54H-2Z", "green"),
      rect(0, 52, 100, 48, "night"), wave(6, 60, 14, "sky"), wave(78, 62, 14, "sky"), wave(30, 68, 10, "sky"),
      *gull(30, 32, 1.05), *gull(80, 24, .7, -1), *gull(56, 12, .420),
      rect(0, 82, 100, 18, "roof"), rect(0, 81, 100, 7, "cream"), line("M10 94H26M40 94H54M68 94H86", 2.2, "cream"),
      line("M62 72V82M69 72V82", 2.6, "brick"),
      shape("M36 74L52 62Q58 54 68 54Q70 44 79 44Q88 45 87 54Q86 74 66 76Q52 78 36 74Z", "cream"),
      shape("M34 75L50 62Q62 58 70 64Q62 74 34 75Z", "roof"), shape("M86 48L97 52L86 55Z", "brick"),
      oval(81, 50, 1.9, 1.9, "brown"), line("M73.5 51V54", 2.2, "roof"))

# ---------- 38 紐約 ----------

scene("l38_01", "自由女神像", ["自由女神", "Statue of Liberty", "Liberty Island"], "舉著火炬、戴著放射冠的綠色立像遠景",
      bg("sky"),
      rect(0, 74, 100, 26, "night"), *[rect(x, y, w, 75 - y, "roof") for x, y, w in ((0, 62, 7), (8, 54, 6), (15, 60, 7), (82, 58, 6), (89, 50, 6), (96, 60, 6))],
      shape("M14 92L22 82H78L86 92L78 100H22Z", "leaf"), shape("M26 90L32 80H68L74 90Z", "brown"),
      shape("M36 82L39 62H61L64 82Z", "cream"), rect(35, 60, 30, 4.5, "orange"), rect(46, 68, 8, 8, "brown"),
      # 身體
      shape("M40 60Q39 44 44 32Q46 28 51 28Q57 28 59 33Q64 46 61 60Z", "green"),
      line("M46 58Q46 44 50 34M52 58Q55 46 53 36M57 57Q59 46 57 38", 1.9, "leaf"),
      # 高舉的手、火炬
      line("M46 33L38 16", 5.5, "green"), shape("M33 15H42L40 19H35Z", "green"), shape("M37.5 3Q43 9 41 14H34Q32 9 37.5 3Z", "yellow"),
      # 抱著的書板
      shape("M57 36L66 34L68 46L60 48Z", "green"), line("M59.5 38L65 36.5", 1.6, "leaf"),
      # 頭與冠
      oval(51.5, 23, 4.6, 5.8, "green"), line("M46.5 19L41.5 15M48.5 17L46 10.5M51.5 16V9M54.5 17L57.5 10.5M56.5 19L62 15", 2, "green"), line("M47 19.5Q51.5 16.5 56 19.5", 2.6, "green"),
      wave(4, 84, 10, "sky"), wave(84, 82, 12, "sky"), wave(4, 96, 12, "sky"), wave(86, 96, 10, "sky"))

scene("l38_04", "時報廣場", ["時報廣場", "时报广场", "Times Square"], "街口兩側滿滿的發亮看板和黃色計程車",
      bg("night"),
      rect(38, 8, 24, 78, "brown"), line("M50 8V1", 2, "cream"), oval(50, 4, 3, 3, "yellow"),
      rect(41, 12, 18, 10, "sky"), rect(41, 24, 18, 16, "brick"), rect(41, 42, 18, 10, "yellow"), rect(41, 54, 18, 14, "leaf"),
      shape("M-2 -2H24L32 30V86H-2Z", "roof"), shape("M102 -2H76L68 30V86H102Z", "roof"),
      shape("M2 4L20 10V28L2 25Z", "yellow"), shape("M2 30L20 32V46L2 46Z", "sky"), shape("M2 51H20V68H2Z", "orange"), shape("M23 34L29 36V52H23Z", "brick"), shape("M23 56H29V72H23Z", "cream"),
      shape("M98 4L80 10V24L98 20Z", "leaf"), shape("M98 25L80 28V48L98 47Z", "brick"), shape("M98 52H80V66H98Z", "yellow"), shape("M77 30L71 33V46H77Z", "cream"), shape("M77 51H71V70H77Z", "sky"),
      rect(0, 78, 100, 22, "brown"), shape("M36 78H64L80 100H20Z", "roof"),
      line("M8 74H30M70 74H92", 3, "yellow"),
      *taxi(29, 97, 1.4))

scene("l38_05", "中央公園", ["中央公園", "中央公园", "Central Park", "Bow Bridge"], "樹林和湖上的弧形橋，後面圍著高樓",
      bg("cream"),
      rect(2, 28, 14, 34, "sky"), rect(18, 18, 9, 44, "sky"), rect(84, 24, 14, 38, "sky"),
      rect(40, 26, 36, 36, "orange"),
      *[p for x in (41, 64) for p in (rect(x, 14, 11, 14, "orange"), rect(x + 2.5, 8, 6, 7, "orange"), line(f"M{x + 5.5} 8V3", 2, "brown"), *[rect(x + 2.2 + d, 17, 2.2, 5, "brown") for d in (0, 4.4)])],
      *[rect(x, 32, 3, 5, "brown") for x in (45, 53, 61, 69)],
      oval(8, 56, 16, 14, "green"), oval(28, 52, 14, 14, "leaf"), oval(48, 56, 13, 11, "brick"), oval(68, 54, 14, 12, "green"), oval(90, 52, 16, 16, "leaf"),
      rect(0, 60, 100, 8, "green"), rect(0, 66, 100, 34, "night"),
      shape("M-2 64Q50 40 102 64V72Q88 72 78 76Q70 60 50 60Q30 60 22 76Q12 72 -2 72Z", "cream"),
      *[ring(x, y, 2.6, 2.6, 1.7, "roof") for x, y in ((10, 65), (20, 61), (30, 58), (40, 56), (50, 55.5), (60, 56), (70, 58), (80, 61), (90, 65))],
      wave(8, 86, 14, "sky"), wave(76, 88, 14, "sky"),
      shape("M38 90H62L58 96H42Z", "orange"), line("M34 86L46 93M66 86L54 93", 2, "yellow"))

CROWN = ((8, 24, 12), (12.5, 31, 17), (17, 39, 21), (21.5, 48, 25), (26, 58, 29))
scene("l38_06", "克萊斯勒大廈", ["克萊斯勒大廈", "克萊斯勒大樓", "克莱斯勒大厦", "Chrysler Building"], "一圈圈銀色拱形、三角窗和尖針的樓頂",
      bg("night"),
      rect(0, 74, 14, 26, "brick"), rect(12, 84, 12, 16, "roof"), rect(86, 70, 14, 30, "brick"), rect(77, 82, 11, 18, "roof"),
      shape("M46.5 30L50 1L53.5 30Z", "cream"),
      *[p for w, t, h in CROWN for p in (
          shape(f"M{n(50 - w)} 90V{t + h}Q{n(50 - w * .92)} {t} 50 {t}Q{n(50 + w * .92)} {t} {n(50 + w)} {t + h}V90Z", "roof"),
          shape(f"M{n(50 - w + 1.6)} 90V{t + h}Q{n(50 - w * .9 + 1.4)} {t + 1.8} 50 {t + 1.8}Q{n(50 + w * .9 - 1.4)} {t + 1.8} {n(50 + w - 1.6)} {t + h}V90Z", "cream"),
          *[poly([(50 + r1 * w * math.sin(a), t + h - r1 * h * math.cos(a)), (50 + w * r0 * math.sin(a - d), t + h - r0 * h * math.cos(a - d)), (50 + w * r0 * math.sin(a + d), t + h - r0 * h * math.cos(a + d))], "night")
            for r0, r1, d in [(1 - 7.2 / h, 1 - 3.2 / h, 2.7 / w)] for a in (math.radians(v) for v in ((0,) if w < 9 else (-34, 0, 34) if w < 20 else (-52, -26, 0, 26, 52)))])],
      shape("M31 90V84Q32 72 50 72Q68 72 69 84V90Z", "roof"), shape("M34 90V85Q35 75 50 75Q65 75 66 85V90Z", "sky"),
      line("M42 78V90M50 76V90M58 78V90", 2, "roof"),
      rect(22, 88, 56, 12, "cream"), line("M22 88H78", 3, "roof"), *[rect(x, 93, 4, 7, "night") for x in (28, 37, 46, 55, 64)],
      line("M24 88L15 84M76 88L85 84", 3.5, "cream"))

scene("l38_07", "熨斗大樓", ["熨斗大樓", "熨斗大廈", "熨斗大厦", "熨斗區", "Flatiron Building", "Flatiron District"], "尖角對著路口的窄長三角形石樓",
      bg("sky"),
      rect(0, 44, 18, 44, "brick"), rect(84, 38, 16, 50, "brick"), rect(14, 58, 14, 30, "roof"), rect(74, 56, 14, 32, "roof"),
      shape("M0 84H100V100H0Z", "roof"), shape("M50 88L32 102H68Z", "cream"),
      shape("M46 9L29 24V86L46 92Z", "cream"), shape("M54 9L71 24V86L54 92Z", "orange"), rect(45, 9, 10, 82, "yellow"),
      *[line(f"M43.5 {y}L31.5 {n(y + (86 - y) * .12 + 2)}", 2.6, "roof") for y in (23, 31, 39, 47, 55, 63)],
      *[line(f"M56.5 {y}L68.5 {n(y + (86 - y) * .12 + 2)}", 2.6, "brown") for y in (23, 31, 39, 47, 55, 63)],
      *[line(f"M50 {y}V{y + 3}", 2.8, "brown") for y in (21, 29, 37, 45, 53, 61)],
      shape("M44 5H56L74 22V27L56 14H44L26 27V22Z", "brown"),
      line("M29 72L45 75H55L71 72", 2.8, "brown"), line("M34 79V85M40 80V87M60 80V87M66 79V85", 3.2, "brown"), rect(47, 80, 6, 11, "brown"),
      *taxi(2, 99, .85))

VESSEL = [(17, 40), (28, 38.5), (39, 36), (50, 32.5), (61, 28), (72, 23.5), (82, 19)]


def stairs(y, w, up):
    """一層樓梯：平台、斜梯輪流，上下兩層錯開就拼成六角形"""
    out = []
    for j in range(7):
        d = -4.5 if (j + up) % 2 else 4.5
        out += [(50 + w * ((j - .22) / 3 - 1), y + d), (50 + w * ((j + .22) / 3 - 1), y + d)]
    return path(out[1:-1])


scene("l38_08", "Vessel（哈德遜城市廣場）", ["Hudson Yards", "哈德遜城市廣場", "哈德遜廣場", "哈德逊广场", "哈德遜園區", "The Vessel", "Vessel NYC", "Vessel New York"], "銅色樓梯交錯成蜂巢，上寬下窄像花瓶",
      bg("sky"),
      shape("M80 92V6L98 -2H102V92Z", "night"), rect(-2, 34, 12, 58, "night"), line("M94 14V84M4 44V84", 1.8, "sky"),
      shape("M10 14H90Q87 58 69 88H31Q13 58 10 14Z", "brown"),
      *[line(stairs(y, w, i), 4, "orange") for i, (y, w) in enumerate(VESSEL)],
      rect(0, 90, 100, 10, "cream"), rect(29, 86, 42, 6, "brown"), oval(6, 88, 10, 8, "green"), oval(94, 88, 10, 8, "green"))


# ---------- 預覽 ----------

GROUPS = {"L32": "高松", "L33": "廣島・宮島", "L34": "宮古島", "L35": "重慶", "L36": "成都（含樂山、都江堰）", "L37": "雲南（昆明、大理、麗江）", "L38": "紐約"}


def svg(pieces):
    return '<svg viewBox="0 0 100 100">' + "".join(svg_piece(*p) for p in pieces) + "</svg>"


def page(dark):
    body = ""
    for file, title in GROUPS.items():
        keys = [k for k in SCENES if FILES[k] == file]
        body += f"<h2>{title}　{len(keys)} 個</h2><div class='grid'>"
        for k in keys:
            art = svg(SCENES[k])
            body += (f'<div class="cell"><div class="card"><div class="art">{art}</div><b>{NAMES[k]}</b><i>{k}</i></div>'
                     f'<div class="side"><div class="t64">{art}</div><div class="t44">{art}</div></div></div>')
        body += "</div>"
    paper, card, ink, sub = ("#000", "#1C1C1E", "#F2F2F2", "#A0A0A6") if dark else ("#F7F4EE", "#fff", "#1D1D1F", "#66666D")
    return f"""<!doctype html><meta charset="utf-8"><style>
body{{margin:0;padding:20px;background:{paper};color:{ink};font-family:"Microsoft JhengHei",sans-serif;width:1160px}}
h2{{font-size:18px;line-height:24px;margin:20px 0 12px}}h2:first-child{{margin-top:0}}
.grid{{display:grid;grid-template-columns:repeat(6,1fr);gap:18px 12px}}
.cell{{display:grid;grid-template-columns:112px 64px;gap:6px;align-content:start}}
.card{{width:104px;padding:4px;border-radius:14px;background:{card}}}
.art{{width:104px;height:104px;border-radius:10px;overflow:hidden}}
svg{{display:block;width:100%;height:100%}}
b{{display:block;font-size:13px;line-height:17px;padding:5px 6px 0}}
i{{display:block;font-size:11px;padding:0 6px 4px;color:{sub};font-style:normal}}
.t64{{width:64px;height:64px;border-radius:10px;overflow:hidden}}
.t44{{width:44px;height:44px;border-radius:8px;overflow:hidden;margin-top:8px}}
</style>{body}"""


def shoot(html, png, w, h, scale=2):
    # 暫存檔放專案的 .claude/tmp/l6，不放 C 槽
    TMP.mkdir(parents=True, exist_ok=True)
    tmp = TMP / "l6.html"
    tmp.write_text(html, "utf8")
    Path(png).unlink(missing_ok=True)
    try:
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--force-device-scale-factor={scale}",
                        f"--window-size={w},{h}", f"--screenshot={png}", tmp.as_uri()], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=40)
    except subprocess.TimeoutExpired:  # 很多份 Chrome 同時跑時，圖存好了程式還不關
        assert Path(png).exists(), "沒有拍到圖"
    tmp.unlink()


if __name__ == "__main__":
    assert set(SCENES) == set(NAMES) == set(WORDS), "有地標少了名字或比對字"
    assert all(ink in INK for v in SCENES.values() for _, _, ink in v)
    shoot(page(False), HERE / "預覽-l6-淺色.png", 1200, 1710)
    shoot(page(True), HERE / "預覽-l6-深色.png", 1200, 1710)
    print(len(SCENES), "個")
