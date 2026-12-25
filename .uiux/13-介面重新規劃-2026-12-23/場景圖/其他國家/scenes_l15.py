# L15 批：補原有城市底下常去的地標 31 張，外加 6 張種類圖（i_ 開頭）。格式、顏色、函式都沿用上一層的 scenes.py（那份不改）。
# 跑法：python scenes_l15.py，重出 預覽-l15-淺色.png、預覽-l15-深色.png。還沒進 app。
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


def ogee(cx, w, top, bottom, ink):
    """印度式尖頭圓拱"""
    r = w / 2
    h = bottom - top
    return shape(f"M{n(cx - r)} {n(bottom)}C{n(cx - r)} {n(bottom - h * .6)} {n(cx - r * .35)} {n(bottom - h * .72)} {n(cx)} {n(top)}"
                 f"C{n(cx + r * .35)} {n(bottom - h * .72)} {n(cx + r)} {n(bottom - h * .6)} {n(cx + r)} {n(bottom)}Z", ink)


def between(a, b, t): return a + (b - a) * t


# ---------- 東京 ----------

scene("l01_11", "L15", "圓拱正面刻著蓮花、兩旁立著石塔的石造大寺",
      bg("orange"),
      rect(0, 56, 100, 32, "cream"), rect(0, 54, 100, 3.5, "roof"),
      *[arch(x, 7, 64, 82, "roof") for x in (3, 16, 77, 90)],
      # 兩頭的石塔，一圈一圈往上收
      *[p for x in (12, 88) for p in (rect(x - 10, 46, 20, 9, "cream"), rect(x - 11, 45, 22, 2.6, "roof"), dome(x, 17, 29, 45, "cream"), line(f"M{x - 7.4} 39H{x + 7.4}M{x - 5.6} 34H{x + 5.6}", 1.8, "roof"), line(f"M{x} 29V20", 3, "cream"))],
      # 中間的大圓拱
      rect(24, 42, 52, 46, "cream"),
      shape("M44 13Q49 11 50 3Q51 11 56 13Z", "roof"), arch(21, 58, 9, 46, "roof"), arch(25.5, 49, 13.5, 46, "cream"),
      *[shape(f"M50 42Q{n(50 + 20 * math.cos(a) - 4.4 * math.sin(a))} {n(42 - 20 * math.sin(a) - 4.4 * math.cos(a))} {n(50 + 24.5 * math.cos(a))} {n(42 - 24.5 * math.sin(a))}"
              f"Q{n(50 + 20 * math.cos(a) + 4.4 * math.sin(a))} {n(42 - 20 * math.sin(a) + 4.4 * math.cos(a))} 50 42Z", "orange") for a in (math.pi * (i + .5) / 7 for i in range(7))],
      shape("M41 44Q41 34 50 34Q59 34 59 44Z", "brick"), rect(20, 43, 60, 4.5, "roof"),
      # 門廊的石柱
      rect(29, 53, 42, 30, "brown"), *[rect(x, 53, 5, 30, "cream") for x in (29, 41.4, 53.6, 66)], rect(27, 49, 46, 5, "cream"), line("M27 54H73", 1.8, "roof"),
      rect(0, 86, 100, 14, "leaf"), rect(24, 82, 52, 5, "cream"), rect(18, 87, 64, 5, "cream"), rect(12, 92, 76, 8, "cream"), line("M24 87H76M18 92H82", 1.8, "roof"))
about("l01_11", "築地本願寺", "築地本願寺", "築地本愿寺", "筑地本愿寺", "Tsukiji Hongwanji", "Tsukiji Honganji", "Tsukiji Hongan-ji")

scene("l01_12", "L15", "插滿氣球的拱門，後面是擠滿小店的窄街",
      bg("sky"),
      # 兩排店
      shape("M0 22L20 26L40 50V82L0 100Z", "pink"), shape("M100 16L80 24L60 50V82L100 100Z", "purple"),
      shape("M4 48L18 51V62L4 61Z", "yellow"), shape("M22 53L33 56V65L22 63Z", "cream"), shape("M4 68L18 67V78L4 83Z", "brick"), shape("M22 67L33 66V74L22 77Z", "orange"),
      shape("M96 46L82 50V61L96 60Z", "leaf"), shape("M78 53L67 56V65L78 63Z", "yellow"), shape("M96 67L82 66V77L96 82Z", "orange"), shape("M78 67L67 66V74L78 77Z", "cream"),
      rect(40, 56, 20, 27, "yellow"), shape("M40 82H60L100 100H0Z", "roof"), line("M50 84V88M50 93V99", 3, "cream"),
      # 拱門
      line("M12 98V38Q12 14 50 14Q88 14 88 38V98", 7, "cream"),
      rect(9, 34, 82, 15, "brick"), rect(9, 34, 82, 2.5, "yellow"), rect(9, 46.5, 82, 2.5, "yellow"),
      *[shape(f"M{x} 44Q{x - 6} 40 {x - 3} 38Q{x - 1} 37 {x} 39.5Q{x + 1} 37 {x + 3} 38Q{x + 6} 40 {x} 44Z", "cream") for x in (24, 50, 76)],
      line("M50 24V14M38 26L42 16M62 26L58 16", 1.6, "roof"),
      *[oval(x, y, r, r, c) for x, y, r, c in ((20, 20, 7, "yellow"), (80, 20, 7, "orange"), (30, 12, 8, "brick"), (70, 12, 8, "green"), (40, 22, 7, "leaf"), (60, 22, 7, "pink"), (42, 9, 7, "pink"),
                                               (58, 9, 7, "yellow"), (50, 15, 8.5, "purple"))],
      *[oval(x, y, 2, 2, "cream") for x, y in ((27, 9), (67, 9), (47, 12), (18, 18), (78, 18))])
about("l01_12", "竹下通", "竹下通", "竹下通り", "原宿竹下", "Takeshita Street", "Takeshita-dori", "Takeshita Dori")

scene("l01_13", "L15", "樹下的白色格子牆書店，玻璃裡都是書",
      bg("yellow"),
      oval(8, 40, 17, 24, "green"), oval(92, 34, 18, 26, "green"),
      rect(10, 22, 80, 64, "cream"),
      *[rect(n5(13 + i * 6 + (j % 2) * 3), 26 + j * 6, 3, 3, "sky") for j in range(3) for i in range(12) if 13 + i * 6 + (j % 2) * 3 < 86],
      # 玻璃裡的書
      rect(16, 46, 68, 40, "brown"),
      *[rect(x, y, w, h, c) for x, y, w, h, c in (
          (18, 50, 4, 12, "brick"), (23, 52, 3, 10, "yellow"), (27, 49, 4, 13, "sky"), (32, 51, 3, 11, "orange"), (60, 50, 4, 12, "leaf"), (65, 52, 3, 10, "cream"), (69, 49, 4, 13, "brick"),
          (74, 51, 3, 11, "yellow"), (78, 50, 4, 12, "sky"),
          (18, 68, 4, 14, "leaf"), (23, 70, 3, 12, "cream"), (27, 67, 4, 15, "orange"), (32, 70, 3, 12, "sky"), (60, 68, 4, 14, "yellow"), (65, 70, 3, 12, "brick"), (69, 67, 4, 15, "sky"),
          (74, 70, 3, 12, "orange"), (78, 68, 4, 14, "cream"))],
      rect(16, 62, 21, 2.6, "cream"), rect(58, 62, 26, 2.6, "cream"),
      rect(38, 48, 19, 38, "sky"), line("M47.5 49V86", 2, "cream"), line("M41 60L45 53M51 60L55 53", 1.8, "cream"), rect(35, 45, 25, 4, "roof"),
      rect(0, 84, 100, 16, "leaf"), shape("M36 84H59L74 100H22Z", "cream"),
      # 前面的大樹
      line("M12 92V50M12 66L20 54M12 60L4 50", 4.5, "brown"), oval(11, 38, 17, 17, "green"), oval(22, 48, 9, 8, "green"),
      line("M90 92V46M90 62L82 52", 4.5, "brown"), oval(90, 32, 16, 18, "green"), oval(80, 44, 9, 8, "green"))
about("l01_13", "代官山蔦屋書店", "代官山蔦屋", "代官山 蔦屋書店", "代官山茑屋", "代官山 T-SITE", "代官山T-SITE", "Daikanyama T-Site", "Daikanyama Tsutaya", "Tsutaya Books Daikanyama")

scene("l01_14", "L15", "高樓屋頂的玻璃角落，腳下是整片城市和遠方的富士山",
      bg("orange"),
      oval(74, 24, 10, 10, "yellow"),
      shape("M4 52L24 30H32L52 52Z", "purple"), shape("M18.5 36L24 30H32L37.5 36L33 38L28 35L23 38Z", "cream"),
      rect(0, 50, 100, 40, "night"),
      *[rect(x, y, w, 90 - y, c) for x, y, w, c in ((0, 44, 9, "roof"), (12, 54, 8, "brown"), (22, 48, 9, "roof"), (34, 56, 10, "brown"), (56, 46, 9, "roof"), (68, 54, 10, "brown"), (81, 42, 9, "roof"), (92, 52, 8, "brown"))],
      *[rect(x, y, 2.4, 3, "yellow") for x, y in ((3, 50), (3, 58), (14, 60), (25, 54), (28, 62), (37, 62), (40, 68), (59, 52), (62, 60), (59, 68), (71, 60), (75, 66), (84, 48), (87, 56), (84, 64), (95, 58), (6, 66), (22, 70), (95, 70))],
      # 地板和玻璃框
      shape("M50 72L106 96V104H-6V96Z", "cream"), line("M50 82L22 100M50 82L78 100", 2, "roof"),
      line("M50 72L-4 95M50 72L104 95", 4, "sky"),
      line("M50 14V72", 4, "cream"), line("M50 14L-4 -4M50 14L104 -4", 4, "cream"), line("M22 4V83M78 4V83", 2.6, "cream"),
      line("M58 34L68 40M58 26L64 29.5M38 44L45 39", 2.4, "cream"))
about("l01_14", "SHIBUYA SKY", "SHIBUYA SKY", "澀谷 SKY", "渋谷スカイ", "澀谷SKY", "涩谷SKY", "澀谷天空", "澀谷 Scramble Square", "Shibuya Scramble Square", "渋谷スクランブルスクエア")


def mansard(x, w, top, bottom, ink="roof"):
    """法式的陡屋頂"""
    return shape(f"M{n(x)} {n(bottom)}Q{n(x + w * .14)} {n(between(bottom, top, .5))} {n(x + w * .2)} {n(top)}H{n(x + w * .8)}Q{n(x + w * .86)} {n(between(bottom, top, .5))} {n(x + w)} {n(bottom)}Z", ink)


scene("l01_15", "L15", "玻璃大拱頂下的黃色法式城堡，後面兩棟高樓",
      bg("orange"),
      # 後面的高樓
      rect(20, 22, 20, 50, "purple"), rect(62, 18, 20, 54, "purple"),
      line("M20 29H40M20 36H40M20 43H40M62 25H82M62 32H82M62 39H82", 2, "cream"),
      # 玻璃拱頂
      shape("M-4 40V22Q50 -14 104 22V40Q50 0 -4 40Z", "sky"), line("M-4 22Q50 -14 104 22M-4 39Q50 0 104 39", 2.8, "cream"),
      line("M8 14V32M22 8V25M36 5V21M50 4V20M64 5V21M78 8V25M92 14V32", 2, "cream"),
      # 城堡
      rect(12, 58, 76, 28, "yellow"), mansard(24, 52, 50, 60),
      *[p for x, w, t in ((8, 22, 38), (39, 22, 40), (70, 22, 38)) for p in (rect(x, 56, w, 30, "yellow"), mansard(x - 1.5, w + 3, t, 57), line(f"M{x + 4} {t}H{x + w - 4}", 2, "brown"),
                                                                             arch(x + w / 2 - 4, 8, 45, 57, "cream"), arch(x + w / 2 - 2.2, 4.4, 47, 57, "night"), rect(x - 1, 56, w + 2, 2.6, "cream"))],
      *[rect(x, y, 4, 7.5, "night") for x in (12.5, 21.5, 32.5, 43, 53, 63.5, 74.5, 83.5) for y in (61, 74) if not (y == 74 and 40 < x < 56)],
      rect(6, 70, 88, 2.4, "cream"), arch(45.5, 9, 72, 86, "brown"),
      # 紅磚廣場
      rect(0, 85, 100, 15, "brick"), shape("M38 85H62L72 100H28Z", "cream"), line("M36 90H64M33 95H67", 1.8, "orange"),
      line("M4 91H20M80 91H96M8 96.5H22M78 96.5H92", 1.8, "orange"))
about("l01_15", "惠比壽花園廣場", "惠比壽花園廣場", "惠比寿花園廣場", "惠比寿花园广场", "恵比寿ガーデンプレイス", "Yebisu Garden Place", "Ebisu Garden Place")

scene("l01_16", "L15", "黑瓦老倉房中間的三層木鐘樓",
      bg("sky"),
      # 兩邊的土藏
      rect(0, 62, 34, 38, "cream"), rect(66, 62, 34, 38, "cream"),
      shape("M0 48H25L39 66H0Z", "roof"), shape("M100 48H75L61 66H100Z", "roof"), line("M0 48H25M100 48H75", 5, "brown"),
      line("M8 52V64M18 52V64M92 52V64M82 52V64", 1.8, "cream"),
      *[rect(x, 72, 10, 12, "brown") for x in (4, 19, 71, 86)], rect(0, 88, 34, 12, "roof"), rect(66, 88, 34, 12, "roof"),
      # 鐘樓：直直的木板塔身，一樓中間是穿過去的門洞
      shape("M35 94L37 46H63L65 94Z", "brown"), line("M39 57H61M39 63H61M38.6 69H61.4", 1.8, "orange"), rect(34, 73, 32, 3.4, "orange"),
      rect(42, 78, 16, 16, "yellow"),
      shape("M25 51Q35 47 40 38H60Q65 47 75 51Z", "roof"), line("M25 51H75", 2, "brown"),
      rect(40, 24, 20, 14, "yellow"), line("M41 24V38M59 24V38M41 36H59", 2.6, "brown"),
      shape("M45.5 35Q46 26 50 26Q54 26 54.5 35Z", "green"),
      shape("M30 26Q40 21 45 9H55Q60 21 70 26Z", "roof"), line("M45 9H55", 3, "brown"),
      rect(0, 93, 100, 7, "leaf"))
about("l01_16", "川越時之鐘", "川越", "時之鐘", "時の鐘", "时之钟", "川越藏造", "蔵造りの町並み", "藏造老街", "Kawagoe", "Toki no Kane", "小江戶川越")

scene("l01_17", "L15", "爬在陡坡上的登山纜車，兩旁是紅葉",
      bg("sky"),
      shape("M2 40L18 16H25L43 40Z", "purple"), shape("M12.5 24L18 16H25L31 24L26 26.5L21.5 23L17 27Z", "cream"),
      shape("M0 44Q20 32 44 36L100 10V100H0Z", "leaf"),
      *[oval(x, y, r, r, c) for x, y, r, c in ((66, 24, 9, "green"), (80, 16, 10, "brick"), (94, 8, 10, "orange"), (8, 48, 9, "orange"), (22, 44, 8, "green"))],
      shape("M-2 92L102 32V104H-2Z", "green"),
      line("M-4 91L104 28.6", 9, "brown"), line("M-4 86L104 23.6", 2.6, "cream"),
      line("M4 90V84M20 81V75M36 72V66M52 62V56M68 53V47M84 44V38", 2.4, "cream"),
      # 車廂
      shape("M24 47L68 21.6V55L24 80.4Z", "brick"), shape("M22 45L70 17.3V23.5L22 51.2Z", "cream"),
      *[shape(f"M{x} {n(60.9 - (x - 24) * .577 - 7.5)}L{x + 10} {n(60.9 - (x + 10 - 24) * .577 - 7.5)}V{n(60.9 - (x + 10 - 24) * .577 + 5)}L{x} {n(60.9 - (x - 24) * .577 + 5)}Z", "sky") for x in (27, 41, 55)],
      line("M24 73L68 47.6", 3, "yellow"),
      *[oval(x, y, r, r, c) for x, y, r, c in ((82, 74, 13, "orange"), (96, 60, 11, "brick"), (66, 88, 12, "brick"), (92, 92, 14, "leaf"), (46, 97, 10, "orange"))])
about("l01_17", "高尾山", "高尾山", "Mount Takao", "Mt. Takao", "Takaosan", "Mt Takao")

# ---------- 大阪 ----------


def glass(x, y, w, h, cols, rows):
    return [rect(x, y, w, h, "sky"), rect(n5(x + w * .62), y, n5(w * .38), h, "night"),
            line("".join(f"M{n(x + w * i / cols)} {y}V{y + h}" for i in range(1, cols)) + "".join(f"M{x} {n(y + h * j / rows)}H{x + w}" for j in range(1, rows)), 1.3, "cream"),
            rect(x - 1, y - 2, w + 2, 3, "cream")]


scene("l03_12", "L15", "一段比一段往旁邊縮的三段玻璃高樓",
      bg("purple"),
      oval(18, 22, 9, 9, "yellow"),
      # 段跟段中間露出鋼架的樓層
      *glass(48, 6, 25, 29, 4, 6), *glass(37, 39, 39, 24, 6, 5), *glass(26, 67, 53, 27, 8, 5),
      *[p for x, y, w in ((48, 34, 25), (37, 62, 39)) for p in (rect(x, y, w, 5, "brown"), line("M" + "L".join(f"{n(x + w * i / 6)} {y + (1 if i % 2 else 4.4)}" for i in range(7)), 1.4, "yellow"))],
      rect(0, 74, 16, 26, "brick"), rect(14, 82, 11, 18, "orange"), rect(81, 78, 9, 22, "orange"), rect(89, 70, 11, 30, "brick"),
      *[rect(x, y, 3, 4, "yellow") for x, y in ((3, 79), (9, 79), (3, 87), (9, 87), (92, 76), (92, 84))], rect(18, 87, 3, 4, "cream"), rect(84, 84, 3, 4, "cream"),
      rect(0, 93, 100, 7, "roof"), line("M6 96.5H20M34 96.5H48M62 96.5H76M88 96.5H98", 1.8, "cream"))
about("l03_12", "阿倍野 HARUKAS", "HARUKAS", "Abeno Harukas", "あべのハルカス", "阿倍野展望台", "阿倍野海闊天空大廈", "ハルカス300")

# ---------- 京都 ----------

scene("l10_11", "L15", "樹林裡紅磚拱門連成的水道橋",
      bg("leaf"),
      oval(12, 14, 22, 18, "green"), oval(50, 8, 24, 16, "green"), oval(90, 14, 20, 18, "green"),
      *[oval(x, 74, 15, 22, "green") for x in (20, 50, 80)],
      # 橋身
      shape("M0 26H100V94H92V62Q92 46 80 46Q68 46 68 62V94H62V62Q62 46 50 46Q38 46 38 62V94H32V62Q32 46 20 46Q8 46 8 62V94H0Z", "brick"),
      # 拱的厚度
      *[shape(f"M{x} 94V62Q{x} 46 {x + 12} 46Q{x + 15} 46 {x + 17} 47Q{x + 6} 50 {x + 6} 64V94Z", "brown") for x in (8, 38, 68)],
      *[line(f"M{x} 62Q{x} 43 {x + 12} 43Q{x + 24} 43 {x + 24} 62", 3, "orange") for x in (8, 38, 68)],
      rect(0, 24, 100, 6, "cream"), rect(0, 35, 100, 2.6, "orange"),
      *[rect(x, 60, w, 4, "cream") for x, w in ((0, 8), (32, 6), (62, 6), (92, 8))],
      line("M2 72H5M34 78H37M64 72H67M95 80H98M2 86H5M64 86H67M10 41H16M26 40.5H31M42 40.5H46M56 41H62M72 40.5H76M86 41H91", 2, "orange"),
      rect(0, 92, 100, 8, "cream"),
      # 前面的紅葉
      line("M100 6Q86 8 76 18", 3, "brown"), *[oval(x, y, r, r, c) for x, y, r, c in ((92, 8, 9, "orange"), (80, 14, 8, "brick"), (72, 22, 6, "orange"), (90, 20, 7, "yellow"))])
about("l10_11", "南禪寺水路閣", "水路閣", "水路阁", "南禪寺", "南禅寺", "Nanzen-ji", "Nanzenji", "Suirokaku")

scene("l10_12", "L15", "一長排拉門、看不到盡頭的木造長屋",
      bg("sky"),
      oval(8, 44, 18, 12, "green"),
      shape("M-2 58L84 50V84L-2 72Z", "brown"),
      # 白拉門一格格變小
      *[shape(f"M{n(x)} {n(58.4 - x * .098 + 3)}L{n(x + w)} {n(58.4 - (x + w) * .098 + 3)}V{n(72 + (x + w) * .125 - 2.4)}L{n(x)} {n(72 + x * .125 - 2.4)}Z", "cream")
        for x, w in ((3, 3), (9, 3.4), (15.4, 3.8), (22.4, 4.4), (30, 5), (38.6, 5.8), (48.4, 6.8), (60, 8), (73, 8.6))],
      # 山牆那一頭
      shape("M84 50L100 54V80L84 84Z", "orange"), shape("M88 60L96 61V79L88 81Z", "brown"),
      # 大屋頂
      shape("M-2 46L74 14Q76 34 90 50L-2 62Z", "roof"), shape("M74 14L80 12Q86 36 104 48V56Q94 54 88 51Q78 34 74 14Z", "brown"),
      shape("M80 24Q86 38 96 46L88 46Q82 36 80 24Z", "cream"),
      line("M-2 45L77 12", 4.5, "cream"),
      line("M60 22Q62 36 70 50M46 28Q48 40 54 52M33 33Q35 44 40 54M21 38Q23 47 27 56M10 43Q12 50 15 58", 1.8, "sky"),
      # 廊台和白砂
      shape("M-2 72L84 83L100 79V85L84 90L-2 76Z", "orange"),
      shape("M-2 76L84 90L100 85V100H-2Z", "cream"), line("M4 86H22M34 94H56M12 96H20", 2, "orange"))
about("l10_12", "三十三間堂", "三十三間堂", "三十三间堂", "蓮華王院", "Sanjusangendo", "Sanjūsangen-dō", "Sanjusangen-do")

scene("l10_13", "L15", "一排跳石排過河面，中間一顆是烏龜形狀",
      bg("yellow"),
      oval(30, 26, 40, 16, "leaf"), oval(82, 26, 34, 20, "green"),
      rect(0, 27, 100, 7, "green"), *[oval(x, y, r, r - 1, "pink") for x, y, r in ((14, 22, 9), (28, 19, 8), (40, 23, 7))], line("M14 24V32M28 22V32M40 25V32", 2.4, "brown"),
      rect(0, 33, 100, 67, "sky"), rect(0, 33, 100, 3, "cream"),
      line("M6 46H22M34 41H48M6 60H18M82 66H96M70 88H90M48 94H60", 2.6, "cream"),
      # 方墩跳石：遠到近，一顆一顆分開排過河
      *[p for x, y, w, h, d in ((92, 41, 9, 2.6, 2.4), (80, 47, 11, 3.4, 3), (18, 85, 24, 7, 5))
        for p in (shape(f"M{n(x - w / 2)} {y}H{n(x + w / 2)}V{n(y + d + h)}H{n(x - w / 2)}Z", "roof"), rect(n5(x - w / 2), n5(y - h / 2), w, h, "cream"), line(f"M{n(x - w / 2 - 1.5)} {n(y + d + h)}H{n(x + w / 2 + 1.5)}", 2, "night"))],
      # 烏龜石
      oval(51, 77, 28, 6, "night"),
      oval(22, 65, 7.5, 6, "roof"), oval(34, 77, 7, 5, "roof"), oval(66, 77, 7, 5, "roof"), shape("M73 68L84 65L75 74Z", "roof"),
      shape("M27 71Q29 49 51 49Q73 49 75 71Q64 77 51 77Q37 77 27 71Z", "roof"),
      shape("M33 67Q36 53.5 51 53.5Q66 53.5 69 67Q61 71.5 51 71.5Q41 71.5 33 67Z", "leaf"), line("M44 55L41 70M58 55L61 70M35 63H67", 2.2, "roof"))
about("l10_13", "鴨川", "鴨川", "鸭川", "Kamogawa", "Kamo River", "鴨川デルタ", "鴨川跳烏龜", "出町柳跳石")

scene("l10_14", "L15", "掛著竹簾和燈籠的紅牆茶屋",
      bg("night"),
      rect(0, 20, 100, 80, "brown"),
      shape("M0 8H100V20H0Z", "roof"), line("M0 20H100", 3.5, "cream"), line("M8 9V18M22 9V18M36 9V18M50 9V18M64 9V18M78 9V18M92 9V18", 1.8, "sky"),
      # 二樓竹簾
      *[p for x in (4, 37, 70) for p in (rect(x, 23, 26, 17, "yellow"), line(f"M{x + 1} 27.5H{x + 25}M{x + 1} 32H{x + 25}M{x + 1} 36.5H{x + 25}", 1.6, "orange"))],
      shape("M-2 54L6 43H94L102 54Z", "roof"), line("M16 45L12 53M30 45L28 53M43 45L42 53M57 45L58 53M70 45L72 53M84 45L88 53", 1.8, "sky"), rect(0, 53, 100, 3, "cream"),
      # 紅牆
      rect(0, 56, 100, 44, "brick"), rect(0, 56, 4, 44, "brown"), rect(96, 56, 4, 44, "brown"), rect(60, 56, 4, 44, "brown"), rect(28, 56, 3, 20, "brown"),
      # 格子門
      rect(66, 60, 28, 40, "yellow"), line("M70 60V100M75 60V100M80 60V100M85 60V100M90 60V100M66 72H94", 2.4, "brown"),
      # 犬矢來：往外彎的竹片
      shape("M4 74H60Q60 86 64 98H0Q4 86 4 74Z", "orange"),
      line("M11 75Q11 86 8 97M18 75Q18 86 16 97M25 75Q25 86 24 97M32 75V97M39 75Q39 86 40 97M46 75Q46 86 48 97M53 75Q53 86 56 97", 2, "brown"), line("M3 82H60", 2, "brown"),
      # 燈籠
      line("M46 54V60", 2, "brown"), oval(46, 67, 7.5, 9, "cream"), line("M40 63H52M39 67H53M40 71H52", 1.4, "orange"), rect(42, 57, 8, 2.6, "brown"),
      rect(0, 96, 100, 4, "roof"))
about("l10_14", "花見小路", "花見小路", "花见小路", "Hanamikoji", "Hanami-koji", "Hanami-kōji", "一力亭")


def kasuga(x, y, k):
    """紅柱子的立燈籠，(x, y) 是柱腳，k 是大小"""
    return [rect(n5(x - 1.7 * k), n5(y - 24 * k), n5(3.4 * k), n5(24 * k), "brick"), rect(n5(x - 5 * k), n5(y - 27 * k), n5(10 * k), n5(3 * k), "brick"),
            rect(n5(x - 4.4 * k), n5(y - 36 * k), n5(8.8 * k), n5(9 * k), "yellow"), line(f"M{n(x)} {n(y - 36 * k)}V{n(y - 27 * k)}M{n(x - 4.4 * k)} {n(y - 36 * k)}V{n(y - 27 * k)}M{n(x + 4.4 * k)} {n(y - 36 * k)}V{n(y - 27 * k)}", n5(1.5 * k), "brick"),
            shape(f"M{n(x - 8.5 * k)} {n(y - 35.5 * k)}L{n(x - 3 * k)} {n(y - 42 * k)}H{n(x + 3 * k)}L{n(x + 8.5 * k)} {n(y - 35.5 * k)}Z", "brown")]


scene("l10_15", "L15", "石階兩旁立著一排紅燈籠，通往山裡的寺門",
      bg("green"),
      oval(50, 24, 40, 30, "leaf"), oval(6, 20, 20, 30, "green"), oval(94, 20, 20, 30, "green"),
      # 山門
      rect(36, 24, 28, 14, "brick"), rect(40, 27, 7, 11, "cream"), rect(53, 27, 7, 11, "cream"), rect(47.5, 26, 5, 12, "brown"),
      shape("M28 25Q36 22 40 13H60Q64 22 72 25Z", "roof"), line("M40 13H60", 2.6, "cream"),
      # 石階
      shape("M39 38H61L92 100H8Z", "cream"),
      line("M37 44H63M34 50H66M30.5 57H69.5M27 65H73M22.5 74H77.5M17.5 84H82.5M12 95H88", 2.6, "roof"),
      *kasuga(34, 50, .5), *kasuga(66, 50, .5), *kasuga(27, 68, .85), *kasuga(73, 68, .85), *kasuga(14, 97, 1.45), *kasuga(86, 97, 1.45))
about("l10_15", "鞍馬寺、貴船神社", "鞍馬寺", "鞍马寺", "鞍馬山", "貴船神社", "贵船神社", "Kurama-dera", "Kuramadera", "Kurama Temple", "Kifune Shrine", "Kifune-jinja", "Kibune Shrine")

scene("l10_16", "L15", "白砂庭後面的大木殿，左邊櫻花右邊橘樹",
      bg("sky"),
      oval(6, 58, 16, 12, "green"), oval(94, 58, 16, 12, "green"),
      rect(14, 54, 72, 22, "brown"), *[rect(x, 57, 7, 13, "cream") for x in (18, 28, 65, 75)], rect(38, 56, 24, 16, "orange"), line("M44 56V72M50 56V72M56 56V72", 2, "brown"),
      # 檜皮大屋頂
      shape("M4 56Q20 50 28 26L32 16H68L72 26Q80 50 96 56Z", "brown"), shape("M32 16H68L70 20H30Z", "roof"), line("M30 16H70", 4, "roof"),
      line("M4 56Q50 51 96 56", 3, "yellow"), line("M22 45Q50 41 78 45", 2.2, "orange"),
      line("M38 24L34 38M50 24V38M62 24L66 38", 1.8, "orange"),
      rect(10, 73, 80, 4, "orange"), rect(12, 77, 76, 4, "brown"),
      # 階梯和白砂
      rect(0, 81, 100, 19, "cream"), shape("M38 73H62L67 90H33Z", "orange"), line("M37 77H63M36 81.5H64M34.5 86H65.5", 2, "brown"),
      line("M4 95H24M76 95H96M40 96H60", 1.8, "orange"),
      # 左櫻右橘
      line("M16 90V74", 3.5, "brown"), oval(16, 70, 12, 10, "pink"), oval(9, 76, 7, 6, "pink"), oval(24, 76, 7, 6, "pink"), *[oval(x, y, 1.8, 1.8, "cream") for x, y in ((12, 68), (19, 66), (22, 74), (9, 76), (15, 75))],
      line("M84 90V74", 3.5, "brown"), oval(84, 72, 13, 11, "green"), *[oval(x, y, 2.4, 2.4, "orange") for x, y in ((78, 70), (86, 66), (91, 73), (83, 76))])
about("l10_16", "京都御所", "京都御所", "京都御苑", "紫宸殿", "Kyoto Imperial Palace", "Kyoto Gosho", "Shishinden")

# ---------- 福岡 ----------

scene("l09_11", "L15", "海裡的白色鳥居，框住綁著繩子的兩塊大岩石",
      bg("orange"),
      oval(50, 40, 11, 11, "yellow"),
      rect(0, 58, 100, 42, "night"),
      shape("M20 66L26 50L33 42L41 48L46 66Z", "brown"), shape("M50 66L57 48L66 34L74 44L82 66Z", "brown"),
      shape("M33 42L41 48L46 66H38Z", "roof"), shape("M66 34L74 44L82 66H72Z", "roof"),
      line("M34 46Q48 56 65 40", 2.6, "cream"), line("M40 50.5V55M47 52.5V57M54 50V55", 1.8, "cream"),
      line("M18 66H46M50 66H84", 2.6, "sky"),
      # 白鳥居
      line("M17 22L13 92M83 22L87 92", 7, "cream"), shape("M2 10Q50 17 98 10L96 20Q50 25 4 20Z", "cream"), rect(8, 30, 84, 5.5, "cream"), rect(47, 20, 6, 12, "cream"),
      line("M4 92H24M76 92H96M34 78H48M58 84H74M30 90H40", 2.6, "sky"))
about("l09_11", "糸島二見浦夫婦岩", "糸島", "櫻井二見浦", "樱井二见浦", "桜井二見ヶ浦", "Sakurai Futamigaura", "Itoshima")

# ---------- 札幌 ----------


def snowpine(x, y, k):
    return [rect(n5(x - 1.6 * k), n5(y - 6 * k), n5(3.2 * k), n5(6 * k), "brown"),
            *[p for w, t in ((13, 24), (10.5, 34), (8, 43)) for p in (shape(f"M{n(x - w * k)} {n(y - (t - 19) * k)}L{n(x)} {n(y - (t + 2) * k)}L{n(x + w * k)} {n(y - (t - 19) * k)}Z", "green"),
                                                                    shape(f"M{n(x - w * .5 * k)} {n(y - (t - 8.5) * k)}L{n(x)} {n(y - (t + 2) * k)}L{n(x + w * .5 * k)} {n(y - (t - 8.5) * k)}Q{n(x)} {n(y - (t - 13) * k)} {n(x - w * .5 * k)} {n(y - (t - 8.5) * k)}Z", "cream"))]]


scene("l08_11", "L15", "積雪的大三角木屋頂，簷下掛著白布幕",
      bg("sky"),
      *snowpine(8, 88, 1.15), *snowpine(92, 88, 1.15),
      rect(20, 60, 60, 28, "brown"),
      shape("M50 24L88 64H12Z", "orange"), line("M34 44H66M26 53H74M50 30V56M38 40V56M62 40V56", 2.8, "brown"),
      # 屋頂和雪
      line("M50 20L10 63M50 20L90 63", 8, "brown"), line("M49 15.5L7 60M51 15.5L93 60", 4, "cream"),
      # 千木
      line("M42 30L60 5M58 30L40 5", 4, "brown"), line("M50 14L50 9", 3, "yellow"),
      # 白布幕
      shape("M20 58H80V72Q72 78 65 72Q57 79 50 72Q43 79 35 72Q28 78 20 72Z", "cream"), *[ring(x, 65, 3.4, 3.4, 1.8, "purple") for x in (32, 50, 68)],
      rect(18, 60, 5, 28, "brown"), rect(77, 60, 5, 28, "brown"), rect(42, 78, 16, 10, "yellow"),
      # 雪地
      shape("M0 86Q20 82 34 87H66Q80 82 100 86V100H0Z", "cream"), line("M34 90H66M30 95H70", 2.4, "sky"),
      *[oval(x, y, 1.7, 1.7, "cream") for x, y in ((24, 12), (12, 22), (76, 10), (88, 24), (30, 28), (70, 30))])
about("l08_11", "北海道神宮", "北海道神宮", "北海道神宫", "Hokkaido Shrine", "Hokkaido Jingu", "Hokkaidō Jingū")

def city_lights():
    """棋盤燈火：越近越大、越疏"""
    out = []
    for j, (y, step, rad) in enumerate(((47, 5.6, 1), (52, 7.4, 1.2), (58.5, 10, 1.5), (67, 13.5, 1.9), (78, 18, 2.4))):
        for i in range(-9, 10):
            x = 50 + (i + .5) * step
            if 0 < x < 100:
                out.append(oval(n5(x), y, rad, rad, ("yellow", "orange", "yellow", "cream", "yellow")[(i * 2 + j * 3) % 5]))
    return out


scene("l08_12", "L15", "夜裡的纜車，下面是棋盤一樣的滿城燈火",
      bg("night"),
      rect(0, 43, 100, 57, "brown"), shape("M0 43L16 37L34 42L58 36L78 41L100 35V44H0Z", "roof"), line("M0 43.5H100", 1.8, "orange"),
      *city_lights(),
      shape("M0 90Q12 78 26 88Q40 80 52 90Q68 80 80 89Q90 82 100 86V100H0Z", "green"),
      # 纜車
      line("M-2 24L102 4", 2.4, "cream"), line("M34 17V28", 4, "cream"), rect(27, 13, 14, 5.5, "orange"),
      shape("M18 28H50L54 34V56L50 61H18L14 56V34Z", "orange"), shape("M20 32H48L50.5 36V49H17.5V36Z", "sky"), line("M29 32V49M39.5 32V49", 2.4, "orange"), line("M21.5 43L25 37", 1.8, "cream"),
      rect(14, 52, 40, 4, "roof"),
      *[oval(x, y, 1.3, 1.3, "cream") for x, y in ((70, 24), (84, 18), (92, 28), (12, 8), (62, 7))])
about("l08_12", "藻岩山夜景", "藻岩山", "もいわ山", "Mount Moiwa", "Mt. Moiwa", "Mt Moiwa", "Moiwayama")

scene("l08_13", "L15", "石造老洋房前，冒著白煙的四面大鐘",
      bg("sky"),
      # 後面的音樂盒堂
      rect(0, 42, 100, 50, "orange"), shape("M0 42V34L14 25H86L100 34V42Z", "green"), rect(0, 40, 100, 4, "cream"),
      *[p for x in (6, 78) for p in (arch(x, 16, 50, 71, "cream"), arch(x + 3, 10, 53, 71, "night"), line(f"M{x + 8} 54V71M{x + 3} 62H{x + 13}", 1.8, "cream"))],
      line("M2 78H20M80 78H98M4 85H16M84 85H96", 2, "brick"),
      # 蒸汽
      oval(52, 10, 8, 6, "cream"), oval(63, 7, 10, 7, "cream"), oval(76, 10, 9, 6, "cream"),
      rect(47.5, 10, 5, 10, "yellow"),
      # 鐘頭
      shape("M34 26Q44 24 46 17H54Q56 24 66 26Z", "green"), rect(33, 25, 34, 3.4, "yellow"),
      rect(35, 28, 30, 27, "brown"), oval(50, 41.5, 12.4, 12.4, "yellow"), oval(50, 41.5, 10, 10, "cream"), line("M50 41.5V34.5M50 41.5L55 44", 2.4, "brown"), oval(50, 41.5, 1.6, 1.6, "brown"),
      rect(33, 54, 34, 3.4, "yellow"),
      # 細長的鐘身，玻璃裡看得到管子
      shape("M40 57H60L61 88H39Z", "brown"), rect(43.5, 60, 13, 24, "yellow"), line("M47 61V83M50 61V83M53 61V83", 1.8, "brick"),
      rect(36, 84, 28, 8, "brown"), rect(33, 84, 34, 3, "yellow"),
      rect(0, 91, 100, 9, "cream"))
about("l08_13", "小樽音樂盒堂", "音樂盒堂", "音乐盒堂", "小樽蒸汽鐘", "小樽蒸氣時鐘", "小樽オルゴール堂", "オルゴール堂", "Otaru Music Box", "Otaru Steam Clock", "Otaru Orgel")

# ---------- 釜山 ----------

scene("l04_11", "L15", "海邊大斷崖頂上的白燈塔",
      bg("sky"),
      rect(0, 72, 100, 28, "night"),
      # 斷崖
      shape("M0 36L30 34L62 40L66 52L62 60L70 68L68 78L78 88H0Z", "orange"),
      shape("M62 40L66 52L62 60L70 68L68 78L78 88H56L60 74L50 64L54 50L48 38Z", "brown"),
      line("M0 48L44 50M0 58L46 61M4 68L52 71M0 78L54 81", 2.8, "brick"),
      shape("M0 34Q16 28 34 34L62 38V43L30 39L0 43Z", "green"),
      # 燈塔和小屋
      rect(14, 26, 24, 10, "cream"), rect(18, 29, 4, 4, "night"), rect(26, 29, 4, 4, "night"), rect(12, 24, 26, 3, "night"),
      shape("M39 38L41 16H53L55 38Z", "cream"), rect(36, 13, 22, 4, "night"), rect(42, 6, 10, 8, "yellow"), line("M47 6V14", 2, "brown"), shape("M40 7Q41 1 47 1Q53 1 54 7Z", "cream"),
      rect(45, 22, 4, 6, "night"),
      # 平台岩和浪
      shape("M58 88L64 80H92L98 88Z", "roof"), line("M70 84H88", 2, "cream"),
      line("M50 90Q58 84 66 90T82 90T98 90", 4, "cream"), line("M10 95H26M40 97H54M80 76H94", 2.6, "sky"),
      line("M74 22Q78 18 81 22Q84 18 88 22M84 34Q87 31 89 34Q91 31 94 34", 2.2, "roof"))
about("l04_11", "太宗台", "太宗台", "太宗臺", "태종대", "Taejongdae", "影島燈塔", "영도등대", "Yeongdo Lighthouse")

scene("l04_12", "L15", "懸崖邊伸出海面的馬蹄形玻璃步道",
      bg("yellow"),
      rect(0, 38, 100, 62, "night"),
      # 五六島
      shape("M62 38L68 24L74 20L80 38Z", "green"), shape("M80 38L85 28L90 26L96 38Z", "green"), shape("M68 24L74 20L80 38H72Z", "brown"), shape("M90 26L96 38H89Z", "brown"),
      line("M60 39H98", 2.4, "cream"),
      # 崖
      shape("M0 40L26 44L34 54L30 66L38 76L34 86L44 100H0Z", "brown"), shape("M0 40L26 44L34 54L30 58L16 50L0 50Z", "green"),
      line("M4 62L24 66M2 74L28 80M4 88L32 92", 2.8, "orange"),
      line("M36 78L62 64M38 88L74 66", 4, "roof"),
      # 步道
      line("M14 46H60Q84 46 84 56Q84 66 60 66H22", 11, "cream"), line("M14 46H60Q84 46 84 56Q84 66 60 66H22", 7, "sky"),
      line("M30 43V49M42 43V49M54 43V49M54 63V69M42 63V69M30 63V69", 1.8, "cream"),
      line("M14 36H60Q90 36 90 54", 2.4, "brick"), line("M22 37V44M34 37V44M46 37V44M58 37V44M70 38V44M81 42V49M89 50V56", 2, "brick"),
      line("M54 82H70M76 76H92M60 94H76M84 90H96", 2.6, "sky"))
about("l04_12", "五六島天空步道", "五六島", "五六岛", "오륙도", "Oryukdo", "Oryukdo Skywalk")


def pierlight(x, ink):
    return [shape(f"M{x - 9} 74L{x - 5.5} 30H{x + 5.5}L{x + 9} 74Z", ink), rect(x - 9, 27, 18, 4, ink), rect(x - 5, 17, 10, 10, "yellow"), line(f"M{x} 17V27", 2, "roof"),
            shape(f"M{x - 7} 18Q{x - 6} 9 {x} 8Q{x + 6} 9 {x + 7} 18Z", ink), line(f"M{x} 8V4", 2, ink),
            rect(x - 2, 37, 4, 7, "night"), rect(x - 2, 50, 4, 7, "night"), arch(x - 3, 6, 63, 74, "night")]


scene("l04_13", "L15", "港口兩邊一紅一白的雙胞胎燈塔",
      bg("leaf"),
      oval(50, 60, 20, 20, "yellow"),
      rect(0, 60, 100, 40, "night"), line("M42 66H58M38 72H62M44 78H56", 2.6, "yellow"),
      *pierlight(20, "brick"), *pierlight(80, "cream"),
      shape("M0 74H36L44 84H0Z", "roof"), shape("M100 74H64L56 84H100Z", "roof"), line("M0 75H35M100 75H65", 3, "cream"),
      *[oval(x, 87, 5.5, 4.5, "cream") for x in (5, 17, 29, 40, 60, 71, 83, 95)], *[oval(x, 91, 5, 4, "sky") for x in (11, 23, 34, 66, 77, 89)],
      line("M10 97H26M40 95H56M72 97H88", 2.4, "sky"))
about("l04_13", "青沙浦", "青沙浦", "청사포", "Cheongsapo")

# ---------- 曼谷 ----------

scene("l06_11", "L15", "紅柱金瓦的大牌樓，後面露出金色塔尖",
      bg("sky"),
      # 後面的金佛寺塔尖
      shape("M10 74V56L16 50L19 34L22 18L25 34L28 50L34 56V74Z", "yellow"), line("M22 20V8", 2.4, "yellow"), line("M17 44H27M15 51H29M11 59H33", 2, "orange"), rect(6, 66, 32, 24, "cream"),
      # 牌樓
      rect(26, 56, 6, 34, "brick"), rect(84, 56, 6, 34, "brick"), rect(39, 40, 7, 50, "brick"), rect(70, 40, 7, 50, "brick"),
      rect(24, 60, 68, 5, "green"), rect(38, 42, 40, 15, "night"), rect(41, 45, 34, 9, "yellow"), rect(44, 47.5, 28, 4, "brick"),
      *[shape(f"M{a} {y}Q{a + 6} {y - 1} {a + 9} {y - 9}H{b - 9}Q{b - 6} {y - 1} {b} {y}L{b - 3} {y + 3}H{a + 3}Z", "orange") for a, b, y in ((32, 84, 41), (18, 47, 57), (69, 98, 57))],
      *[line(f"M{a} {y - 9}H{b}", 3, "yellow") for a, b, y in ((41, 75, 41), (27, 38, 57), (78, 89, 57))],
      shape("M44 31Q49 30 51 21H65Q67 30 72 31L70 34H46Z", "orange"), line("M50 21H66", 3, "yellow"), oval(58, 16, 3.4, 3.4, "yellow"),
      rect(47, 57, 22, 3, "yellow"),
      # 圓環花台
      rect(0, 90, 100, 10, "roof"), shape("M14 90Q16 82 58 82Q98 82 100 90Z", "green"), *[oval(x, 87, 2.4, 2.4, c) for x, c in ((26, "pink"), (36, "yellow"), (52, "pink"), (62, "yellow"), (80, "pink"), (92, "yellow"))],
      line("M4 95.5H16M30 95.5H42M56 95.5H68M82 95.5H94", 1.8, "cream"))
about("l06_11", "曼谷唐人街", "曼谷唐人街", "曼谷中國城", "曼谷中国城", "耀華力", "耀华力", "Yaowarat", "Chinatown Bangkok", "Bangkok Chinatown", "Odeon Circle", "เยาวราช", "ซุ้มประตูจีน")

# ---------- 香港 ----------

scene("l07_11", "L15", "三層拱廊的老警署，旁邊疊著一個黑色格子盒",
      bg("orange"),
      # 後面的高樓
      rect(4, 6, 14, 60, "brick"), rect(22, 14, 12, 50, "brown"), line("M8 12H14M8 20H14M8 28H14M26 20H30M26 28H30", 2.6, "yellow"),
      # 新館：鋁格子盒子
      rect(64, 44, 34, 44, "brick"), line("M68 58H94M68 66H94M68 74H94", 2, "orange"),
      shape("M58 14L98 10V44L58 48Z", "roof"), *[rect(x, y, 4, 3, "cream") for y in (18, 25, 32, 39) for x in ((63, 72, 81, 90) if y in (18, 32) else (67.5, 76.5, 85.5))],
      # 營房大樓
      rect(2, 32, 62, 56, "cream"), shape("M0 33L6 25H60L66 33Z", "roof"),
      *[arch(5 + i * 11.6, 8, y, y + 12, "night") for y in (36, 53, 70) for i in range(5)], line("M2 50.5H64M2 67.5H64", 3, "yellow"),
      *[line(f"M{n(5 + i * 11.6)} {y}H{n(13 + i * 11.6)}", 2, "sky") for y in (46.5, 63.5) for i in range(5)],
      # 檢閱廣場
      rect(0, 84, 100, 16, "cream"), rect(0, 84, 100, 3, "brick"), oval(16, 82, 8, 8, "green"), line("M16 93V84", 3, "brown"), oval(82, 80, 10, 9, "green"), line("M82 92V82", 3.4, "brown"),
      line("M28 92H46M54 92H70M34 97H52M62 97H78", 2, "orange"))
about("l07_11", "大館", "大館", "大馆", "Tai Kwun", "舊中區警署", "中區警署建築群", "旧中区警署")

# ---------- 新加坡 ----------

scene("l15_09", "L15", "畫滿彩色圖案的窄巷，頭上掛著小旗子",
      bg("sky"),
      # 巷子盡頭的老屋
      rect(40, 46, 20, 26, "cream"), shape("M38 47L43 40H57L62 47Z", "brick"), rect(44, 50, 4.4, 7, "green"), rect(51.6, 50, 4.4, 7, "green"), rect(46, 61, 8, 11, "brown"),
      # 左牆、右牆
      shape("M0 0L42 40V72L0 100Z", "pink"), shape("M100 0L58 40V72L100 100Z", "yellow"),
      shape("M0 0L42 40V44L0 8Z", "brown"), shape("M100 0L58 40V44L100 8Z", "brown"),
      # 牆上的圖案
      shape("M0 24L18 35V84L0 96Z", "purple"), shape("M0 52Q12 38 18 50V66Q8 60 0 74Z", "orange"), oval(8, 42, 5, 6, "yellow"),
      shape("M21 37L30 43V76L21 82Z", "brick"), shape("M23 47L28 50V58L23 56Z", "cream"), shape("M23 64L28 64V77L23 80Z", "night"),
      shape("M33 45L40 50V70L33 74Z", "leaf"), shape("M35 58L38.5 59V70L35 73Z", "brown"),
      shape("M100 26L82 37V84L100 96Z", "green"), shape("M100 40L82 58V46L100 28Z", "leaf"), shape("M100 66L82 80V68L100 52Z", "brick"),
      shape("M79 39L70 45V76L79 82Z", "sky"), shape("M77 48L72 51V59L77 57Z", "cream"), shape("M77 64L72 64V77L77 80Z", "night"),
      shape("M67 46L60 51V70L67 74Z", "orange"), shape("M65 58L61.5 59V70L65 73Z", "brown"),
      # 路和小旗
      shape("M42 71H58L100 99V101H0V99Z", "cream"), line("M50 76V80M50 86V93", 2.6, "orange"),
      line("M6 12Q50 34 94 12", 2, "brown"), *[shape(f"M{x} {y}H{x + 9}L{x + 4.5} {y + 9}Z", c) for x, y, c in ((14, 16, "brick"), (26, 20, "yellow"), (38, 22.4, "green"), (51, 22.4, "orange"), (64, 20, "purple"), (76, 16, "brick"))])
about("l15_09", "哈芝巷", "哈芝巷", "哈吉巷", "Haji Lane", "阿拉伯街", "Arab Street")

scene("l15_10", "L15", "每一片都漆不同顏色的兩層老屋",
      bg("leaf"),
      line("M8 92Q10 60 6 40", 4, "brown"), *[line(f"M6 40Q{a} {b} {c} {d}", 5, "green") for a, b, c, d in ((-2, 32, -8, 40), (4, 28, -4, 22), (10, 28, 18, 26), (14, 34, 20, 42))],
      # 屋頂
      shape("M14 22L22 9H78L86 22Z", "brick"), line("M22 9H78", 3.4, "yellow"), *[rect(14 + i * 9, 20, 9, 6, c) for i, c in enumerate(("green", "yellow", "purple", "orange", "green", "yellow", "purple", "orange"))],
      # 二樓
      rect(18, 26, 64, 28, "sky"), rect(18, 26, 5, 62, "purple"), rect(77, 26, 5, 62, "purple"),
      *[p for x, a, b in ((26, "orange", "green"), (43, "pink", "night"), (60, "yellow", "brick")) for p in (
          arch(x - 1.5, 17, 28, 54, "cream"), arch(x, 14, 30, 38, b), rect(x, 38, 6.4, 16, a), rect(x + 7.6, 38, 6.4, 16, a), line(f"M{x + 1.8} 42H{x + 4.6}M{x + 1.8} 46.5H{x + 4.6}M{x + 9.4} 42H{x + 12.2}M{x + 9.4} 46.5H{x + 12.2}", 1.6, b))],
      # 腰簷
      shape("M12 62L18 53H82L88 62Z", "green"), *[rect(12 + i * 9.5, 61, 9.5, 4, c) for i, c in enumerate(("yellow", "brick", "cream", "purple", "yellow", "brick", "cream", "purple"))],
      # 一樓
      rect(23, 65, 54, 25, "brick"), rect(43, 68, 14, 22, "yellow"), line("M50 69V90", 2, "orange"), rect(27, 69, 11, 13, "yellow"), rect(62, 69, 11, 13, "yellow"), line("M32.5 69V82M67.5 69V82", 2, "orange"),
      rect(16, 65, 7, 25, "sky"), rect(77, 65, 7, 25, "sky"),
      rect(0, 89, 100, 11, "cream"), rect(38, 89, 24, 4, "purple"), line("M8 96H24M44 97H58M76 96H92", 2, "orange"))
about("l15_10", "小印度", "小印度", "Little India", "陳東齡", "陈东龄", "Tan Teng Niah", "竹腳中心", "竹脚中心", "Tekka Centre")

# ---------- 巴黎 ----------

scene("l53_09", "L15", "水管和鋼架都露在外面，紅底手扶梯斜斜往上爬",
      bg("yellow"),
      # 屋頂上的管子
      rect(12, 12, 13, 14, "brick"), rect(28, 15, 10, 11, "brick"), line("M46 26V14Q46 9 51 9Q56 9 56 14V26M62 26V17Q62 12 67 12Q72 12 72 17V26", 5, "night"),
      line("M80 26V12", 6, "cream"), shape("M74 12Q76 4 86 4V13Z", "cream"),
      # 主體
      rect(7, 25, 86, 61, "night"),
      line("M7 37H93M7 49H93M7 61H93M7 73H93", 2.6, "cream"), line("M7 25V86M24.2 25V86M41.4 25V86M58.6 25V86M75.8 25V86M93 25V86", 3, "cream"),
      line("M7 37L24.2 25M24.2 37L41.4 25M41.4 37L58.6 25M58.6 49L75.8 37M75.8 61L93 49M75.8 73L93 61M58.6 73L75.8 61M41.4 61L24.2 49M24.2 49L7 61", 1.5, "sky"),
      *[rect(x, y, 11, 6, c) for x, y, c in ((27.5, 40, "sky"), (62, 28, "sky"), (62, 77, "sky"), (79, 77, "green"), (45, 77, "green"))],
      # 手扶梯
      line("M8 80L24 70H34L48 57H58L72 43H80L92 31", 11, "cream"), line("M8 80L24 70H34L48 57H58L72 43H80L92 31", 7.5, "sky"), line("M8 83L24 73H34.6L48.6 60H58.6L72.6 46H80.6L92 34.6", 3, "brick"),
      # 廣場
      rect(0, 86, 100, 14, "cream"), line("M10 93H28M42 95H58M72 93H90", 2, "orange"))
about("l53_09", "龐畢度中心", "龐畢度", "龐比度", "蓬皮杜", "Centre Pompidou", "Pompidou")

# ---------- 倫敦 ----------

scene("l54_09", "L15", "綠鐵架撐著玻璃屋頂的老市場，前面一台花車",
      bg("yellow"),
      # 玻璃大棚
      rect(20, 44, 60, 44, "brown"),
      shape("M14 46L50 13L86 46Z", "sky"), line("M50 14V46M40 23V46M60 23V46M30 32V46M70 32V46M36 27H64M25 37H75", 2.2, "green"),
      line("M12 47L50 12L88 47", 5, "green"), rect(12, 44, 76, 5, "green"), rect(44, 6, 12, 7, "green"),
      line("M28 49Q36 60 44 49M56 49Q64 60 72 49", 3, "green"), line("M50 49V56", 2, "yellow"), shape("M46 56H54L52 65H48Z", "yellow"),
      line("M38 49V57M62 49V57", 1.8, "yellow"), oval(38, 60, 2.8, 3.4, "yellow"), oval(62, 60, 2.8, 3.4, "yellow"),
      # 兩邊石柱館
      *[p for x in (0, 78) for p in (rect(x, 48, 22, 40, "cream"), shape(f"M{x - 2} 49L{x + 11} 38L{x + 24} 49Z", "cream"), line(f"M{x - 1} 49L{x + 11} 39L{x + 23} 49", 2, "orange"), rect(x, 49, 22, 3, "orange"),
                                     rect(x + 5, 55, 4, 33, "roof"), rect(x + 13, 55, 4, 33, "roof"))],
      rect(0, 86, 100, 14, "roof"),
      # 花車
      rect(28, 76, 44, 7, "green"), *[oval(31 + i * 6.3, 73, 4.4, 4.4, c) for i, c in enumerate(("brick", "pink", "yellow", "brick", "pink", "yellow", "brick"))], rect(28, 75, 44, 2.4, "leaf"),
      ring(36, 88, 6.5, 6.5, 2.6, "green"), ring(64, 88, 6.5, 6.5, 2.6, "green"), line("M36 82V94M30 88H42M64 82V94M58 88H70", 1.6, "green"), line("M72 79L84 75", 3, "green"))
about("l54_09", "柯芬園", "柯芬園", "柯芬园", "科文特花園", "科芬園", "Covent Garden")


def terrace(x, top, w, ink, door):
    """諾丁丘的一戶：白簷、凸窗、門前小門廊"""
    h = 92 - top
    m = x + w / 2
    return [rect(x, top, w, h, ink), rect(x - .5, top, w + 1, 4, "cream"), rect(n5(x + w * .12), top - 9, 5, 10, "brick"), rect(n5(x + w * .12), top - 11, 5, 2.6, "roof"),
            *[p for i, y in ((0, top + 9), (1, n5(between(top + 9, 65, .52)))) for a in (.14, .56) for p in (rect(n5(x + w * a - 1), y - 1, n5(w * .3 + 2), 11.5, "cream"), rect(n5(x + w * a), y, n5(w * .3), 9.5, "night"))],
            rect(x, 63.5, w, 2, "cream"),
            # 門廊
            rect(n5(x + 1.4), 67, n5(w * .52), 3.4, "cream"), rect(n5(x + 2.6), 69, n5(w * .5 - 2), 23, "cream"), rect(n5(x + 5), 72, n5(w * .5 - 6.6), 20, door),
            rect(n5(x + w * .62), 69, n5(w * .3), 13, "cream"), rect(n5(x + w * .62 + 1.2), 70.2, n5(w * .3 - 2.4), 10.6, "night")]


scene("l54_10", "L15", "一排刷成粉彩色的白框連棟老屋",
      bg("leaf"),
      *terrace(0, 26, 25, "pink", "green"), *terrace(25, 22, 25, "sky", "brick"), *terrace(50, 18, 25, "yellow", "night"), *terrace(75, 14, 25, "purple", "brown"),
      rect(0, 90, 100, 10, "roof"), rect(0, 88, 100, 3.4, "cream"),
      line("M13 88V80M16 88V80M19 88V80M22 88V80M38 88V80M41 88V80M44 88V80M47 88V80M63 88V80M66 88V80M69 88V80M72 88V80M88 88V80M91 88V80M94 88V80M97 88V80M13 80H22M38 80H47M63 80H72M88 80H97", 1.6, "brown"),
      line("M8 95.5H22M42 95.5H56M76 95.5H90", 1.8, "cream"))
about("l54_10", "諾丁丘", "諾丁丘", "諾丁山", "诺丁山", "Notting Hill", "Portobello Road", "波多貝羅")

# ---------- 紐約 ----------

scene("l38_09", "L15", "舊高架鐵路上長滿花草樹木的空中步道",
      bg("sky"),
      # 後面的樓
      rect(0, 14, 28, 86, "brick"), rect(70, 6, 30, 94, "orange"), rect(32, 24, 14, 76, "cream"),
      *[rect(x, y, 5, 7, "night") for x in (4, 12, 20) for y in (19, 31)], *[rect(x, y, 5, 7, "brown") for x in (75, 84, 93) for y in (12, 24, 36)], *[rect(x, y, 3, 5, "night") for x in (35, 40) for y in (28, 36)],
      # 草木
      *[line(f"M{x} 54V40", 2.6, "brown") for x in (14, 48, 82)], oval(14, 36, 11, 10, "green"), oval(48, 38, 10, 10, "green"), oval(83, 38, 11, 9, "green"),
      shape("M0 56V50Q6 44 10 49Q16 42 22 49Q28 43 34 49Q42 43 48 49Q56 43 62 49Q68 42 74 49Q82 43 88 49Q94 44 100 50V56Z", "leaf"),
      line("M27 52L25 42M31 52V40M35 52L38 43M60 52L58 42M64 52L66 41M69 52L72 44", 2.4, "yellow"), *[oval(x, y, 2.6, 2.6, c) for x, y, c in ((5, 50, "purple"), (22, 51, "pink"), (42, 51, "purple"), (55, 51, "pink"), (77, 51, "purple"), (94, 50, "pink"))],
      # 鋼梁
      rect(0, 55, 100, 17, "roof"), rect(0, 54, 100, 3.4, "cream"), rect(0, 70, 100, 3, "brown"),
      line("M2 70L14 59L26 70L38 59L50 70L62 59L74 70L86 59L98 70", 2.4, "sky"),
      # 橋柱和街道
      rect(0, 90, 100, 10, "brown"),
      *[p for x in (20, 78) for p in (rect(x - 4, 73, 8, 21, "roof"), shape(f"M{x - 10} 73H{x + 10}L{x + 4} 80H{x - 4}Z", "roof"))],
      # 計程車
      shape("M36 92V85L42 84L46 78H57L62 84L68 86V92Z", "yellow"), shape("M45 84L48 80H51V84ZM53 80H56L59 84H53Z", "night"), oval(43, 92, 3.8, 3.8, "roof"), oval(61, 92, 3.8, 3.8, "roof"), rect(49, 75.5, 6, 2.6, "cream"),
      line("M4 97H14M86 97H96", 1.8, "yellow"))
about("l38_09", "高架公園", "高線公園", "高线公园", "紐約高架公園", "空中鐵道公園", "High Line", "The High Line", "Highline Park")

scene("l38_10", "L15", "兩排紅磚樓中間夾著藍色大橋塔",
      bg("yellow"),
      # 橋
      line("M50 12Q80 34 110 40M50 12Q20 34 -10 40", 2.6, "night"),
      rect(33, 14, 8, 70, "night"), rect(59, 14, 8, 70, "night"), rect(30, 10, 40, 6, "night"), shape("M33 16H67V30Q64 21 50 21Q36 21 33 30Z", "night"), line("M37 10V5M63 10V5M50 10V6", 3, "night"),
      line("M41 32L59 44M59 32L41 44", 2.6, "night"), line("M37 18V52M63 18V52", 2, "sky"),
      rect(0, 48, 100, 9, "night"), line("M0 56L6 49L12 56L18 49L24 56L30 49L36 56L42 49L48 56L54 49L60 56L66 49L72 56L78 49L84 56L90 49L96 56", 1.6, "sky"),
      # 橋下的帝國大廈
      shape("M46 84V72H47.6V66H49.2V60H50.8V66H52.4V72H54V84Z", "roof"),
      shape("M41 84V68Q41 59 50 59Q59 59 59 68V84H67V57H33V84Z", "night"),
      # 紅磚樓
      shape("M0 0L30 22V84L0 100Z", "brick"), shape("M100 0L70 22V84L100 100Z", "brick"), shape("M0 0L30 22V26L0 6Z", "brown"), shape("M100 0L70 22V26L100 6Z", "brown"),
      *[shape(f"M{a} {n(y1)}L{b} {n(y2)}V{n(y2 + h2)}L{a} {n(y1 + h1)}Z", "night") for a, b, h1, h2, ys in ((3, 10, 11, 10, ((18, 21.5), (38, 39.5), (58, 57.5), (77, 74.5))), (14, 20, 9.4, 8.6, ((24, 27), (41, 42), (58, 57), (74, 71.4))), (23.5, 28, 8, 7.4, ((29, 31.4), (43.4, 44.2), (57.6, 57), (71, 69.4))))
        for y1, y2 in ys],
      *[shape(f"M{100 - a} {n(y1)}L{100 - b} {n(y2)}V{n(y2 + h2)}L{100 - a} {n(y1 + h1)}Z", "night") for a, b, h1, h2, ys in ((3, 10, 11, 10, ((18, 21.5), (38, 39.5), (58, 57.5), (77, 74.5))), (14, 20, 9.4, 8.6, ((24, 27), (41, 42), (58, 57), (74, 71.4))), (23.5, 28, 8, 7.4, ((29, 31.4), (43.4, 44.2), (57.6, 57), (71, 69.4))))
        for y1, y2 in ys],
      # 石板路
      shape("M30 83H70L100 99V101H0V99Z", "cream"), line("M40 87H46M54 87H60M32 92H40M47 92H54M61 92H69M22 97H32M42 97H52M62 97H74", 2, "roof"))
about("l38_10", "DUMBO", "DUMBO Brooklyn", "Dumbo, Brooklyn", "Brooklyn DUMBO", "布魯克林 DUMBO", "Manhattan Bridge View", "Washington Street Brooklyn")

scene("l38_11", "L15", "鑄鐵柱大窗的老樓，外面掛著之字形逃生梯",
      bg("sky"),
      rect(0, 20, 12, 80, "brick"), rect(88, 14, 12, 86, "brick"), *[rect(x, y, 5, 9, "night") for x, y in ((3, 28), (3, 46), (3, 64), (92, 24), (92, 42), (92, 60))],
      rect(12, 12, 76, 88, "cream"), shape("M8 14L12 5H88L92 14Z", "orange"), line("M18 14V18M28 14V18M38 14V18M50 14V18M62 14V18M72 14V18M82 14V18", 3, "orange"),
      *[p for y in (20, 41, 62) for p in (*[arch(x, 12, y, y + 16, "night") for x in (17, 35, 53, 71)], rect(12, y + 17.5, 76, 2.6, "orange"))],
      # 店面
      rect(12, 83, 76, 17, "green"), rect(17, 86, 26, 14, "yellow"), rect(57, 86, 26, 14, "yellow"), rect(46, 86, 8, 14, "brown"),
      # 逃生梯
      *[p for y in (36, 57, 78) for p in (rect(27, y, 46, 3.2, "brick"), line(f"M28 {y - 7}H72M28 {y - 7}V{y}M39 {y - 7}V{y}M50 {y - 7}V{y}M61 {y - 7}V{y}M72 {y - 7}V{y}", 1.7, "brick"))],
      line("M34 57L64 37M66 78L36 58", 4, "brick"), line("M66 36L40 18", 4, "brick"), line("M34 79V92M40 79V92M34 83H40M34 88H40", 1.8, "brick"))
about("l38_11", "蘇活區 SoHo", "紐約蘇活", "纽约苏活", "蘇活區鑄鐵", "SoHo New York", "SoHo, New York", "SoHo NYC", "SoHo, Manhattan", "SoHo Cast Iron", "Soho Broadway")

# ---------- 種類圖 ----------

scene("i_arcade", "L15", "圓拱玻璃頂的商店街，兩旁是條紋遮陽棚",
      bg("orange"),
      # 拱頂
      shape("M8 48Q8 6 50 6Q92 6 92 48Z", "sky"), line("M50 48V8M50 48L22 16M50 48L78 16M50 48L10 34M50 48L90 34", 2.4, "cream"), line("M26 48Q26 26 50 26Q74 26 74 48", 2.4, "cream"),
      line("M8 50Q8 6 50 6Q92 6 92 50", 6, "brick"),
      # 裡面的街
      rect(8, 48, 84, 52, "brown"), rect(38, 50, 24, 30, "yellow"),
      shape("M8 52L38 56V80L8 96Z", "yellow"), shape("M92 52L62 56V80L92 96Z", "yellow"),
      shape("M8 66L38 64V72L8 80Z", "brick"), shape("M14 65.6L20 65.2V76.8L14 78.4ZM26 64.8L32 64.4V73.6L26 75.2Z", "cream"),
      shape("M92 66L62 64V72L92 80Z", "green"), shape("M86 65.6L80 65.2V76.8L86 78.4ZM74 64.8L68 64.4V73.6L74 75.2Z", "cream"),
      shape("M38 80H62L92 95V101H8V95Z", "cream"), line("M33 85H67M22 92H78M42 80V85M58 80V85M50 85V92M34 85L32 92M66 85L68 92M38 92L36 100M62 92L64 100", 1.6, "orange"),
      # 吊著的燈籠和門柱
      rect(2, 44, 10, 56, "brick"), rect(88, 44, 10, 56, "brick"), rect(2, 44, 96, 6, "cream"), rect(0, 42, 14, 5, "roof"), rect(86, 42, 14, 5, "roof"),
      *[p for x in (26, 50, 74) for p in (line(f"M{x} 50V53", 1.8, "brown"), oval(x, 57, 4.6, 5, "brick" if x != 50 else "orange"), line(f"M{x - 4} 57H{x + 4}", 1.4, "yellow"))])
about("i_arcade", "拱頂商店街", "商店街拱頂", "拱頂商店街", "拱廊商店街", "アーケード商店街", "アーケード街", "Shopping Arcade", "Covered Arcade")

scene("i_chinatown", "L15", "夜裡掛滿紅燈籠的唐人街牌樓",
      bg("night"),
      rect(0, 40, 16, 60, "roof"), rect(84, 34, 16, 66, "roof"), *[rect(x, y, 6, 5, "yellow") for x, y in ((3, 60), (3, 72), (91, 58), (91, 70))],
      # 牌樓
      rect(20, 40, 8, 54, "brick"), rect(72, 40, 8, 54, "brick"), rect(17, 90, 14, 6, "cream"), rect(69, 90, 14, 6, "cream"),
      rect(16, 42, 68, 12, "brick"), rect(34, 43.5, 32, 9, "yellow"), rect(20, 54, 60, 3, "yellow"), *[oval(x, 48, 2.4, 2.4, "yellow") for x in (24, 30, 70, 76)],
      shape("M4 36Q14 36 18 26H82Q86 36 96 36L92 42H8Z", "sky"), line("M18 26H82", 4, "yellow"), line("M28 29L26 39M39 29L38 39M50 29V39M61 29L62 39M72 29L74 39", 2, "night"),
      shape("M26 20Q32 19 35 10H65Q68 19 74 20L71 25H29Z", "sky"), line("M35 10H65", 4, "yellow"), oval(50, 6, 3.4, 3.4, "yellow"), line("M42 13V22M50 13V22M58 13V22", 2, "night"),
      shape("M36 74H64L82 100H18Z", "orange"),
      # 燈籠串
      line("M0 56Q24 74 50 66Q76 74 100 56", 2, "orange"),
      *[p for x, y in ((9, 68), (36, 76), (50, 73), (64, 76), (91, 68)) for p in (oval(x, y, 6.6, 5.8, "brick"), rect(x - 2.6, y - 7, 5.2, 2.2, "yellow"), line(f"M{x - 2.4} {y - 3.6}V{y + 3.6}M{x + 2.4} {y - 3.6}V{y + 3.6}", 1.2, "orange"), line(f"M{x} {y + 6}V{y + 10}", 2, "yellow"))])
about("i_chinatown", "唐人街", "唐人街", "中華街", "中华街", "中國城", "中国城", "Chinatown", "차이나타운", "南京町")

scene("i_bungee", "L15", "從峽谷高橋上綁著彈跳繩頭下腳上跳下去",
      bg("sky"),
      # 峽谷和河
      shape("M0 22H14L19 42L14 58L21 76L18 100H0Z", "brick"), shape("M100 22H86L81 42L86 58L79 76L82 100H100Z", "brick"),
      shape("M0 20H14L16 30L0 34ZM100 20H86L84 30L100 34Z", "green"), line("M0 46H12M0 62H12M0 78H15M100 46H88M100 62H88M100 78H85", 3, "orange"),
      shape("M18 100L21 90H79L82 100Z", "night"), line("M30 95H44M58 96H72", 2.4, "sky"),
      # 橋和跳台
      line("M10 24Q50 36 90 24", 4, "roof"), line("M26 18V28M38 18V30M62 18V30M74 18V28", 2.4, "roof"),
      rect(0, 13, 100, 7, "roof"), line("M4 5H96M4 5V13M19 5V13M34 5V13M66 5V13M81 5V13M96 5V13", 2.2, "cream"),
      rect(40, 13, 20, 9, "yellow"), line("M43 20L47 15M50 20L54 15", 2.4, "brown"),
      # 彈跳繩
      line("M50 22Q50 28 45 29Q40 31 46 33Q58 35 56 38Q55 41 50 42V46", 3.6, "orange"),
      # 頭下腳上的人，看到的是背面
      line("M47.5 47L46.5 62M52.5 47L53.5 62", 6, "night"), rect(43.6, 45, 12.8, 4, "cream"),
      line("M44 72L29 80M56 72L71 80", 5, "yellow"), oval(27.6, 80.8, 2.8, 2.8, "pink"), oval(72.4, 80.8, 2.8, 2.8, "pink"),
      shape("M43 60H57L59 71Q58 76 50 76Q42 76 41 71Z", "yellow"), line("M46 61L47 75M54 61L53 75M43 66H57", 1.8, "brick"),
      rect(47.6, 75, 4.8, 4, "pink"), oval(50, 82.5, 5.6, 5.8, "brown"))
about("i_bungee", "高空彈跳", "高空彈跳", "高空弹跳", "蹦極", "蹦极", "笨豬跳", "Bungee", "Bungy", "バンジージャンプ", "번지점프")

scene("i_skywalk", "L15", "踩在透明玻璃地板上，低頭看得到樹林和河",
      bg("yellow"),
      oval(50, 14, 8, 8, "orange"), shape("M0 26L18 10L36 24L50 18L66 26L84 8L100 22V40H0Z", "green"),
      rect(0, 26, 100, 74, "leaf"),
      # 玻璃底下：樹林和一條河
      shape("M34 26H66L108 100H-8Z", "green"),
      shape("M44 26H56Q64 38 50 46Q34 56 56 66Q82 78 66 100H34Q50 82 32 70Q14 56 34 44Q46 36 44 26Z", "sky"),
      *[shape(f"M{n(x - w)} {y}L{x} {n(y - w * 2.2)}L{n(x + w)} {y}Z", "leaf") for x, y, w in ((36, 38, 2.4), (64, 40, 2.4), (24, 56, 3.4), (70, 57, 3.6), (18, 74, 4.4), (84, 80, 4.8), (10, 92, 5), (28, 90, 4.4))],
      # 玻璃的框
      line("M34 26H66M27 38H73M16 58H84M0 86H100", 2.8, "cream"), line("M50 26V100", 2.8, "cream"),
      line("M20 50L25 44M78 52L74 46M12 80L20 70M88 72L82 64", 2.2, "cream"),
      # 扶手
      line("M34 27L-8 101M66 27L108 101", 5, "roof"),
      line("M32 14L-6 62M68 14L106 62", 4, "brick"), line("M32 14V28M20 30V50M6 48V74M68 14V28M80 30V50M94 48V74", 3, "brick"),
      # 一雙鞋
      *[p for x in (38, 62) for p in (shape(f"M{x - 7} 98V82Q{x - 7} 70 {x} 70Q{x + 7} 70 {x + 7} 82V98Z", "brick"), shape(f"M{x - 7} 80Q{x - 6} 70 {x} 70Q{x + 6} 70 {x + 7} 80Q{x} 76 {x - 7} 80Z", "cream"),
                                      line(f"M{x - 3} 84H{x + 3}M{x - 3} 88.5H{x + 3}", 2, "cream"), shape(f"M{x - 4} 101V93H{x + 4}V101Z", "brown"))])
about("i_skywalk", "高空步道", "高空步道", "天空步道", "天空漫步", "玻璃步道", "玻璃棧道", "玻璃栈道", "Glass Skywalk", "Glass Floor", "스카이워크", "スカイウォーク")

# 種類圖補兩張：飛行傘、泛舟


def canopy(t, up):
    """飛行傘傘面上緣（up=1）或下緣（up=0）的一點，t 從左到右 0～1"""
    x0, y0, cy = (4, 40, -26) if up else (8, 41, 4)
    return n((1 - t) ** 2 * x0 + 2 * t * (1 - t) * 50 + t * t * (100 - x0)), n(((1 - t) ** 2 + t * t) * y0 + 2 * t * (1 - t) * cy)


scene("i_paraglide", "L15", "彩色飛行傘吊著一個人，飛在山谷上空",
      bg("sky"),
      oval(14, 58, 10, 4, "cream"), oval(22, 55, 8, 4.5, "cream"), oval(84, 52, 9, 3.6, "cream"),
      # 山谷
      shape("M0 78L18 62L36 78L62 90V100H0Z", "purple"), shape("M100 70L82 60L64 78L44 92V100H100Z", "purple"),
      shape("M0 88Q24 76 50 88T100 84V100H0Z", "green"), shape("M34 100Q44 92 60 93T82 88Q70 96 62 100Z", "leaf"),
      # 傘繩
      line("".join(f"M{canopy(t, 0)[0]} {canopy(t, 0)[1]}L{x} 62" for t, x in ((.06, 45), (.22, 45), (.38, 45), (.62, 55), (.78, 55), (.94, 55))), 1.5, "brown"),
      # 傘面，一格一格
      *[shape("M{} {}L{} {}L{} {}L{} {}L{} {}L{} {}Z".format(*canopy(i / 8, 1), *canopy((i + .5) / 8, 1), *canopy((i + 1) / 8, 1), *canopy((i + 1) / 8, 0), *canopy((i + .5) / 8, 0), *canopy(i / 8, 0)), c)
        for i, c in enumerate(("brick", "orange", "yellow", "cream", "cream", "yellow", "orange", "brick"))],
      # 坐在吊帶裡的人，看到的是背面
      line("M44 71L45 61M56 71L55 61", 4, "orange"),
      line("M46 84L44 93M54 84L56 93", 4.6, "brown"),
      shape("M42 70Q50 66 58 70L60 84Q50 90 40 84Z", "night"), line("M44 77H56", 2, "yellow"),
      oval(50, 64, 6.4, 6.4, "yellow"))
about("i_paraglide", "飛行傘", "飛行傘", "滑翔傘", "飞行伞", "滑翔伞", "Paragliding", "Paraglide", "パラグライダー", "패러글라이딩")


def rafter(x, y, vest, hat):
    """泛舟的人，看到的是背面：安全帽、救生衣"""
    return [shape(f"M{x - 8} {y + 24}V{y + 11}Q{x - 7} {y + 6} {x} {y + 6}Q{x + 7} {y + 6} {x + 8} {y + 11}V{y + 24}Z", vest), line(f"M{x - 7} {y + 16}H{x + 7}", 2, "cream"),
            rect(x - 2.4, y + 3, 4.8, 5, "pink"), oval(x, y, 6.4, 6, hat), rect(x - 6.4, y, 12.8, 2.6, hat)]


scene("i_rafting", "L15", "橡皮艇載著戴安全帽的人，拿槳衝過白色急流",
      bg("yellow"),
      # 兩岸的山和岩石
      shape("M0 14Q20 8 40 34L34 46H0Z", "green"), shape("M100 14Q80 8 60 34L66 46H100Z", "green"),
      shape("M0 38L16 32L30 40L24 54L0 60Z", "roof"), shape("M100 38L84 32L70 40L76 54L100 60Z", "roof"),
      # 河
      shape("M38 34H62L78 50L100 54V100H0V54L22 50Z", "sky"), line("M44 39H56M2 66Q8 62 14 66M86 66Q92 62 98 66", 3, "cream"),
      # 三個人，兩邊的人往外划
      *rafter(50, 30, "yellow", "brick"), *rafter(29, 38, "orange", "night"), *rafter(71, 38, "orange", "night"),
      line("M26 54L8 76M74 54L92 76", 3.4, "brown"), shape("M10 70L15 75L7 87L1 81Z", "night"), shape("M90 70L85 75L93 87L99 81Z", "night"),
      oval(21, 60, 3, 3, "pink"), oval(79, 60, 3, 3, "pink"),
      # 橡皮艇
      shape("M15 62Q16 54 25 58Q50 66 75 58Q84 54 85 62Q90 86 72 88H28Q10 86 15 62Z", "brick"),
      line("M20 66Q50 77 80 66", 3.4, "cream"), line("M36 75V87M64 75V87", 2.8, "orange"),
      # 白浪
      shape("M0 88Q8 80 16 87Q24 78 34 86Q42 79 50 86Q58 79 66 86Q76 78 84 87Q92 80 100 88V100H0Z", "cream"),
      line("M6 95Q14 90 22 95T38 95M56 95Q64 90 72 95T90 95", 2.6, "sky"))
about("i_rafting", "泛舟", "泛舟", "激流泛舟", "漂流體驗", "漂流体验", "Rafting", "White Water Rafting", "ラフティング", "래프팅")


# ---------- 預覽 ----------

CITIES = {"01": "東京（含千葉）", "03": "大阪", "10": "京都（含宇治）", "09": "福岡", "08": "札幌（含小樽）", "04": "釜山", "06": "曼谷", "07": "香港", "15": "新加坡", "53": "巴黎", "54": "倫敦", "38": "紐約",
          "i": "種類圖"}


def svg(pieces):
    from build import svg_piece
    return '<svg viewBox="0 0 100 100">' + "".join(svg_piece(*p) for p in pieces) + "</svg>"


def page(dark):
    # 很多城市只有一兩張，全部排在同一格線裡，城市寫在代號後面
    body = "<div class='grid'>"
    for no, city in CITIES.items():
        for k in [k for k in SCENES if k.startswith("i_" if no == "i" else f"l{no}_")]:
            art = svg(SCENES[k])
            body += (f'<div class="cell"><div class="card"><div class="art">{art}</div><b>{NAMES[k]}</b><i>{k} {city.split("（")[0]}</i></div>'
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
    box_root = HERE.parents[3] / ".claude/tmp/l15"  # C 槽空間少，暫存放專案這邊
    box_root.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=box_root, ignore_cleanup_errors=True) as box:
        tmp = Path(box) / "l15.html"
        tmp.write_text(html, "utf8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--user-data-dir={Path(box) / 'chrome'}",
                        f"--force-device-scale-factor={scale}", f"--window-size={w},{h}", f"--screenshot={png}", tmp.as_uri()],
                       check=True, capture_output=True)


def check():
    from scenes import SCENES as seoul
    assert not set(SCENES) & set(seoul), "代號跟首爾的撞名"
    assert all(re.fullmatch(r"l\d\d_\d\d|i_[a-z]+", k) and (k[1:3] in CITIES or k[0] == "i") for k in SCENES), "代號格式不對"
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
    shoot(page(False), HERE / "預覽-l15-淺色.png", 1200, 1540)
    shoot(page(True), HERE / "預覽-l15-深色.png", 1200, 1540)
    print(len(SCENES), "張")
