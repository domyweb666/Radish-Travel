# L14 批：墨爾本、皇后鎮與奧克蘭、溫哥華與多倫多、西安、南京、青島・哈爾濱、桂林、開羅與路克索、芝加哥・拉斯維加斯・西雅圖、德里・齋浦爾 29 個真的地標的場景圖座標。格式、顏色、函式都沿用上一層的 scenes.py（那份不改）。
# 跑法：python scenes_l14.py，重出 預覽-l14-淺色.png、預覽-l14-深色.png。還沒進 app。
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


def eave(cx, w, y, rise, top, ink):
    """中式翹角屋簷：w 是簷寬、top 是上緣寬、y 是簷口高度"""
    a, b = w / 2, top / 2
    return shape(f"M{n(cx - a)} {n(y - 2)}Q{n(cx - (a + b) / 2)} {n(y - rise * .3)} {n(cx - b)} {n(y - rise)}H{n(cx + b)}Q{n(cx + (a + b) / 2)} {n(y - rise * .3)} {n(cx + a)} {n(y - 2)}"
                 f"L{n(cx + a - 2.5)} {n(y + 2)}H{n(cx - a + 2.5)}Z", ink)


def fir(x, w, top, base, ink):
    """高高的針葉樹，三層"""
    h = base - top
    return [shape(f"M{n(x)} {n(top)}L{n(x + w * .3)} {n(top + h * .36)}H{n(x + w * .18)}L{n(x + w * .42)} {n(top + h * .68)}H{n(x + w * .26)}L{n(x + w / 2)} {n(base)}"
                  f"H{n(x - w / 2)}L{n(x - w * .26)} {n(top + h * .68)}H{n(x - w * .42)}L{n(x - w * .18)} {n(top + h * .36)}H{n(x - w * .3)}Z", ink)]


def palm(x, top, base, s=1.0, trunk="brown", ink="green"):
    """棕櫚樹：x 是樹頂位置"""
    return [line(f"M{n(x)} {n(top)}Q{n(x + 2 * s)} {n((top + base) / 2)} {n(x)} {n(base)}", 2.6 * s, trunk),
            *[line(f"M{n(x)} {n(top)}Q{n(x + dx * .6 * s)} {n(top + dy * s - 4 * s)} {n(x + dx * s)} {n(top + (dy + 5) * s)}", 3 * s, ink)
              for dx, dy in ((-10, 0), (10, 0), (-7, 5), (7, 5), (-6, -6), (6, -6))]]


# ---------- 墨爾本（含大洋路） ----------

scene("l88_01", "L14", "海裡站著幾根橘色的石灰岩柱，旁邊是斷崖",
      bg("sky"),
      oval(86, 13, 7, 7, "yellow"),
      rect(0, 48, 100, 52, "night"),
      shape("M74 52L76 34L80 28L87 31L89 40L91 52Z", "orange"), line("M78 38H86M77 45H88", 2, "brick"), oval(82.5, 53, 11, 2.4, "cream"),
      # 左邊的斷崖
      shape("M0 14L22 17L28 25L25 40L31 52L28 66L35 82L0 88Z", "orange"), shape("M0 10Q14 8 25 17L28 26L14 23L0 25Z", "green"),
      line("M0 36H19M0 47H24M0 58H23M0 69H25M0 79H28", 2.6, "brick"),
      # 最大的一根
      shape("M40 78L44 56L41 41L46 24L54 17L64 20L69 31L66 46L72 62L74 78Z", "orange"), shape("M60 19L64 20L69 31L66 46L72 62L74 78H62L61 60L57 45L62 31Z", "brick"),
      line("M48 32H57M46 43H53M48 54H56M47 66H57", 2.6, "yellow"),
      oval(57, 79, 24, 4, "cream"), line("M78 66H92M80 88H95M38 56H34", 2.4, "sky"),
      shape("M0 84Q24 78 42 87Q60 95 64 100H0Z", "cream"), shape("M0 90Q20 85 36 92Q48 97 50 100H0Z", "yellow"))
about("l88_01", "十二使徒岩", "十二使徒岩", "十二門徒岩", "十二门徒岩", "十二使徒石", "大洋路", "Twelve Apostles", "12 Apostles", "Great Ocean Road")

scene("l88_02", "L14", "黃色車站正面的大拱門，頂上是綠色銅圓頂",
      bg("sky"),
      # 兩側長翼
      rect(0, 48, 100, 44, "brick"), rect(0, 45, 100, 4, "cream"), *[rect(x, y, 5, 8, "yellow") for x in (3, 92) for y in (54, 70)],
      # 大圓頂
      rect(33, 28, 34, 12, "cream"), *[rect(x, 31, 3.4, 7, "brown") for x in (36.5, 44, 52.6, 60)],
      dome(50, 38, 8, 29, "green"), line("M41 27Q42 14 48 10M59 27Q58 14 52 10", 1.8, "leaf"), rect(47, 5, 6, 6, "cream"), line("M50 5V1", 2, "yellow"),
      # 角樓
      *[p for x in (18, 82) for p in (rect(x - 7, 34, 14, 58, "yellow"), dome(x, 13, 23, 34, "green"), line(f"M{x} 24V19", 1.8, "yellow"), rect(x - 8.5, 33, 17, 3.4, "brick"),
                                      arch(x - 2.6, 5.2, 41, 52, "brown"), arch(x - 2.6, 5.2, 60, 71, "brown"), rect(x - 3, 79, 6, 13, "brown"))],
      rect(25, 40, 50, 52, "yellow"), rect(24, 38, 52, 4, "brick"),
      # 拱門、扇形窗、一排時鐘
      arch(29, 42, 45, 92, "brick"), arch(32, 36, 48, 92, "brown"),
      shape("M34.5 66Q34.5 50 50 50Q65.5 50 65.5 66Z", "sky"), line("M50 50V66M42 53L46 66M58 53L54 66M36 59L43 66M64 59L57 66", 1.6, "brown"),
      rect(32, 66, 36, 9, "cream"), *[oval(x, 70.5, 2.7, 2.7, "night") for x in (36.5, 43.2, 50, 56.8, 63.5)],
      rect(37, 78, 26, 14, "yellow"), line("M43.5 78V92M50 78V92M56.5 78V92", 2, "brown"),
      rect(0, 91, 100, 9, "roof"), line("M6 96H94", 1.8, "cream"))
about("l88_02", "佛林德斯街車站", "佛林德斯街車站", "弗林德斯街車站", "弗林德斯街站", "弗林德斯街火车站", "佛林德斯車站", "富林德斯街", "弗林德街", "Flinders Street Station", "Flinders Street Railway Station")


def beach_box(x, wall, stripe, top, door):
    """海灘小屋，x 是左邊，寬 29"""
    return [line(f"M{x + 4} 80V90M{x + 25} 80V90", 3, "brown"),
            rect(x + 1.5, 44, 26, 40, wall), shape(f"M{x + 1.5} 45L{x + 14.5} 27L{x + 27.5} 45Z", wall),
            *[rect(x + 1.5, y, 26, 4, stripe) for y in (48, 56, 64, 72)],
            line(f"M{x} 46L{x + 14.5} 26L{x + 29} 46", 4.4, top),
            rect(x + 7, 52, 15, 32, door), line(f"M{n(x + 14.5)} 54V82", 1.8, "brown"), oval(x + 14.5, 41, 3, 3, door),
            rect(x - .5, 83, 30, 4, "brown")]


scene("l88_03", "L14", "沙灘上一排顏色不同的尖頂小木屋",
      bg("sky"),
      oval(20, 13, 10, 4, "cream"), oval(27, 10, 7, 4.5, "cream"),
      rect(0, 46, 100, 40, "night"),
      rect(0, 80, 100, 20, "yellow"),
      *beach_box(2.5, "yellow", "orange", "brick", "sky"), *beach_box(35.5, "brick", "cream", "cream", "yellow"), *beach_box(68.5, "leaf", "green", "orange", "pink"),
      line("M8 95H22M44 96H60M78 94H92", 2.4, "orange"))
about("l88_03", "布萊頓海灘彩色小屋", "布萊頓海灘", "布莱顿海滩", "彩虹小屋", "布萊頓彩色小屋", "彩色沙灘小屋", "Brighton Bathing Boxes", "Brighton Beach Boxes", "Brighton Beach Melbourne")

# ---------- 皇后鎮・基督城（含奧克蘭） ----------

scene("l89_01", "L14", "峽谷上的老吊橋，一條彈跳繩垂向藍綠色的河",
      bg("yellow"),
      oval(24, 44, 44, 20, "green"), oval(82, 44, 40, 24, "leaf"),
      rect(0, 48, 100, 52, "sky"),
      # 兩岸岩壁
      shape("M0 40H24L27 54L20 66L29 80L22 100H0Z", "roof"), shape("M100 40H76L73 56L80 68L70 82L78 100H100Z", "roof"),
      line("M8 52L14 64M4 74L14 84M18 48L16 56M92 52L88 64M96 74L86 86", 2.4, "brown"),
      oval(6, 64, 8, 5, "green"), oval(95, 66, 8, 5, "green"), oval(24, 92, 9, 7, "green"), oval(77, 94, 9, 6, "green"),
      line("M38 66H48M54 78H66M34 90H44M58 94H68M36 56H42", 2.6, "cream"),
      # 橋：石塔、鋼索、紅褐色桁架
      line("M-4 26L17 8Q50 48 83 8L104 26", 2.6, "brown"),
      line("M26 20V34M34 26V34M42 29V34M58 29V34M66 26V34M74 20V34", 1.6, "brown"),
      *[p for x in (17, 83) for p in (shape(f"M{x - 7} 46L{x - 5} 5H{x + 5}L{x + 7} 46Z", "roof"), rect(x - 7, 3, 14, 5, "brown"), line(f"M{x - 3} 14H{x + 1}M{x} 21H{x + 4}M{x - 4} 28H{x}", 1.6, "cream"))],
      rect(0, 32, 100, 3.6, "brick"), rect(0, 42, 100, 3.6, "brick"), line("M2 43L10 34L18 43L26 34L34 43L42 34L50 43L58 34L66 43L74 34L82 43L90 34L98 43", 2.4, "brick"),
      rect(43, 41, 14, 6, "brown"),
      # 彈跳繩
      line("M50 47V72", 3.4, "orange"), ring(50, 77.5, 4.2, 5, 3.2, "brick"))
about("l89_01", "卡瓦勞高空彈跳橋", "高空彈跳橋", "卡瓦勞", "卡瓦劳", "皇后鎮高空彈跳", "皇后镇蹦极", "Kawarau Bridge", "Kawarau Gorge", "Kawarau Bungy", "AJ Hackett")

scene("l89_02", "L14", "山邊湖上的白色老蒸汽船，紅煙囪冒著黑煙",
      bg("yellow"),
      # 遠山
      shape("M0 60V38L14 24L24 34L38 16L50 32L62 40L78 30L100 46V70H0Z", "green"), shape("M38 16L50 32L44 30L39 36L34 29L29 27Z", "cream"), shape("M14 24L24 34L18 32L14 36L8 30Z", "cream"),
      # 煙
      oval(62, 12, 6, 5, "roof"), oval(72, 9, 8, 6.5, "roof"), oval(86, 8, 11, 8, "roof"),
      rect(0, 68, 100, 32, "night"),
      # 桅杆
      line("M26 54V18M82 60V30", 2.4, "brown"), line("M26 20L50 48M26 20L10 58M82 31L66 50", 1.4, "brown"),
      rect(52, 20, 11, 34, "brick"), rect(51, 15, 13, 8, "brown"),
      # 甲板與船身
      rect(34, 42, 13, 12, "orange"), rect(36.5, 45, 8, 4.5, "sky"), rect(32, 40, 17, 3, "brown"),
      rect(24, 52, 60, 13, "cream"), rect(22, 50, 64, 3.4, "brown"), *[rect(x, 56, 5.4, 5.4, "night") for x in (28, 37, 46, 55, 64, 73)],
      shape("M4 60H96Q95 72 88 82H18Q8 74 4 60Z", "cream"), shape("M9.4 71H94Q92 77 88 82H18Q12 77 9.4 71Z", "brick"),
      line("M8 65H92", 1.6, "orange"),
      line("M2 84Q12 79 20 85T40 85T60 85T80 85T100 84", 3, "cream"), line("M12 93H30M46 95H66M78 92H92", 2.6, "sky"))
about("l89_02", "瓦卡蒂波湖蒸汽船", "瓦卡蒂波湖", "瓦卡蒂普湖", "瓦卡提波湖", "厄恩斯洛", "恩斯洛號", "皇后鎮蒸汽船", "Lake Wakatipu", "TSS Earnslaw", "Earnslaw Steamship")

scene("l89_03", "L14", "從水面直直升起的尖山，旁邊岩壁掛著瀑布",
      bg("orange"),
      oval(78, 16, 8, 8, "yellow"),
      shape("M56 62L68 40L78 34L90 44L100 40V62Z", "purple"),
      shape("M2 62L22 44L31 36L43 9L49 17L54 27L64 41L82 57L88 62Z", "night"),
      shape("M43 9L49 17L54 27L64 41L82 57L88 62H60L50 44L47 30L42 20Z", "green"),
      shape("M43 9L49 17L53 25L48 23L46 30L42 22L36 27Z", "cream"),
      # 兩邊的岩壁與瀑布
      shape("M0 24L8 32L12 46L20 63H0Z", "brown"), shape("M100 10L90 18L85 34L76 63H100Z", "brown"), shape("M89 18.8L95.4 13.7L94.6 30L97.4 62H87L90 34Z", "cream"), line("M92.4 26V40M91 47V56", 1.5, "sky"),
      rect(0, 62, 100, 38, "sky"),
      shape("M14 64H82L60 78L46 95L32 78Z", "night"), oval(92, 63, 9, 3, "cream"),
      line("M22 72H44M50 80H68M34 88H46M8 82H20M74 92H92M70 71H84", 2.6, "sky"), line("M6 90H18M76 80H90", 2.4, "cream"))
about("l89_03", "米佛峽灣", "米佛峽灣", "米爾福德峽灣", "米尔福德峡湾", "米佛爾峽灣", "麥特爾峰", "Milford Sound", "Piopiotahi", "Mitre Peak")

scene("l89_04", "L14", "夜裡亮著燈的細長高塔，塔下是帆船和港灣",
      bg("night"),
      # 旁邊的樓
      rect(4, 54, 17, 34, "roof"), rect(21, 64, 14, 24, "brown"), rect(66, 60, 15, 28, "roof"), rect(82, 50, 14, 38, "brown"),
      *[rect(x, y, 4, 4, "yellow") for x, y in ((8, 60), (14, 68), (8, 76), (25, 70), (71, 66), (75, 76), (86, 57), (89, 67), (86, 77))],
      # 塔身
      shape("M41 90L46 74L47 34H53L54 74L59 90Z", "cream"), line("M50 40V86", 2, "sky"),
      # 觀景艙：下面收、上面一圈圈往上縮
      shape("M34 32H66L58 42H42Z", "cream"), rect(33, 27, 34, 6, "sky"), rect(36, 23, 28, 5, "orange"), rect(40, 18, 20, 5.4, "cream"), rect(43.5, 13.5, 13, 5, "purple"),
      rect(47, 7, 6, 7, "cream"), line("M50 8V1.5", 2.4, "orange"), line("M36 30H64", 1.6, "night"),
      # 港灣
      rect(0, 86, 100, 14, "sky"), *[p for x in (20, 80) for p in (shape(f"M{x} 74V92L{x + 11} 91Z", "cream"), shape(f"M{x - 2} 79V92H{x - 9}Z", "orange"), shape(f"M{x - 10} 93H{x + 12}L{x + 8} 97.5H{x - 6}Z", "brick"))],
      line("M42 94H58", 2.4, "cream"))
about("l89_04", "奧克蘭天空塔", "奧克蘭天空塔", "天空塔", "奥克兰天空塔", "Auckland Sky Tower", "Sky Tower Auckland", "SkyCity Auckland", "SkyWalk Auckland")

# ---------- 溫哥華（含班夫・多倫多） ----------


def capilano():
    """從這一頭往對岸看：左右兩條弧，中間鋪木板，越遠越窄"""
    def q(a, b, c, t): return tuple((1 - t) ** 2 * p0 + 2 * t * (1 - t) * p1 + t * t * p2 for p0, p1, p2 in zip(a, b, c))
    left, right = ((4, 104), (52, 78), (73, 27)), ((60, 104), (68, 70), (78, 27))
    rail_l, rail_r = ((-12, 72), (44, 58), (71, 17)), ((112, 100), (82, 62), (80.5, 17))
    d = lambda c: f"M{n(c[0][0])} {n(c[0][1])}Q{n(c[1][0])} {n(c[1][1])} {n(c[2][0])} {n(c[2][1])}"
    out = [shape(d(left) + f"L{right[2][0]} {right[2][1]}Q{right[1][0]} {right[1][1]} {right[0][0]} {right[0][1]}Z", "orange")]
    for i in range(1, 11):
        t = 1 - (1 - i / 11.5) ** 1.5
        (x0, y0), (x1, y1) = q(*left, t), q(*right, t)
        out.append(line(f"M{n(x0)} {n(y0)}L{n(x1)} {n(y1)}", max(.9, 2.8 * (1 - t)), "brown"))
    for rail, edge in ((rail_l, left), (rail_r, right)):
        for i in range(0, 8):
            t = 1 - (1 - i / 9) ** 1.4
            (x0, y0), (x1, y1) = q(*rail, t), q(*edge, t)
            out.append(line(f"M{n(x0)} {n(y0)}L{n(x1)} {n(y1)}", max(.9, 2 * (1 - t)), "cream"))
        out.append(line(d(rail), 3, "cream"))
    return out


scene("l90_01", "L14", "一條窄長的吊橋穿過高大的針葉林通往對岸",
      bg("leaf"),
      *fir(6, 26, -6, 74, "green"), *fir(26, 24, 4, 72, "green"), *fir(46, 22, -4, 66, "green"), *fir(62, 16, 8, 50, "green"), *fir(94, 28, -8, 74, "green"),
      shape("M0 66Q30 56 56 62Q80 60 100 68V100H0Z", "night"),
      line("M10 80H20M80 92H92M86 78H96", 2.6, "sky"),
      # 對岸的平台
      shape("M60 34Q76 24 100 28V64Q76 60 62 48Z", "brown"), shape("M64 20L76 11L88 20Z", "brick"), rect(67, 19, 18, 11, "brown"), rect(72, 20, 8, 9, "yellow"),
      *capilano())
about("l90_01", "卡皮拉諾吊橋", "卡皮拉諾", "卡皮拉诺", "卡佩蘭奴", "卡比蘭奴", "Capilano Suspension Bridge", "Capilano")

scene("l90_02", "L14", "街角的老時鐘，頂上噴著白色蒸汽",
      bg("sky"),
      rect(0, 14, 18, 80, "brick"), rect(84, 22, 16, 72, "brick"), *[rect(x, y, 8, 11, "cream") for x, y in ((4, 24), (4, 44), (4, 64), (89, 32), (89, 52), (89, 72))],
      # 蒸汽
      oval(60, 9, 8, 6.5, "cream"), oval(72, 14, 9, 7, "cream"), oval(70, 4, 9, 7, "cream"), oval(84, 8, 9, 7, "cream"), oval(41, 9, 7, 6, "cream"), oval(31, 6, 8, 6.5, "cream"), oval(20, 9, 6, 5, "cream"),
      # 頂蓋與汽笛
      line("M31 27V17M69 27V17", 3.4, "brown"), rect(46.5, 3, 7, 14, "brown"), rect(45, 8, 10, 3, "yellow"),
      shape("M25 31Q42 27 44 15H56Q58 27 75 31Z", "green"),
      rect(24, 30, 52, 4, "yellow"), rect(27, 33, 46, 34, "brown"),
      oval(50, 50, 15.5, 15.5, "yellow"), oval(50, 50, 13, 13, "cream"),
      *[line(f"M{n(50 + 10.6 * math.sin(math.radians(a)))} {n(50 - 10.6 * math.cos(math.radians(a)))}L{n(50 + 9.4 * math.sin(math.radians(a)))} {n(50 - 9.4 * math.cos(math.radians(a)))}", 1.8, "brown") for a in range(0, 360, 30)],
      line("M50 50V42M50 50L56 53", 2.6, "brown"),
      rect(29, 66, 42, 3.4, "yellow"),
      # 玻璃鐘身，看得到擺錘
      rect(34, 69, 32, 22, "brown"), rect(39, 71, 22, 18, "cream"), line("M50 71V81", 2, "brown"), oval(50, 82.5, 4.6, 4.6, "orange"),
      rect(29, 89, 42, 7, "green"), rect(0, 94, 100, 6, "roof"))
about("l90_02", "煤氣鎮蒸汽鐘", "蒸汽鐘", "蒸汽钟", "煤氣鎮", "煤气镇", "蓋斯鎮", "瓦斯鎮", "Gastown", "Steam Clock")

scene("l90_03", "L14", "港邊屋頂上的五面白色大帆",
      bg("sky"),
      shape("M0 60V44L16 30L28 40L44 26L60 38L76 24L100 42V60Z", "green"), shape("M76 24L84 30L78 31L74 34L69 30Z", "cream"),  shape("M44 26L51 31L46 32L42 35L38 32Z", "cream"),
      *[p for x, top, w in ((86, 34, 9), (73.5, 28, 10.5), (58.5, 21, 12.5), (40, 13, 15), (18, 4, 18))
        for p in (shape(f"M{n(x - w)} 64Q{n(x - w * .28)} {n(64 - (64 - top) * .28)} {x} {top}Q{n(x + w * .28)} {n(64 - (64 - top) * .28)} {n(x + w)} 64Z", "cream"),
                  shape(f"M{x} {top}Q{n(x + w * .28)} {n(64 - (64 - top) * .28)} {n(x + w)} 64H{n(x + w * .3)}Z", "pink"), line(f"M{x} {top + 3}V{top - 2}", 2.2, "roof"))],
      # 碼頭上的長樓
      rect(0, 62, 96, 18, "cream"), rect(0, 61, 98, 3.6, "brick"), rect(0, 68, 94, 5, "night"), line("M12 68V73M24 68V73M36 68V73M48 68V73M60 68V73M72 68V73M84 68V73", 2, "cream"),
      rect(0, 79, 94, 4, "roof"),
      rect(0, 86, 100, 14, "night"), line("M8 82V91M22 82V91M36 82V91M50 82V91M64 82V91M78 82V91M90 82V91", 3.4, "brown"),
      line("M12 95H28M44 96H62M76 95H92", 2.4, "sky"))
about("l90_03", "加拿大廣場", "加拿大廣場", "加拿大广场", "溫哥華五帆", "Canada Place", "FlyOver Canada")

scene("l90_04", "L14", "馬蹄形的大瀑布，水霧前面有一艘小船",
      bg("yellow"),
      rect(0, 17, 100, 40, "night"), shape("M0 20Q26 10 50 17Q76 9 100 19V22H0Z", "green"),
      line("M22 27H36M46 24H58M64 28H78M40 32H50", 2.2, "sky"),
      # 馬蹄形的水簾
      shape("M-2 27Q14 27 19 36Q28 48 50 48Q72 48 81 36Q86 27 102 27V90H-2Z", "cream"),
      line("M3 34V74M10 34V76M17 40V74M24 48V72M32 52V70M41 54V68M59 54V68M68 52V70M76 48V72M83 40V74M90 34V76M97 34V74", 3, "sky"),
      # 水霧與河面
      shape("M0 78Q24 70 50 72Q76 70 100 78V100H0Z", "night"),
      *[oval(x, y, rx, ry, "cream") for x, y, rx, ry in ((50, 70, 24, 9), (30, 74, 14, 7), (70, 74, 14, 7), (8, 80, 14, 6), (92, 80, 14, 6))],
      line("M10 92H24M76 93H92M30 97H40", 2.6, "sky"),
      shape("M34 85H68L63 95H39Z", "brick"), rect(40, 78, 21, 8, "orange"), line("M42 81.5H59", 2.4, "brown"), line("M50.5 78V72", 2, "brown"))
about("l90_04", "尼加拉瀑布", "尼加拉瀑布", "尼亞加拉瀑布", "尼亚加拉", "尼加拉大瀑布", "馬蹄瀑布", "Niagara Falls", "Horseshoe Falls", "Niagara City Cruises")

scene("l90_05", "L14", "又高又細的電視塔，旁邊是白色圓頂球場",
      bg("orange"),
      rect(4, 52, 13, 40, "brick"), rect(20, 44, 11, 48, "brown"), rect(84, 48, 16, 44, "brown"), rect(76, 60, 9, 32, "brick"),
      *[rect(x, y, 3.4, 4, "yellow") for x, y in ((23.6, 50), (23.6, 60), (8, 58), (89, 54), (94, 62), (89, 70))],
      # 塔
      shape("M50 93L56.6 42H61.4L68 93Z", "cream"), shape("M59 42H61.4L68 93H60.5Z", "sky"),
      line("M59 24V1.5", 2.2, "brick"), shape("M56.6 38L57.6 12H60.4L61.4 38Z", "cream"),
      rect(54, 17, 10, 4.4, "night"),
      shape("M46 36Q46 31 52 31H66Q72 31 72 36Z", "night"), oval(59, 38.6, 15, 4.4, "cream"), shape("M49 41H69L63 47H55Z", "roof"),
      # 球場
      shape("M0 84Q2 60 26 59Q50 60 54 84Z", "cream"), line("M12 82Q13 68 21 60M40 82Q39 68 31 60M2 76Q26 66 51 76", 2, "roof"), rect(-2, 82, 58, 11, "roof"), *[rect(x, 85, 5, 5, "yellow") for x in (4, 14, 24, 34, 44)],
      rect(0, 92, 100, 8, "green"))
about("l90_05", "加拿大國家電視塔", "多倫多國家電視塔", "加拿大國家電視塔", "加拿大国家电视塔", "西恩塔", "CN塔", "CN 塔", "CN Tower", "La Tour CN")

# ---------- 西安 ----------


def goose():
    """大雁塔：七層方磚塔，每層往上縮，層與層之間一道磚簷"""
    out = []
    y, w = 86.0, 54.0
    for i in range(7):
        h = 13.2 - i * 1.05
        w2 = w - 3
        out.append(shape(f"M{n(50 - w / 2)} {n(y)}L{n(50 - w2 / 2)} {n(y - h)}H{n(50 + w2 / 2)}L{n(50 + w / 2)} {n(y)}Z", "yellow"))
        out.append(shape(f"M{n(50 + w * .16)} {n(y)}L{n(50 + w2 * .16)} {n(y - h)}H{n(50 + w2 / 2)}L{n(50 + w / 2)} {n(y)}Z", "orange"))
        out.append(rect(n5(50 - w2 / 2 - 2), n5(y - h - .4), n5(w2 + 4), 3, "brick"))
        out.append(arch(50 - w * .17, 6.4 - i * .4, y - h * .62, y, "brown"))
        y, w = y - h, w2 - 3
    out.append(shape(f"M{n(50 - w / 2 - 1)} {n(y)}L48 {n(y - 6)}H52L{n(50 + w / 2 + 1)} {n(y)}Z", "brick"))
    out.append(line(f"M50 {n(y - 6)}V{n(y - 8.5)}", 3, "brown"))
    return out


scene("l91_01", "L14", "往上一層一層縮小的七層方磚塔",
      bg("sky"),
      oval(6, 82, 17, 16, "green"), oval(94, 82, 17, 16, "green"),
      *goose(),
      rect(14, 86, 72, 6, "cream"), line("M20 86V91M30 86V91M40 86V91M60 86V91M70 86V91M80 86V91", 1.8, "brick"), rect(0, 91, 100, 9, "roof"), rect(42, 86, 16, 14, "cream"), line("M42 90H58M42 95H58", 1.8, "roof"))
about("l91_01", "大雁塔", "大雁塔", "大慈恩寺", "Giant Wild Goose Pagoda", "Big Wild Goose Pagoda", "Dayan Pagoda", "Ci'en Temple")

scene("l91_02", "L14", "灰磚大城牆，城門上的箭樓開滿一排排小窗",
      bg("orange"),
      # 箭樓
      eave(50, 60, 20, 12, 36, "roof"), rect(32, 9, 36, 2.6, "brown"),
      rect(27, 21, 46, 37, "cream"),
      *[rect(n5(30.4 + i * 8.6), y, 4.8, 5.2, "brick") for i in range(5) for y in (25, 33.6, 47)],
      eave(50, 60, 43, 4, 48, "roof"),
      # 城牆
      rect(0, 58, 100, 36, "roof"), *[rect(x, 51, 6, 9, "roof") for x in (-3, 6.5, 16, 78, 87.5, 97)], rect(22, 55, 56, 5, "roof"), line("M0 61.5H100", 2, "cream"),
      line("M4 69H16M20 69H30M10 76H24M2 83H14M18 83H28M70 69H82M86 69H98M76 76H90M72 83H84M88 83H98", 1.8, "sky"),
      arch(35, 30, 63, 94, "cream"), arch(38, 24, 66, 94, "brown"), rect(48.8, 68, 2.4, 26, "orange"),
      *[p for x in (24, 76) for p in (line(f"M{x} 60V65", 1.8, "yellow"), oval(x, 69, 5, 4.6, "brick"), line(f"M{x} 73V77", 1.8, "yellow"))],
      rect(0, 91, 100, 9, "sky"), rect(36, 90, 28, 10, "cream"), line("M36 95H64", 1.8, "roof"), line("M8 96H22M76 96H92", 2.2, "cream"))
about("l91_02", "西安城牆", "西安城牆", "西安城墙", "西安古城牆", "永寧門", "永宁门", "長樂門", "Xi'an City Wall", "Xian City Wall", "City Wall of Xi'an", "Yongning Gate")

scene("l91_03", "L14", "夜裡亮著燈的方形鐘樓，綠瓦三層簷、金色尖頂",
      bg("night"),
      # 樓身
      rect(26, 56, 48, 12, "orange"), rect(30, 36, 40, 14, "orange"),
      *[rect(x, 57, 3, 11, "brick") for x in (28, 36.6, 45, 52, 60.4, 69)], *[rect(x, 37, 3, 11, "brick") for x in (32, 40, 47, 50, 57, 65)],
      *[rect(x, 59, 4, 7, "yellow") for x in (32, 40.4, 56, 64.4)], rect(48.6, 58, 2.8, 10, "yellow"), *[rect(x, 40, 3, 6, "yellow") for x in (36, 43.6, 53.6, 61)],
      eave(50, 66, 54, 7, 44, "leaf"), eave(50, 60, 35, 6, 40, "leaf"), rect(35, 23, 30, 7, "brick"), rect(30, 47, 40, 2.4, "yellow"),
      shape("M20 23Q38 20 47 9H53Q62 20 80 23L77 27H23Z", "leaf"), line("M31 23.6Q42 20 48 11M69 23.6Q58 20 52 11", 1.6, "green"),
      line("M17 56.4H83M21 37.4H79M23 27.6H77", 2, "yellow"),
      oval(50, 7, 3.4, 3.4, "yellow"), line("M50 5V1.5", 2.4, "yellow"),
      # 方形磚台
      rect(20, 66, 60, 3, "cream"), shape("M14 70H86L90 95H10Z", "cream"), rect(12, 68, 76, 4.4, "orange"),
      line("M18 78H34M66 78H82M16 86H33M67 86H84", 1.8, "orange"), arch(41, 18, 76, 95, "brown"),
      rect(0, 94, 100, 6, "roof"), line("M4 97H30M70 97H96", 2, "yellow"), line("M36 97H62", 2, "brick"))
about("l91_03", "西安鐘樓", "西安鐘樓", "西安钟楼", "西安鐘鼓樓", "西安钟鼓楼", "鐘鼓樓廣場", "Bell Tower of Xi'an", "Xi'an Bell Tower", "Xian Bell Tower")

scene("l91_04", "L14", "貼著直直的岩壁、只有三塊木板寬的棧道，牆上釘著鐵鏈，外側是雲海",
      bg("sky"),
      # 外側的遠峰和雲海
      shape("M74 84V56L82 40L88 32L94 42L104 50V84Z", "purple"), oval(88, 34, 6, 2.6, "green"),
      # 前方轉角凸出的岩壁，棧道繞過去
      shape("M46 -2H80L77 12L82 26L78 44L81 62L76 104H40Z", "yellow"), shape("M80 -2H72L69 14L74 28L70 46L73 64L68 104H76L81 62L78 44L82 26L77 12Z", "orange"),
      rect(52, 78, 50, 24, "cream"), oval(74, 80, 14, 7, "cream"), oval(91, 77, 13, 8, "cream"), line("M84 86Q90 80 97 86M76 95Q82 90 88 95", 2, "sky"),
      # 左邊一整面岩壁
      shape("M-2 -2H54L51 12L55 26L53 47L36 102H-2Z", "cream"),
      shape("M-2 -2H14L9 18L14 36L4 58L8 78L-2 90Z", "yellow"), line("M30 6L27 21M43 12L41 23M26 48L22 64M39 45L36 54", 2.2, "roof"),
      oval(24, -1, 20, 6, "green"), oval(66, -1, 17, 6, "green"), oval(1, 47, 7, 3.4, "green"),
      # 棧道轉過彎的那一段：貼在前方岩壁上
      line("M64 49V54M72 48V53", 2.6, "brown"), line("M54 47.4L80 45.6", 4, "brick"),
      # 腳下這一段：石樁、三塊長木板
      line("M62 61H70M64 75H73.5M66 90H76", 3.6, "brown"),
      shape("M51 45.6H60Q67 72 68 102H22Q42 74 51 45.6Z", "brick"), line("M60 47Q67 72 68 101", 2.6, "brown"), line("M54.4 49Q50 76 37.4 102M57.4 49Q58.6 76 53 102", 1.7, "brown"), line("M35 84L46 85M50 68L58 68.6M56 91L67 91.4", 1.7, "brown"),
      # 鐵鏈：釘在牆上，跟著繞過去
      line("M-2 23Q9 39 20 29Q29 38 37 31Q44 37 51 32Q59 37 66 32Q73 36 80 31", 2.4, "brown"), *[oval(x, y, 2.5, 2.5, "brick") for x, y in ((20, 29), (37, 31), (51, 32), (66, 32))])
about("l91_04", "華山", "華山長空棧道", "西嶽華山", "西岳华山", "華山風景", "华山风景", "華山索道", "长空栈道", "長空棧道", "華山西峰", "華山北峰", "Mount Hua", "Huashan Mountain", "Hua Shan")

# ---------- 南京 ----------

scene("l92_01", "L14", "松林夾著長石階，頂上是藍瓦白牆的祭堂",
      bg("yellow"),
      oval(12, 44, 34, 24, "leaf"), oval(88, 44, 34, 24, "leaf"), rect(0, 46, 100, 54, "leaf"),
      # 祭堂
      rect(16, 27, 14, 19, "cream"), rect(70, 27, 14, 19, "cream"), rect(14, 25, 18, 3.4, "roof"), rect(68, 25, 18, 3.4, "roof"),
      rect(27, 24, 46, 22, "cream"), rect(33, 13, 34, 6, "cream"),
      eave(50, 46, 13, 9, 26, "night"), rect(36, 2.6, 28, 2.6, "night"), eave(50, 58, 24, 6, 38, "night"),
      *[arch(x, 8, 31, 46, "brown") for x in (33, 46, 59)],
      rect(12, 45, 76, 4, "cream"),
      # 石階
      shape("M32 48H68L98 100H2Z", "cream"), shape("M47 48H53L59 100H41Z", "leaf"),
      line("M30 54H46M54 54H70M27 60H45M55 60H73M23 67H44M56 67H77M19 74H43M57 74H81M15 82H42M58 82H85M10 91H41M59 91H90", 2.2, "roof"),
      # 松樹
      *fir(8, 24, 32, 84, "green"), *fir(92, 24, 32, 84, "green"), *fir(22, 15, 42, 72, "green"), *fir(78, 15, 42, 72, "green"), *fir(-1, 20, 56, 102, "green"), *fir(101, 20, 56, 102, "green"))
about("l92_01", "中山陵", "中山陵", "中山陵景區", "Sun Yat-sen Mausoleum", "Sun Yat-Sen's Mausoleum", "Zhongshan Mausoleum")


scene("l92_02", "L14", "夜裡的河上一艘掛紅燈籠的畫舫，岸邊屋簷亮著燈",
      bg("night"),
      # 岸上的樓：簷口一圈燈
      rect(8, 30, 28, 26, "brown"), rect(13, 13, 18, 12, "brown"), *[rect(x, 35, 5, 14, "yellow") for x in (11, 19.5, 28)], *[rect(x, 16, 4, 7, "yellow") for x in (15, 20, 25)],
      eave(22, 28, 13, 8, 9, "roof"), line("M9 14.4H35", 2, "yellow"), eave(22, 40, 30, 6, 22, "roof"), line("M3.6 31.6H40.4", 2, "yellow"),
      # 白牆馬頭牆
      shape("M50 56V36H55V29H62V22H74V29H81V36H86V56Z", "cream"), line("M48 36H56M54 29H63M61 22H75M73 29H82M80 36H88", 3, "roof"), rect(63, 34, 10, 9, "brown"), line("M68 34V43", 1.8, "yellow"), arch(57, 5, 45, 56, "brown"), arch(75, 5, 45, 56, "brown"),
      rect(88, 34, 12, 22, "brown"), rect(92, 40, 5, 9, "yellow"), rect(86, 32, 14, 3, "roof"),
      rect(0, 54, 100, 6, "roof"), line("M2 54.6H98", 1.8, "orange"),
      rect(0, 60, 100, 40, "night"), line("M8 92H20M80 90H94M4 72H12M88 72H97", 2.4, "yellow"), line("M30 96H48M58 95H70", 2.4, "orange"),
      # 畫舫
      rect(26, 62, 50, 18, "orange"), *[rect(x, 67, 5.6, 9, "yellow") for x in (29.4, 41.7, 54, 66.3)], *[rect(x, 60, 3, 22, "brick") for x in (24, 36, 48.5, 61, 73)],
      shape("M14 57Q24 56 28 46H72Q76 56 86 57L82 63H18Z", "yellow"), line("M36 49L32 60M45.4 49L44 60M54.6 49L56 60M64 49L68 60", 1.6, "orange"), line("M28 46H72", 3.4, "orange"), line("M18 63H82", 2.2, "brick"),
      *[p for x in (20, 80) for p in (line(f"M{x} 63V66", 1.6, "yellow"), oval(x, 70, 4.4, 4.8, "brick"), line(f"M{x} 75V78", 1.6, "yellow"))],
      shape("M6 74Q10 80 20 81H80Q90 80 95 72Q95 90 80 91H22Q9 90 6 74Z", "brick"), line("M14 84.6H86", 2.2, "yellow"))
about("l92_02", "夫子廟秦淮河", "夫子廟", "夫子庙", "秦淮河", "秦淮風光", "烏衣巷", "Qinhuai River", "Fuzimiao", "Confucius Temple Nanjing", "Nanjing Confucius Temple")

# ---------- 青島・哈爾濱 ----------

scene("l93_01", "L14", "長長的棧橋伸進海裡，盡頭是兩層金瓦的八角亭",
      bg("sky"),
      shape("M0 48V38Q16 28 32 36Q46 26 60 36Q80 26 100 38V48Z", "leaf"),
      rect(0, 46, 100, 54, "night"),
      # 圓形石座
      shape("M34 60H96V68Q92 76 65 76Q38 76 34 68Z", "roof"), oval(65, 60, 31, 5.4, "cream"),
      # 回瀾閣
      rect(47, 42, 36, 17, "brown"), *[rect(x, 42, 3.2, 18, "brick") for x in (46, 53.6, 61, 66.6, 74, 81)], rect(52, 25, 26, 10, "brown"), *[rect(x, 25, 2.8, 10, "brick") for x in (52, 58, 63.6, 69.2, 75.2)],
      eave(65, 56, 41, 8, 28, "orange"), line("M39 42.4H91", 2, "green"),
      shape("M41 23Q57 20 62.6 9H67.4Q73 20 89 23L86 27H44Z", "orange"), line("M44 27H86", 2, "green"), line("M54 24Q61 19 64 11M76 24Q69 19 66 11M65 11V24", 1.5, "brick"),
      oval(65, 7, 3, 3, "yellow"), line("M65 5V1.5", 2, "yellow"), line("M50 34Q48 38 45 40M80 34Q82 38 85 40M60 34L58 40M70 34L72 40", 1.5, "brick"),
      # 棧橋
      shape("M-2 104V84L40 60H52L46 104Z", "cream"), shape("M46 104L52 60L56 62L54 104Z", "roof"),
      line("M-2 80L40 57", 2.4, "brick"), line("M2 78V86M12 72V80M22 67V75M31 62V69", 2, "brick"),
      line("M10 90H46M20 80H48M30 71H50", 1.6, "orange"),
      line("M66 84H82M74 93H92M62 95H68M6 56H20", 2.6, "sky"))
about("l93_01", "青島棧橋", "青島棧橋", "青岛栈桥", "前海棧橋", "棧橋景區", "栈桥景区", "回瀾閣", "回澜阁", "Zhanqiao", "Zhan Qiao Pier", "Qingdao Pier")


def tent(x, w, top, base):
    """帳篷頂小塔：磚身、綠色尖頂、小洋蔥頭"""
    return [rect(n5(x - w / 2), base - 14, w, 16, "brick"), rect(n5(x - w / 2 - 1), base - 15, w + 2, 3, "orange"), arch(x - 2, 4, base - 10, base, "brown"),
            spike(x, w, top + 6, base - 14, "green"), oval(x, top + 5, 2.6, 3, "yellow"), line(f"M{n(x)} {top + 3}V{top - 2}", 1.8, "yellow")]


scene("l93_02", "L14", "雪地裡的紅磚教堂，頂著一顆綠色大洋蔥頂",
      bg("yellow"),
      *tent(20, 13, 34, 66), *tent(80, 13, 34, 66),
      # 大圓頂
      rect(34, 30, 32, 18, "brick"), *[arch(x, 4, 34, 45, "cream") for x in (37, 44, 52, 59)], rect(32, 29, 36, 3.4, "orange"), rect(32, 46, 36, 3.4, "orange"),
      shape("M36 30Q27 22 35 14Q42 8 50 6Q58 8 65 14Q73 22 64 30Z", "green"), line("M42 28Q37 20 46 10M58 28Q63 20 54 10M50 9V28", 1.8, "leaf"),
      line("M50 7V1M47.6 3H52.4", 1.8, "brown"),
      # 磚身
      rect(12, 62, 76, 32, "brick"), rect(27, 50, 46, 44, "brick"), shape("M27 52Q38 50 50 42Q62 50 73 52Z", "brick"), line("M26 53Q40 50 50 43.4Q60 50 74 53", 2.4, "orange"), line("M12 62H26M74 62H88", 2.4, "orange"),
      *[arch(x, 5, 69, 82, "cream") for x in (16, 79)],
      arch(35, 30, 56, 94, "orange"), arch(38.5, 23, 60, 94, "brick"), arch(42, 16, 65, 94, "brown"), line("M50 72V94", 1.8, "orange"),
      *[arch(x, 3, 66, 78, "brown") for x in (29.6, 67.4)],
      # 雪
      shape("M0 92Q20 87 38 92Q50 95 62 92Q80 87 100 92V100H0Z", "cream"), line("M12 61H25M75 61H88", 2.6, "cream"),
      *[oval(x, y, 1.6, 1.6, "cream") for x, y in ((8, 14), (22, 22), (84, 10), (76, 24), (93, 30), (7, 40), (30, 8), (92, 52))])
about("l93_02", "哈爾濱聖索菲亞教堂", "哈爾濱聖索菲亞", "聖索菲亞教堂", "哈尔滨圣索菲亚", "圣索菲亚教堂", "哈爾濱索菲亞", "哈尔滨索菲亚", "Saint Sophia Cathedral Harbin", "St. Sophia Cathedral Harbin", "Harbin Saint Sophia")

# ---------- 桂林・陽朔 ----------

scene("l94_01", "L14", "江邊像大象垂下鼻子喝水的山，山頂有小塔",
      bg("yellow"),
      # 遠山
      shape("M0 64V46Q6 28 13 46Q18 56 26 57Q38 54 50 58V64Z", "leaf"),
      rect(0, 62, 100, 38, "sky"),
      # 象身、象鼻，中間留出圓洞
      shape("M102 24Q88 18 74 21Q56 20 44 27Q30 30 22 41Q13 50 13 62V70H26Q25 62 27 57Q30 48 37 48Q45 49 46 58Q47 64 46 70H102Z", "roof"),
      shape("M102 24Q88 18 74 21Q56 20 44 27Q30 30 22 41Q18 45 17 50Q26 46 30 40Q40 44 48 38Q56 46 66 39Q76 46 84 38Q92 44 102 38Z", "green"),
      line("M56 50L58 62M68 48L66 64M80 50L82 62M92 47L91 64M20 54L18 64", 2.2, "cream"),
      # 塔
      rect(66, 13, 8, 9, "brick"), shape("M63 14L70 8L77 14Z", "brown"), rect(67.6, 5, 4.8, 5, "brick"), line("M70 5V1.5", 2, "brown"), arch(68.4, 3.2, 16, 22, "yellow"),
      # 倒影
      shape("M13 73H26Q26 80 29 83Q36 89 43 83Q47 79 46 73H102V88Q84 92 70 90Q52 92 42 95Q22 92 13 73Z", "green"),
      line("M10 72H102", 2.4, "cream"), line("M54 81H70M78 84H94M50 88H58M4 90H14M20 97H38M62 97H84", 2.4, "sky"))
about("l94_01", "象鼻山", "象鼻山", "象山景區", "象山景区", "象山水月", "Elephant Trunk Hill", "Elephant Trunk Park", "Xiangbishan", "Xiangshan Park Guilin")

# ---------- 開羅（含路克索） ----------

scene("l95_01", "L14", "趴在沙地上的獅身石像側面，後面是金字塔",
      bg("orange"),
      shape("M-14 80L30 14L74 80Z", "brick"), shape("M30 14L74 80H44Z", "brown"),
      rect(0, 76, 100, 24, "cream"),
      # 獅身與前掌
      shape("M0 88V70Q4 56 20 57Q34 58 44 54L70 52Q74 64 76 74H94Q99 75 99 81V88Z", "yellow"),
      line("M6 78Q14 64 26 70Q32 76 28 88M42 88Q48 74 60 72", 2.6, "orange"), line("M78 82H98", 2.4, "orange"), line("M4 88H99", 3, "orange"),
      # 頭巾
      shape("M36 58Q38 46 40 34Q42 14 60 13Q70 13 73 20L72 26L62 30V58Q50 62 36 58Z", "yellow"),
      line("M43 32Q50 30 60 31M41 40Q50 38 60 39M40 48Q50 46 60 47M38.6 55Q50 54 60 54.4M46 23Q52 21 60 22", 2.8, "brick"),
      # 側臉只有輪廓
      shape("M60 22L73 21L74.6 29L77.6 35L75 37.4L76 41L74.4 47Q68 50 66 50L70 60H60Z", "yellow"), line("M61 22V50", 2.4, "brick"),
      line("M10 95H26M46 96H64M80 95H92", 2.4, "yellow"))
about("l95_01", "人面獅身像", "人面獅身", "獅身人面像", "狮身人面像", "Great Sphinx", "Sphinx of Giza", "أبو الهول")

scene("l95_02", "L14", "尼羅河上張著大三角白帆的木船",
      bg("orange"),
      oval(18, 20, 9, 9, "yellow"),
      shape("M0 64Q22 46 46 56Q70 42 100 54V68H0Z", "yellow"),
      *palm(88, 38, 62, 1.0), *palm(9, 46, 63, .8),
      rect(0, 61, 100, 5, "green"), rect(0, 65, 100, 35, "night"),
      # 大三角帆
      line("M42 78V37", 3, "brown"),
      shape("M20 70L72 3Q80 40 74 71Q48 66 20 70Z", "cream"), line("M34 53Q56 50 77 53M48 34Q62 32 77 35", 1.8, "pink"),
      line("M17 74L73 1.5", 3.2, "brown"),
      # 船身
      shape("M8 72Q30 79 54 78Q78 78 94 70Q90 90 72 91H30Q14 89 8 72Z", "brick"), line("M8 72Q30 79 54 78Q78 78 94 70", 2.8, "cream"), line("M18 84Q50 88 84 83", 2, "orange"),
      line("M6 95H24M40 97H60M74 95H94M2 80H8", 2.4, "sky"))
about("l95_02", "尼羅河帆船", "尼羅河帆船", "三桅帆船", "尼羅河", "尼罗河", "Felucca", "Nile River", "Nile Cruise", "River Nile", "نهر النيل", "فلوكة")

def colossus(x):
    """正面坐著的巨像，只有輪廓：高冠、頭巾、肩、膝、兩條腿、寶座"""
    return [rect(x - 8, 70, 16, 20, "brown"),
            shape(f"M{x - 2.4} 46L{x - 1.6} 38H{x + 1.6}L{x + 2.4} 46Z", "brick"), shape(f"M{x - 3.6} 45H{x + 3.6}L{x + 5.6} 58H{x - 5.6}Z", "brown"), oval(x, 50.4, 2.7, 3.8, "orange"),
            shape(f"M{x - 4} 56H{x + 4}L{x + 7.4} 59V71H{x - 7.4}V59Z", "brick"), line(f"M{x - 5.4} 61V69M{x + 5.4} 61V69", 1.6, "brown"),
            rect(x - 7.4, 70, 6.2, 19, "brick"), rect(x + 1.2, 70, 6.2, 19, "brick"), line(f"M{x - 5.6} 71H{x - 3}M{x + 3} 71H{x + 5.6}", 2.2, "orange")]


scene("l95_03", "L14", "夜裡兩座斜牆大塔門，前面立著一根方尖碑和坐像",
      bg("night"),
      *[oval(x, y, 1.2, 1.2, "cream") for x, y in ((10, 10), (52, 9), (90, 14), (74, 8), (64, 18))],
      # 塔門
      rect(42, 50, 18, 40, "orange"), rect(46, 57, 10, 33, "night"),
      shape("M1 88L7 27H43L46 88Z", "yellow"), shape("M99 88L93 27H59L56 88Z", "yellow"), line("M5 27H44M58 27H95", 4, "orange"),
      rect(11, 46, 4.4, 34, "brown"), *[rect(x, 34, 4.4, 4.4, "brown") for x in (11, 66, 82)],
      line("M39 38H42M73 42H79M86 47H91M62 45H65M18 50H22", 1.8, "orange"),
      # 方尖碑（只剩左邊這一根）
      shape("M24 86L27 16L31 6L35 16L38 86Z", "orange"), shape("M31 6L35 16L38 86H31Z", "brick"), line("M28.6 26V34M28.4 42V50M28 58V66", 1.8, "brown"), rect(20, 84, 22, 6, "brown"),
      *colossus(66), *colossus(86),
      rect(0, 88, 100, 12, "orange"), line("M8 94H30M44 95H62M74 94H92", 2.4, "yellow"))
about("l95_03", "路克索神廟", "路克索神廟", "盧克索神廟", "卢克索神庙", "樂蜀神廟", "Luxor Temple", "Temple of Luxor", "معبد الأقصر")

# ---------- 芝加哥・拉斯維加斯・西雅圖 ----------

scene("l96_01", "L14", "一階一階往上縮的黑色高樓，頂上兩根白天線",
      bg("sky"),
      rect(2, 54, 14, 34, "orange"), rect(17, 64, 11, 24, "cream"), rect(74, 58, 12, 30, "cream"), rect(86, 46, 14, 42, "brick"),
      *[rect(x, y, 3.4, 4, "brown") for x, y in ((5, 60), (10, 60), (5, 70), (10, 70), (20, 70), (78, 65), (78, 74), (90, 53), (90, 63), (90, 73))],
      # 一束方管，高低不同
      line("M44 20V3M56 20V3", 3, "cream"), line("M44 5V2M56 5V2", 3, "brick"),
      rect(29, 50, 14, 40, "roof"), rect(43, 16, 14, 74, "night"), rect(57, 32, 14, 58, "roof"), rect(36, 32, 8, 58, "night"), rect(56, 16, 5, 74, "night"),
      line("M40 36V88M46.6 20V88M50 20V88M53.4 20V88M57 20V88M61.6 36V88M66.4 36V88M33.6 54V88", 1.1, "sky"),
      rect(36, 41, 35, 4, "brown"), rect(29, 62, 42, 4, "brown"), rect(43, 22, 18, 3.4, "brown"), rect(29, 79, 42, 3.4, "brown"),
      # 河與遊船
      rect(0, 86, 100, 14, "green"), rect(0, 85, 100, 3, "cream"), shape("M28 91H76L71 98H33Z", "cream"), rect(38, 88.6, 26, 3, "brick"), line("M6 94H20M84 94H95", 2.4, "leaf"))
about("l96_01", "威利斯大廈", "威利斯大廈", "威利斯大厦", "威利斯塔", "西爾斯大樓", "希爾斯大樓", "西尔斯大厦", "Willis Tower", "Sears Tower", "Skydeck Chicago")

scene("l96_02", "L14", "夜裡的大道，黑色金字塔射出光束，旁邊有小鐵塔和車流",
      bg("night"),
      # 光束與金字塔
      shape("M25 40L15 0H41L31 40Z", "cream"),
      shape("M0 74L28 34L56 74Z", "roof"), shape("M28 34L56 74H34Z", "brown"), line("M28 34L0 74M28 34L56 74", 1.8, "yellow"), line("M20 50H34M12 61H40", 1.6, "yellow"),
      # 小鐵塔
      shape("M71 12L73 34L78 52L87 74H78Q71 60 64 74H55L64 52L69 34Z", "orange"), line("M71 13V6", 2.4, "orange"), rect(65, 34, 12, 3, "yellow"), rect(60, 52, 22, 3.4, "yellow"), line("M68 48L74 40M74 48L68 40", 1.4, "night"),
      # 飯店
      rect(88, 26, 14, 50, "purple"), *[rect(x, y, 3, 4, "yellow") for x in (90.6, 96) for y in (31, 40, 49, 58)], rect(86, 23, 16, 4, "pink"),
      rect(0, 72, 100, 28, "brown"),
      # 大道與車燈
      shape("M44 72H60L98 100H4Z", "roof"), line("M47 76L20 99M49 78L34 99", 3, "yellow"), line("M55 76L70 99M57 75L84 99", 3, "brick"), line("M52 75V80M52 86V94", 2, "cream"),
      *palm(8, 70, 92, .95, "orange", "leaf"), *palm(94, 70, 92, .95, "orange", "leaf"))
about("l96_02", "拉斯維加斯大道", "拉斯維加斯大道", "拉斯维加斯大道", "賭城大道", "赌城大道", "長街夜景", "Las Vegas Strip", "Las Vegas Blvd", "Las Vegas Boulevard")

scene("l96_03", "L14", "市場門口的霓虹紅框大鐘，下面是冰上的鮮魚和花",
      bg("sky"),
      # 鐵架與大鐘
      line("M8 44V18M19 44V18M30 44V18M70 44V18M81 44V18M92 44V18M8 18H92M8 31H92", 2, "roof"),
      oval(50, 24, 20, 20, "brick"), oval(50, 24, 16.6, 16.6, "cream"),
      *[line(f"M{n(50 + 14 * math.sin(math.radians(a)))} {n(24 - 14 * math.cos(math.radians(a)))}L{n(50 + 12 * math.sin(math.radians(a)))} {n(24 - 12 * math.cos(math.radians(a)))}", 2, "brown") for a in range(0, 360, 30)],
      line("M50 24L42 15M50 24L59 20", 3, "brick"), oval(50, 24, 2.4, 2.4, "brick"),
      # 沒有字的長招牌和燈泡
      rect(0, 43, 100, 13, "green"), line("M0 43.6H100M0 55.4H100", 2.4, "brick"), *[oval(x, 49.5, 1.9, 1.9, "yellow") for x in range(5, 100, 9)],
      rect(0, 56, 100, 44, "brown"), *[p for x in (18, 50, 82) for p in (line(f"M{x} 56V60", 1.6, "yellow"), shape(f"M{x - 5} 65L{x - 2} 60H{x + 2}L{x + 5} 65Z", "yellow"))],
      # 冰台上的魚
      shape("M-2 82H65.4L68 100H-2Z", "sky"), shape("M-2 76Q6 68 14 73Q24 67 34 73Q44 67 54 73Q62 70 65 77L67 88H-2Z", "cream"),
      *[p for x, y, c in ((6, 78, "orange"), (32, 82, "brick")) for p in (shape(f"M{x} {y}Q{x + 10} {y - 7} {x + 20} {y - 1}L{x + 27} {y - 6}V{y + 6}L{x + 20} {y + 1}Q{x + 10} {y + 7} {x} {y}Z", c), oval(x + 5, y - 1, 1.2, 1.2, "brown"))],
      # 花桶
      line("M78 84V74M86 84V72M94 84V75", 2, "green"), oval(77, 73, 5, 5, "pink"), oval(86, 70, 5.4, 5.4, "yellow"), oval(95, 74, 5, 5, "orange"), oval(82, 77, 4.4, 4.4, "brick"), oval(91, 78, 4.4, 4.4, "cream"),
      shape("M73 82H99L96 100H76Z", "leaf"))
about("l96_03", "派克市場", "派克市場", "派克市场", "派克街市場", "派克魚市場", "派克鱼市场", "Pike Place Market", "Pike Place", "Pike Place Fish Market")

# ---------- 德里・阿格拉・齋浦爾 ----------

scene("l97_01", "L14", "草地上的砂岩大拱門，頂部像階梯往上縮",
      bg("sky"),
      oval(8, 80, 18, 12, "green"), oval(92, 80, 18, 12, "green"),
      # 頂部
      shape("M42 9Q50 3 58 9Z", "brick"), rect(38, 8, 24, 5, "yellow"), rect(31, 12, 38, 7, "yellow"), rect(26, 18, 48, 12, "yellow"), line("M31 19H69M26 25H74", 1.6, "orange"),
      # 門身
      rect(20, 33, 60, 56, "yellow"), rect(66, 33, 14, 56, "orange"), rect(15, 29, 70, 5, "orange"), rect(18, 34, 64, 2.4, "brick"),
      *[oval(x, 42, 3.4, 3.4, c) for x, c in ((28, "orange"), (72, "yellow"))], line("M20 52H33M67 52H80", 2, "brick"), rect(24, 58, 6, 14, "orange"), rect(70, 58, 6, 14, "brick"),
      arch(33, 34, 38, 90, "brick"), arch(36, 28, 41, 90, "sky"),
      # 拱門裡遠遠的小亭子
      rect(36, 80, 28, 10, "leaf"), line("M46 80V71M54 80V71", 2, "cream"), dome(50, 12, 65, 72, "cream"), rect(43, 79, 14, 3, "cream"),
            rect(0, 89.6, 100, 10.4, "leaf"), rect(14, 87, 20, 6, "brick"), rect(66, 87, 20, 6, "brick"), shape("M40 89.6H60L70 100H30Z", "cream"))
about("l97_01", "印度門", "印度門", "印度门", "India Gate", "इंडिया गेट")


def chhatri(x, y, w, ink="yellow"):
    """小圓頂涼亭：y 是底"""
    return [rect(n5(x - w / 2), y - 8, w, 8, ink), rect(n5(x - w / 2 + 1.8), y - 7, n5(w - 3.6), 7, "brown"), line(f"M{n(x)} {y - 7}V{y}", 1.8, ink),
            dome(x, w + 1.5, y - 15, y - 7.4, "cream"), line(f"M{n(x)} {y - 14}V{y - 18}", 1.6, "orange")]


scene("l97_02", "L14", "山坡上黃砂岩的長城堡，倒映在湖裡",
      bg("pink"),
      # 後山與山脊上的城牆
      shape("M0 52V26L16 14L32 24L50 10L70 22L84 12L100 24V78H0Z", "green"),
      line("M0 25L16 13L32 23L50 9L70 21L84 11L100 23", 3.4, "orange"), *[rect(x - 3, y - 6, 6, 8, "orange") for x, y in ((16, 13), (50, 9), (84, 11))],
      # 城堡
      *chhatri(18, 37, 10), *chhatri(41, 41, 9), *chhatri(62, 41, 9), *chhatri(84, 37, 10),
      rect(8, 40, 84, 26, "yellow"), rect(10, 36, 16, 32, "yellow"), rect(76, 36, 16, 32, "yellow"), rect(8, 40, 84, 2.6, "orange"), line("M10 36.6H26M76 36.6H92", 2.4, "orange"),
      *[arch(x, 5, 46, 55, "brick") for x in (30, 38, 57, 65)], arch(45.5, 9, 44, 56, "brown"), *[arch(x, 5, 42, 51, "brick") for x in (12, 19, 78, 85)],
      line("M8 59H92", 2, "orange"), *[rect(x, 61, 2.6, 4, "brown") for x in (14, 22, 31, 40, 49, 58, 67, 76, 84)],
      # 下層斜坡城牆
      shape("M0 80V70L20 64H60L78 66.5L100 62V80Z", "orange"), line("M0 70L20 64H60L78 66.5L100 62", 2.4, "brick"), line("M10 74H22M34 71H48M60 74H72M84 72H96", 1.8, "brick"),
      # 湖
      rect(0, 78, 100, 22, "night"), line("M14 83.5H42M54 83.5H88M24 89.5H58M70 89.5H80", 2.8, "orange"), line("M4 89.5H14M90 89.5H97M8 95.5H30M44 95.5H64M78 95.5H92", 2.4, "sky"))
about("l97_02", "琥珀堡", "琥珀堡", "安珀堡", "安柏堡", "阿梅爾堡", "琥珀城堡", "Amber Fort", "Amer Fort", "Amber Palace", "आमेर दुर्ग", "आमेर किला")


# ---------- 預覽 ----------

CITIES = {"88": "墨爾本", "89": "皇后鎮・基督城（含奧克蘭）", "90": "溫哥華（含班夫・多倫多）", "91": "西安", "92": "南京", "93": "青島・哈爾濱", "94": "桂林・陽朔",
          "95": "開羅（含路克索）", "96": "芝加哥・拉斯維加斯・西雅圖", "97": "德里・阿格拉・齋浦爾"}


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
    box_root = HERE.parents[3] / ".claude/tmp/l14"  # C 槽空間少，暫存放專案這邊
    box_root.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=box_root, ignore_cleanup_errors=True) as box:
        tmp = Path(box) / "l14.html"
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
    shoot(page(False), HERE / "預覽-l14-淺色.png", 1200, 2460)
    shoot(page(True), HERE / "預覽-l14-深色.png", 1200, 2460)
    print(len(SCENES), "張")
