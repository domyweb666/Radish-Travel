# L12 批：金澤、長野、鹿兒島、青森、日光草津、四國西南、山陰與京都北部的真的地標。格式、顏色、函式都沿用上一層的 scenes.py（那份不改）。
# 跑法：python scenes_l12.py，重出 預覽-l12-淺色.png、預覽-l12-深色.png。還沒進 app。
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
CITIES = {70: "金澤（含能登）", 71: "長野（含松本・輕井澤・上高地）", 72: "鹿兒島（含指宿・屋久島）", 73: "青森（含弘前・十和田）",
          74: "日光・草津（含群馬、栃木）", 75: "四國西南（松山・高知・德島）", 76: "山陰・京都北部（鳥取・島根・天橋立・伊根）"}


def scene(key, file, label, *pieces):
    SCENES[key] = list(pieces)
    LABELS[key] = label
    FILES[key] = file


def about(key, name, *words):
    NAMES[key] = name
    WORDS[key] = list(words)


def n(v): return f"{round(v, 1):g}"


def n5(v): return round(v, 1)


def jroof(cx, w, top, bottom, ridge, ink="roof"):
    """日式屋頂：屋脊平、兩邊往下凹、簷角翹起來"""
    h = bottom - top
    a, b, l, r = cx - ridge / 2, cx + ridge / 2, cx - w / 2, cx + w / 2
    return shape(f"M{n(l)} {n(bottom - h * .22)}Q{n(a - (a - l) * .28)} {n(bottom - h * .3)} {n(a)} {n(top)}H{n(b)}"
                 f"Q{n(b + (r - b) * .28)} {n(bottom - h * .3)} {n(r)} {n(bottom - h * .22)}L{n(r - 2)} {n(bottom)}H{n(l + 2)}Z", ink)


def pine(x, y, s=1.0, trunk="brown", ink="green"):
    """一層一層雲狀的松樹，(x, y) 是樹腳"""
    return [line(f"M{n(x)} {n(y)}Q{n(x - 5 * s)} {n(y - 14 * s)} {n(x + 2 * s)} {n(y - 30 * s)}", n5(4 * s), trunk),
            oval(n5(x - 8 * s), n5(y - 17 * s), n5(11 * s), n5(4.6 * s), ink), oval(n5(x + 9 * s), n5(y - 24 * s), n5(11 * s), n5(4.6 * s), ink),
            oval(n5(x + 1 * s), n5(y - 33 * s), n5(11 * s), n5(5.4 * s), ink)]


# ---------- 金澤（含能登） ----------

scene("l70_01", "L12", "池邊一腳長一腳短的石燈籠",
      bg("leaf"),
      oval(94, 40, 20, 22, "green"), oval(60, 55, 60, 9, "green"),
      rect(0, 58, 100, 42, "night"),
      shape("M0 58H100V64Q80 60 62 65Q30 70 0 63Z", "yellow"),
      *pine(13, 68, 1.3),
      shape("M62 100Q60 78 76 73Q92 70 104 80V100Z", "brown"), oval(88, 78, 12, 5, "green"),
      line("M44 47Q30 60 29 90", 7, "cream"), line("M60 47Q75 53 76 75", 7, "cream"),
      rect(32, 42, 40, 7, "cream"), rect(41, 28, 22, 15, "cream"), rect(46, 31, 12, 10, "orange"),
      shape("M22 30Q38 26 45 14H59Q66 26 82 30L79 34H25Z", "cream"), line("M36 49H68M41 28H63", 2, "roof"),
      oval(52, 10, 4.6, 5.4, "cream"),
      line("M19 92H40M48 82H58M8 80H18M44 95H56", 2.6, "sky"))
about("l70_01", "兼六園", "兼六園", "兼六园", "徽軫燈籠", "徽軫灯籠", "Kenrokuen", "Kenroku-en", "Kotoji Lantern")

scene("l70_02", "L12", "兩層樓的紅格子木造茶屋和石板路",
      bg("orange"),
      rect(0, 30, 12, 56, "brown"), rect(90, 34, 10, 52, "brown"), roof(-10, 34, 24, 8, 5), roof(88, 38, 24, 8, 5),
      shape("M10 24L18 9H86L94 24Z", "roof"), line("M30 11L26 22M44 11L42 22M60 11L62 22M74 11L78 22", 1.8, "cream"),
      rect(14, 24, 76, 24, "cream"),
      *[p for x in (18, 42, 66) for p in (rect(x, 27, 20, 18, "yellow"), line(f"M{x + 1} 30.5H{x + 19}M{x + 1} 34.5H{x + 19}M{x + 1} 38.5H{x + 19}", 1.6, "brown"), line(f"M{x} 45H{x + 20}", 2.4, "brown"))],
      shape("M8 54L14 46H90L96 54Z", "roof"),
      rect(14, 54, 76, 34, "brown"),
      rect(17, 57, 40, 31, "brick"), *[line(f"M{x} 58V87", 1.7, "yellow") for x in (21, 25.5, 30, 34.5, 39, 43.5, 48, 52.5)], line("M17 72H57", 2.4, "brown"),
      rect(62, 57, 24, 31, "yellow"), rect(62, 57, 24, 13, "night"), line("M70 59V70M78 59V70", 1.6, "cream"),
      shape("M0 88H100V100H0Z", "cream"), line("M0 94H100M12 88V94M36 88V94M60 88V94M84 88V94M24 94V100M48 94V100M72 94V100", 1.6, "roof"),
      line("M7 90V44", 3, "roof"), shape("M2 34H12L10.5 45H3.5Z", "yellow"), shape("M0 35L7 28L14 35Z", "roof"))
about("l70_02", "東茶屋街", "東茶屋街", "东茶屋街", "ひがし茶屋街", "Higashi Chaya", "Higashi-Chaya", "Higashichaya")


def drum(cx):
    """鼓門的柱子：中間細、上下寬，木條斜斜交叉"""
    s = [shape(f"M{cx - 13} 34Q{cx - 3} 60 {cx - 14} 90H{cx + 14}Q{cx + 3} 60 {cx + 13} 34Z", "brick")]
    for i in range(5):
        a, b = -11 + i * 5.5, 11 - i * 5.5
        s += [line(f"M{n(cx + a)} 35Q{n(cx + a * .25)} 60 {n(cx + b * 1.05)} 89", 2.2, "orange")]
        s += [line(f"M{n(cx + a)} 35L{n(cx + a * .5)} 62L{n(cx + a * 1.05)} 89", 1.4, "yellow")]
    return s


scene("l70_03", "L12", "像兩支大鼓的木頭門，後面是玻璃圓頂",
      bg("night"),
      shape("M-6 88V62Q12 40 50 40Q88 40 106 62V88Z", "sky"),
      line("M50 40V88M30 43V88M70 43V88M12 52V88M88 52V88M0 60Q50 44 100 60M0 74Q50 62 100 74", 1.8, "cream"),
      *drum(25), *drum(75),
      shape("M2 22Q50 8 98 22V29Q50 16 2 29Z", "orange"), shape("M4 29Q50 16 96 29L92 37Q50 25 8 37Z", "brick"),
      line("M14 28L20 33M26 25L32 30M38 23L44 28M50 22V27M62 23L56 28M74 25L68 30M86 28L80 33", 2, "yellow"),
      rect(9, 88, 32, 5, "roof"), rect(59, 88, 32, 5, "roof"), rect(0, 92, 100, 8, "cream"))
about("l70_03", "金澤車站鼓門", "金澤車站", "金泽站", "金沢駅", "金澤站", "鼓門", "鼓门", "Kanazawa Station", "Tsuzumimon", "Tsuzumi-mon", "Tsuzumi Gate")


def namako(x, y, w, h):
    """海鼠牆：灰底白色斜格子"""
    out = [rect(x, y, w, h, "roof")]
    d = ""
    k = 0
    while k + h <= w + .1:
        d += f"M{n(x + k)} {n(y + h)}L{n(x + k + h)} {n(y)}M{n(x + k)} {n(y)}L{n(x + k + h)} {n(y + h)}"
        k += h
    return out + [line(d, 1.3, "cream")]


scene("l70_04", "L12", "白屋頂白牆、下半截斜格子牆的長長城樓",
      bg("orange"),
      oval(8, 62, 24, 16, "green"), oval(94, 62, 24, 16, "green"),
      # 中間的長屋
      rect(30, 46, 44, 12, "cream"), *namako(30, 56, 44, 11), jroof(52, 54, 36, 48, 40, "sky"),
      *[rect(x, 50, 4, 4, "brown") for x in (40, 50, 60)],
      # 左邊高的菱櫓
      rect(13, 22, 16, 10, "cream"), jroof(21, 26, 11, 24, 11, "sky"), rect(10, 34, 22, 9, "cream"), jroof(21, 32, 30, 38, 18, "sky"),
      rect(7, 47, 28, 10, "cream"), jroof(21, 38, 41, 50, 24, "sky"), *namako(7, 56, 28, 11),
      rect(18.5, 25, 5, 4.6, "brown"), rect(13, 51, 4, 4, "brown"), rect(25, 51, 4, 4, "brown"),
      # 右邊的櫓
      rect(72, 30, 15, 9, "cream"), jroof(79.5, 25, 20, 32, 10, "sky"), rect(68, 45, 24, 12, "cream"), jroof(79.5, 34, 38, 48, 20, "sky"), *namako(68, 56, 24, 11),
      rect(77.4, 33, 4.4, 4, "brown"), rect(73, 51, 4, 4, "brown"), rect(83, 51, 4, 4, "brown"),
      line("M13 17Q21 14 29 17M72 26Q80 23 87 26M32 41H72", 1.6, "cream"),
      # 石牆和護城河
      shape("M4 67H95L99 88H0Z", "brown"),
      line("M8 74H22M30 73H42M52 75H66M76 73H90M16 81H30M40 82H54M64 81H80", 2.4, "orange"),
      rect(0, 87, 100, 13, "night"), line("M10 93H28M44 95H60M74 93H88", 2.4, "sky"))
about("l70_04", "金澤城", "金澤城", "金泽城", "金沢城", "五十間長屋", "菱櫓", "石川門", "Kanazawa Castle", "Ishikawa-mon", "Ishikawamon")

scene("l70_05", "L12", "巴士和汽車直接開在海浪邊的沙灘上",
      bg("sky"),
      oval(84, 14, 8, 8, "yellow"),
      rect(0, 32, 100, 26, "night"), line("M8 39H26M40 37H54M66 41H84", 2.4, "sky"),
      shape("M0 50Q14 44 28 50Q42 56 56 50Q72 44 100 50V100H0Z", "cream"),
      shape("M0 57Q16 50 32 57Q48 63 64 56Q82 50 100 57V100H0Z", "yellow"),
      line("M-4 82H104M-4 92H104", 3, "orange"),
      # 巴士
      shape("M6 36Q6 32 10 32H58Q63 32 64 38L66 56V74H6Z", "brick"), rect(6, 60, 60, 5, "cream"),
      *[rect(x, 38, 11, 13, "sky") for x in (10, 23, 36)], shape("M50 38H60L62 53H50Z", "sky"),
      oval(20, 75, 7.5, 7.5, "roof"), oval(52, 75, 7.5, 7.5, "roof"), oval(20, 75, 2.8, 2.8, "cream"), oval(52, 75, 2.8, 2.8, "cream"),
      # 小車
      shape("M70 74L73 64H78L82 55H92L98 64H104V80H70Z", "green"), shape("M81 64L84 58H90L94 64Z", "sky"),
      oval(80, 81, 5.4, 5.4, "roof"), oval(98, 81, 5.4, 5.4, "roof"), oval(80, 81, 2, 2, "cream"), oval(98, 81, 2, 2, "cream"))
about("l70_05", "千里濱海濱公路（能登）", "千里濱", "千里浜", "千里滨", "Chirihama")

# ---------- 長野（含松本・輕井澤・上高地） ----------

scene("l71_01", "L12", "屋頂又大又高的木造佛堂，前面香爐冒著煙",
      bg("yellow"),
      # 上層的大山牆屋頂
      shape("M8 46Q34 38 47 7H53Q66 38 92 46L89 51H11Z", "brown"),
      shape("M33 41Q45 32 50 17Q55 32 67 41Z", "cream"), line("M50 20V41M40 37H60", 2, "brick"), oval(50, 30, 3, 3, "orange"),
      line("M47 7Q34 38 8 46M53 7Q66 38 92 46", 2.4, "orange"), rect(44, 4, 12, 5, "roof"),
      rect(18, 50, 64, 9, "cream"), *[rect(x, 50, 3, 9, "brick") for x in (18, 28, 38, 48.5, 59, 69, 79)],
      jroof(50, 100, 54, 69, 74, "brown"), line("M3 66H97", 2, "orange"),
      rect(10, 68, 80, 22, "brick"), rect(30, 68, 40, 22, "brown"), *[rect(x, 68, 4, 22, "cream") for x in (10, 20, 30, 66, 76, 86)],
      rect(34, 69, 32, 8, "purple"), line("M42 69V77M50 69V77M58 69V77", 1.8, "cream"),
      rect(0, 88, 100, 12, "cream"), rect(26, 86, 48, 4, "orange"),
      # 大香爐
      line("M50 78Q44 72 50 66T50 54", 3.4, "cream"),
      shape("M37 80H63Q63 93 56 94H44Q37 93 37 80Z", "roof"), rect(34, 78, 32, 4, "roof"), line("M44 93L42 98M56 93L58 98", 3.4, "roof"))
about("l71_01", "善光寺", "善光寺", "Zenkoji", "Zenko-ji", "Zenkō-ji")


def tier(cx, w, top, h, eave, boards=.5, rise=6, ink="brown"):
    """城的一層：上白下黑的牆，底下接一片屋簷。先畫牆，屋簷另外畫"""
    b = n5(h * boards)
    return [rect(n5(cx - w / 2), top, w, h, "cream"), rect(n5(cx - w / 2), n5(top + h - b), w, b, ink)]


scene("l71_02", "L12", "黑色的五層城樓、護城河和紅色的橋",
      bg("sky"),
      shape("M-4 60L12 34L24 46L40 26L60 48L78 28L92 44L104 34V70H-4Z", "purple"),
      shape("M12 34L18 40L14 45L10 42L5 48ZM40 26L48 35L43 40L38 36L32 38ZM78 28L85 36L80 41L76 37L71 37ZM104 34L97 40L104 44Z", "cream"),
      rect(0, 64, 100, 10, "green"),
      # 左邊的小天守
      *tier(20, 13, 38, 8, 0), jroof(20, 21, 30, 39, 8), *tier(20, 18, 49, 9, 0), jroof(20, 26, 45, 51, 16), *tier(20, 20, 60, 10, 0), jroof(20, 28, 56, 62, 18),
      # 大天守
      *tier(50, 18, 18, 9, 0), jroof(50, 29, 7, 20, 11), *tier(50, 25, 30, 7, 0), jroof(50, 36, 25, 32, 21),
      *tier(50, 31, 40, 8, 0), jroof(50, 42, 35, 42, 27), shape("M41 41L50 32L59 41Z", "cream"), shape("M39 41.4L50 30.6L61 41.4L58 42L50 34.4L42 42Z", "roof"),
      *tier(50, 36, 50, 8, 0), jroof(50, 47, 46, 53, 33), *tier(50, 40, 60, 11, 0), jroof(50, 50, 56, 62, 38),
      *[rect(x, 21, 3, 3.4, "brown") for x in (44, 48.5, 53)],
      # 右邊有紅欄杆的月見櫓
      rect(72, 58, 17, 13, "cream"), jroof(80, 27, 49, 59, 12), rect(70, 65, 21, 3, "brick"), line("M75 59V65M80.5 59V65M86 59V65", 1.8, "brown"),
      shape("M8 70H92L96 82H4Z", "roof"), line("M14 75H26M36 77H50M60 75H74M80 78H90", 2, "cream"),
      rect(0, 81, 100, 19, "night"), line("M44 87H58M52 94H72M80 88H94", 2.4, "sky"),
      # 紅橋
      line("M-4 86Q14 76 34 83", 5, "brick"), line("M-4 78Q14 68 34 76", 2.6, "brick"), line("M4 74V96M17 71.5V94M30 74V92", 3, "brick"))
about("l71_02", "松本城", "松本城", "Matsumoto Castle", "Matsumotojo", "Matsumoto-jo", "烏城松本")


def monkey(cx, cy, s):
    """泡在水裡的雪猴，閉著眼睛"""
    def p(x, y): return f"{n(cx + x * s)} {n(cy + y * s)}"
    return [shape(f"M{p(-19, 36)}Q{p(-21, 14)} {p(-9, 11)}H{n(cx + 9 * s)}Q{p(21, 14)} {p(19, 36)}Z", "orange"),
            oval(n5(cx - 14 * s), n5(cy), n5(4 * s), n5(5 * s), "orange"), oval(n5(cx + 14 * s), n5(cy), n5(4 * s), n5(5 * s), "orange"),
            oval(cx, cy, n5(15.5 * s), n5(16 * s), "orange"),
            shape(f"M{p(0, -7)}Q{p(11, -12)} {p(10.5, 0)}Q{p(9.5, 13)} {p(0, 13.5)}Q{p(-9.5, 13)} {p(-10.5, 0)}Q{p(-11, -12)} {p(0, -7)}Z", "pink"), line(f"M{p(-3.4, 8.6)}Q{p(0, 10)} {p(3.4, 8.6)}", n5(1.7 * s), "brick"),
            line(f"M{p(-7, -1)}Q{p(-4.6, 1.4)} {p(-2.2, -1)}M{p(2.2, -1)}Q{p(4.6, 1.4)} {p(7, -1)}", n5(2 * s), "brown"),
            oval(n5(cx - 1.7 * s), n5(cy + 5 * s), n5(.9 * s), n5(1.1 * s), "brown"), oval(n5(cx + 1.7 * s), n5(cy + 5 * s), n5(.9 * s), n5(1.1 * s), "brown"),
            shape(f"M{p(-12, -9)}Q{p(-9, -19)} {p(0, -19)}Q{p(9, -19)} {p(12, -9)}Q{p(6, -13)} {p(0, -11)}Q{p(-6, -13)} {p(-12, -9)}Z", "cream")]


scene("l71_03", "L12", "雪地裡泡溫泉的猴子",
      bg("night"),
      *[oval(x, y, 1.7, 1.7, "cream") for x, y in ((8, 12), (24, 6), (52, 8), (72, 14), (92, 8), (10, 30), (88, 26), (62, 24))],
      shape("M0 46Q14 36 28 44Q46 34 64 42Q82 34 100 44V70H0Z", "cream"),
      *[oval(x, y, rx, ry, "roof") for x, y, rx, ry in ((6, 60, 12, 9), (94, 60, 13, 10), (52, 52, 10, 7))],
      *[oval(x, y, rx, 3.6, "cream") for x, y, rx in ((6, 53, 9), (94, 53, 10))],
      line("M14 42Q9 35 14 28T14 16M88 46Q83 39 88 32T88 20", 3.4, "sky"),
      *monkey(36, 44, 1.15), *monkey(74, 54, .78),
      shape("M0 68Q24 63 50 68Q78 63 100 68V100H0Z", "sky"),
      line("M16 74Q36 80 58 74M60 73Q74 78 90 73M10 86H30M46 90H66M76 84H90", 2.6, "cream"),
      oval(6, 98, 16, 8, "roof"), oval(94, 98, 16, 8, "roof"), oval(6, 93, 12, 4, "cream"), oval(94, 93, 12, 4, "cream"))
about("l71_03", "地獄谷野猿公苑", "地獄谷野猿公苑", "地獄谷野猴公園", "地獄谷猴子", "地狱谷野猿公苑", "野猿公苑", "雪猴公園", "Jigokudani Monkey Park", "Jigokudani Yaen-koen", "Snow Monkey Park")

def threads():
    """一絲一絲的水：有的從崖頂、有的從半腰的石縫流出來，長短不一"""
    out = []
    for i in range(30):
        x = 2.5 + i * 3.3 + (0, .9, -.7, .5, -1, .8)[i % 6]
        c = (x - 50) / 50
        top = 34 + 7 * c * c + (0, 7, 2, 14, 1, 5, 19, 3, 10)[i % 9]
        out.append(line(f"M{n(x)} {n(top)}L{n(x + c * 1.4)} {n(69 + 7 * c * c)}", (2.8, 1.2, 2, 3.4, 1.4)[i % 5], "sky" if i % 7 == 3 else "cream"))
    return out


scene("l71_04", "L12", "一整排細白水絲從岩壁流下來的寬瀑布",
      bg("leaf"),
      line("M20 34V8M44 34V6M68 34V8M90 34V10", 3.4, "brown"),
      *[oval(x, y, rx, ry, c) for x, y, rx, ry, c in ((6, 10, 18, 13, "green"), (32, 6, 16, 11, "orange"), (56, 10, 17, 12, "green"), (80, 5, 16, 11, "yellow"), (99, 12, 13, 13, "green"))],
      shape("M0 37Q24 28 50 28Q76 28 100 37V82H0Z", "roof"),
      shape("M0 52Q24 43 50 44Q76 43 100 52V57Q76 48 50 49Q24 48 0 57Z", "brown"), shape("M0 64Q24 56 50 57Q76 56 100 64V68Q76 60 50 61Q24 60 0 68Z", "brown"),
      *threads(),
      shape("M0 40Q8 34 14 38Q22 28 32 34Q42 27 50 32Q60 27 68 34Q78 28 86 38Q92 34 100 40V28Q76 18 50 19Q24 18 0 28Z", "green"),
      *[oval(x, y, rx, ry, "green") for x, y, rx, ry in ((24, 50, 5, 3), (63, 47, 6, 3), (84, 55, 5, 3), (43, 60, 5, 2.6))],
      shape("M0 77Q24 68 50 69Q76 68 100 77V100H0Z", "night"),
      *[oval(x, n5(70.4 + 7 * ((x - 50) / 50) ** 2), 6.4, 3.2, "cream") for x in range(3, 100, 10)],
      line("M18 86H38M54 81H72M34 94H56M70 91H86", 2.6, "sky"),
      oval(5, 96, 14, 9, "green"), oval(96, 97, 14, 9, "green"))
about("l71_04", "白絲瀑布（輕井澤）", "白絲瀑布", "白丝瀑布", "輕井澤白絲", "軽井沢 白糸の滝", "白糸の滝", "Shiraito Falls", "Shiraito Waterfall", "Shiraito no Taki")

scene("l71_05", "L12", "高大杉木夾著的參道和茅草頂的紅門",
      bg("leaf"),
      rect(0, 56, 100, 44, "green"),
      *[rect(x, 0, w, 62, "green") for x, w in ((30, 4), (37, 3), (60, 3), (66, 4))],
      # 紅門
      rect(36, 48, 28, 20, "brick"), rect(45, 51, 10, 17, "brown"), line("M37 54H45M55 54H63", 1.8, "yellow"),
      shape("M29 48Q38 44 42 33H58Q62 44 71 48L69 52H31Z", "yellow"), shape("M40 38Q41 31 50 30.6Q59 31 60 38Q55 35 50 37Q45 35 40 38Z", "green"),
      line("M31 50.6H69", 2, "brown"),
      shape("M44 67H56L78 100H22Z", "cream"), line("M40 78H60M34 89H66", 2.4, "yellow"),
      # 杉木
      *[p for s in (-1, 1) for x, w, b in ((22, 8, 74), (33, 11, 84), (47, 17, 101)) for p in (
          shape(f"M{n(50 + s * x - w / 2)} -2H{n(50 + s * x + w / 2)}L{n(50 + s * x + w / 2 + w * .1)} {b - 8}L{n(50 + s * x + w * .85)} {b}H{n(50 + s * x - w * .85)}L{n(50 + s * x - w / 2 - w * .1)} {b - 8}Z", "brown"),
          line(f"M{n(50 + s * x - w * .15)} 6V{b - 14}M{n(50 + s * x + w * .2)} 0V{b - 26}", n5(max(1.4, w * .12)), "brick"))],
      oval(6, 4, 20, 9, "green"), oval(28, 1, 14, 8, "green"), oval(72, 1, 14, 8, "green"), oval(94, 4, 20, 9, "green"))
about("l71_05", "戶隱神社杉木參道", "戶隱神社", "戶隱神社奧社", "户隐神社", "戸隠神社", "戶隱", "随神門", "Togakushi")

# ---------- 鹿兒島（含指宿・屋久島） ----------

scene("l72_01", "L12", "海灣對面冒著煙的火山和一艘渡輪",
      bg("sky"),
      *[oval(x, y, rx, ry, "cream") for x, y, rx, ry in ((55, 24, 7, 7), (63, 16, 10, 9), (76, 12, 13, 10), (92, 13, 14, 9))],
      shape("M-6 66Q18 58 32 36L38 29L44 33L49 31L53 34L57 30L63 35Q78 58 106 66V70H-6Z", "roof"),
      line("M38 33L32 48M46 36L45 52M56 34L60 50M65 42L74 56", 2.6, "brown"), line("M41 32L40 42M52 36L53 46", 1.8, "cream"),
      shape("M-6 68Q16 60 28 54Q38 60 50 56Q62 61 74 55Q86 62 106 67V74H-6Z", "green"),
      rect(0, 70, 100, 30, "night"),
      line("M4 77H18M80 76H94M8 95H24M72 95H90M40 97H54", 2.6, "sky"),
      # 渡輪
      rect(30, 72, 40, 9, "cream"), rect(38, 65, 24, 8, "cream"), rect(52, 57, 7, 9, "brick"), rect(42, 67, 5, 4, "night"), rect(50, 67, 5, 4, "night"),
      *[rect(x, 75, 5, 3.4, "night") for x in (34, 42, 50, 58)],
      shape("M20 80H80L74 91H27Z", "yellow"), line("M22 83H78", 2.4, "green"))
about("l72_01", "櫻島", "櫻島", "樱岛", "桜島", "櫻島火山", "櫻島渡輪", "Sakurajima", "Sakura-jima")

scene("l72_02", "L12", "錫瓦屋頂的紅色庭園大門，後面是冒煙的火山",
      bg("yellow"),
      oval(78, 17, 5, 5, "cream"), oval(83, 12, 7, 6, "cream"), oval(92, 9, 9, 7, "cream"),
      shape("M34 60Q60 48 70 26L76 21L82 24L87 22Q94 40 110 48V72H34Z", "purple"),
      rect(0, 60, 100, 40, "leaf"),
      *pine(11, 74, 1.35),
      rect(66, 62, 34, 22, "cream"), rect(64, 58, 38, 5, "roof"), rect(0, 66, 26, 18, "cream"), rect(-2, 62, 28, 5, "roof"),
      # 紅門：門開著，看得到裡面的庭園小路
      rect(22, 48, 50, 6, "brick"),
      rect(33, 53, 28, 35, "leaf"), oval(37, 70, 8, 9, "green"), oval(58, 70, 8, 9, "green"), shape("M36 88Q42 78 45 71H50Q53 78 58 88Z", "cream"),
      rect(25, 50, 8, 38, "brick"), rect(61, 50, 8, 38, "brick"), rect(33, 53, 28, 4, "brown"),
      jroof(47, 72, 30, 49, 40, "roof"), line("M27 31H67", 4, "sky"),
      line("M33 35L27 44M40 35L37 45M47 35V45M54 35L57 45M61 35L67 44", 1.8, "sky"), line("M13 46H81", 2.2, "sky"),
      shape("M20 88H74L82 100H12Z", "cream"), line("M17 94H77", 2.2, "roof"))
about("l72_02", "仙巖園", "仙巖園", "仙岩園", "仙岩园", "仙巌園", "磯庭園", "Sengan-en", "Senganen", "Iso Garden")


scene("l72_03", "L12", "海邊的人躺著，身體整個埋在黑沙裡，只露出頭",
      bg("sky"),
      oval(86, 13, 7, 7, "yellow"),
      rect(0, 24, 100, 16, "night"), line("M50 29H62M74 31H88", 2.4, "sky"),
      shape("M0 36Q16 32 32 36T64 36T100 36V44H0Z", "cream"),
      shape("M0 40Q26 36 50 40Q76 43 100 39V100H0Z", "roof"),
      # 沙上冒的熱氣
      line("M54 60Q50 56 54 52T54 45M71 64Q67 60 71 56T71 48M87 63Q83 59 87 55T87 47", 3.6, "cream"),
      # 小傘
      line("M12 84V16", 3, "orange"), shape("M-14 36Q-12 12 12 10Q40 12 44 36Z", "brick"), shape("M3 36Q3 16 12 10Q23 16 24 36Z", "cream"),
      # 蓋在身上的沙：肩膀、肚子、膝蓋、腳尖
      shape("M34 92Q33 68 46 64Q58 60 66 68Q72 72 77 68Q82 64 86 70Q88 74 91 70Q96 66 98 74V92Z", "brown"),
      # 臉朝上躺著的側面：頭髮、耳朵、鼻子，不畫眼睛嘴巴
      shape("M8 82H36V90H8Q4 86 8 82Z", "cream"),
      shape("M36 86L37 74Q35 71 33 71.6Q32 69 30 69.4L27 65L24.6 69.4Q18 69 14 72Q12 78 15 85Q24 90 36 86Z", "pink"),
      shape("M20 69.4Q8 68 7 78Q8 87 17 87.4Q22 87 21 82Q17 78 20 69.4Z", "brown"), oval(21.5, 80, 3, 3.6, "pink"), line("M22.6 78.4Q20.4 78.6 21.4 81.4", 1.2, "brick"),
      line("M46 74H52M58 78H64M48 84H56M70 82H76M84 80H90M62 88H70", 2.2, "roof"),
      line("M10 96H30M52 97H72", 2.2, "brown"))
about("l72_03", "指宿砂浴", "指宿砂浴", "指宿砂蒸", "砂蒸溫泉", "砂浴溫泉", "指宿沙浴", "砂むし", "砂楽", "砂樂", "Ibusuki Sand Bath", "Ibusuki Onsen", "Sunamushi")

scene("l72_04", "L12", "樹幹又粗又皺的巨大老杉樹",
      bg("leaf"),
      oval(50, -2, 64, 12, "green"), oval(4, 78, 20, 14, "green"), oval(97, 78, 20, 14, "green"),
      line("M30 30L12 16M70 28L90 12M66 20L78 4M34 20L24 2", 6, "brown"),
      *[oval(x, y, rx, ry, "green") for x, y, rx, ry in ((10, 13, 13, 8), (90, 10, 13, 8), (24, 3, 12, 7), (78, 2, 12, 7))],
      shape("M34 -2H66Q70 16 72 32Q80 52 78 70Q82 82 96 92H4Q18 82 22 70Q20 50 28 32Q30 16 34 -2Z", "brown"),
      line("M40 2Q34 26 38 44T32 84M50 0Q54 20 48 40T50 88M60 2Q66 24 62 44T70 84", 3.4, "brick"),
      line("M45 14Q42 28 44 40M56 30Q60 44 56 60M41 54Q36 66 40 80M61 60Q66 72 62 82M30 42Q26 54 28 66M72 46Q76 58 72 68", 2.4, "orange"),
      oval(42, 48, 6, 7.4, "brick"), oval(42, 48, 3, 4, "brown"), oval(61, 33, 5, 6, "brick"), oval(61, 33, 2.4, 3, "brown"), oval(58, 70, 5, 5.6, "brick"), oval(58, 70, 2.4, 2.8, "brown"),
      shape("M0 90Q14 78 26 86Q38 78 52 87Q66 78 78 86Q90 78 100 88V100H0Z", "green"),
      oval(18, 90, 8, 4, "leaf"), oval(84, 90, 8, 4, "leaf"), oval(52, 94, 9, 4, "leaf"))
about("l72_04", "繩文杉（屋久島）", "繩文杉", "绳文杉", "縄文杉", "Jomon Sugi", "Jōmon Sugi", "Jomonsugi")

# ---------- 青森（含弘前・十和田） ----------


def bloom(*spots):
    """一團一團的櫻花"""
    return [oval(x, y, rx, ry, "pink") for x, y, rx, ry in spots] + \
           [oval(n5(x + dx * rx), n5(y + dy * ry), 1.6, 1.6, "cream") for x, y, rx, ry in spots for dx, dy in ((-.45, -.2), (.3, -.45), (.1, .4))]


scene("l73_01", "L12", "櫻花圍著的白色小城樓、紅橋和滿是花瓣的護城河",
      bg("sky"),
      *[p for w, t, h in ((22, 24, 11), (30, 39, 11), (38, 54, 12)) for p in (rect(56 - w / 2, t, w, h, "cream"), rect(56 - w / 2 + 4, t + 4, 3.6, 4, "brown"), rect(56 + w / 2 - 7.6, t + 4, 3.6, 4, "brown"))],
      jroof(56, 35, 10, 25, 14, "green"), jroof(56, 43, 33, 41, 24, "green"), jroof(56, 51, 48, 56, 32, "green"), rect(54, 28, 4, 4, "brown"), rect(54, 43, 4, 4, "brown"),
      line("M49 11H63", 3, "roof"),
      shape("M34 65H78L84 86H28Z", "roof"), line("M38 70H48M56 71H68M36 77H46M54 78H64M70 77H79", 2, "cream"),
      line("M4 78Q6 50 20 30M96 74Q96 48 86 26", 5, "brown"),
      *bloom((10, 28, 17, 13), (26, 14, 14, 10), (8, 50, 13, 11), (24, 42, 9, 8), (90, 18, 15, 12), (94, 40, 13, 12), (84, 52, 8, 7)),
      rect(0, 82, 100, 18, "night"),
      *[oval(x, y, rx, 1.7, "pink") for x, y, rx in ((12, 97, 8), (30, 95, 6), (46, 98, 7))],
      shape("M56 104Q56 90 66 85Q84 80 104 84V104Z", "green"), *[oval(x, y, rx, 1.7, "pink") for x, y, rx in ((74, 95, 6), (92, 98, 7), (88, 89, 5))],
      line("M-4 86Q28 72 66 88", 5.4, "brick"), line("M-4 77Q28 63 66 80", 2.8, "brick"), line("M6 74V92M20 70.5V88M34 71V88M48 74.5V92M62 79V94", 3, "brick"))
about("l73_01", "弘前城", "弘前城", "弘前公園", "弘前公园", "弘前櫻花", "Hirosaki Castle", "Hirosaki Park")

scene("l73_02", "L12", "夜裡發亮的巨大紙燈籠台車，上面是戴頭盔、舉著刀的武士",
      bg("night"),
      # 火焰
      shape("M8 66Q0 48 8 34Q11 42 18 42Q16 26 27 16Q29 26 37 28Q42 14 52 8Q54 18 62 23Q70 14 78 13Q77 25 85 36Q91 34 94 28Q100 50 92 66Z", "brick"),
      shape("M16 66Q13 50 24 43Q27 32 37 34Q44 22 52 20Q56 30 64 33Q71 29 76 26Q76 37 82 45Q88 54 84 66Z", "orange"),
      shape("M87 65Q86 47 68 45L62 65Z", "brown"), shape("M83.6 63Q82 50 69 48L65 63Z", "purple"), line("M80 59H67", 2, "yellow"),
      # 舉起來的刀和手臂
      line("M70 58Q84 58 82 42", 10, "brown"), line("M70 58Q84 58 82 42", 6.4, "purple"),
      line("M80 40L93 6", 6.4, "brown"), line("M80 40L93 6", 3.4, "cream"), line("M76 37L87 41", 4, "yellow"), oval(81.6, 43, 4.6, 4.4, "pink"),
      # 身體的鎧甲
      shape("M28 70Q28 50 50 48Q72 50 72 70Z", "brown"), shape("M31 70Q32 53 50 51Q68 53 69 70Z", "purple"), line("M35 60H65M33 66H67", 2, "yellow"),
      shape("M13 65Q14 47 32 45L38 65Z", "brown"), shape("M16.4 63Q18 50 31 48L35 63Z", "purple"), line("M20 54H32M18 59H33", 2, "yellow"),
      # 頭盔：臉留暗的，不畫五官
      shape("M30 50L35 32H65L70 50L60 53L50 50L40 53Z", "brown"), shape("M33.6 48L37 34H42L42 50L40 50.6ZM66.4 48L63 34H58L58 50L60 50.6Z", "brick"),
      shape("M32 37Q32 17 50 16Q68 17 68 37Q50 30 32 37Z", "brown"), shape("M35.4 32.6Q37 20 50 19Q63 20 64.6 32.6Q50 27 35.4 32.6Z", "sky"),
      line("M50 28Q34 26 30 6M50 28Q66 26 70 6", 6.6, "brown"), line("M50 28Q34 26 30 6M50 28Q66 26 70 6", 3.6, "yellow"), oval(50, 27, 4.6, 4.6, "brown"), oval(50, 27, 2.8, 2.8, "yellow"),
      # 腳邊的浪
      shape("M4 70Q2 57 12 57Q21 58 18 65Q15 67 14 63Q11 64 13 70ZM96 70Q98 57 88 57Q79 58 82 65Q85 67 86 63Q89 64 87 70Z", "sky"),
      # 台座和燈籠
      rect(4, 68, 92, 10, "yellow"), line("M4 69H96M4 77H96", 2.4, "brick"), *[shape(f"M{x} 76Q{x + 5.5} 67 {x + 11} 76Z", "green") for x in (9, 23, 37, 51, 65, 79)],
      rect(12, 78, 76, 9, "brown"), *[oval(x, 82.4, 4.2, 4.4, "orange") for x in (20, 32, 44, 56, 68, 80)],
      oval(28, 92, 6.4, 6.4, "roof"), oval(72, 92, 6.4, 6.4, "roof"), oval(28, 92, 2.4, 2.4, "cream"), oval(72, 92, 2.4, 2.4, "cream"),
      line("M0 98H100", 4, "roof"))
about("l73_02", "青森睡魔祭", "睡魔祭", "睡魔之家", "青森睡魔", "ねぶた", "ねぷた", "Nebuta", "Neputa", "Wa Rasse", "Wa-Rasse")

scene("l73_03", "L12", "綠樹下一階一階的白色急流和長青苔的石頭",
      bg("leaf"),
      oval(14, 8, 26, 16, "green"), oval(52, 2, 24, 12, "green"), oval(88, 9, 24, 17, "green"),
      line("M16 48V-2M36 44V-2M66 44V-2M86 48V-2", 5, "brown"), line("M36 22L46 10M66 24L56 12", 2.6, "brown"),
      shape("M0 42Q26 34 50 40Q76 34 100 42V60H0Z", "green"),
      shape("M36 40H64Q62 50 74 56Q92 64 100 70V100H0V72Q12 62 26 56Q38 50 36 40Z", "sky"),
      # 急流
      shape("M32 50Q50 46 69 51L74 58Q50 52 25 58Z", "cream"), shape("M14 63Q34 56 52 62Q72 57 88 64L96 73Q74 65 52 71Q28 65 4 73Z", "cream"),
      shape("M0 82Q24 73 48 81Q74 74 100 83V92Q74 84 48 91Q24 84 0 91Z", "cream"),
      line("M42 50V54M52 49V53M61 51V54M26 64V68M40 63V67M62 64V68M78 65V69M14 82V86M34 81V86M60 82V87M80 81V86", 2, "sky"),
      # 青苔石
      *[p for x, y, rx, ry in ((12, 62, 14, 9), (90, 60, 14, 9), (50, 63, 9, 6), (28, 80, 12, 8), (76, 80, 13, 9), (6, 98, 14, 9), (52, 98, 13, 8), (96, 98, 12, 9))
        for p in (oval(x, y, rx, ry, "roof"), oval(x, n5(y - ry * .42), n5(rx * .86), n5(ry * .58), "green"))])
about("l73_03", "奧入瀨溪流", "奧入瀨", "奧入瀨溪流", "奥入濑", "奥入瀬", "奥入瀬渓流", "Oirase")

scene("l73_04", "L12", "六根巨大木柱搭起來的三層高台和茅草屋",
      bg("orange"),
      oval(82, 22, 9, 9, "yellow"),
      oval(20, 78, 40, 14, "green"), oval(86, 78, 34, 12, "green"), rect(0, 78, 100, 22, "leaf"),
      # 後排的柱子
      line("M27 14V78M46 14V78M65 14V78", 4.6, "brick"),
      *[p for y in (22, 40, 58) for p in (shape(f"M14 {y + 6}L24 {y - 2}H70L60 {y + 6}Z", "yellow"), line(f"M13 {y + 7}H61M61 {y + 7}L71 {y - 1}", 3.4, "brown"))],
      line("M17 8V88M37 8V88M57 8V88", 6.6, "brown"), line("M15.6 12V84M35.6 12V84M55.6 12V84", 1.6, "brick"),
      # 茅草屋
      shape("M58 92Q66 74 76 62H84Q94 74 102 92Z", "yellow"), shape("M73 66L78 58H82L87 66Z", "brown"), shape("M74 92V82L80 76L86 82V92Z", "brown"),
      line("M68 82L64 90M72 74L68 80M92 82L96 90", 2, "orange"),
      line("M10 92H26M34 94H48", 2.6, "green"))
about("l73_04", "三內丸山遺跡", "三內丸山", "三内丸山", "Sannai Maruyama", "Sannai-Maruyama")

# ---------- 日光・草津（含群馬、栃木） ----------

scene("l74_01", "L12", "白柱子、金色雕刻和彎彎屋簷的兩層樓門",
      bg("leaf"),
      *[shape(f"M{x - 13} 100L{x} {t}L{x + 13} 100Z", "green") for x, t in ((4, 4), (20, 18), (80, 18), (96, 4))],
      # 上面那片大屋頂：兩邊翹起來，中間一道彎弧
      shape("M2 34Q24 30 32 10H68Q76 30 98 34L95 40H5Z", "roof"), rect(30, 7, 40, 5, "yellow"),
      line("M5 38.6H95", 2.6, "yellow"), line("M36 14L30 30M44 14L41 24M56 14L59 24M64 14L70 30", 1.6, "yellow"),
      shape("M28 40Q38 38 42 30Q46 23 50 23Q54 23 58 30Q62 38 72 40Z", "yellow"), shape("M37 40Q44 38 46 33Q50 28 54 33Q56 38 63 40Z", "brick"), oval(50, 35, 2.6, 2.6, "yellow"),
      # 上層
      rect(16, 40, 68, 5, "yellow"), *[rect(x, 40, 3, 5, "brick") for x in range(18, 82, 8)],
      rect(20, 45, 60, 10, "brown"), *[rect(x, 45, 4, 10, "cream") for x in (20, 34.5, 47.9, 61.5, 76)],
      rect(10, 55, 80, 4, "brick"), *[rect(x, 51.4, 2, 5, "yellow") for x in range(12, 90, 8)], rect(10, 51, 80, 1.8, "yellow"),
      rect(13, 59, 74, 7, "yellow"), *[oval(x, 62.5, 2.4, 2.4, "cream") for x in range(18, 86, 8)], rect(13, 65, 74, 2.4, "green"),
      # 下層：白柱子
      rect(16, 67, 68, 23, "brown"), rect(38, 67, 24, 23, "night"), shape("M36 67H64V73Q57 70 50 73Q43 70 36 73Z", "yellow"),
      *[p for x in (15, 34, 60, 79) for p in (rect(x, 67, 6, 23, "cream"), rect(x - 1, 66, 8, 3, "yellow"), rect(x - 1, 87, 8, 3, "yellow"))],
      shape("M8 90H92L98 100H2Z", "cream"), line("M5 95H95", 2, "roof"))
about("l74_01", "日光東照宮陽明門", "日光東照宮", "日光东照宫", "陽明門", "阳明门", "東照宮陽明門", "Nikko Toshogu", "Nikkō Tōshō-gū", "Toshogu Shrine Nikko", "Nikko Tosho-gu", "Yomeimon")

scene("l74_02", "L12", "從湖邊斷崖直直落下的一道長瀑布",
      bg("sky"),
      shape("M10 26Q30 22 42 6Q48 2 54 6Q66 22 90 26Z", "purple"),
      rect(0, 22, 100, 12, "night"), line("M10 27H24M70 26H86", 2, "sky"),
      shape("M0 30Q24 27 43 32L45 40H55L57 32Q76 27 100 30V100H0Z", "brown"),
      line("M8 40V72M18 38V66M28 40V74M37 44V62M63 44V62M72 40V74M82 38V66M92 40V72", 3, "brick"),
      shape("M0 34Q22 27 43 33L42 37Q22 34 0 42ZM100 34Q78 27 57 33L58 37Q78 34 100 42Z", "green"),
      shape("M44 31H56L57.6 84H42.4Z", "cream"), line("M48 36V56M52 44V74M48 66V80", 1.8, "sky"),
      # 半腰一排小瀑布
      line("M12 68V80M20 66V80M28 68V81M34 70V80M66 70V80M72 68V81M80 66V80M88 68V80", 2, "cream"),
      shape("M0 88Q16 76 34 84Q50 76 66 84Q84 76 100 88V100H0Z", "roof"),
      oval(50, 88, 24, 8, "sky"), oval(42, 85, 7, 5, "cream"), oval(50, 84, 8, 6, "cream"), oval(58, 85, 7, 5, "cream"),
      *[oval(x, y, rx, ry, c) for x, y, rx, ry, c in ((6, 92, 15, 11, "orange"), (22, 98, 12, 8, "yellow"), (94, 92, 15, 11, "orange"), (78, 98, 12, 8, "brick"), (6, 36, 10, 6, "orange"), (94, 36, 10, 6, "yellow"))],
      line("M42 95H58", 2.4, "cream"))
about("l74_02", "華嚴瀑布（中禪寺湖）", "華嚴瀑布", "华严瀑布", "華厳の滝", "華厳ノ滝", "華嚴之瀧", "中禪寺湖", "中禅寺湖", "Kegon Falls", "Kegon Waterfall", "Kegon no Taki", "Lake Chuzenji")

scene("l74_03", "L12", "夜裡木頭水槽引著溫泉流進池子，冒著白煙",
      bg("night"),
      # 後面的旅館
      rect(0, 18, 30, 24, "brown"), roof(-6, 20, 40, 9, 7), rect(68, 14, 32, 28, "brown"), roof(64, 16, 42, 9, 7),
      *[rect(x, y, 5, 6, "yellow") for x, y in ((4, 24), (13, 24), (22, 24), (74, 21), (83, 21), (92, 21), (74, 31), (83, 31), (92, 31), (4, 33), (13, 33), (22, 33))],
      # 熱氣從池子後面冒上來
      line("M38 46Q30 38 38 29T38 12M52 44Q44 35 52 25T52 5M65 46Q57 38 65 30T65 16", 5.4, "cream"),
      # 綠色的溫泉池，外面一圈石頭
      shape("M20 40H80L104 74H-4Z", "roof"), shape("M25 44H75L93 72H7Z", "leaf"),
      # 五條木槽，槽裡有水，隔開來露出池水
      *[p for i in range(-2, 3) for p in (
          shape(f"M{n(50 + i * 10 - 2.6)} 43H{n(50 + i * 10 + 2.6)}L{n(50 + i * 17.4 + 5.2)} 73H{n(50 + i * 17.4 - 5.2)}Z", "brown"),
          shape(f"M{n(50 + i * 10 - 1.2)} 44H{n(50 + i * 10 + 1.2)}L{n(50 + i * 17.4 + 2.6)} 73H{n(50 + i * 17.4 - 2.6)}Z", "sky"))],
      *[oval(x, y, rx, n5(rx * .7), "brown") for x, y, rx in ((21, 43, 3), (17, 49, 3.6), (12, 55, 4.2), (7, 62, 5), (79, 43, 3), (83, 49, 3.6), (88, 55, 4.2), (93, 62, 5))],
      # 湯滝：整片水掉進下面的池子
      rect(0, 72, 100, 28, "roof"), rect(8, 72, 84, 4, "orange"),
      rect(11, 75, 78, 15, "cream"), line("M17 78V86M25 77V83M33 79V88M42 77V84M50 79V88M58 77V83M67 79V87M75 77V84M83 78V87", 2, "sky"),
      shape("M4 90Q50 84 96 90L102 104H-2Z", "leaf"), *[oval(x, 90, 6.4, 3, "cream") for x in (16, 27, 38, 50, 62, 73, 84)],
      oval(4, 84, 9, 8, "brown"), oval(96, 84, 9, 8, "brown"), line("M30 97H44M56 97H70", 2.2, "cream"))
about("l74_03", "草津溫泉湯畑", "草津溫泉", "草津温泉", "湯畑", "汤畑", "草津湯畑", "Kusatsu Onsen", "Yubatake")

scene("l74_04", "L12", "橫跨白色急流的朱紅色拱橋和杉樹",
      bg("leaf"),
      *[shape(f"M{x - w} 58L{x} {t}L{x + w} 58Z", "green") for x, t, w in ((8, 4, 12), (26, 12, 11), (44, 6, 12), (62, 13, 11), (80, 5, 12), (97, 12, 11))],
      rect(0, 50, 100, 30, "green"),
      shape("M22 60H78Q74 78 104 92V104H-4V92Q26 78 22 60Z", "sky"),
      line("M38 66Q46 63 54 66T68 67M30 74Q44 70 52 75T72 74", 3.4, "cream"), line("M14 88Q26 80 38 85T62 84T88 90M30 96Q46 90 58 95T84 97", 4.4, "cream"),
      shape("M0 60H16Q20 72 10 84L0 88ZM100 60H84Q80 72 90 84L100 88Z", "roof"),
      # 石頭橋腳
      rect(20, 52, 5, 30, "cream"), rect(75, 52, 5, 30, "cream"), rect(17, 60, 11, 4, "cream"), rect(72, 60, 11, 4, "cream"),
      # 橋
      line("M-4 62Q50 38 104 62", 8, "brick"), line("M-4 65.6Q50 41.6 104 65.6", 2, "brown"),
      line("M-4 47Q50 23 104 47", 3.6, "brick"), line("M-4 54Q50 30 104 54", 2, "brick"),
      *[p for x in (4, 19.3, 34.7, 50, 65.3, 80.7, 96) for y in (n5(50 - 24 * (1 - ((x + 4) / 108 * 2 - 1) ** 2) / 2 + 8),) for p in (
          line(f"M{x} {n(y - 14)}V{n(y + 2)}", 3.6, "brick"), rect(n5(x - 2.4), n5(y - 19), 4.8, 4.4, "brown"), oval(x, n5(y - 20), 2.4, 2.6, "yellow"))])
about("l74_04", "神橋（日光）", "日光神橋", "日光神桥", "二荒山神社神橋", "Shinkyo Bridge", "Shinkyō", "Nikko Shinkyo")

# ---------- 四國西南（松山・高知・德島） ----------

scene("l75_01", "L12", "冒著熱氣的老溫泉木樓，頂上有紅玻璃小閣和白鷺",
      bg("purple"),
      # 兩邊的熱氣
      line("M8 46Q1 38 8 30T8 14M92 46Q85 38 92 30T92 14", 4.6, "cream"),
      # 屋頂上的振鷺閣和白鷺
      rect(39, 17, 22, 14, "brown"), rect(41.4, 19, 5, 10, "brick"), rect(47.6, 19, 5, 10, "brick"), rect(53.8, 19, 5, 10, "brick"), roof(34, 19, 32, 6, 9),
      shape("M42 10Q46 4 53 6Q54 0 59 .6L65 3L59.4 3.6Q60 10 52 12Q46 13 42 10Z", "cream"), line("M52 11V14", 1.6, "cream"),
      # 三樓：寬寬的一排紙窗
      roof(12, 40, 76, 11, 15), rect(20, 40, 60, 11, "brown"), *[rect(x, 42, 8, 7.4, "yellow") for x in (22.6, 32.2, 41.8, 51.4, 61, 70.6)],
      # 二樓：紙窗加欄杆
      roof(4, 59, 92, 8, 9), rect(9, 59, 82, 13, "brown"), *[rect(x, 61, 8, 9, "yellow") for x in (12, 21.6, 31.2, 41, 51, 60.8, 70.4, 80)],
      line("M8 68.6H92", 2, "brick"),
      # 一樓
      roof(-4, 79, 108, 7, 8), rect(4, 79, 92, 13, "brown"), *[rect(x, 81, 9, 9, "orange") for x in (8, 19, 72, 83)],
      # 正門的彎弧屋簷和溫泉暖簾
      shape("M26 78Q38 77 42 71Q46 66 50 66Q54 66 58 71Q62 77 74 78L72 82H28Z", "roof"), shape("M38 79Q45 77 47 73Q50 70 53 73Q55 77 62 79Z", "yellow"),
      rect(33, 82, 34, 11, "cream"), rect(35, 82, 30, 8, "night"), line("M42.4 82V90M50 82V90M57.6 82V90", 1.4, "cream"), rect(31, 81, 3.4, 12, "brown"), rect(65.6, 81, 3.4, 12, "brown"),
      rect(0, 92, 100, 8, "cream"), line("M4 97H24M40 97H60M76 97H96", 2, "orange"))
about("l75_01", "道後溫泉本館", "道後溫泉", "道后温泉", "道後温泉", "道後溫泉本館", "Dogo Onsen", "Dōgo Onsen")

scene("l75_02", "L12", "山頂上好幾座城樓連在一起，旁邊有上山的吊椅",
      bg("yellow"),
      shape("M-4 104V84Q18 66 26 52H86Q92 68 104 78V104Z", "green"),
      shape("M22 46H88L93 62H17Z", "roof"), line("M26 51H36M44 52H56M64 51H76M24 57H34M42 58H54M62 57H72M78 57H87", 2, "cream"),
      # 小天守和櫓
      *tier(31, 14, 28, 7, 0), jroof(31, 23, 20, 30, 9), *tier(31, 17, 38, 9, 0), jroof(31, 26, 34, 40, 15),
      rect(38, 38, 40, 9, "cream"), rect(38, 42, 40, 5, "brown"), rect(38, 35, 40, 4, "roof"),
      *tier(82, 12, 34, 13, 0), jroof(82, 22, 26, 36, 8),
      # 大天守，三層
      *tier(57, 16, 14, 8, 0), jroof(57, 28, 3, 16, 10), *tier(57, 23, 25, 7, 0), jroof(57, 34, 20, 27, 19), shape("M50 26L57 18.6L64 26Z", "cream"), shape("M48 26.4L57 17L66 26.4L63 27L57 20.8L51 27Z", "roof"),
      *tier(57, 30, 35, 12, 0), jroof(57, 41, 30, 37, 26),
      *[rect(x, 16, 3, 3, "brown") for x in (51, 55.5, 60)],
      # 吊椅：一人坐的椅子，吊桿、椅背、椅面
      oval(12, 72, 8, 5, "leaf"), oval(95, 92, 9, 6, "leaf"),
      line("M52 104V64", 5, "roof"), line("M45 66H59", 4, "roof"),
      line("M-4 78L104 50", 2.2, "brown"),
      *[p for x in (20, 80) for y in (n5(78 - (x + 4) / 108 * 28),) for p in (
          line(f"M{x} {y}V{n(y + 4)}H{x + 9}V{n(y + 18)}", 2.2, "brown"), oval(x, y, 2.6, 2.6, "brown"),
          rect(x - 7, n5(y + 7), 14, 9, "orange"), rect(x - 9, n5(y + 17), 19, 4.4, "cream"), line(f"M{x - 6} {n(y + 21)}V{n(y + 25)}M{x + 6} {n(y + 21)}V{n(y + 25)}", 2, "brown"))])
about("l75_02", "松山城", "松山城", "伊予松山城", "Matsuyama Castle", "Matsuyama-jo", "Matsuyamajo")


def spiral(cx, cy, r0, r1, turns, start=0, squash=.5):
    """扁扁的漩渦線，用短直線接"""
    k = round(turns * 26)
    pts = []
    for i in range(k + 1):
        t = i / k
        a = math.radians(start) + t * turns * 2 * math.pi
        r = r0 + (r1 - r0) * t
        pts.append(f"{n(cx + r * math.cos(a))} {n(cy + r * squash * math.sin(a))}")
    return "M" + "L".join(pts)


scene("l75_03", "L12", "大橋下面捲起白浪的巨大漩渦",
      bg("sky"),
      oval(6, 34, 24, 12, "green"), oval(96, 35, 20, 10, "green"),
      rect(0, 36, 100, 64, "night"),
      line("M-6 22Q6 24 24 5Q50 36 76 5Q94 24 106 22", 2.4, "cream"), line("M36 14.6V28M43 19V28M50 20.4V28M57 19V28M64 14.6V28M12 18V28M88 18V28", 1.4, "cream"),
      line("M24 4V44M76 4V44", 5, "cream"), rect(0, 26, 100, 5, "cream"),
      line(spiral(50, 69, 3, 45, 3, 90, .56) + "Q22 97 -8 82", 7, "sky"),
      line(spiral(50, 69, 3, 45, 3, 90, .56) + "Q22 97 -8 82", 3.6, "cream"),
      oval(50, 70, 5, 3, "brown"),
      *[oval(x, y, r, n5(r * .6), "cream") for x, y, r in ((7, 60, 4), (13, 54, 3))],
      # 觀潮船
      shape("M66 86H98L92 96H72Z", "brick"), rect(73, 78, 16, 9, "cream"), rect(76, 80, 4, 4, "night"), rect(82, 80, 4, 4, "night"))
about("l75_03", "鳴門漩渦（德島）", "鳴門漩渦", "鸣门漩涡", "鳴門海峽", "鳴門渦潮", "鳴門の渦潮", "鳴門の渦", "大鳴門橋", "渦之道", "渦の道", "Naruto Whirlpool", "Naruto Whirlpools", "Uzu no Michi", "Uzunomichi", "Onaruto Bridge")



def vine(d, w, *leaves):
    """一股粗藤：深色底、中間一條亮的，再長幾片葉子"""
    return [line(d, w, "brown"), line(d, n5(w * .3), "orange"), *[oval(x, y, 3.4, 2.2, "green") for x, y in leaves]]


scene("l75_04", "L12", "用藤蔓編的吊橋，木板間看得到下面的河",
      bg("leaf"),
      oval(4, 34, 28, 26, "green"), oval(96, 34, 28, 26, "green"), oval(50, 50, 40, 14, "green"),
      shape("M0 54Q30 46 50 48Q70 46 100 54V100H0Z", "sky"), line("M4 90H12M88 92H96", 2.6, "cream"),
      # 兩邊的大樹
      rect(20, -2, 10, 50, "brown"), rect(70, -2, 10, 50, "brown"),
      # 橋面：一根一根隔開的木頭，長短不一
      line("M43 44L18 102M57 44L82 102", 4, "brown"),
      *[line(f"M{n(50 - w)} {n(y + s)}L{n(50 + w)} {n(y - s)}", t, "yellow") for y, w, t, s in ((46, 7, 2, 0), (50.4, 9, 2.4, .4), (55.6, 10.4, 2.8, -.4), (62, 14, 3.4, .5), (69.6, 16.4, 4, -.6), (78.6, 21.4, 4.8, .7), (89, 25, 5.6, -.7), (100, 30, 6, 0))],
      # 側面的藤網：彎彎的，不是直桿子
      *[line(d, 2.8, "brown") for d in ("M35 42Q41 46 40 52M28 48Q38 54 36 62M20 55Q34 62 31 73M10 63Q28 72 25 86M0 71Q18 82 18 100", "M65 42Q59 46 60 52M72 48Q62 54 64 62M80 55Q66 62 69 73M90 63Q72 72 75 86M100 71Q82 82 82 100")],
      *[line(d, 2, "brown") for d in ("M34 49Q32 60 20 64Q12 72 2 84M38 56Q32 70 24 76Q16 82 8 96", "M66 49Q68 60 80 64Q88 72 98 84M62 56Q68 70 76 76Q84 82 92 96")],
      # 從樹上垂下來的藤
      *vine("M25 8Q30 26 41 36", 3.6, (30, 24)), *vine("M75 8Q70 26 59 36", 3.6, (70, 24)),
      *vine("M25 8Q26 36 10 60", 3.6, (22, 38)), *vine("M75 8Q74 36 90 60", 3.6, (78, 38)),
      # 扶手：最粗的一股藤
      *vine("M41 36Q30 50 -6 72", 8, (33, 42), (17, 56), (3, 64)), *vine("M59 36Q70 50 106 72", 8, (67, 42), (83, 56), (97, 64)),
      *[oval(x, y, 16, 9, "green") for x, y in ((6, 4), (28, 2), (50, -1), (72, 2), (94, 4))])
about("l75_04", "祖谷蔓橋（德島）", "祖谷蔓橋", "祖谷藤蔓橋", "祖谷葛橋", "祖谷蔓桥", "祖谷のかずら橋", "祖谷かずら橋", "かずら橋", "祖谷溪", "祖谷", "Iya Kazurabashi", "Kazurabashi", "Iya Valley", "Vine Bridge Iya")

scene("l75_05", "L12", "貼著清澈河面、沒有欄杆的長橋和一艘紅色獨木舟",
      bg("sky"),
      shape("M-4 40Q12 8 34 20Q46 2 66 16Q86 4 104 34V50H-4Z", "green"), shape("M-4 46Q20 30 44 39Q70 28 104 42V50H-4Z", "leaf"),
      rect(0, 45, 100, 55, "night"),
      line("M0 47H100", 5, "yellow"), oval(12, 48, 14, 2.4, "cream"), oval(66, 48.6, 12, 2, "cream"),
      # 橋腳，越遠越小
      *[p for x, w, y, h in ((9, 10, 74, 16), (36, 8, 68, 13), (58, 6.4, 62, 10), (76, 5, 57, 8), (91, 4, 53, 6)) for p in (
          oval(x, y + h, n5(w * .95), n5(w * .3), "cream"), rect(n5(x - w / 2), y, w, h, "roof"))],
      # 橋面：上面走車、旁邊看得到厚度，沒有欄杆
      shape("M-4 60L104 45V48.6L-4 78Z", "cream"), shape("M-4 78L104 48.6V51.6L-4 86Z", "orange"), line("M0 69L98 47.4", 1.4, "roof"),
      line("M20 95H34M4 97H12M88 63H97M80 71H92M30 90H38", 2.4, "cream"),
      # 獨木舟，槳擱在船上
      line("M60 84.4L88 73", 2.8, "yellow"), oval(90, 72, 5, 2.6, "brown"),
      shape("M42 80Q50 88 68 87Q86 86 93 77Q93 92 80 94H56Q44 94 42 80Z", "brick"), line("M52 88.4Q68 91 84 86.6", 2, "orange"))
about("l75_05", "四萬十川沈下橋（高知）", "四萬十川", "四万十川", "沈下橋", "沉下橋", "佐田沈下橋", "Shimanto River", "Shimanto", "Chinkabashi", "Sada Chinkabashi")

# ---------- 山陰・京都北部（鳥取・島根・天橋立・伊根） ----------


def twist():
    """大注連繩：左邊粗、往右越來越細，中間往下垂，兩股斜斜地絞"""
    def half(x): return 11.5 * math.sin(math.radians(min(1, (x + 1) / 16) * 90)) if x < 40 else 11.5 - 8.5 * ((x - 40) / 58) ** 1.5
    def mid(x): return 36 + 7 * math.sin(math.radians((x - 2) / 96 * 180))
    xs = list(range(2, 99, 2))
    out = [shape("M" + "L".join([f"{n(x)} {n(mid(x) - half(x))}" for x in xs] + [f"{n(x)} {n(mid(x) + half(x))}" for x in reversed(xs)]) + "Z", "yellow")]
    for x in (15, 24, 33, 43, 53, 62, 71, 79, 86, 92):
        h, m, k = half(x), mid(x), half(x) * .62
        out.append(line(f"M{n(x - k)} {n(mid(x - k) + half(x - k) - 1.6)}Q{n(x - k * .8)} {n(m + h * .1)} {n(x)} {n(m)}Q{n(x + k * .8)} {n(m - h * .1)} {n(x + k)} {n(mid(x + k) - half(x + k) + 1.6)}", 2.2, "brick"))
    return out


scene("l76_02", "L12", "屋簷下一條超大的稻草繩和三個草束",
      bg("sky"),
      # 屋頂
      shape("M-4 13Q24 9 36 -2H64Q76 9 104 13V21H-4Z", "roof"), rect(0, 19, 100, 3.4, "orange"),
      rect(4, 22, 92, 68, "brown"), rect(0, 22, 6, 68, "cream"), rect(94, 22, 6, 68, "cream"),
      # 往下垂的草束
      *[p for x in (24, 50, 76) for p in (line(f"M{x} 44V58", 5, "yellow"), shape(f"M{x - 4} 58H{x + 4}Q{x + 6} 70 {x + 10} 81Q{x} 86 {x - 10} 81Q{x - 6} 70 {x - 4} 58Z", "yellow"),
                                        line(f"M{x - 2} 65L{x - 5} 80M{x} 65V81M{x + 2} 65L{x + 5} 80", 1.8, "orange"), line(f"M{x - 4} 60H{x + 4}", 3, "brick"))],
      line("M26 20V34M74 20V36", 2.6, "yellow"), *twist(),
      rect(0, 88, 100, 12, "cream"), line("M0 94H100", 2, "roof"))
about("l76_02", "出雲大社大注連繩", "出雲大社", "出云大社", "出雲大社神樂殿", "出雲大社大注連繩", "大しめ縄", "大注連縄", "Izumo Taisha", "Izumo-taisha", "Izumo Oyashiro", "Izumo Grand Shrine")

scene("l76_03", "L12", "從山上看，長滿松樹的細長沙洲橫過藍色海灣",
      bg("sky"),
      shape("M-4 30Q14 12 32 22Q48 8 66 20Q84 10 104 26V36H-4Z", "purple"),
      rect(0, 30, 100, 70, "night"),
      shape("M46 34Q60 24 104 30V40Q74 42 46 34Z", "green"),
      # 沙洲：彎彎的沙灘，上面一叢一叢的松樹
      line("M82 35Q58 41 55 57Q50 76 18 94", 15, "cream"), line("M82 35Q58 41 55 57Q50 76 18 94", 9, "green"),
      *[oval(x, y, rx, ry, "green") for x, y, rx, ry in ((80, 33, 5, 2.8), (74, 38, 3.4, 2.6), (69, 36.4, 4, 2.6), (63, 42.6, 3, 3), (59, 44, 4, 3.4), (60, 50, 4, 3), (52.6, 53, 3.6, 4), (58.4, 58, 4.4, 3.6),
                                                       (51, 61, 4, 3.4), (55, 67, 5, 3.6), (45, 71, 5, 4), (48, 77, 5.4, 3.8), (37, 77, 5, 4), (39, 84, 6, 4), (28, 83, 6, 4.4), (28, 91, 6, 4))],
      *[oval(x, y, rx, ry, "leaf") for x, y, rx, ry in ((66, 38.6, 2.4, 1.1), (57, 48, 2.2, 1.3), (54, 58, 2.6, 1.4), (50, 67.4, 2.8, 1.5), (42, 76, 3, 1.6), (32, 83.4, 3.2, 1.7))],
      line("M10 44H26M34 40H46M78 54H94M70 72H88M8 60H28M64 86H80M34 54H44", 2.4, "sky"),
      # 小船
      shape("M80 62H92L89.6 66H82Z", "cream"), line("M76 67H72", 2, "cream"),
      # 近處的山坡和松枝
      shape("M-4 104V78Q18 80 40 92Q52 98 58 104Z", "green"), *[oval(x, y, 8, 5, "leaf") for x, y in ((6, 88), (22, 95))],
      line("M104 4Q84 6 66 12M88 6Q82 12 80 18", 3.4, "brown"), *[oval(x, y, rx, 4.4, "green") for x, y, rx in ((94, 4, 12), (76, 8, 11), (63, 13, 9), (81, 18, 9))])
about("l76_03", "天橋立", "天橋立", "天桥立", "傘松公園", "傘松公园", "Amanohashidate", "Ama-no-Hashidate")


def funaya(x, w, y, wall, inside):
    """舟屋：樓下是停船的洞，樓上住人，山牆對著海"""
    c = x + w / 2
    return [rect(x, y, w, 78 - y, wall), shape(f"M{n(x)} {y + .5}L{n(c)} {y - 11}L{n(x + w)} {y + .5}Z", wall),
            shape(f"M{n(x - 3)} {y + 2}L{n(c)} {y - 15}L{n(x + w + 3)} {y + 2}L{n(x + w)} {y + 4}L{n(c)} {y - 9}L{n(x)} {y + 4}Z", "roof"),
            rect(n5(c - 5), y + 1, 10, 9, inside), line(f"M{n(c)} {y + 1}V{y + 10}", 1.6, "brown"),
            rect(n5(x + 3), 59, n5(w - 6), 19, "night"), rect(x, 55, w, 3, "brown")]


scene("l76_04", "L12", "一整排蓋在海面上的木屋，樓下停著船",
      bg("sky"),
      shape("M-4 46Q10 12 32 22Q52 2 72 20Q92 10 104 36V60H-4Z", "green"),
      *funaya(-6, 25, 42, "brick", "cream"), *funaya(23, 25, 38, "cream", "sky"), *funaya(52, 25, 42, "brown", "yellow"), *funaya(81, 25, 39, "orange", "cream"),
      # 停在樓下的船
      *[p for x, c in ((35.5, "brick"), (93.5, "cream")) for p in (shape(f"M{x - 7.5} 70H{x + 7.5}L{x + 5} 77H{x - 5}Z", c),)],
      shape("M57 71H72L69.6 77H59.4Z", "sky"),
      rect(0, 76, 100, 24, "night"),
      line("M4 80H16M28 80H43M57 80H72M86 80H98", 2.6, "sky"),
      # 前面的漁船
      shape("M24 84H70L62 95H31Z", "cream"), line("M28 88H66", 2.4, "brick"), rect(34, 76, 14, 9, "cream"), rect(36.6, 78, 4, 4, "night"), rect(42.4, 78, 4, 4, "night"), line("M56 84V70", 2.4, "yellow"),
      line("M8 92H20M76 90H92M70 97H82", 2.6, "sky"))
about("l76_04", "伊根舟屋", "伊根舟屋", "伊根の舟屋", "伊根", "Ine no Funaya", "Ine Boathouses")

# ---------- 預覽 ----------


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
    box_root = HERE.parents[3] / ".claude/tmp/l12"  # C 槽空間少，暫存放專案這邊
    box_root.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=box_root, ignore_cleanup_errors=True) as box:
        tmp = Path(box) / "l12.html"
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
    shoot(page(False), HERE / "預覽-l12-淺色.png", 1200, 1780)
    shoot(page(True), HERE / "預覽-l12-深色.png", 1200, 1780)
    print(len(SCENES), "張")
