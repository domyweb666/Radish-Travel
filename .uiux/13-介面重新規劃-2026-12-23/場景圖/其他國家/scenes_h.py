# H 區 46 種場景圖的色塊座標：風景、街區、買東西、交通、住。哪個國家都會用到。
# 格式跟上一層的 scenes.py 一樣（100×100，由下往上疊），還沒進 app。
# 改完在這個資料夾跑 `python scenes_h.py`，重出 預覽-h-淺色.png、預覽-h-深色.png。
# 不畫人、不寫字、不放商標；只用 scenes.py 的 INK 那十個顏色。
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
LABELS = {}   # 給旁白讀的一句話
FILES = {}
NAMES = {}    # 種類的中文名
WORDS = {}    # 站名裡出現這些字就用這張圖（比對時不分大小寫）


def scene(key, file, label, *pieces):
    SCENES[key] = list(pieces)
    LABELS[key] = label
    FILES[key] = file


def n(v):
    return f"{round(v, 1):g}"


def turn(d, deg, cx=50, cy=50):
    """把路徑轉一個角度（只收大寫 M L Q C Z，座標成對）"""
    a = math.radians(deg)

    def one(m):
        x, y = float(m[1]) - cx, float(m[2]) - cy
        return f"{n(cx + x * math.cos(a) - y * math.sin(a))} {n(cy + x * math.sin(a) + y * math.cos(a))}"
    return re.sub(r"(-?[\d.]+) (-?[\d.]+)", one, d)


def pine(x, base, w, h, ink="green", trunk="brown"):
    """一棵三層的針葉樹"""
    d = ""
    for top, bottom, half in ((0, .45, .3), (.22, .72, .4), (.48, 1, .5)):
        d += f"M{n(x)} {n(base - h + h * top)}L{n(x + w * half)} {n(base - h + h * bottom)}H{n(x - w * half)}Z"
    return [rect(x - w * .07, base - 1, round(w * .14, 1), round(h * .16, 1), trunk), shape(d, ink)]


def star(x, y, r, ink="yellow"):
    """四個尖角的星星"""
    k = r * .22
    return shape(f"M{n(x)} {n(y - r)}L{n(x + k)} {n(y - k)}L{n(x + r)} {n(y)}L{n(x + k)} {n(y + k)}L{n(x)} {n(y + r)}"
                 f"L{n(x - k)} {n(y + k)}L{n(x - r)} {n(y)}L{n(x - k)} {n(y - k)}Z", ink)


# ---------- 風景 ----------

scene("h_lake", "Nature", "山的倒影映在湖面上",
      bg("leaf"),
      shape("M-6 50L26 12L48 38L68 20L106 50Z", "night"),
      shape("M26 12L37 25L30.5 23L25 30L20 24L15.5 25Z", "cream"), shape("M68 20L80 29.5L72 28L67 34L60 27.3Z", "cream"),
      rect(0, 50, 100, 50, "sky"),
      shape("M-6 54L26 82L48 63L68 76L106 54Z", "night"),
      line("M30 60H74M-4 68H22M44 70H60M78 64H104M18 75H36", 3, "sky"),
      rect(0, 47, 100, 7, "green"),
      shape("M0 92Q30 84 60 92T100 88V100H0Z", "green"),
      *pine(88, 94, 22, 50))

scene("h_forest", "Nature", "一整片高高的樹林",
      bg("cream"),
      *[p for x, h in ((6, 62), (30, 72), (54, 66), (78, 74), (98, 62)) for p in pine(x, 78, 30, h, "leaf", "leaf")],
      rect(0, 76, 100, 24, "leaf"),
      *[p for x, b, h in ((18, 84, 60), (66, 82, 64), (92, 90, 56), (42, 92, 58)) for p in pine(x, b, 32, h)])

scene("h_canyon", "Nature", "兩邊峭壁夾著一條河",
      bg("yellow"),
      oval(50, 50, 22, 16, "leaf"),
      rect(20, 60, 60, 40, "leaf"), shape("M48 58H54Q62 68 50 76Q40 84 56 102H30Q24 84 40 74Q52 66 48 58Z", "sky"),
      shape("M-2 14H34L38 34H32L40 54L34 72L26 102H-2Z", "roof"),
      shape("M102 14H66L62 34H68L60 54L66 72L74 102H102Z", "roof"),
      shape("M-2 8H34L36 18Q16 26 -2 20Z", "green"), shape("M102 8H66L64 18Q84 26 102 20Z", "green"),
      line("M0 36H20M8 50H26M0 64H22M6 78H20M100 36H80M92 50H74M100 64H78M94 78H80", 4.5, "cream"),
      line("M34 38Q50 22 66 38", 4, "brick"), line("M34 38H66M42 33V38M50 30V38M58 33V38", 3, "brick"))

scene("h_desert", "Nature", "起伏的沙丘",
      bg("sky"),
      oval(20, 22, 11, 11, "cream"),
      shape("M0 58Q24 42 46 56T100 44V80H0Z", "brick"),
      shape("M-2 74Q34 68 58 34Q84 62 102 66V102H-2Z", "yellow"),
      shape("M58 34Q84 62 102 66V102H50Q30 88 50 72Q68 58 58 34Z", "orange"),
      line("M4 84Q12 78 20 84T36 84M10 94Q18 88 26 94T42 94", 2.5, "orange"))

scene("h_glacier", "Nature", "流進海裡的冰川",
      bg("sky"),
      shape("M-8 66L18 12L46 66Z", "roof"), shape("M108 66L80 8L52 66Z", "roof"),
      shape("M18 12L27 29L20 26L15 32L10 28.6Z", "cream"), shape("M80 8L89.5 28L82 24L76 31L71 27Z", "cream"),
      shape("M40 26Q50 20 60 26Q58 44 80 54L96 62V84H4V62L20 54Q42 44 40 26Z", "cream"),
      line("M44 40Q50 43 56 40M36 50Q50 56 64 50M20 60Q50 68 80 60", 3, "sky"),
      line("M14 70V82M26 72V82M38 73V82M50 74V82M62 73V82M74 72V82M86 70V82", 3, "sky"),
      rect(0, 82, 100, 18, "night"),
      shape("M14 94L20 86L30 88L34 94Z", "cream"), shape("M62 96L70 87L78 90L84 96Z", "cream"))

scene("h_star", "Nature", "山坡上的滿天星星",
      bg("night"),
      shape("M36 12Q18 14 16 32Q18 50 38 50Q46 50 51 44Q34 44 31 30Q30 20 36 12Z", "yellow"),
      star(66, 20, 12, "cream"), star(86, 42, 9, "yellow"), star(62, 50, 7, "cream"),
      *[oval(x, y, 2, 2, "cream") for x, y in ((50, 10), (88, 14), (76, 58), (12, 62), (48, 64), (8, 12))],
      shape("M0 82Q30 66 60 78T100 74V100H0Z", "green"),
      *pine(22, 82, 18, 28, "leaf"), *pine(82, 82, 22, 30, "leaf"))

scene("h_cloudsea", "Nature", "太陽從雲海上升起",
      bg("orange"),
      line("M50 14V4M24 22L17 14M76 22L83 14M12 46H3M88 46H97", 5, "yellow"),
      oval(50, 48, 24, 24, "yellow"),
      *[oval(x, y, r, 14, "sky") for x, y, r in ((6, 70, 20), (36, 66, 20), (68, 68, 22), (98, 66, 18))],
      rect(0, 70, 100, 30, "sky"),
      shape("M-2 92L20 50L44 92Z", "night"), shape("M58 92L82 56L108 92Z", "night"),
      *[oval(x, y, rx, 13, "cream") for x, y, rx in ((8, 86, 20), (38, 82, 20), (66, 88, 22), (96, 84, 18))],
      rect(0, 88, 100, 12, "cream"))

scene("h_sunset", "Nature", "夕陽沉進海裡",
      bg("brick"),
      rect(0, 24, 100, 20, "orange"), rect(0, 40, 100, 24, "yellow"),
      oval(64, 58, 19, 19, "cream"),
      rect(0, 60, 100, 40, "night"),
      line("M46 67H82M54 75H74M48 83H80", 4, "yellow"),
      shape("M-2 26Q18 22 34 30Q48 38 48 66H36Q36 46 26 46Q16 46 16 66H-2Z", "brown"),
      shape("M0 86Q24 80 50 92T100 94V100H0Z", "orange"))

scene("h_cliff", "Nature", "海邊高高的白色斷崖",
      bg("sky"),
      rect(0, 62, 100, 38, "night"),
      shape("M102 44H80L74 56L76 72H102Z", "cream"), shape("M102 36Q86 36 78 46L82 50H102Z", "green"),
      shape("M-2 32H56L58 48L64 62L60 74L70 90H-2Z", "cream"),
      shape("M-2 18Q34 18 60 34L57 44Q28 34 -2 38Z", "green"),
      line("M4 52H40M14 64H50M4 76H36", 3.5, "orange"),
      line("M4 92Q14 86 24 92T44 92T64 92T80 92", 5, "sky"), line("M74 74H96", 3, "sky"))

scene("h_stream", "Nature", "樹林裡有大石頭的溪",
      bg("green"),
      *[oval(x, y, r, r, "leaf") for x, y, r in ((8, 10, 20), (30, 4, 14), (92, 12, 22), (70, 4, 12))],
      shape("M42 0H58Q54 20 68 34Q84 50 66 64Q60 78 88 100H8Q14 78 34 62Q48 48 38 32Q34 14 42 0Z", "sky"),
      line("M50 14V24M54 38Q60 46 54 54M36 74Q42 80 38 90M60 84L66 92", 3.5, "cream"),
      oval(26, 46, 15, 11, "roof"), oval(80, 38, 14, 12, "roof"), oval(88, 74, 17, 13, "roof"), oval(8, 82, 16, 14, "roof"),
      oval(34, 66, 7, 4.5, "cream"), oval(51, 68, 7, 4.5, "cream"), oval(67, 64, 6.5, 4, "cream"))


scene("h_ropebridge", "Nature", "掛在山谷上的木板吊橋",
      bg("leaf"),
      oval(50, 40, 40, 22, "sky"),
      shape("M26 100Q40 78 50 78T74 100Z", "sky"),
      shape("M-2 44H18Q24 70 42 84L30 102H-2Z", "green"), shape("M102 44H82Q76 70 58 84L70 102H102Z", "green"),
      line("M14 20Q50 58 86 20", 3.5, "brown"),
      line("M26 31V56M38 38V61M50 39V63M62 38V61M74 31V56", 2.5, "brown"),
      line("M10 45Q50 80 90 45", 8, "orange"), line("M20 48V56M30 54V62M40 58V67M50 59V68M60 58V67M70 54V62M80 48V56", 2, "brown"),
      line("M14 14V50M86 14V50", 7, "brown"),
      line("M14 18L-2 34M86 18L102 34", 3, "brown"))

# ---------- 街區 ----------

scene("h_stonebridge", "Town", "兩個拱的石橋和倒影",
      bg("yellow"),
      oval(8, 34, 18, 16, "green"), oval(92, 34, 18, 16, "green"),
      rect(0, 58, 100, 42, "sky"),
      shape("M-2 58H102V80Q50 90 -2 80Z", "night"),
      shape("M-2 36Q50 20 102 36V58H-2Z", "roof"), line("M-2 34Q50 18 102 34", 6, "cream"),
      shape("M9 58A18 18 0 0 1 45 58Z", "yellow"), shape("M55 58A18 18 0 0 1 91 58Z", "yellow"),
      shape("M9 58A18 18 0 0 0 45 58Z", "sky"), shape("M55 58A18 18 0 0 0 91 58Z", "sky"),
      line("M9 58A18 18 0 0 1 45 58M55 58A18 18 0 0 1 91 58", 4, "cream"),
      line("M20 94H44M62 92H84", 3, "cream"))

scene("h_oldgate", "Town", "兩座圓塔夾著的舊城門",
      bg("leaf"),
      rect(30, 42, 40, 50, "orange"), *[rect(x, 35, 7, 8, "orange") for x in (35, 46.5, 58)],
      *[p for x in (4, 66) for p in (
          rect(x, 28, 30, 64, "brick"), *[rect(x - 2 + i * 13, 16, 8, 10, "brick") for i in range(3)],
          rect(x - 2, 24, 34, 8, "brick"), line(f"M{x + 15} 46V56", 5, "brown"),
          line(f"M{x + 4} 38H{x + 10}M{x + 20} 66H{x + 26}M{x + 5} 74H{x + 11}", 3, "orange"))],
      shape("M37 92V68Q37 53 50 53Q63 53 63 68V92Z", "brown"),
      line("M44 58V78M50 55V78M56 58V78M39 66H61M39 75H61", 2.5, "yellow"),
      rect(0, 90, 100, 10, "cream"), shape("M37 90H63L72 100H28Z", "yellow"))

scene("h_clocksquare", "Town", "廣場上的鐘樓",
      bg("orange"),
      rect(2, 56, 30, 34, "sky"), shape("M-2 58L17 40L36 58Z", "brick"),
      rect(68, 50, 30, 40, "leaf"), shape("M64 52L83 34L102 52Z", "brown"),
      *[rect(x, y, 7, 9, "night") for x, y in ((8, 64), (20, 64), (74, 60), (86, 60), (74, 74), (86, 74))],
      line("M50 10V2", 3, "yellow"), shape("M30 28L50 6L70 28Z", "green"),
      rect(34, 28, 32, 62, "cream"), rect(30, 26, 40, 5, "yellow"), rect(34, 60, 32, 4, "yellow"),
      oval(50, 45, 13, 13, "night"), oval(50, 45, 10, 10, "cream"), line("M50 45V38M50 45L55 48", 2.5, "night"),
      shape("M43 90V78Q43 70 50 70Q57 70 57 78V90Z", "brown"),
      rect(0, 88, 100, 12, "roof"))

scene("h_fountain", "Town", "兩層水盤的噴泉",
      bg("green"),
      rect(0, 80, 100, 20, "leaf"),
      oval(50, 86, 46, 11, "cream"), oval(50, 83, 39, 7, "sky"),
      rect(45, 30, 10, 52, "cream"),
      line("M50 14Q32 10 30 48M50 14Q68 10 70 48M50 12V30", 4, "sky"),
      line("M24 52Q12 56 13 80M76 52Q88 56 87 80M36 56V80M64 56V80", 4, "sky"),
      shape("M37 32H63Q61 41 50 42Q39 41 37 32Z", "cream"),
      shape("M20 50H80Q76 64 50 66Q24 64 20 50Z", "cream"), line("M26 52H74", 3, "sky"),
      shape("M42 82L45 66H55L58 82Z", "cream"))

scene("h_station", "Town", "有大拱窗和時鐘的紅磚車站",
      bg("sky"),
      rect(4, 46, 92, 36, "brick"), rect(4, 58, 92, 4, "cream"),
      shape("M2 46L8 34H22L28 46Z", "green"), shape("M72 46L78 34H92L98 46Z", "green"),
      *[rect(x, 66, 7, 16, "yellow") for x in (9, 20, 73, 84)],
      shape("M27 82V44Q27 20 50 20Q73 20 73 44V82Z", "cream"),
      shape("M32 82V48Q32 31 50 31Q68 31 68 48V82Z", "yellow"),
      line("M50 32V82M41 36V82M59 36V82M32 58H68", 3, "brown"),
      oval(50, 17, 11, 11, "brown"), oval(50, 17, 8, 8, "cream"), line("M50 17V12M50 17H54", 2.2, "brown"),
      rect(0, 82, 100, 18, "roof"), rect(27, 82, 46, 5, "cream"), line("M-2 94H102", 4, "yellow"))

scene("h_library", "Town", "柱子中間擺滿書的圖書館",
      bg("night"),
      shape("M4 34L50 8L96 34Z", "cream"),
      shape("M50 20Q42 15 33 19V29Q42 26 50 30Q58 26 67 29V19Q58 15 50 20Z", "orange"), line("M50 21V29", 2.5, "brown"),
      rect(8, 36, 84, 46, "brown"),
      *[rect(x, y, w, 80 - y, c) for x, y, w, c in (
          (20, 48, 5, "brick"), (25, 44, 5, "yellow"), (30, 50, 6, "sky"),
          (44, 45, 4, "leaf"), (48, 51, 4, "orange"), (52, 47, 4, "brick"),
          (64, 50, 5, "yellow"), (69, 45, 5, "green"), (74, 48, 6, "orange"))],
      *[rect(x, 36, 8, 44, "cream") for x in (12, 36, 56, 80)],
      rect(6, 34, 88, 5, "yellow"), rect(6, 80, 88, 8, "cream"), rect(0, 88, 100, 12, "sky"))

scene("h_campus", "Town", "校舍前的一頂學士帽",
      bg("sky"),
      rect(6, 34, 88, 34, "brick"), rect(38, 18, 24, 50, "brick"), shape("M34 20L50 4L66 20Z", "roof"),
      rect(3, 30, 33, 6, "roof"), rect(64, 30, 33, 6, "roof"),
      *[rect(x, 42, 6, 10, "yellow") for x in (12, 24, 70, 82)], oval(50, 28, 5, 5, "cream"),
      rect(0, 60, 100, 40, "leaf"),
      shape("M28 66V84Q50 98 72 84V66Z", "night"),
      shape("M50 44L98 62L50 82L2 62Z", "roof"),
      line("M50 62L86 68V84", 3, "yellow"), shape("M83 82H89L91 95H81Z", "yellow"))

scene("h_monument", "Town", "台階上的方尖碑和花圈",
      bg("leaf"),
      oval(10, 74, 20, 20, "green"), oval(90, 74, 20, 20, "green"),
      shape("M42 78L45 16L50 5L55 16L58 78Z", "cream"), shape("M50 5L55 16L58 78H50Z", "roof"),
      rect(34, 72, 32, 12, "cream"), rect(50, 72, 16, 12, "roof"),
      rect(20, 82, 60, 8, "cream"), rect(8, 90, 84, 10, "yellow"),
      ring(50, 76, 9, 9, 5, "green"), oval(50, 85, 4, 3, "brick"))

scene("h_graffiti", "Town", "磚牆上的彩色塗鴉和噴漆罐",
      bg("brick"),
      line("M0 14H100M0 32H100M0 50H100M0 68H100M0 86H100M20 0V14M60 0V14M40 14V32M80 14V32M20 32V50M60 32V50M40 50V68M20 68V86M40 86V100", 1.8, "orange"),
      line("M10 72Q10 22 42 22T66 44", 9, "yellow"), line("M22 72Q22 34 42 34T58 50", 9, "sky"),
      line("M34 72Q34 47 43 47T47 56", 9, "leaf"),
      line("M10 72V82M22 72V90M34 72V80", 4, "cream"),
      rect(62, 58, 28, 42, "cream"), rect(62, 70, 28, 16, "night"),
      shape("M62 58Q63 50 70 49H82Q89 50 90 58Z", "roof"), rect(71, 41, 10, 9, "yellow"),
      *[oval(x, y, r, r, "sky") for x, y, r in ((85, 40, 2.8), (90, 32, 2.4), (81, 31, 2.4), (92, 44, 2.2))])

scene("h_factory", "Town", "紅磚煙囪和鋸齒屋頂的老工廠",
      bg("yellow"),
      shape("M14 60L17 8H29L32 60Z", "brick"), rect(15, 6, 16, 6, "brown"), rect(16, 20, 14, 4, "cream"),
      shape("M42 60L44 24H54L56 60Z", "brick"), rect(42.5, 22, 13, 5, "brown"), rect(43.5, 34, 11, 3.5, "cream"),
      shape("M4 90V62L27 46V62L50 46V62L73 46V62L96 46V90Z", "roof"),
      *[shape(f"M{x} 63L{x + 16} 52V63Z", "sky") for x in (8, 31, 54, 77)],
      *[rect(x, 70, 12, 10, "orange") for x in (10, 28, 60, 78)], rect(44, 70, 12, 20, "brown"),
      rect(0, 88, 100, 12, "green"))

scene("h_rooftop", "Town", "屋頂上的調酒和城市夜景",
      bg("night"),
      rect(0, 46, 20, 40, "roof"), rect(22, 34, 16, 52, "roof"), rect(66, 40, 14, 46, "roof"), rect(82, 28, 18, 58, "roof"),
      *[rect(x, y, 4, 5, "yellow") for x, y in ((5, 54), (12, 62), (27, 42), (27, 56), (70, 48), (87, 36), (87, 50), (93, 60))],
      line("M-2 10Q26 28 50 12T102 12", 2, "cream"),
      *[oval(x, y, 4, 4, c) for x, y, c in ((12, 20, "yellow"), (28, 22, "orange"), (44, 18, "yellow"), (60, 11, "orange"), (76, 14, "yellow"), (91, 17, "orange"))],
      line("M50 66V88", 4, "cream"), shape("M24 36H76L50 68Z", "cream"), shape("M32 42H68L50 63Z", "orange"),
      line("M58 48L72 28", 2.5, "brick"), oval(60, 45, 5, 5, "leaf"),
      rect(0, 84, 100, 16, "brown"), oval(50, 86, 15, 4, "cream"))

# ---------- 買東西 ----------

scene("h_flea", "Buy", "地墊上擺著檯燈、相機和舊畫框",
      bg("leaf"),
      shape("M14 48H86L102 98H-2Z", "brick"),
      shape("M28 48H42L34 98H14ZM58 48H72L86 98H66Z", "cream"),
      rect(52, 16, 36, 42, "orange"), rect(58, 22, 24, 30, "sky"), shape("M58 52V44L67 34L74 42L82 36V52Z", "green"),
      line("M26 36V62", 5, "brown"), shape("M17 12H35L44 38H8Z", "yellow"), oval(26, 64, 12, 5, "brown"),
      rect(42, 68, 36, 22, "roof"), rect(50, 62, 14, 8, "roof"), oval(60, 79, 9, 9, "cream"), oval(60, 79, 5, 5, "night"),
      rect(45, 72, 5, 4, "yellow"))


def top(x, ink, extra=()):
    """掛在橫桿上的一件上衣，x 是中線"""
    return [line(f"M{x} 26V18", 2.5, "brown"),
            shape(f"M{x - 7} 26H{x + 7}L{x + 17} 34L{x + 14} 50L{x + 10} 47V78H{x - 10}V47L{x - 14} 50L{x - 17} 34Z", ink), *extra]


scene("h_vintage", "Buy", "吊桿上掛著三件舊衣服",
      bg("yellow"),
      line("M6 94V16H94V94", 4, "roof"), line("M0 95H14M86 95H100", 5, "roof"),
      *top(24, "brick", (line("M16 54H32M16 63H32M16 72H32", 4, "cream"),)),
      *top(77, "green", (line("M77 30V77", 2.5, "cream"), rect(68, 60, 6, 7, "leaf"), rect(80, 60, 6, 7, "leaf"))),
      line("M50 26V18", 2.5, "brown"),
      shape("M43 26H57L60 48L70 88H30L40 48Z", "night"), rect(39, 46, 22, 5, "orange"),
      *[oval(x, y, 2.4, 2.4, "cream") for x, y in ((45, 60), (55, 64), (42, 74), (52, 78), (62, 80))])

scene("h_vinyl", "Buy", "抽出一半的黑膠唱片",
      bg("orange"),
      oval(62, 50, 34, 34, "roof"), ring(62, 50, 27, 27, 1.8, "cream"), ring(62, 50, 20, 20, 1.8, "cream"),
      oval(62, 50, 12, 12, "brick"), oval(62, 50, 3, 3, "cream"),
      rect(6, 14, 52, 72, "cream"),
      oval(32, 40, 17, 17, "yellow"), shape("M6 58Q19 44 32 58T58 58V86H6Z", "night"), line("M12 72Q22 64 32 72T52 72", 4, "sky"))

scene("h_toy", "Buy", "套圈圈、積木和皮球",
      bg("sky"),
      rect(0, 84, 100, 16, "orange"),
      line("M30 20V82", 5, "brown"),
      *[line(f"M{30 - w} {y}H{30 + w}", 12, c) for y, w, c in ((78, 19, "brick"), (66, 15, "orange"), (54, 11, "yellow"), (42, 7, "green"))],
      oval(30, 26, 9, 9, "brick"),
      rect(58, 62, 22, 22, "green"), oval(69, 73, 6, 6, "yellow"), rect(60, 40, 20, 22, "yellow"),
      shape("M64 57L70 45L76 57Z", "brick"), shape("M56 40L70 20L84 40Z", "brick"),
      oval(88, 77, 10, 10, "cream"), line("M80 72Q88 78 96 72", 3, "night"))

scene("h_stationery", "Buy", "筆記本、鉛筆和紙膠帶",
      bg("green"),
      rect(16, 12, 54, 74, "cream"), rect(16, 12, 14, 74, "sky"),
      line("M10 22H22M10 34H22M10 46H22M10 58H22M10 70H22", 4, "roof"),
      line("M38 26H62M38 38H58", 3.5, "leaf"),
      shape("M59.8 69.9L48.2 62.1L76.2 20.1L87.8 27.9Z", "yellow"), shape("M76.2 20.1L80.6 13.4L92.2 21.2L87.8 27.9Z", "brick"),
      shape("M59.8 69.9L48.2 62.1L44 81Z", "orange"), shape("M49.3 77.3L45.4 74.7L44 81Z", "brown"),
      ring(80, 80, 10, 10, 9, "orange"))

scene("h_super", "Buy", "裝滿東西的購物車",
      bg("cream"),
      line("M36 38L50 12", 11, "orange"), line("M41 24L46 26M38 31L43 33", 2.5, "yellow"),
      rect(52, 16, 18, 26, "sky"), shape("M52 16L56 8H66L70 16Z", "night"),
      oval(78, 32, 10, 11, "brick"), line("M78 22L81 16", 3, "brown"),
      oval(28, 34, 8, 9, "green"),
      line("M4 20H14L30 74H84", 5, "roof"),
      shape("M18 38H94L86 64H26Z", "green"),
      line("M36 40L39 62M50 40V62M64 40V62M78 40L75 62M24 50H88", 3, "leaf"),
      oval(38, 86, 8, 8, "roof"), oval(76, 86, 8, 8, "roof"), oval(38, 86, 3, 3, "cream"), oval(76, 86, 3, 3, "cream"))

scene("h_drug", "Buy", "藥瓶、膠囊和藥片",
      bg("sky"),
      rect(0, 84, 100, 16, "green"),
      rect(16, 32, 40, 54, "cream"), rect(20, 14, 32, 14, "green"), rect(24, 26, 24, 8, "cream"),
      rect(31, 44, 10, 30, "green"), rect(21, 54, 30, 10, "green"),
      shape("M65.6 51.8L72.1 40.5A8.5 8.5 0 0 1 86.9 49L80.4 60.3Z", "brick"),
      shape("M65.6 51.8L59.1 63.1A8.5 8.5 0 0 0 73.9 71.6L80.4 60.3Z", "yellow"),
      oval(84, 82, 10, 6, "cream"), line("M79 82H89", 2.5, "orange"), oval(78, 20, 8, 8, "cream"), line("M74 20H82", 2.5, "orange"))

scene("h_sneaker", "Buy", "一隻高筒球鞋",
      bg("yellow"),
      shape("M14 18H44Q46 40 64 50Q90 54 92 74H12Q18 44 14 18Z", "brick"),
      shape("M14 18H44L45 26H15.5Z", "night"), shape("M12 74Q15 60 16 46Q28 50 30 74Z", "night"),
      shape("M72 53Q90 57 92 74H70Q66 62 72 53Z", "cream"),
      line("M40 36L50 32M45 45L56 40M54 53L64 46", 4.5, "cream"),
      shape("M8 72H94Q97 88 84 88H18Q7 88 8 72Z", "cream"), line("M14 80H90", 3.5, "orange"))

scene("h_makeup", "Buy", "口紅和打開的粉餅",
      bg("night"),
      shape("M18 44V24L36 12V44Z", "brick"), rect(16, 42, 22, 12, "cream"), rect(12, 54, 30, 38, "yellow"), rect(12, 60, 30, 4, "orange"),
      oval(70, 34, 22, 22, "orange"), oval(70, 34, 17, 17, "sky"), line("M62 36L72 24", 4, "cream"),
      rect(62, 56, 16, 8, "orange"), oval(70, 76, 26, 15, "orange"), oval(70, 73, 20, 10, "cream"), oval(70, 73, 14, 6.5, "brick"))

scene("h_souvenir", "Buy", "疊起來的兩盒禮物",
      bg("leaf"),
      rect(0, 88, 100, 12, "brown"),
      rect(12, 54, 76, 36, "brick"), rect(8, 48, 84, 12, "brick"), rect(43, 48, 14, 42, "yellow"), line("M10 60H42M58 60H90", 2, "brown"),
      rect(26, 28, 48, 20, "cream"), rect(44, 28, 12, 20, "green"),
      shape("M50 28Q30 30 26 18Q26 8 36 10Q46 14 50 28Z", "green"), shape("M50 28Q70 30 74 18Q74 8 64 10Q54 14 50 28Z", "green"),
      oval(50, 26, 6, 6, "yellow"))


def bucket(x, ink, band):
    return [shape(f"M{x - 15} 58H{x + 15}L{x + 11} 90H{x - 11}Z", ink), rect(x - 16, 56, 32, 5, band)]


scene("h_flowermarket", "Buy", "三桶插滿的鮮花",
      bg("orange"),
      rect(0, 86, 100, 14, "brown"),
      line("M17 60V30M50 60V24M83 60V30M8 60L6 44M28 60L30 46M40 60L38 42M60 60L62 42M74 60L72 46M92 60L95 46", 3, "green"),
      *[oval(x, y, 8, 8, "brick") for x, y in ((17, 26), (8, 40), (27, 42))],
      *[oval(x, y, 3, 3, "cream") for x, y in ((17, 26), (8, 40), (27, 42))],
      *[p for x, y in ((50, 20), (39, 38), (62, 38)) for p in (oval(x, y, 10, 10, "yellow"), oval(x, y, 5, 5, "brown"))],
      *[oval(x, y, 8, 8, "cream") for x, y in ((83, 26), (73, 42), (93, 40))],
      *[oval(x, y, 3, 3, "yellow") for x, y in ((83, 26), (73, 42), (93, 40))],
      *bucket(17, "sky", "cream"), *bucket(50, "green", "leaf"), *bucket(83, "night", "sky"))


def fish(x, y, k, ink, belly):
    """頭朝左的一條魚"""
    def p(dx, dy): return f"{n(x + dx * k)} {n(y + dy * k)}"
    return [shape(f"M{p(26, 0)}L{p(44, -14)}Q{p(38, 0)} {p(44, 14)}Z", ink),
            shape(f"M{p(-10, -12)}Q{p(4, -24)} {p(14, -10)}Z", ink),
            shape(f"M{p(-40, 0)}Q{p(-20, -20)} {p(6, -14)}Q{p(24, -8)} {p(32, 0)}Q{p(24, 8)} {p(6, 14)}Q{p(-20, 20)} {p(-40, 0)}Z", ink),
            shape(f"M{p(-40, 0)}Q{p(-14, 8)} {p(32, 0)}Q{p(24, 8)} {p(6, 14)}Q{p(-20, 20)} {p(-40, 0)}Z", belly),
            line(f"M{p(-18, -11)}Q{p(-10, 0)} {p(-18, 11)}", round(3 * k, 1), "cream"),
            oval(round(x - 28 * k, 1), round(y - 4 * k, 1), 3 * k, 3 * k, "cream")]


scene("h_fishmarket", "Buy", "冰塊上的兩條鮮魚",
      bg("green"),
      rect(4, 12, 92, 76, "sky"),
      rect(11, 19, 78, 62, "cream"),
      *[shape(f"M{x} {y}L{x + 8} {y - 4}L{x + 12} {y + 4}L{x + 4} {y + 8}Z", "sky") for x, y in ((14, 24), (72, 22), (16, 48), (76, 50), (14, 70), (46, 72), (74, 72), (42, 22))],
      *fish(48, 36, .88, "brick", "orange"), *fish(50, 63, .88, "night", "roof"))

scene("h_furniture", "Buy", "單人沙發和一盞立燈",
      bg("leaf"),
      rect(0, 82, 100, 18, "brown"),
      line("M80 32V84", 4, "roof"), shape("M70 10H90L98 36H62Z", "yellow"), oval(80, 86, 12, 4, "roof"),
      line("M20 80V90M58 80V90", 5, "roof"),
      shape("M14 64V34Q14 20 28 20H50Q64 20 64 34V64Z", "orange"),
      rect(16, 54, 46, 16, "cream"),
      shape("M6 52Q6 44 13 44T20 52V66H58V52Q58 44 65 44T72 52V82H6Z", "brick"))

PLANE_TOP = "M50 12Q56 18 56 30L56 42L86 60L86 68L56 60L55 78L64 85L64 90L50 86L36 90L36 85L45 78L44 60L14 68L14 60L44 42L44 30Q44 18 50 12Z"


def shrink(d, k, cx, cy):
    return re.sub(r"(-?[\d.]+) (-?[\d.]+)", lambda m: f"{n(cx + (float(m[1]) - 50) * k)} {n(cy + (float(m[2]) - 50) * k)}", d)


scene("h_dutyfree", "Buy", "印著飛機的購物袋和一瓶酒",
      bg("yellow"),
      rect(0, 88, 100, 12, "orange"),
      line("M24 34V24Q24 10 37 10T50 24V34", 4, "brown"), rect(6, 32, 62, 58, "night"),
      shape(shrink(turn(PLANE_TOP, 45), .56, 37, 61), "cream"),
      rect(80, 24, 8, 22, "green"), rect(79, 18, 10, 8, "brick"),
      shape("M80 40H88Q88 48 95 52V92H73V52Q80 48 80 40Z", "green"), rect(73, 62, 22, 16, "cream"))

# ---------- 住 ----------

scene("h_hotel", "Move", "飯店房間的大床",
      bg("night"),
      rect(30, 6, 40, 26, "sky"), rect(48, 6, 4, 26, "cream"),
      rect(0, 86, 100, 14, "orange"),
      shape("M10 66V44Q10 34 20 34H80Q90 34 90 44V66Z", "brown"),
      rect(18, 46, 28, 18, "cream"), rect(54, 46, 28, 18, "cream"),
      rect(8, 60, 84, 28, "cream"), shape("M6 70Q6 66 10 66H90Q94 66 94 70V90H6Z", "brick"), rect(6, 72, 88, 6, "yellow"),
      line("M12 90V96M88 90V96", 5, "brown"))

scene("h_guesthouse", "Move", "掛著小房子吊牌的鑰匙",
      bg("green"),
      line("M22 46V86", 8, "yellow"), line("M22 72H34M22 84H36", 7, "yellow"),
      ring(22, 34, 12, 12, 8, "yellow"),
      line("M54 20Q66 26 68 40", 4, "cream"), ring(40, 18, 14, 11, 4.5, "cream"),
      shape("M68 40L92 60V90H44V60Z", "cream"),
      shape("M68 32L98 58L92 64L68 43L44 64L38 58Z", "brick"),
      shape("M60 90V74Q60 66 68 66T76 74V90Z", "orange"))

# ---------- 交通 ----------

scene("h_airport", "Move", "從跑道起飛的飛機和塔台",
      bg("sky"),
      rect(0, 82, 100, 18, "roof"), line("M6 91H22M38 91H54M70 91H86", 4, "cream"),
      shape("M77 84L80 62H90L93 84Z", "cream"), shape("M70 48H100L95 64H75Z", "night"), rect(74, 44, 22, 5, "brick"), rect(74, 53, 22, 5, "yellow"),
      *[shape(turn(d, -20, 52, 40), c) for d, c in (
          ("M52 38L66 38L56 20L48 20Z", "roof"),
          ("M22 42L14 18L26 18L40 36Z", "brick"),
          ("M16 40Q22 33 36 33L78 33Q94 35 97 42Q94 50 78 51L36 51Q22 48 16 40Z", "cream"),
          ("M50 44L68 44L46 70L36 70Z", "brick"))],
      line(turn("M40 39L74 39", -20, 52, 40), 3.5, "night"))

scene("h_train", "Move", "鐵軌上迎面開來的火車",
      bg("yellow"),
      oval(0, 66, 34, 20, "green"), oval(100, 66, 34, 20, "green"), rect(0, 66, 100, 34, "leaf"),
      line("M22 82H78M14 91H86M6 99H94", 4, "brown"), line("M34 74L18 104M66 74L82 104", 4, "roof"),
      shape("M22 24Q24 8 50 8Q76 8 78 24V74H22Z", "green"),
      rect(28, 24, 44, 22, "sky"), rect(48, 24, 4, 22, "green"), rect(38, 12, 24, 7, "yellow"),
      rect(22, 52, 56, 6, "cream"), oval(32, 65, 5, 5, "yellow"), oval(68, 65, 5, 5, "yellow"),
      rect(18, 72, 64, 8, "roof"))

scene("h_subway", "Move", "從圓形隧道開出來的地鐵",
      bg("cream"),
      line("M0 20H100M0 44H100M0 68H100M26 0V20M74 0V20M8 20V44M92 20V44", 2, "sky"),
      shape("M6 100V54Q6 10 50 10Q94 10 94 54V100Z", "roof"), shape("M13 100V54Q13 17 50 17Q87 17 87 54V100Z", "brown"),
      shape("M24 88V44Q24 26 42 26H58Q76 26 76 44V88Z", "orange"),
      shape("M30 60V44Q30 33 42 33H58Q70 33 70 44V60Z", "night"), shape("M36 38L46 38L38 54L34 54Z", "sky"),
      rect(24, 65, 52, 5, "cream"), oval(34, 77, 5, 5, "yellow"), oval(66, 77, 5, 5, "yellow"),
      rect(30, 86, 40, 6, "night"),
      line("M36 92L30 102M64 92L70 102", 4, "sky"),
      shape("M-2 84H16L8 102H-2Z", "cream"), shape("M102 84H84L92 102H102Z", "cream"),
      line("M16 84L8 102M84 84L92 102", 4, "yellow"))

scene("h_ferry", "Move", "停在碼頭邊的渡輪船頭",
      bg("sky"),
      rect(0, 58, 100, 42, "night"),
      rect(40, 6, 20, 16, "brick"), rect(40, 10, 20, 4, "cream"),
      rect(30, 20, 40, 16, "cream"), rect(34, 24, 32, 7, "night"),
      rect(20, 34, 60, 14, "cream"), *[rect(x, 38, 7, 6, "orange") for x in (26, 38, 55, 67)],
      shape("M14 46H86Q82 66 62 82H38Q18 66 14 46Z", "cream"), shape("M20 60H80Q74 72 62 82H38Q26 72 20 60Z", "brick"),
      rect(0, 82, 100, 18, "brown"), line("M0 91H100", 2.5, "orange"),
      rect(8, 70, 12, 16, "yellow"), rect(5, 67, 18, 5, "yellow"), rect(80, 70, 12, 16, "yellow"), rect(77, 67, 18, 5, "yellow"),
      line("M22 74Q30 78 34 58", 2.5, "cream"))

scene("h_bus", "Move", "停在站牌旁的公車",
      bg("orange"),
      rect(0, 82, 100, 18, "roof"),
      shape("M4 80V30Q4 22 12 22H72Q80 22 80 30V80Z", "green"), rect(4, 60, 76, 7, "cream"),
      *[rect(x, 30, 14, 20, "sky") for x in (9, 26, 43)], rect(61, 30, 15, 46, "sky"), line("M68.5 30V76", 2.5, "green"),
      *[p for x in (20, 50) for p in (oval(x, 82, 9, 9, "brown"), oval(x, 82, 4, 4, "cream"))],
      line("M91 34V86", 3.5, "brown"), oval(91, 26, 8, 8, "night"), rect(85, 40, 12, 14, "cream"))

scene("h_car", "Move", "停車格裡的車和車鑰匙",
      bg("leaf"),
      ring(28, 18, 9, 9, 6, "yellow"), line("M38 18H68M58 18V27M67 18V25", 5, "yellow"),
      rect(0, 76, 100, 24, "roof"), line("M6 98L16 80M94 98L84 80", 4, "cream"),
      shape("M22 54L32 36H62L76 54Z", "brick"), shape("M29 53L36 41H46V53ZM50 41H60L69 53H50Z", "sky"),
      shape("M6 60Q6 53 14 53H80Q94 55 95 66V78H6Z", "brick"),
      oval(90, 64, 4, 4, "yellow"), rect(6, 62, 6, 6, "orange"), line("M50 60H55", 3, "cream"),
      *[p for x in (26, 74) for p in (oval(x, 78, 11, 11, "brown"), oval(x, 78, 5, 5, "cream"))])

# ---------- 保養、運動 ----------

scene("h_salon", "Buy", "指甲油和吹風機",
      bg("sky"),
      rect(0, 88, 100, 12, "cream"),
      line("M72 38L64 74", 13, "roof"),
      shape("M36 14L62 18V46L36 50Z", "yellow"), oval(70, 32, 20, 20, "orange"), oval(70, 32, 9, 9, "brown"),
      line("M28 24H10M28 33H16M28 42H10", 4, "cream"),
      rect(22, 48, 14, 22, "brown"), shape("M12 74Q12 66 20 66H38Q46 66 46 74V92H12Z", "brick"), line("M20 74V84", 4, "cream"))

scene("h_gym", "Buy", "啞鈴和壺鈴",
      bg("brick"),
      rect(0, 84, 100, 16, "brown"),
      line("M20 48L72 18", 6, "cream"),
      line("M16 34L28 56M66 6L78 28", 11, "roof"), line("M9 44L15 54M79 5L85 15", 8, "night"),
      ring(68, 52, 12, 12, 7, "yellow"), oval(68, 73, 20, 17, "yellow"), oval(68, 74, 9, 8, "orange"))

# ---------- 比對字 ----------


NAMES["h_lake"] = "湖泊"
WORDS["h_lake"] = [
    "湖泊", "湖畔", "湖濱", "湖邊", "火口湖", "高山湖", "琵琶湖", "洞爺湖", "十和田湖", "中禪寺湖", "支笏湖", "阿寒湖", "田澤湖", "青海湖", "瀘沽湖", "喀納斯", "洛桑湖", "還劍湖", "lakeside",
    "lakefront", "Lake Como", "Lake Bled", "Lake Toya", "Lake Biwa", "Lake Tekapo", "Lake Wanaka", "Lake Garda", "Lake District",
    "Crater Lake", "湖水", "호수공원", "호숫가", "ทะเลสาบ", "Hồ Hoàn Kiếm", "Hồ Tuyền Lâm", "Hồ Xuân Hương", "hồ nước", "火山湖", "天鹅湖",
]

NAMES["h_forest"] = "森林"
WORDS["h_forest"] = [
    "森林", "樹林", "神木", "杉林", "檜木林", "針葉林", "林間步道", "原始林", "自然休養林", "forest", "woodland", "redwood", "rainforest", "grove trail", "原生林", "杉並木", "자연휴양림",
    "수목원", "숲길", "ป่าสน", "วนอุทยาน", "rừng thông", "rừng quốc gia", "树林", "树海", "红杉林", "雨林",
]

NAMES["h_canyon"] = "峽谷"
WORDS["h_canyon"] = [
    "峽谷", "縱谷", "太魯閣", "斷層谷", "一線天", "虎跳峽", "高千穗峽", "黑部峽谷", "canyon", " gorge", "gorges", "ravine", "渓谷鉄道", "峡谷", "협곡", "หุบเขาลึก", "โกรกธาร", "hẻm núi",
    "hẻm vực", "地缝",
]

NAMES["h_desert"] = "沙漠"
WORDS["h_desert"] = [
    "沙漠", "沙海", "戈壁", "沙漠營地", "desert", "sand dunes tour", "gobi", "砂漠", "사막", "ทะเลทราย", "sa mạc", "腾格里", "巴丹吉林",
]

NAMES["h_glacier"] = "冰川"
WORDS["h_glacier"] = [
    "冰川", "冰河", "冰原", "冰洞", "冰帽", "冰棚", "冰山", "glacier", "icefield", "ice cave", "iceberg", "icebergs", "氷河", "氷の洞窟", "流氷", "流冰", "빙하", "얼음동굴",
    "ธารน้ำแข็ง", "sông băng", "hang băng",
]

NAMES["h_star"] = "星空"
WORDS["h_star"] = [
    "星空公園", "觀星", "看星星", "滿天星", "銀河觀測", "星空保護區", "暗空公園", "星空露台", "stargazing", "starry sky", "dark sky", "milky way", "星空観賞", "星空ツアー", "星空の里", "별빛마을",
    "별 관측", "은하수", "ดูดาว", "ngắm sao", "观星", "星空保护区",
]

NAMES["h_cloudsea"] = "雲海日出"
WORDS["h_cloudsea"] = [
    "雲海", "看日出", "日出觀景", "日出步道", "御來光", "sunrise point", "sunrise view", "sea of clouds", "雲海テラス", "御来光", "日の出スポット", "일출 명소", "운해", "해돋이", "ทะเลหมอก",
    "จุดชมพระอาทิตย์ขึ้น", "săn mây", "biển mây", "ngắm bình minh", "云海", "日出观景",
]

NAMES["h_sunset"] = "夕陽海岸"
WORDS["h_sunset"] = [
    "夕陽", "落日", "看日落", "日落海灘", "日落觀景", "黃昏海岸", "海蝕洞", "sunset", "sundown", "sea arch", "夕日", "夕陽ヶ丘", "サンセット", "일몰", "노을", "낙조", "พระอาทิตย์ตก",
    "ซันเซ็ต", "hoàng hôn", "夕阳", "海蚀洞",
]

NAMES["h_cliff"] = "海崖"
WORDS["h_cliff"] = [
    "海崖", "斷崖", "懸崖", "海蝕平台", "海岬", "岬角", "白崖", "東尋坊", "cliff walk", "cliffside", "cliffs", "headland", "海食崖", "断崖", "岬めぐり", "절벽", "해안절벽", "หน้าผา", "vách đá",
    "vách núi", "悬崖", "海角天涯",
]

NAMES["h_stream"] = "溪谷"
WORDS["h_stream"] = [
    "溪谷", "溪流", "溪畔", "戲水溪", "小溪", "溯溪", "瀞八丁", "奧入瀨", "stream trail", "creek", "river tracing", "brook walk", "渓谷", "渓流", "奥入瀬", "계곡", "ลำธาร",
    "ห้วยน้ำใส", "khe suối", "suối đá", "溪谷漂流",
]

NAMES["h_ropebridge"] = "吊橋"
WORDS["h_ropebridge"] = [
    "吊橋", "索橋", "繩橋", "藤橋", "天空之橋", "suspension bridge", "rope bridge", "hanging bridge", "つり橋", "吊り橋", "大吊橋", "출렁다리", "구름다리", "흔들다리", "สะพานแขวน",
    "สะพานเชือก", "cầu treo", "cầu mây", "吊桥", "铁索桥", "玻璃桥",
]

NAMES["h_stonebridge"] = "石拱橋"
WORDS["h_stonebridge"] = [
    "石拱橋", "石橋", "拱橋", "眼鏡橋", "古橋", "石造橋", "stone bridge", "arch bridge", "old bridge", "ponte vecchio", "pont neuf", "眼鏡橋跡", "めがね橋", "石造アーチ橋", "돌다리",
    "무지개다리", "홍예교", "สะพานหิน", "cầu đá", "cầu cổ", "石拱桥", "眼镜桥", "古石桥",
]

NAMES["h_oldgate"] = "古城門"
WORDS["h_oldgate"] = [
    "古城門", "城門", "城牆遺址", "甕城", "城堡大門", "塔佩門", "city gate", "old gate", "town gate", "gatehouse", "porta nigra", "城門跡", "大手門", "성문", "ประตูเมือง",
    "ประตูท่าแพ", "cổng thành", "cửa thành", "ô quan chưởng", "城门", "瓮城",
]

NAMES["h_clocksquare"] = "鐘樓廣場"
WORDS["h_clocksquare"] = [
    "鐘樓", "時鐘塔", "鐘塔", "老城廣場", "舊城廣場", "市政廳廣場", "clock tower", "clocktower", "old town square", "market square", "town hall square", "時計台", "時計塔",
    "시계탑", "หอนาฬิกา", "tháp đồng hồ", "钟楼", "钟塔", "老城广场",
]

NAMES["h_fountain"] = "噴泉廣場"
WORDS["h_fountain"] = [
    "噴泉", "噴水池", "水舞廣場", "fountain", "噴水広場", "大噴水", "분수대", "분수광장", "น้ำพุ", "đài phun nước", "喷泉", "喷水池",
]

NAMES["h_station"] = "老火車站"
WORDS["h_station"] = [
    "老火車站", "舊車站", "舊火車站", "車站古蹟", "車站建築", "驛站故事館", "old railway station", "old train station", "historic station", "東京駅舎", "駅舎", "旧駅", "간이역", "폐역",
    "옛 역사", "สถานีรถไฟเก่า", "ga xe lửa cổ", "nhà ga cổ", "ga Đà Lạt", "老火车站", "旧火车站",
]

NAMES["h_library"] = "圖書館外觀"
WORDS["h_library"] = [
    "圖書館", "市立圖書館", "國家圖書館", "總圖書館", "public library", "national library", "library", "図書館", "도서관", "ห้องสมุด", "หอสมุด", "thư viện", "图书馆",
]

NAMES["h_campus"] = "大學校園"
WORDS["h_campus"] = [
    "大學校園", "大學城", "校園", "大學正門", "university", "college campus", "大学キャンパス", "大学正門", "東京大学", "京都大学", "北海道大学", "대학교", "캠퍼스", "มหาวิทยาลัย",
    "trường đại học", "đại học", "大学城", "校园", "北京大学", "清华大学",
]

NAMES["h_monument"] = "紀念碑"
WORDS["h_monument"] = [
    "紀念碑", "方尖碑", "忠烈祠", "紀念塔", "和平紀念", "烈士陵園", "monument", "obelisk", "war memorial", "cenotaph", "記念碑", "慰霊碑", "平和祈念", "기념비", "기념탑", "위령탑",
    "อนุสาวรีย์", "อนุสรณ์สถาน", "đài tưởng niệm", "tượng đài", "纪念碑", "烈士陵园",
]

NAMES["h_graffiti"] = "塗鴉巷"
WORDS["h_graffiti"] = [
    "塗鴉巷", "塗鴉街", "塗鴉牆", "塗鴉藝術", "壁畫巷", "壁畫街", "街頭藝術", "彩繪巷", "彩繪村", "彩繪牆", "graffiti", "street art", "mural", "壁画通り", "ストリートアート", "ウォールアート", "벽화마을", "벽화거리", "그래피티",
    "สตรีทอาร์ต", "กราฟฟิตี้", "bích họa", "tranh tường", "涂鸦", "壁画街",
]

NAMES["h_factory"] = "老工廠煙囪"
WORDS["h_factory"] = [
    "老工廠", "舊工廠", "舊廠房", "煙囪", "糖廠", "酒廠舊址", "紡織廠", "發電廠舊址", "工業遺址", "文創園區", "old factory", "smokestack", "power station", "gasworks",
    "industrial heritage", "工場跡", "製糸場", "産業遺産", "煙突", "폐공장", "공장 카페", "옛 공장", "โรงงานเก่า", "nhà máy cũ", "老工厂", "旧厂房", "烟囱", "工业遗址",
]

NAMES["h_rooftop"] = "屋頂酒吧"
WORDS["h_rooftop"] = [
    "屋頂酒吧", "高空酒吧", "頂樓酒吧", "天台酒吧", "空中酒吧", "rooftop", "roof top bar", "sky bar", "skybar", "ルーフトップ", "スカイバー", "루프탑", "루프톱", "스카이바", "รูฟท็อป",
    "สกายบาร์", "quán bar tầng thượng", "sân thượng", "屋顶酒吧", "天台酒吧街", "高空酒廊",
]

NAMES["h_flea"] = "跳蚤市場"
WORDS["h_flea"] = [
    "跳蚤市場", "二手市集", "古董市集", "舊貨", "古物市集", "創意市集", "flea market", "antique market", "swap meet", "brocante", "フリーマーケット", "蚤の市", "骨董市", "骨董", "벼룩시장",
    "플리마켓", "풍물시장", "ตลาดของเก่า", "ตลาดมือสอง", "chợ đồ cũ", "chợ trời", "跳蚤市场", "旧货市场", "潘家园", "古玩城",
]

NAMES["h_vintage"] = "古著"
WORDS["h_vintage"] = [
    "古著", "二手衣", "二手服飾", "復古服飾", "vintage clothing", "vintage shop", "second hand", "secondhand", "thrift", "used clothing", "古着", "구제시장", "빈티지",
    "구제샵", "เสื้อผ้ามือสอง", "วินเทจ", "quần áo cũ", "二手服装", "中古服饰",
]

NAMES["h_vinyl"] = "唱片行"
WORDS["h_vinyl"] = [
    "唱片", "黑膠", "record store", "record shop", "vinyl", "レコード", "레코드", "음반", "LP바", "แผ่นเสียง", "đĩa than", "băng đĩa", "黑胶", "音像店",
]

NAMES["h_toy"] = "玩具店"
WORDS["h_toy"] = [
    "玩具", "公仔專賣", "模型店", "積木專賣", "盲盒", "toy store", "toy shop", "toys", "おもちゃ", "トイザらス", "ホビーショップ", "장난감", "완구거리", "토이스토어", "ของเล่น", "đồ chơi", "玩具城",
    "积木", "手办",
]

NAMES["h_stationery"] = "文具店"
WORDS["h_stationery"] = [
    "文具", "紙膠帶", "筆記本專賣", "鋼筆", "手帳店", "stationery", "stationer", "文房具", "ステーショナリー", "문구점", "문방구", "문구거리", "เครื่องเขียน", "văn phòng phẩm", "钢笔",
    "手账",
]

NAMES["h_super"] = "超市"
WORDS["h_super"] = [
    "超市", "超級市場", "量販店", "大賣場", "supermarket", "grocery", "hypermarket", "Lotte Mart", "Big C Supercenter", "スーパーマーケット", "業務スーパー", "슈퍼마켓", "대형마트", "롯데마트", "이마트",
    "홈플러스", "ซูเปอร์มาร์เก็ต", "บิ๊กซี", "โลตัส", "siêu thị", "大卖场", "盒马", "永辉",
]

NAMES["h_drug"] = "藥妝店"
WORDS["h_drug"] = [
    "藥妝", "藥局", "藥房", "drugstore", "drug store", "pharmacy", "Boots", "Watsons", "屈臣氏", "ドラッグストア", "薬局", "マツモトキヨシ", "약국", "드럭스토어", "올리브영",
    "Olive Young", "ร้านขายยา", "วัตสัน", "nhà thuốc", "hiệu thuốc", "药妆", "药店", "药房",
]

NAMES["h_sneaker"] = "球鞋店"
WORDS["h_sneaker"] = [
    "球鞋", "運動鞋", "潮鞋", "sneaker", "sneakers", "shoe store", "スニーカー", "靴専門店", "스니커즈", "운동화", "신발거리", "สนีกเกอร์", "รองเท้าผ้าใบ", "giày thể thao",
    "球鞋城", "运动鞋",
]

NAMES["h_makeup"] = "化妝品"
WORDS["h_makeup"] = [
    "化妝品", "美妝", "彩妝", "口紅", "保養品專賣", "cosmetics", "makeup", "make-up", "beauty store", "Sephora", "コスメ", "化粧品", "화장품", "메이크업", "뷰티 스토어",
    "เครื่องสำอาง", "mỹ phẩm", "化妆品", "美妆", "彩妆",
]

NAMES["h_souvenir"] = "伴手禮"
WORDS["h_souvenir"] = [
    "伴手禮", "紀念品", "名產店", "土產", "特產", "禮品店", "souvenir", "gift shop", "お土産", "おみやげ", "土産物", "기념품", "선물가게", "특산품", "ของฝาก", "ของที่ระลึก",
    "quà lưu niệm", "cửa hàng đặc sản", "伴手礼", "纪念品", "土特产", "礼品店",
]

NAMES["h_flowermarket"] = "花市"
WORDS["h_flowermarket"] = [
    "花市場", "花卉市場", "花市", "鮮花市集", "花店", "flower market", "florist", "flower shop", "フラワーマーケット", "生花店", "花屋", "꽃시장", "꽃집", "ตลาดดอกไม้", "ปากคลองตลาด",
    "chợ hoa", "花卉市场", "鲜花市场",
]

NAMES["h_fishmarket"] = "魚市場"
WORDS["h_fishmarket"] = [
    "魚市場", "漁市", "漁港", "魚貨", "海鮮市場", "fish market", "seafood market", "fishermans wharf", "魚河岸", "漁港市場", "鮮魚市場", "수산시장", "어시장", "자갈치", "ตลาดปลา",
    "ตลาดอาหารทะเล", "สะพานปลา", "chợ cá", "chợ hải sản", "cảng cá", "鱼市场", "海鲜市场", "渔港",
]

NAMES["h_furniture"] = "家具"
WORDS["h_furniture"] = [
    "家具", "傢俱", "傢飾", "家飾", "家居店", "居家用品", "IKEA", "furniture", "home decor", "homeware", "インテリア", "家具店", "ニトリ", "가구거리", "가구점", "이케아", "เฟอร์นิเจอร์",
    "อิเกีย", "nội thất", "家居馆", "宜家",
]

NAMES["h_dutyfree"] = "免稅店"
WORDS["h_dutyfree"] = [
    "免稅", "duty free", "duty-free", "dutyfree", "免税店", "免税", "デューティーフリー", "면세점", "ดิวตี้ฟรี", "ปลอดภาษี", "miễn thuế",
]

NAMES["h_hotel"] = "飯店"
WORDS["h_hotel"] = [
    "大飯店", "酒店住宿", "商務旅館", "度假村", "渡假村", "溫泉飯店", "hotel", "resort", "ホテル", "호텔", "리조트", "โรงแรม", "รีสอร์ท", "khách sạn", "khu nghỉ dưỡng", "度假酒店",
    "快捷酒店",
]

NAMES["h_guesthouse"] = "民宿"
WORDS["h_guesthouse"] = [
    "民宿", "青年旅館", "青旅", "背包客棧", "包棟", "guesthouse", "guest house", "hostel", "homestay", "airbnb", "B&B", "ゲストハウス", "ペンション", "ホステル", "게스트하우스", "민박",
    "펜션", "호스텔", "เกสต์เฮาส์", "โฮสเทล", "โฮมสเตย์", "nhà nghỉ", "nhà trọ", "客栈", "青年旅舍",
]

NAMES["h_airport"] = "機場"
WORDS["h_airport"] = [
    "機場", "航廈", "airport", "空港", "ターミナルビル", "공항", "สนามบิน", "ท่าอากาศยาน", "sân bay", "机场", "航站楼",
]

NAMES["h_train"] = "火車"
WORDS["h_train"] = [
    "火車站", "高鐵站", "鐵路", "觀光列車", "小火車", "railway station", "train station", "central station", "railway", "scenic train", "鉄道", "観光列車", "新幹線乗り場",
    "기차역", "기차마을", "KTX", "관광열차", "สถานีรถไฟ", "รถไฟ", "ga tàu", "ga Hà Nội", "ga Sài Gòn", "đường sắt", "火车站", "高铁站", "铁路", "观光列车",
]

NAMES["h_subway"] = "地鐵"
WORDS["h_subway"] = [
    "地鐵站", "地鐵", "捷運站", "捷運", "地下鐵", "輕軌站", "subway", "metro station", "MRT", "underground station", "tube station", "地下鉄", "メトロ", "지하철", "지하철역",
    "รถไฟฟ้า", "รถไฟใต้ดิน", "tàu điện ngầm", "ga metro", "地铁", "轻轨站",
]

NAMES["h_ferry"] = "渡輪碼頭"
WORDS["h_ferry"] = [
    "渡輪", "渡船頭", "碼頭", "客運港", "遊輪碼頭", "ferry", "ferry terminal", "cruise terminal", "wharf", "harbour pier", "フェリー", "渡船場", "船着場", "桟橋", "여객터미널",
    "페리터미널", "선착장", "ท่าเรือ", "เรือข้ามฟาก", "bến phà", "bến tàu", "渡轮", "码头", "轮渡",
]

NAMES["h_bus"] = "公車"
WORDS["h_bus"] = [
    "公車站", "公車總站", "客運站", "巴士站", "轉運站", "巴士總站", "觀光巴士", "bus station", "bus stop", "bus terminal", "sightseeing bus", "バスターミナル", "バス停", "高速バス",
    "버스터미널", "버스정류장", "시티투어버스", "สถานีขนส่ง", "ป้ายรถเมล์", "รถเมล์", "bến xe", "xe buýt", "公交站", "客运站", "汽车站",
]

NAMES["h_salon"] = "美甲美髮"
WORDS["h_salon"] = [
    "美甲", "美髮", "髮廊", "理髮", "剪髮", "洗頭", "nail salon", "nail art", "hair salon", "barber", "hairdresser", "ネイルサロン", "美容室", "美容院", "ヘアサロン", "네일샵",
    "네일아트", "미용실", "헤어샵", "ร้านทำเล็บ", "ร้านทำผม", "ร้านเสริมสวย", "tiệm nail", "làm móng", "salon tóc", "cắt tóc", "gội đầu", "美发", "发廊", "理发",
]

NAMES["h_gym"] = "健身房"
WORDS["h_gym"] = [
    "健身房", "健身中心", "重訓", "gym", "fitness", "crossfit", "フィットネス", "スポーツジム", "헬스장", "피트니스", "ฟิตเนส", "โรงยิม", "phòng gym", "phòng tập", "健身俱乐部",
]

NAMES["h_car"] = "停車租車"
WORDS["h_car"] = [
    "停車場", "停車塔", "租車", "取車", "還車", "parking", "car park", "car rental", "rent a car", "rent-a-car", "駐車場", "レンタカー", "주차장", "렌터카", "렌트카", "ที่จอดรถ",
    "ลานจอดรถ", "เช่ารถ", "รถเช่า", "bãi đỗ xe", "bãi đậu xe", "thuê xe", "停车场", "租车",
]


# ---------- 預覽 ----------

GROUPS = (("Nature", "風景"), ("Town", "街區"), ("Buy", "買東西、保養、運動"), ("Move", "交通、住"))


def svg(pieces):
    from build import svg_piece
    return '<svg viewBox="0 0 100 100">' + "".join(svg_piece(*p) for p in pieces) + "</svg>"


def page(dark):
    body = ""
    for file, title in GROUPS:
        keys = [k for k in SCENES if FILES[k] == file]
        body += f"<h2>{title} {len(keys)} 種</h2><div class='grid'>"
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


def shoot(html, png, w, h, scale=2):
    from build import CHROME
    tmp = HERE / "_tmp_h.html"  # 跟別區的腳本分開，才不會互相蓋掉
    tmp.write_text(html, "utf8")
    try:
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--force-device-scale-factor={scale}",
                        f"--window-size={w},{h}", f"--screenshot={png}", tmp.as_uri()], check=True, capture_output=True, timeout=60)
    finally:
        tmp.unlink()


if __name__ == "__main__":
    assert set(SCENES) == set(NAMES) == set(WORDS) and all(WORDS.values())
    assert all(ink in INK for v in SCENES.values() for _, _, ink in v)
    flat = [w.lower() for v in WORDS.values() for w in v]
    assert len(flat) == len(set(flat)), sorted({w for w in flat if flat.count(w) > 1})
    shoot(page(False), HERE / "預覽-h-淺色.png", 1200, 1760)
    shoot(page(True), HERE / "預覽-h-深色.png", 1200, 1760)
    print(len(SCENES), "種")
