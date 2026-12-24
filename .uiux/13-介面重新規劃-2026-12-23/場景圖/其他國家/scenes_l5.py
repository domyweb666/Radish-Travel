# L5 批地標 36 個：神戶姬路、熊本阿蘇、奈良、芭達雅、峇里島、吉隆坡、北京、廈門。
# 格式跟上一層的 scenes.py 一樣（100×100，由下往上疊）。還沒進 app。
# 改完在這個資料夾跑 `python scenes_l5.py`，重出 預覽-l5-淺色.png、預覽-l5-深色.png；加 --blind 出蓋住名字的 64 尺寸圖。
# 不畫人、不畫臉、不寫字、不放商標和國旗；只用 scenes.py 的 INK 那十個顏色。
import subprocess
import sys
import time
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from scenes import INK, bg, line, oval, rect, ring, roof, shape  # noqa: E402

TMP = HERE.parents[3] / ".claude" / "tmp" / "l5"

SCENES = {}
LABELS = {}   # 給旁白讀的一句話
FILES = {}    # 哪個城市
NAMES = {}
WORDS = {}    # 站名裡出現這些字就用這張圖
ALIAS = {}    # 這一批沒有共用的


def scene(key, file, label, *pieces):
    SCENES[key] = list(pieces)
    LABELS[key] = label
    FILES[key] = file


def n(v):
    return f"{round(v, 1):g}"


def eave(cx, y, w, t, h, ink, up=4):
    """翹簷屋頂：簷口寬 w、屋脊寬 t（都是半寬）、高 h，兩端往上翹 up"""
    k = t + (w - t) * .35
    return shape(f"M{n(cx - w)} {n(y - up)}Q{n(cx - k)} {n(y - 3)} {n(cx - t)} {n(y - h)}H{n(cx + t)}Q{n(cx + k)} {n(y - 3)} {n(cx + w)} {n(y - up)}"
                 f"Q{n(cx + w * .7)} {n(y)} {n(cx + w * .4)} {n(y)}H{n(cx - w * .4)}Q{n(cx - w * .7)} {n(y)} {n(cx - w)} {n(y - up)}Z", ink)


def arch(x, y, w, h, ink):
    """圓頂拱門，x 是左邊、y 是底"""
    r = w / 2
    return shape(f"M{n(x)} {n(y)}V{n(y - h + r)}Q{n(x)} {n(y - h)} {n(x + r)} {n(y - h)}Q{n(x + w)} {n(y - h)} {n(x + w)} {n(y - h + r)}V{n(y)}Z", ink)


# ---------- 神戶・姬路 ----------

scene("l24_02", "Kobe", "紅色鋼管編成、中間細腰的港塔",
      bg("sky"),
      oval(18, 88, 34, 16, "green"), oval(84, 88, 32, 13, "green"),
      rect(0, 86, 100, 14, "night"),
      shape("M33 20C43 38 43 52 26 88H74C57 52 57 38 67 20Z", "cream"),
      line("M30 80L58 44L64 26M39 88L55 44L45 20M61 88L45 44L55 20M70 80L42 44L36 26M50 88L42 60M50 88L58 60M34 72L46 88M66 72L54 88", 2.4, "brick"),
      line("M42 44H58M39 58H61M33 73H67", 2, "brick"),
      line("M33 20C43 38 43 52 26 88M67 20C57 38 57 52 74 88", 4.5, "brick"),
      rect(29, 10, 42, 12, "brick"), rect(29, 14, 42, 3.5, "yellow"), rect(37, 5, 26, 6, "brick"),
      rect(20, 84, 60, 6, "roof"), line("M8 94H24M44 95H58M76 94H92", 2.5, "sky"))

scene("l24_03", "Kobe", "像船帆的白色鋼架屋頂",
      bg("night"),
      shape("M5 36H18Q12 56 19 78H4Q11 56 5 36Z", "brick"), rect(4, 31, 15, 6, "brick"),
      shape("M24 8Q38 48 66 55Q82 56 94 40Q92 60 86 76H32Q36 40 24 8Z", "cream"),
      line("M33 30Q38 54 40 75M43 43Q50 58 52 75M55 51Q62 62 64 75M68 55Q74 64 75 75M37 60Q62 70 89 62", 2.2, "sky"),
      rect(22, 74, 72, 9, "roof"), rect(30, 77, 56, 3, "yellow"),
      rect(0, 83, 100, 17, "sky"), line("M14 92H34M50 90H66M74 95H90", 2.5, "cream"))

scene("l24_04", "Kobe", "跨過海峽、兩座高塔的長吊橋",
      bg("yellow"),
      oval(8, 72, 30, 12, "leaf"), oval(96, 72, 26, 9, "leaf"),
      rect(0, 70, 100, 30, "night"),
      line("M-4 50Q14 42 25 14Q50 84 75 14Q86 42 104 50", 2.6, "green"),
      line("M10 44V60M17 34V60M33 35V60M41 46V60M50 49V60M59 46V60M67 35V60M83 34V60M90 44V60", 1.4, "green"),
      *[p for x in (20, 70) for p in (line(f"M{x} 14V78M{x + 10} 14V78", 3.2, "green"),
                                      line(f"M{x} 16L{x + 10} 28L{x} 40L{x + 10} 52M{x + 10} 16L{x} 28L{x + 10} 40L{x} 52", 1.8, "green"),
                                      rect(x - 4, 77, 18, 6, "roof"))],
      rect(-2, 59, 104, 6, "green"),
      shape("M42 84H60L56 91H46Z", "cream"), rect(48, 79, 6, 5, "brick"),
      line("M8 92H24M74 93H90", 2.5, "sky"))

scene("l24_05", "Kobe", "尖塔頂有公雞風向標的紅磚洋房",
      bg("sky"),
      oval(96, 78, 22, 26, "green"),
      rect(78, 40, 6, 20, "brick"), rect(44, 56, 46, 38, "cream"), shape("M38 60L56 44H84L96 60Z", "brown"),
      line("M52 62V76M62 62V76M72 62V76M82 62V76M46 76H90", 2.6, "brown"),
      rect(44, 77, 46, 17, "brick"),
      rect(16, 52, 32, 42, "brick"), shape("M11 55L32 21L53 55Z", "roof"),
      rect(22, 61, 8, 11, "cream"), rect(34, 61, 8, 11, "cream"), rect(22, 79, 8, 10, "cream"), rect(34, 79, 8, 10, "cream"),
      rect(62, 81, 10, 13, "brown"),
      line("M32 24V14", 2.4, "brown"),
      shape("M20 5Q24 12 30 10Q34 9 35 4Q38 1 41 4L45 6L41 7Q42 16 32 17Q22 17 20 5Z", "brick"),
      rect(0, 92, 100, 8, "green"))

scene("l24_06", "Kobe", "鐵鏽色溫泉水的木框浴池",
      bg("leaf"),
      shape("M0 34Q22 8 50 26Q76 6 100 30V60H0Z", "green"),
      *[rect(x, 34, 9, 26, "brown") for x in range(-1, 100, 11)], line("M0 41H100", 3, "yellow"),
      *[oval(x, y, rx, ry, "roof") for x, y, rx, ry in ((8, 60, 14, 9), (30, 58, 12, 8), (52, 59, 13, 8), (74, 58, 13, 8), (94, 61, 12, 9))],
      shape("M16 62H84L102 100H-2Z", "yellow"), shape("M20 67H80L93 96H7Z", "brick"), shape("M20 71H80L93 100H7Z", "orange"),
      line("M30 82H46M56 90H74", 3, "yellow"),
      line("M34 68Q28 60 34 52T34 34M52 68Q46 58 52 49T52 28M70 68Q64 60 70 52T70 34", 4.2, "cream"))

# ---------- 熊本・阿蘇 ----------

scene("l25_01", "Kumamoto", "石垣上黑色的大小天守",
      bg("orange"),
      shape("M10 68H94Q95 86 104 100H-6Q9 88 10 68Z", "cream"), line("M46 69Q45 86 39 99", 2.6, "roof"),
      line("M20 78H29M16 90H26M56 80H66M74 76H83M66 92H76M84 88H92M48 91H54", 2.6, "roof"),
      # 小天守
      rect(14, 54, 26, 14, "brown"), shape("M9 57L16 49H36L43 57Z", "roof"), line("M10 58H42", 2.6, "cream"),
      rect(18, 41, 16, 9, "brown"), shape("M13 43L20 35H32L39 43Z", "roof"), line("M14 44H38", 2.4, "cream"),
      # 大天守
      rect(44, 54, 48, 14, "brown"), shape("M38 57L48 47H88L98 57Z", "roof"), line("M40 58H96", 2.8, "cream"),
      rect(50, 36, 36, 12, "brown"), shape("M44 39L52 30H84L92 39Z", "roof"), line("M46 40H90", 2.8, "cream"),
      shape("M56 57L68 43L80 57Z", "brown"), line("M56 57L68 43L80 57", 2.8, "cream"),
      rect(57, 19, 22, 11, "brown"), shape("M51 21L60 10H76L85 21Z", "roof"), line("M53 22H83", 2.8, "cream"),
      rect(62, 25, 12, 3, "cream"), line("M60 10L58 6M76 10L78 6", 2.6, "cream"),
      line("M52 63H60M76 63H84M20 63H32", 2.4, "cream"))

scene("l25_02", "Kumamoto", "冒白煙的火山口和藍綠色湖水",
      bg("yellow"),
      shape("M-2 40Q10 28 26 32Q48 22 70 30Q88 26 102 38V100H-2Z", "brown"),
      shape("M4 48Q30 38 50 41Q76 37 97 48Q96 78 78 94H20Q4 76 4 48Z", "brick"),
      shape("M10 57Q34 49 52 52Q76 48 91 57Q88 82 76 94H24Q12 78 10 57Z", "roof"),
      line("M13 64Q24 60 36 60M17 70Q26 67 34 67", 2.4, "orange"),
      oval(48, 82, 33, 12, "sky"), line("M24 81H36M36 87H52", 2.6, "cream"),
      shape("M54 82Q50 70 58 62Q50 54 58 44Q50 30 64 24Q66 8 80 10Q98 8 98 24Q102 38 86 42Q84 52 74 54Q80 64 72 70Q74 78 68 82Z", "cream"),
      shape("M-2 100V86Q16 94 30 97H70Q86 94 102 86V100Z", "brown"))

scene("l25_03", "Kumamoto", "草原水池邊吃草的馬和冒煙的山",
      bg("sky"),
      oval(74, 13, 13, 8, "cream"), oval(86, 7, 13, 7, "cream"), oval(63, 21, 6, 6, "cream"),
      shape("M10 48Q34 38 46 28L54 25L66 26L74 32Q86 42 106 48Z", "roof"),
      shape("M-4 50Q20 34 44 48Q70 40 104 50V64H-4Z", "green"),
      rect(0, 54, 100, 46, "leaf"),
      oval(70, 64, 25, 6.5, "night"), line("M58 63H70M74 66H84", 2, "sky"),
      shape("M36 64Q46 60 58 62Q68 61 71 68Q73 73 71 80L72 95H67L64 81Q54 84 46 81L45 95H40L37 79Q32 80 27 88L22 94Q16 96 15 91L25 72Q29 65 36 64Z", "brown"),
      line("M71 67Q78 72 76 84", 3.4, "orange"), line("M37 65Q30 68 24 78", 3.6, "orange"),
      line("M6 82L8 76L10 82M84 90L86 84L88 90M54 94L56 89L58 94", 2, "green"))

scene("l25_04", "Kumamoto", "水池邊像小富士山的草丘",
      bg("yellow"),
      shape("M-2 74V46Q10 36 20 46Q30 48 32 60H68Q72 46 82 46Q92 36 102 46V74Z", "green"),
      shape("M2 74Q36 64 45 26Q50 18 55 26Q64 64 98 74Z", "leaf"),
      oval(20, 72, 26, 7, "leaf"), oval(82, 73, 26, 6, "leaf"),
      *[oval(x, y, rx, ry, "green") for x, y, rx, ry in ((32, 69, 6, 5), (68, 68, 7, 5.5), (12, 70, 8, 6), (90, 70, 8, 6))],
      rect(0, 75, 100, 25, "sky"),
      shape("M0 74Q24 70 44 76Q66 71 100 75V80Q70 77 46 82Q22 76 0 81Z", "cream"),
      *[oval(x, y, rx, 3, "roof") for x, y, rx in ((10, 94, 7), (25, 90, 6.5), (41, 92, 6.5), (57, 89, 6.5), (73, 92, 6.5), (89, 89, 7))])

scene("l25_05", "Kumamoto", "溪谷邊亮燈的深色木造旅館",
      bg("green"),
      oval(20, 10, 22, 16, "leaf"), oval(60, 6, 24, 14, "leaf"), oval(92, 14, 16, 16, "leaf"),
      # 左邊旅館
      rect(-2, 34, 40, 42, "brown"), shape("M-4 38V24H30L44 38Z", "roof"), rect(-2, 54, 42, 5, "roof"),
      *[rect(x, y, 9, 9, "yellow") for y in (42, 62) for x in (4, 18)],
      # 右邊旅館
      rect(66, 44, 36, 32, "brown"), shape("M58 48L70 34H104V48Z", "roof"),
      *[rect(x, 53, 9, 11, "yellow") for x in (73, 87)],
      # 溪、木橋、岸邊的池
      shape("M42 60H60L82 100H18Z", "sky"),
      shape("M-2 74H36L22 100H-2Z", "roof"), shape("M66 74H102V100H80Z", "roof"),
      line("M34 72Q51 58 69 72", 5, "brick"), line("M36 64Q51 50 67 64M37 70V63M51 63V57M66 70V63", 2.4, "brick"),
      line("M48 78L44 86M56 82L60 92M44 94H50", 2.4, "cream"),
      oval(6, 92, 14, 6, "sky"), line("M4 84Q0 78 4 72M13 84Q9 78 13 72", 2.8, "cream"))

scene("l25_06", "Kumamoto", "柱狀岩壁夾著的河谷、瀑布和小船",
      bg("sky"),
      oval(50, 30, 30, 18, "leaf"),
      shape("M0 10H36L42 30L40 74H0Z", "roof"), shape("M100 10H70L60 34L63 74H100Z", "roof"),
      line("M7 22V72M15 22V72M23 60V72M69 32V72M77 24V72M85 22V72M93 22V72", 2.8, "brown"),
      shape("M0 0H42Q46 14 34 18Q28 26 18 19Q8 26 0 20Z", "green"), shape("M100 0H60Q54 14 66 20Q74 26 82 18Q92 24 100 18Z", "green"),
      shape("M0 73L40 64H63L100 73V100H0Z", "leaf"), line("M6 82H18M10 92H26M82 80H94M44 70H56", 2.6, "green"),
      shape("M22 17H35Q42 26 42 72H26Q30 34 22 17Z", "cream"), line("M31 27Q35 46 34 64", 2.2, "sky"),
      oval(34, 73, 13, 4, "cream"),
      line("M58 80L46 90M78 80L90 88", 2.4, "brown"),
      shape("M44 80Q68 87 92 78Q88 94 74 95H60Q48 93 44 80Z", "brick"), line("M52 85Q68 89 85 83", 2.4, "yellow"))

# ---------- 奈良 ----------

scene("l26_02", "Nara", "兩層屋頂、屋脊有金飾的寬大木殿",
      bg("sky"),
      oval(4, 74, 18, 14, "green"), oval(96, 74, 18, 14, "green"),
      rect(20, 40, 60, 14, "cream"), line("M26 42V52M34 42V52M42 42V52M50 42V52M58 42V52M66 42V52M74 42V52", 2.8, "brown"),
      eave(50, 42, 44, 22, 24, "roof", 3),
      shape("M27 19Q24 14 27 9Q33 11 32 19ZM73 19Q76 14 73 9Q67 11 68 19Z", "yellow"),
      rect(10, 62, 80, 22, "cream"),
      *[rect(x, 62, 4, 22, "brown") for x in (10, 21, 32, 64, 75, 86)],
      eave(50, 65, 50, 34, 15, "roof", 3),
      rect(39, 60, 22, 24, "brown"), shape("M32 65Q42 64 44 57Q50 51 56 57Q58 64 68 65L66 69Q56 67 50 62Q44 67 34 69Z", "roof"),
      line("M33 67Q43 66 45 60Q50 55 55 60Q57 66 67 67", 2.2, "yellow"),
      rect(0, 84, 100, 16, "leaf"), shape("M40 84H60L70 100H30Z", "cream"))

scene("l26_03", "Nara", "朱紅迴廊下的一排銅燈籠",
      bg("green"),
      line("M10 26V72M21 26V72M32 26V72M43 26V72M54 26V72M65 26V72M76 26V72M87 26V72", 2, "leaf"),
      rect(0, 0, 100, 10, "brown"), *[rect(x, 8, 6, 8, "yellow") for x in range(2, 100, 12)], rect(0, 16, 100, 9, "brick"),
      rect(-2, 16, 9, 84, "brick"), rect(93, 16, 9, 84, "brick"),
      *[p for x in (24, 50, 76) for p in (line(f"M{x} 25V33", 2.2, "brown"),
                                         shape(f"M{x - 12} 43Q{x - 4} 40 {x - 3} 33H{x + 3}Q{x + 4} 40 {x + 12} 43Z", "brown"),
                                         rect(x - 8, 43, 16, 15, "yellow"), line(f"M{x - 8} 43V58M{x} 43V58M{x + 8} 43V58", 2.2, "brown"),
                                         shape(f"M{x - 10} 57H{x + 10}L{x + 5} 63H{x - 5}Z", "brown"))],
      rect(0, 72, 100, 6, "brick"), rect(0, 84, 100, 5, "brick"), line("M22 76V86M36 76V86M50 76V86M64 76V86M78 76V86", 4, "brick"),
      rect(0, 89, 100, 11, "cream"))

scene("l26_04", "Nara", "夕陽下倒映在池裡的深色五重塔",
      bg("orange"),
      oval(76, 28, 13, 13, "yellow"),
      line("M46 18V3", 2.6, "brown"),
      *[p for i, y in enumerate((22, 32, 42, 52, 62)) for p in
        (rect(38 - i, y - 2, 16 + i * 2, 9, "brown"), eave(46, y, 19 + i * 2, 5 + i, 8, "brown", 2))],
      line("M37 24H55M36 34H56M35 44H57M34 54H58M33 65H59", 1.4, "yellow"),
      oval(6, 66, 20, 12, "green"), oval(88, 66, 24, 11, "green"), rect(0, 68, 100, 5, "green"),
      rect(0, 73, 100, 27, "night"),
      shape("M26 73H66L62 78H64L60 83H62L58 88H59L55 93H37L33 88H34L30 83H32L28 78H30Z", "brown"),
      line("M20 79H36M52 84H70M34 90H50M76 78H90M8 92H20", 2.2, "orange"))

scene("l26_05", "Nara", "五重塔和金堂並排，外面圍著迴廊",
      bg("leaf"),
      shape("M0 60Q30 44 60 54Q84 46 100 56V80H0Z", "green"),
      # 五重塔
      line("M27 20V5", 2.6, "brown"),
      *[p for i, y in enumerate((24, 34, 44, 54, 65)) for p in
        (rect(21 - i, y - 1, 12 + i * 2, 10, "cream"), line(f"M{27} {y}V{y + 8}", 3, "brown"), eave(27, y, 15 + i * 2, 4 + i, 8, "roof", 2))],
      # 金堂
      rect(60, 50, 26, 9, "cream"), line("M66 50V58M73 50V58M80 50V58", 2.6, "brown"), eave(73, 50, 22, 9, 14, "roof", 2),
      rect(54, 64, 38, 14, "cream"), line("M60 64V78M73 64V78M86 64V78", 3, "brown"), eave(73, 65, 27, 16, 9, "roof", 2),
      # 迴廊
      rect(0, 82, 100, 10, "cream"), *[rect(x, 82, 3, 10, "brown") for x in range(2, 100, 10)],
      shape("M-2 83L3 74H97L102 83Z", "roof"),
      rect(0, 91, 100, 9, "yellow"))

scene("l26_06", "Nara", "整片山坡開滿櫻花，山脊上有佛堂",
      bg("sky"),
      shape("M-2 58Q24 40 52 36Q80 28 102 32V102H-2Z", "green"),
      rect(66, 18, 22, 14, "brown"), eave(77, 20, 19, 7, 13, "roof", 2), eave(77, 28, 23, 12, 6, "roof", 2),
      # 一棵棵櫻花樹，越近越大
      *[p for x, y, s in ((48, 41, .62), (62, 38, .62), (92, 37, .62), (76, 41, .66),
                          (12, 57, .8), (31, 51, .8), (53, 55, .8), (72, 57, .85), (91, 55, .85),
                          (4, 76, 1), (24, 72, 1), (45, 75, 1), (66, 76, 1), (88, 75, 1),
                          (13, 96, 1.2), (38, 97, 1.2), (62, 98, 1.2), (88, 97, 1.2))
        for p in (line(f"M{x} {y}V{n(y + 11 * s)}", 2.4 * s, "brown"), oval(x - 5 * s, y, 5.5 * s, 5 * s, "pink"), oval(x + 5 * s, y, 5.5 * s, 5 * s, "pink"), oval(x, y - 4 * s, 6 * s, 5.5 * s, "pink"))],
      # 前景一枝花
      line("M-2 4Q16 6 40 14M12 6Q18 16 19 30", 3.4, "brown"),
      *[p for cx, cy, r in ((41, 15, 12), (18, 33, 12), (15, 9, 10)) for p in (
          *[oval(cx + dx * r * .58, cy + dy * r * .58, r * .44, r * .44, "pink") for dx, dy in ((0, -1), (.95, -.31), (.59, .81), (-.59, .81), (-.95, -.31))],
          oval(cx, cy, r * .3, r * .3, "brick"))])

# ---------- 芭達雅 ----------

scene("l27_01", "Pattaya", "海邊好多尖頂的木雕大殿",
      bg("sky"),
      rect(0, 68, 100, 32, "night"),
      # 兩側小尖塔
      *[p for x, t in ((20, 40), (80, 40)) for p in (shape(f"M{x} {t}Q{x + 2} {t + 14} {x + 12} {t + 22}H{x - 12}Q{x - 2} {t + 14} {x} {t}Z", "brown"),)],
      *[shape(f"M{x} {t}Q{x + 2} {t + 16} {x + 12} {t + 28}H{x - 12}Q{x - 2} {t + 16} {x} {t}Z", "brown") for x, t in ((35, 24), (65, 24))],
      # 主塔
      shape("M50 2Q51 20 56 26L55 30Q62 38 66 50H34Q38 38 45 30L44 26Q49 20 50 2Z", "brown"),
      # 屋面：往外翹的層層木屋頂
      shape("M2 56Q18 58 28 46H72Q82 58 98 56Q88 68 78 70H22Q12 68 2 56Z", "brown"),
      shape("M12 78Q22 76 30 66H70Q78 76 88 78L84 86H16Z", "brown"),
      line("M16 61Q30 60 36 52M84 61Q70 60 64 52M24 77Q34 76 38 70M76 77Q66 76 62 70", 2.6, "orange"),
      shape("M50 40Q56 52 64 58H36Q44 52 50 40Z", "orange"), shape("M50 47Q53 54 58 58H42Q47 54 50 47Z", "brown"),
      line("M44 30H56M41 37H59M35 40V46M65 40V46M20 52V56M80 52V56", 2.2, "orange"),
      arch(43, 88, 14, 22, "orange"), arch(46, 88, 8, 16, "yellow"),
      shape("M0 88Q22 80 50 86Q80 80 100 88V100H0Z", "green"), oval(12, 86, 12, 7, "green"), oval(90, 86, 12, 7, "green"))

scene("l27_03", "Pattaya", "架在水上的木屋市集和木棧道",
      bg("yellow"),
      oval(50, 40, 60, 16, "leaf"),
      *[p for x, w, y in ((4, 28, 44), (68, 28, 44), (34, 32, 36)) for p in (
          rect(x + 3, y, w - 6, 70 - y, "orange"), rect(x + w / 2 - 5, 58, 10, 12, "brown"),
          shape(f"M{x - 3} {y + 6}Q{x + w * .36} {y - 4} {x + w / 2} {y - 22}Q{x + w * .64} {y - 4} {x + w + 3} {y + 6}Z", "brown"),
          line(f"M{x + w / 2} {y - 20}L{x + w / 2 - 4} {y - 28}M{x + w / 2} {y - 20}L{x + w / 2 + 4} {y - 28}", 2.6, "brown"),
          line(f"M{x + 5} {y + 2}Q{x + w * .42} {y - 5} {x + w / 2} {y - 14}Q{x + w * .58} {y - 5} {x + w - 5} {y + 2}", 2, "orange"))],
      rect(0, 78, 100, 22, "green"),
      line("M8 74V90M22 74V90M36 74V90M50 74V90M64 74V90M78 74V90M92 74V90", 3.4, "brown"),
      rect(-2, 69, 104, 6, "brown"), line("M0 63H30M70 63H100", 2.2, "brown"),
      line("M14 95H28M42 96H56M72 95H86", 2.4, "leaf"),
      oval(26, 57, 3.6, 4.4, "brick"), oval(74, 57, 3.6, 4.4, "brick"))

scene("l27_04", "Pattaya", "幾何圖案的大花園和空中步道",
      bg("sky"),
      oval(22, 26, 34, 12, "green"), oval(80, 26, 34, 14, "green"),
      rect(0, 26, 100, 74, "leaf"),
      shape("M43 26H57L66 100H34Z", "cream"), rect(0, 50, 100, 6, "cream"),
      # 上排：小花圃
      *[p for s in (-1, 1) for p in (oval(50 + s * 28, 40, 16, 6, "green"), oval(50 + s * 28, 40, 10, 3.4, "yellow"))],
      # 下排：大圓形迷宮樹籬
      *[p for s in (-1, 1) for p in (oval(50 + s * 33, 78, 24, 15, "green"), oval(50 + s * 33, 78, 18, 10.5, "leaf"),
                                     oval(50 + s * 33, 78, 13, 7.5, "brick"), oval(50 + s * 33, 78, 7, 4, "yellow"))],
      oval(50, 53, 13, 6, "cream"), oval(50, 53, 8, 3.6, "brick"),
      *[shape(f"M{x} {y - h}L{x + h * .34} {y}H{x - h * .34}Z", "green") for x, y, h in ((38, 48, 15), (62, 48, 15), (32, 70, 20), (68, 70, 20), (27, 99, 26), (73, 99, 26))],
      line("M-2 20Q26 8 52 16T102 10", 4, "orange"), line("M14 14V30M38 13V26M64 17V28M88 13V28", 2.4, "orange"))

scene("l27_05", "Pattaya", "切平的岩壁上用金線刻出坐佛輪廓",
      bg("sky"),
      shape("M-4 78Q20 66 32 34Q42 8 52 7Q64 8 72 32Q82 66 104 78Z", "green"),
      shape("M14 82Q30 56 38 30Q46 12 52 12Q60 13 66 32Q74 60 88 82Z", "roof"),
      # 坐佛輪廓：頭光、肩、盤腿、蓮座，不畫臉
      line("M46 34Q44 28 47 24Q49 22 51 17Q53 22 55 24Q58 28 56 34Q55 37 51 37Q47 37 46 34Z", 2.4, "yellow"),
      line("M48 38Q38 40 37 50L36 60M54 38Q64 40 65 50L66 60", 2.6, "yellow"),
      line("M43 48Q43 56 51 57Q59 56 59 48M36 60Q28 62 28 66Q40 70 51 65Q62 70 74 66Q74 62 66 60", 2.6, "yellow"),
      line("M26 72Q51 78 76 72M28 77Q51 83 74 77", 2.4, "yellow"),
      oval(10, 82, 12, 8, "green"), oval(92, 82, 12, 8, "green"),
      rect(0, 84, 100, 16, "leaf"), shape("M44 84H58L64 100H38Z", "cream"))

scene("l27_06", "Pattaya", "從山丘上看弧形海灣和一排高樓",
      bg("orange"),
      oval(20, 26, 10, 10, "yellow"),
      rect(0, 34, 100, 66, "night"), line("M8 46H20M22 58H34M6 68H18M30 42H40", 2.4, "sky"),
      # 弧形沙灘與市區
      shape("M46 34H102V100H60Q88 70 72 52Q62 42 46 40Z", "yellow"),
      shape("M58 34H102V100H76Q96 72 80 52Q72 42 58 38Z", "leaf"),
      *[rect(x, y, w, b - y, i) for x, y, w, b, i in ((54, 22, 7, 38, "cream"), (63, 14, 8, 42, "roof"), (73, 20, 8, 48, "cream"), (83, 8, 9, 58, "roof"), (93, 18, 9, 64, "cream"),
                                                      (88, 50, 12, 78, "cream"))],
      line("M67 20V34M87.5 15V48", 2.2, "yellow"), line("M57.5 27V34M77 26V42M97 25V44M92 56V72M96 56V72", 2, "sky"),
      shape("M20 52L26 60H20ZM18 50V60H12Z", "cream"), line("M10 63H28", 3, "brick"),
      shape("M-2 78Q26 72 48 86L60 100H-2Z", "green"),
      line("M-2 78Q24 72 46 85M4 78V90M18 77V90M32 80V93M45 86V98", 2.8, "cream"))

# ---------- 峇里島 ----------


def meru(cx, base, tiers, w, step, ink="brown", wall="brick"):
    """峇里島的茅草多層塔，由下往上越來越小"""
    out = [rect(cx - w * .45, base - step * .9, w * .9, step * .9, wall)]
    for i in range(tiers):
        y, hw = base - step * (.8 + i), w * (1 - i * .62 / max(tiers - 1, 1))
        out += [rect(cx - hw * .35, y - step * .9, hw * .7, step, wall),
                shape(f"M{n(cx - hw)} {n(y)}Q{n(cx - hw * .6)} {n(y - step * .3)} {n(cx - hw * .4)} {n(y - step * .72)}H{n(cx + hw * .4)}Q{n(cx + hw * .6)} {n(y - step * .3)} {n(cx + hw)} {n(y)}Z", ink)]
    top = base - step * (.8 + tiers - 1) - step * .7
    return out + [shape(f"M{n(cx - w * .16)} {n(top)}L{n(cx)} {n(top - step * .9)}L{n(cx + w * .16)} {n(top)}Z", ink)]


scene("l28_01", "Bali", "夕陽裡海中黑岩上的多層茅草塔廟",
      bg("orange"),
      oval(34, 46, 20, 20, "yellow"),
      rect(0, 66, 100, 34, "night"),
      *meru(56, 48, 3, 10, 8), *meru(74, 48, 5, 10, 7.4),
      oval(32, 46, 15, 11, "green"), oval(22, 54, 12, 9, "green"), oval(45, 50, 9, 6, "green"), oval(88, 52, 7, 6, "green"),
      shape("M12 58Q24 50 40 52L50 47H84Q94 52 93 60L99 68L92 76L82 78H18L6 74L14 66Z", "brown"),
      line("M20 62H40M52 58H82M28 69H56M66 67H88", 2.2, "roof"),
      line("M0 78Q8 72 16 78T32 78T48 78T64 78T80 78T100 77", 4, "cream"),
      line("M10 90H30M44 88H54M64 92H86", 2.6, "orange"))

scene("l28_02", "Bali", "高高的海崖邊緣一座小塔廟",
      bg("orange"),
      rect(0, 62, 100, 38, "night"), line("M4 70H16M2 82H12M18 76H26", 2.2, "sky"),
      shape("M34 40H102V100H46Q42 90 47 80Q38 70 43 58Q34 50 34 40Z", "cream"),
      shape("M56 46L60 66L57 84L62 100L66 80L63 62Z", "roof"), shape("M80 44L78 60L83 76L80 100H88L89 74L85 58Z", "roof"),
      line("M45 54H52M44 70H51M49 88H55M70 56H76M69 74H76M92 64H99M91 86H98", 2.4, "orange"),
      shape("M28 43Q32 34 46 35Q70 30 102 32V46Q90 54 80 47Q66 55 56 47Q42 52 28 43Z", "green"),
      *meru(44, 38, 3, 13, 8.5, "brown", "brick"), oval(67, 32, 9, 7, "green"), oval(83, 28, 12, 9, "green"), oval(97, 26, 9, 10, "green"),
      line("M16 100Q22 91 30 96Q32 87 40 90M24 87Q32 80 40 81", 4, "cream"))

scene("l28_06", "Bali", "像暴龍低頭的綠色海崖和小白沙灘",
      bg("sky"),
      rect(0, 18, 100, 84, "night"),
      # 外海小岩島
      shape("M10 44L13 28Q17 20 24 23Q30 26 31 44Z", "roof"), shape("M11 36L13 28Q17 20 24 23Q28 25 30 32Q20 30 11 36Z", "green"), line("M7 45H34", 2.4, "cream"),
      # 右邊的淺藍海灣和白浪
      shape("M66 40Q86 40 102 52V102H56Z", "sky"),
      shape("M56 50Q74 64 90 102H40Z", "cream"),
      line("M80 58Q91 74 96 94", 2.6, "cream"),
      # 海岬：灰白崖壁在右，草皮從步道一路蓋到頂
      shape("M44 14Q58 6 72 14L78 42Q70 52 60 52L46 66Z", "roof"), line("M68 20L71 40M61 26L63 44", 2.4, "cream"),
      shape("M-2 102V88Q22 74 32 46Q38 18 50 11Q60 7 68 12Q58 22 57 36Q56 48 48 58Q50 82 62 102Z", "green"),
      line("M20 98Q32 82 38 62T52 22", 2.8, "leaf"),
      # 前景樹叢
      oval(92, 98, 18, 13, "green"), oval(82, 102, 12, 9, "leaf"))

# ---------- 吉隆坡 ----------

scene("l29_03", "KualaLumpur", "銅色圓頂鐘塔和長長的拱廊紅磚樓",
      bg("sky"),
      # 兩側小塔
      *[p for x in (20, 80) for p in (rect(x - 7, 42, 14, 44, "orange"), line(f"M{x - 7} 50H{x + 7}", 2.4, "cream"),
                                      shape(f"M{x - 8} 42Q{x - 9} 32 {x} 27Q{x + 9} 32 {x + 8} 42Z", "brick"), line(f"M{x} 27V22", 2.2, "brick"))],
      rect(0, 56, 100, 30, "orange"), line("M0 57H100M0 70H100", 2.6, "cream"),
      *[arch(x, 85, 8, 12, "brown") for x in (2, 13, 24, 68, 79, 90)], *[arch(x, 67, 5, 7, "brown") for x in (3, 14, 25, 70, 81, 92)],
      # 鐘塔
      rect(38, 26, 24, 60, "orange"), line("M38 45H62M38 52H62M38 59H62", 2.4, "cream"),
      oval(50, 35, 7.5, 7.5, "cream"), line("M50 35V30.5M50 35H53.5", 2, "brown"),
      rect(35, 23, 30, 4, "cream"), shape("M38 23Q34 12 50 5Q66 12 62 23Z", "brick"), line("M50 6V1", 2.4, "brick"),
      arch(43, 86, 14, 21, "cream"), arch(45.5, 86, 9, 17, "brown"),
      rect(0, 86, 100, 14, "leaf"), line("M8 93H30M66 94H88", 2.4, "green"))

scene("l29_04", "KualaLumpur", "樹林上頂著燈籠形觀景層的高塔",
      bg("night"),
      *[rect(x, y, w, 100 - y, "roof") for x, y, w in ((4, 62, 12), (18, 54, 9), (76, 58, 11), (89, 50, 12))],
      *[rect(x, y, 3, 3, "yellow") for x, y in ((8, 67), (21, 60), (21, 68), (80, 64), (93, 56), (93, 65))],
      line("M50 20V2", 2.6, "brick"), rect(47, 10, 6, 12, "cream"),
      shape("M46 44H54L57 92H43Z", "cream"),
      shape("M43 20H57L60 27H40Z", "cream"),
      shape("M32 28Q31 36 38 42L45 49H55L62 42Q69 36 68 28Z", "brick"),
      rect(30, 25, 40, 5, "yellow"), line("M35 35H65M40 41H60", 2.4, "yellow"),
      line("M50 54V84", 2, "sky"),
      oval(50, 98, 34, 17, "green"), oval(14, 96, 24, 13, "green"), oval(88, 96, 24, 14, "green"), oval(34, 92, 9, 6, "leaf"), oval(70, 94, 8, 5, "leaf"))

scene("l29_06", "KualaLumpur", "三角切面、頂著長尖針的玻璃高樓",
      bg("orange"),
      *[rect(x, y, w, 100 - y, i) for x, y, w, i in ((0, 76, 14, "brown"), (12, 68, 12, "roof"), (24, 80, 10, "brown"), (72, 72, 12, "roof"), (83, 64, 17, "brown"))],
      *[rect(x, y, 3, 3, "yellow") for x, y in ((4, 82), (16, 74), (16, 82), (76, 79), (88, 71), (94, 71), (88, 80))],
      shape("M54 34L57.5 1L61 34Z", "night"),
      shape("M40 36L60 24L64 44L62 66L68 94H34L38 66Z", "night"),
      shape("M40 36L60 24L52 56Z", "sky"), shape("M60 24L64 44L62 66L52 56Z", "cream"),
      shape("M38 66L52 56L50 94H34Z", "sky"), shape("M52 56L62 66L68 94H50Z", "night"),
      line("M39 74L46 69M38 82L46 77M37 90L46 85", 2, "night"), line("M56 70L61 75M56 79L63 85", 2, "sky"),
      rect(0, 92, 100, 8, "green"))

scene("l29_07", "KualaLumpur", "掛滿紅燈籠的多層橘瓦廟",
      bg("night"),
      rect(38, 20, 24, 10, "brick"), eave(50, 21, 26, 9, 14, "orange", 6), line("M41 7L38 3M59 7L62 3", 2.6, "yellow"),
      rect(30, 36, 40, 12, "brick"), eave(50, 38, 38, 18, 13, "orange", 6), line("M14 32Q32 38 38 38H62Q68 38 86 32", 2.2, "yellow"),
      rect(16, 56, 68, 26, "cream"), eave(50, 58, 50, 28, 14, "orange", 6), line("M2 52Q24 58 34 58H66Q76 58 98 52", 2.2, "yellow"),
      *[rect(x, 58, 5, 25, "brick") for x in (16, 79)], rect(43, 64, 14, 20, "brown"),
      rect(4, 83, 92, 5, "cream"), line("M8 86V94M18 86V94M28 86V94M72 86V94M82 86V94M92 86V94", 3, "cream"),
      rect(0, 93, 100, 7, "cream"), shape("M38 83H62L68 100H32Z", "orange"), line("M37 89H63M35 95H65", 2, "yellow"),
      *[p for x, y in ((8, 64), (28, 67), (38, 68), (62, 68), (72, 67), (92, 64)) for p in (
          line(f"M{x} {y - 8}V{y + 8}", 1.6, "yellow"), oval(x, y, 5, 5, "brick"))])

# ---------- 北京 ----------

scene("l30_04", "Beijing", "湖邊山上的八角高閣和十七孔長橋",
      bg("sky"),
      shape("M-4 70Q18 42 42 42H66Q88 46 104 70Z", "green"),
      shape("M32 64L37 42H69L74 64Z", "cream"), line("M53 45L42 63M53 45L64 63", 2.4, "orange"),
      rect(43, 14, 20, 28, "brick"),
      *[eave(53, y, w, t, h, "yellow", 3) for y, w, t, h in ((17, 16, 2, 11), (25.5, 18, 9, 5), (33.5, 20, 10, 5), (41, 22, 11, 5))],
      line("M39 17H67M37 25.5H69M35 33.5H71M33 41H73", 1.8, "green"), oval(53, 5, 2.4, 2.6, "yellow"),
      rect(0, 68, 100, 32, "night"),
      # 十七孔橋，中間高兩邊低
      shape("M-2 85Q50 61 102 85V93H-2Z", "cream"),
      *[arch(50 + i * 5.8 - 2, 93, 4, 14 - abs(i) * 1.1, "night") for i in range(-8, 9)],
      line("M-2 83Q50 59 102 83", 2, "orange"),
      line("M10 97H24M42 97H58M74 97H90", 2, "sky"))

scene("l30_05", "Beijing", "鋼條交錯編成、透出紅光的碗形體育場",
      bg("sky"),
      shape("M4 42Q18 26 50 32Q82 26 96 42Q98 62 84 82H16Q2 62 4 42Z", "brick"),
      oval(50, 38, 34, 6, "orange"),
      line("M4 42Q18 26 50 32Q82 26 96 42Q98 62 84 82H16Q2 62 4 42Z", 4, "roof"),
      line("M5 46Q28 50 50 46Q74 50 95 46", 3.4, "roof"),
      line("M8 58L30 34M14 78L44 32M30 82L62 31M50 82L80 33M70 82L93 46M92 58L66 32M86 78L52 33M70 82L36 31M48 82L16 34M28 82L6 48M6 64L40 82M94 62L58 82M22 48L78 78M80 48L20 74", 2.8, "roof"),
      rect(0, 81, 100, 19, "leaf"), rect(0, 81, 100, 4, "cream"),
      oval(8, 84, 9, 7, "green"), oval(24, 86, 7, 5, "green"), oval(92, 84, 9, 7, "green"), oval(76, 86, 7, 5, "green"))

scene("l30_07", "Beijing", "紅牆黃瓦、屋頂有五座小金塔的殿",
      bg("sky"),
      *[p for x, y, s in ((16, 40, .72), (33, 36, .8), (67, 36, .8), (84, 40, .72)) for p in (
          rect(x - 5 * s, y - 8 * s, 10 * s, 12 * s, "brick"), eave(x, y - 7 * s, 11 * s, 4 * s, 7 * s, "orange", 2 * s),
          shape(f"M{n(x - 4 * s)} {n(y - 13 * s)}Q{n(x - 4 * s)} {n(y - 20 * s)} {n(x)} {n(y - 26 * s)}Q{n(x + 4 * s)} {n(y - 20 * s)} {n(x + 4 * s)} {n(y - 13 * s)}Z", "yellow"))],
      rect(42, 24, 16, 16, "brick"), eave(50, 26, 17, 6, 10, "orange", 3),
      shape("M44 17Q44 9 48.5 6L50 1L51.5 6Q56 9 56 17Z", "yellow"),
      shape("M-4 58Q8 54 12 38H88Q92 54 104 58Z", "yellow"),
      line("M20 42L14 54M32 42L28 54M44 42L42 54M56 42L58 54M68 42L72 54M80 42L86 54", 2, "orange"),
      rect(0, 57, 100, 6, "green"), rect(4, 63, 92, 25, "brick"),
      *[rect(x, 68, 12, 14, "orange") for x in (10, 26, 62, 78)], *[line(f"M{x + 6} 68V82M{x} 75H{x + 12}", 1.8, "brick") for x in (10, 26, 62, 78)],
      rect(43, 66, 14, 22, "brown"),
      rect(0, 87, 100, 13, "cream"), line("M38 92H62M34 97H66", 2, "roof"))

# ---------- 廈門 ----------

scene("l31_01", "Xiamen", "小島最高處的大圓岩石和紅瓦洋房",
      bg("sky"),
      shape("M-2 84Q6 58 28 52H78Q94 56 102 84Z", "green"),
      shape("M16 58Q12 40 27 36Q37 37 40 48L42 60Z", "brown"),
      shape("M30 60Q26 38 36 24Q47 12 65 15Q83 19 87 38Q90 52 83 62Z", "roof"),
      line("M42 28Q47 22 54 21", 4, "cream"), line("M54 34Q49 46 54 56M72 32Q77 43 74 54", 2.6, "brown"),
      line("M50 14V7M57 14V6.5M64 15V7M71 17V9M50 10L64 9.5L71 12", 1.8, "cream"),
      oval(20, 62, 14, 9, "green"), oval(84, 62, 14, 9, "green"), oval(54, 64, 20, 8, "green"),
      *[p for x, y in ((12, 74), (36, 70), (60, 74), (82, 71)) for p in (rect(x - 7, y, 14, 14, "cream"), shape(f"M{x - 10} {y + 1}L{x - 5} {y - 7}H{x + 5}L{x + 10} {y + 1}Z", "brick"), rect(x - 2, y + 4, 4, 5, "brown"))],
      rect(0, 84, 100, 16, "night"), line("M12 91H30M46 95H60M70 90H88", 2.6, "sky"))

scene("l31_02", "Xiamen", "頂著紅色大圓頂的淺色洋樓",
      bg("sky"),
      rect(0, 60, 100, 20, "night"),
      # 圓頂
      rect(34, 34, 32, 14, "cream"), *[arch(x, 47, 4.4, 9, "roof") for x in (36.5, 43.5, 52, 59)],
      shape("M32 35Q32 12 50 10Q68 12 68 35Z", "brick"), line("M50 12V33M41 15Q38 24 39 33M59 15Q62 24 61 33", 1.8, "orange"),
      rect(47, 5, 6, 7, "cream"),
      # 樓身
      shape("M8 58L18 47H82L92 58Z", "orange"), rect(10, 57, 80, 33, "cream"), rect(8, 56, 84, 4, "yellow"),
      *[rect(x, 63, 6, 25, "roof") for x in (28, 38, 56, 66)], rect(46, 63, 8, 25, "brown"),
      *[rect(x, y, 6, 8, "roof") for x in (15, 79) for y in (64, 77)],
      rect(26, 74, 48, 3, "cream"),
      oval(4, 88, 15, 15, "green"), oval(96, 88, 15, 15, "green"), rect(0, 90, 100, 10, "green"), shape("M42 90H58L62 100H38Z", "cream"))

scene("l31_03", "Xiamen", "蓮花池後面翹簷的寺和兩座白塔",
      bg("sky"),
      shape("M-4 72Q14 30 40 26Q52 10 70 24Q92 36 104 72Z", "leaf"),
      # 寺
      rect(34, 36, 32, 8, "brick"), eave(50, 38, 27, 15, 13, "green", 7), line("M23 31Q38 36 40 38H60Q62 36 77 31M34 25Q50 27 66 25", 2.4, "orange"),
      rect(28, 50, 44, 18, "cream"), *[rect(x, 50, 4, 18, "brick") for x in (28, 40, 56, 68)], rect(46, 54, 8, 14, "brown"),
      eave(50, 52, 34, 24, 11, "green", 7), line("M16 45Q34 51 38 52H62Q66 51 84 45", 2.4, "orange"),
      # 白塔
      *[p for x in (12, 88) for p in (shape(f"M{x} 16L{x + 8} 70H{x - 8}Z", "cream"), line(f"M{x} 16V9", 2.2, "cream"),
                                      *[line(f"M{n(x - 2.6 - i * 1.1)} {26 + i * 8}H{n(x + 2.6 + i * 1.1)}", 1.8, "roof") for i in range(6)])],
      rect(0, 68, 100, 5, "cream"),
      rect(0, 73, 100, 27, "night"),
      oval(20, 84, 13, 4.5, "green"), oval(80, 83, 13, 4.5, "green"), oval(50, 94, 17, 5, "green"), oval(8, 97, 10, 4, "green"), oval(93, 96, 10, 4, "green"),
      *[p for x, y in ((50, 90), (20, 81), (80, 80)) for p in (shape(f"M{x - 9} {y - 5}Q{x - 6} {y + 3} {x} {y + 3}Q{x + 6} {y + 3} {x + 9} {y - 5}Q{x + 5} {y - 5} {x + 3} {y - 2}Q{x + 3} {y - 7} {x} {y - 10}Q{x - 3} {y - 7} {x - 3} {y - 2}Q{x - 5} {y - 5} {x - 9} {y - 5}Z", "orange"),)])

scene("l31_04", "Xiamen", "海邊兩棟像船帆的彎曲高樓",
      bg("yellow"),
      oval(20, 78, 40, 10, "leaf"), oval(86, 78, 34, 8, "leaf"),
      shape("M20 80Q14 34 44 8Q47 30 43 48Q41 66 44 80Z", "night"), shape("M56 80Q50 34 80 8Q83 30 79 48Q77 66 80 80Z", "night"),
      shape("M35 80Q31 40 44 8Q47 30 43 48Q41 66 44 80Z", "sky"), shape("M71 80Q67 40 80 8Q83 30 79 48Q77 66 80 80Z", "sky"),
      line("M21 60H30M20 48H30M24 36H32M57 60H66M56 48H66M60 36H68", 2.2, "sky"),
      *[rect(x, y, w, 82 - y, i) for x, y, w, i in ((2, 68, 9, "cream"), (12, 72, 8, "brick"), (45, 70, 8, "cream"), (84, 70, 8, "brick"), (92, 66, 8, "cream"))],
      rect(0, 80, 100, 20, "green"), rect(0, 84, 100, 16, "sky"),
      line("M10 91H26M40 95H56M70 90H88", 2.6, "cream"))

scene("l31_06", "Xiamen", "湖邊綠瓦翹頂的紅磚長樓",
      bg("sky"),
      oval(50, 34, 66, 14, "leaf"),
      # 左右兩段長樓：三層拱廊
      rect(2, 36, 96, 38, "brick"), line("M2 49H98M2 61.5H98", 2.4, "cream"),
      *[arch(x, y, 7, 9, "cream") for y in (48, 60.5, 73) for x in (5, 14.5, 24, 69, 78.5, 88)],
      *[arch(x + 1.6, y, 3.8, 6.6, "brown") for y in (48, 60.5, 73) for x in (5, 14.5, 24, 69, 78.5, 88)],
      # 綠琉璃翹脊屋頂，中間高起來
      eave(18, 37, 22, 15, 9, "green", 6), eave(82, 37, 22, 15, 9, "green", 6),
      rect(34, 24, 32, 50, "brick"), line("M34 27V74M66 27V74", 3.4, "cream"),
      eave(50, 27, 24, 13, 12, "green", 8), line("M37 14Q50 18 63 14", 3, "orange"),
      *[rect(x, y, 6, 7, "cream") for x in (39.5, 54.5) for y in (33, 46)], rect(47, 33, 6, 7, "cream"),
      arch(42, 74, 16, 17, "cream"), arch(45, 74, 10, 13, "brown"),
      # 芙蓉湖
      rect(0, 74, 100, 6, "leaf"), rect(0, 79, 100, 21, "night"),
      line("M8 85H22M42 84H58M78 85H92", 2.6, "brick"),
      *[oval(x, y, 9, 3, "green") for x, y in ((18, 94), (84, 93))], *[shape(f"M{x - 5} {y}Q{x - 5} {y - 5} {x - 2} {y - 4}L{x} {y - 8}L{x + 2} {y - 4}Q{x + 5} {y - 5} {x + 5} {y}Z", "pink") for x, y in ((18, 93), (84, 92))])


# ---------- 比對字 ----------

def words(key, name, *w):
    NAMES[key] = name
    WORDS[key] = list(w)


words("l24_02", "神戶港塔", "神戶港塔", "神户港塔", "神戸ポートタワー", "Kobe Port Tower")
words("l24_03", "美利堅公園與海洋博物館", "美利堅公園", "美利坚公园", "神戶海洋博物館", "神户海洋博物馆", "メリケンパーク", "神戸海洋博物館", "Kobe Maritime Museum", "Meriken Park", "川崎世界", "カワサキワールド", "Kawasaki Good Times World")
words("l24_04", "明石海峽大橋", "明石海峽大橋", "明石海峡大桥", "明石大橋", "明石海峡大橋", "Akashi Kaikyo Bridge", "Akashi Kaikyō Bridge", "Akashi Bridge", "舞子海上步道", "舞子海上プロムナード", "Maiko Marine Promenade")
words("l24_05", "北野異人館（風見雞館）", "北野異人館", "北野异人馆", "風見雞館", "风见鸡馆", "風見雞之館", "風見鶏の館", "Weathercock House", "Kitano Ijinkan", "Kazamidori no Yakata")
words("l24_06", "有馬溫泉", "有馬溫泉", "有马温泉", "有馬温泉", "Arima Onsen", "Arima Hot Spring", "金之湯", "金の湯", "Kin no Yu")
words("l25_01", "熊本城", "熊本城", "Kumamoto Castle", "Kumamoto-jo", "銀杏城", "櫻之馬場 城彩苑", "桜の馬場 城彩苑", "加藤神社")
words("l25_02", "阿蘇中岳火山口", "阿蘇中岳", "阿苏中岳", "中岳火山口", "中岳火口", "阿蘇火山口", "阿苏火山口", "阿蘇山火口", "Nakadake Crater", "Mount Aso Crater", "Mt. Aso Crater", "Aso Nakadake")
words("l25_03", "草千里濱", "草千里", "草千里濱", "草千里滨", "草千里ヶ浜", "草千里ケ浜", "Kusasenri", "Kusasenrigahama")
words("l25_04", "水前寺成趣園", "水前寺成趣園", "水前寺成趣园", "水前寺公園", "水前寺公园", "水前寺江津湖公園", "Suizenji Jojuen", "Suizenji Joju-en", "Suizen-ji Jōju-en", "Suizenji Garden", "Suizenji Park")
words("l25_05", "黑川溫泉", "黑川溫泉", "黑川温泉", "黒川温泉", "Kurokawa Onsen", "Kurokawa Hot Spring")
words("l25_06", "高千穗峽（宮崎）", "高千穗峽", "高千穗峡", "高千穂峡", "真名井瀑布", "真名井の滝", "Takachiho Gorge", "Takachihokyo", "Manai Falls")
words("l26_02", "東大寺大佛殿", "東大寺", "东大寺", "東大寺大佛殿", "東大寺大仏殿", "Todai-ji", "Todaiji", "Tōdai-ji", "Daibutsuden")
words("l26_03", "春日大社", "春日大社", "春日大社萬燈籠", "春日大社 万燈籠", "Kasuga-taisha", "Kasuga Taisha", "Kasuga Grand Shrine", "Kasuga Shrine")
words("l26_04", "興福寺五重塔", "興福寺", "兴福寺", "興福寺五重塔", "Kofuku-ji", "Kofukuji", "Kōfuku-ji", "猿澤池", "猿沢池", "Sarusawa Pond")
words("l26_05", "法隆寺", "法隆寺", "Horyu-ji", "Horyuji", "Hōryū-ji", "斑鳩寺", "法隆寺金堂")
words("l26_06", "吉野山櫻花", "吉野山", "吉野櫻花", "吉野山樱花", "吉野千本櫻", "吉野の桜", "金峯山寺", "金峰山寺", "Mount Yoshino", "Yoshinoyama", "Mt. Yoshino", "Kinpusen-ji")
words("l27_01", "真理寺", "真理寺", "真理聖殿", "真理圣殿", "ปราสาทสัจธรรม", "Sanctuary of Truth", "Prasat Satchatham")
words("l27_03", "四方水上市場", "四方水上市場", "四方水上市场", "四區水上市場", "芭達雅水上市場", "芭提雅水上市场", "ตลาดน้ำ 4 ภาค", "ตลาดน้ำสี่ภาค", "Pattaya Floating Market", "Four Regions Floating Market")
words("l27_04", "東芭樂園", "東芭樂園", "东芭乐园", "東巴樂園", "東芭熱帶植物園", "东芭热带植物园", "สวนนงนุช", "Nong Nooch", "Nongnooch", "Suan Nong Nooch")
words("l27_05", "七珍佛山", "七珍佛山", "七珍佛", "芭達雅大佛壁", "เขาชีจรรย์", "Khao Chi Chan", "Khao Chee Chan", "Buddha Mountain")
words("l27_06", "芭達雅觀景台", "芭達雅觀景台", "芭提雅观景台", "芭達雅觀景點", "帕塔納克山", "帕達納山", "จุดชมวิวเขาพระตำหนัก", "เขาพระตำหนัก", "จุดชมวิวพัทยา", "Pattaya Viewpoint", "Pattaya View Point", "Pratumnak Hill", "Phra Tamnak")
words("l28_01", "海神廟", "海神廟", "海神庙", "Pura Tanah Lot", "Tanah Lot")
words("l28_02", "烏魯瓦圖廟", "烏魯瓦圖廟", "烏魯瓦圖寺", "烏魯瓦圖斷崖", "烏魯瓦圖情人崖", "乌鲁瓦图庙", "乌鲁瓦图寺", "乌鲁瓦图情人崖", "Pura Luhur Uluwatu", "Pura Uluwatu", "Uluwatu Temple")
words("l28_06", "佩尼達島精靈墜崖", "精靈墜崖", "精灵坠崖", "精靈墜海灘", "佩尼達島", "佩尼达岛", "珀尼達島", "Pantai Kelingking", "Kelingking", "Nusa Penida", "T-Rex Cliff")
words("l29_03", "獨立廣場與蘇丹阿都沙末大廈", "蘇丹阿都沙末", "苏丹阿都沙末", "蘇丹阿都沙末大廈", "蘇丹亞都沙末", "默迪卡廣場", "默迪卡广场", "吉隆坡獨立廣場", "吉隆坡独立广场", "Bangunan Sultan Abdul Samad", "Sultan Abdul Samad Building", "Dataran Merdeka")
words("l29_04", "吉隆坡塔", "吉隆坡塔", "吉隆坡電視塔", "Menara Kuala Lumpur", "Menara KL", "Kuala Lumpur Tower", "KL Tower")
words("l29_06", "默迪卡 118", "默迪卡118", "默迪卡 118", "獨立118", "Merdeka 118", "Merdeka118", "PNB 118", "Menara Merdeka 118")
words("l29_07", "天后宮", "吉隆坡天后宮", "吉隆坡天后宫", "樂聖嶺天后宮", "乐圣岭天后宫", "Kuil Thean Hou", "Tokong Thean Hou", "Thean Hou Temple", "Thean Hou")
words("l30_04", "頤和園", "頤和園", "颐和园", "佛香閣", "佛香阁", "十七孔橋", "十七孔桥", "昆明湖", "Summer Palace", "Yiheyuan", "Tower of Buddhist Incense", "Seventeen-Arch Bridge")
words("l30_05", "鳥巢", "鳥巢", "鸟巢", "北京國家體育場", "国家体育场", "國家體育場", "Beijing National Stadium", "Bird's Nest", "Bird’s Nest Stadium")
words("l30_07", "雍和宮", "雍和宮", "雍和宫", "Yonghe Temple", "Yonghegong", "Lama Temple")
words("l31_01", "鼓浪嶼日光岩", "日光岩", "鼓浪嶼日光岩", "鼓浪屿日光岩", "晃岩", "鼓浪嶼", "鼓浪屿", "Sunlight Rock", "Gulangyu", "Kulangsu")
words("l31_02", "八卦樓", "八卦樓", "八卦楼", "鼓浪嶼風琴博物館", "鼓浪屿风琴博物馆", "風琴博物館", "风琴博物馆", "Bagua Mansion", "Bagua Building", "Gulangyu Organ Museum")
words("l31_03", "南普陀寺", "南普陀寺", "南普陀", "South Putuo Temple", "Nanputuo Temple", "Nanputuo", "Nanputuosi")
words("l31_04", "雙子塔（世茂海峽大廈）", "世茂海峽大廈", "世茂海峡大厦", "廈門雙子塔", "厦门双子塔", "世茂雙子塔", "世茂双子塔", "Shimao Straits Tower", "Shimao Cross-Strait Plaza", "Xiamen Twin Towers")
words("l31_06", "廈門大學芙蓉樓", "廈門大學", "厦门大学", "廈大芙蓉樓", "芙蓉樓", "芙蓉楼", "芙蓉湖", "Xiamen University", "Furong Building")


# ---------- 預覽 ----------

GROUPS = (("Kobe", "神戶・姬路"), ("Kumamoto", "熊本・阿蘇"), ("Nara", "奈良"), ("Pattaya", "芭達雅"),
          ("Bali", "峇里島"), ("KualaLumpur", "吉隆坡"), ("Beijing", "北京"), ("Xiamen", "廈門"))


def svg(pieces):
    from build import svg_piece
    return '<svg viewBox="0 0 100 100">' + "".join(svg_piece(*p) for p in pieces) + "</svg>"


def page(dark):
    body = ""
    for file, title in GROUPS:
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
h2{{font-size:16px;line-height:22px;margin:0 0 10px}} .grid+h2{{margin-top:24px}}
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


def blind():
    """蓋住名字，只看 64 尺寸"""
    cells = "".join(f'<div style="width:64px;height:64px;border-radius:10px;overflow:hidden">{svg(v)}</div>' for v in SCENES.values())
    return ('<!doctype html><meta charset="utf-8"><style>svg{display:block}body{margin:0;padding:16px;background:#F7F4EE}</style>'
            f'<div style="display:grid;grid-template-columns:repeat(9,64px);gap:12px">{cells}</div>')


def shoot(html, png, w, h, scale=2):
    from build import CHROME
    TMP.mkdir(parents=True, exist_ok=True)
    tmp, out = TMP / "_tmp_l5.html", TMP / "_shot.png"
    tmp.write_text(html, "utf8")
    out.unlink(missing_ok=True)
    # 電腦忙的時候 Chrome 存好圖也不退出，所以圖完整了就自己收掉這一個行程
    run = subprocess.Popen([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--force-device-scale-factor={scale}",
                            f"--window-size={w},{h}", f"--screenshot={out}", tmp.as_uri()], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        for _ in range(180):
            if out.exists() and out.read_bytes()[-8:-4] == b"IEND":
                break
            time.sleep(.5)
        else:
            raise TimeoutError(png)
    finally:
        if run.poll() is None:
            subprocess.run(["taskkill", "/PID", str(run.pid), "/T", "/F"], capture_output=True)
        tmp.unlink()
    out.replace(png)


if __name__ == "__main__":
    assert len(SCENES) == 36 and set(SCENES) == set(NAMES) == set(WORDS) and all(WORDS.values())
    assert all(ink in INK for v in SCENES.values() for _, _, ink in v)
    flat = [w.lower() for v in WORDS.values() for w in v]
    assert len(flat) == len(set(flat)), sorted({w for w in flat if flat.count(w) > 1})
    if "--blind" in sys.argv:
        shoot(blind(), TMP / "blind.png", 710, 330, 2)
    else:
        shoot(page(False), HERE / "預覽-l5-淺色.png", 1200, 1790)
        shoot(page(True), HERE / "預覽-l5-深色.png", 1200, 1790)
    print(len(SCENES), "個")
