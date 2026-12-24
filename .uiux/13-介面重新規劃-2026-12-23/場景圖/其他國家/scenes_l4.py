# L4 地標場景圖 36 張：峴港、富國島、富士山河口湖、高山白川鄉、橫濱鎌倉箱根、仙台松島。
# 格式跟上一層的 scenes.py 一樣（100×100，由下往上疊）。還沒進 app。
# 改完在這個資料夾跑 `python scenes_l4.py`，重出 預覽-l4-淺色.png、預覽-l4-深色.png。
# 不畫臉、不寫字、不放商標和國旗；只用 scenes.py 的 INK 那十個顏色。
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
NAMES = {}    # 地標中文名
WORDS = {}    # 站名裡出現這些字就用這張圖
CITY = {}     # 預覽分段用
ALIAS = {}    # 這一批沒有共用的圖
_city = ""


def scene(key, file, label, *pieces):
    SCENES[key] = list(pieces)
    LABELS[key] = label
    FILES[key] = file
    CITY[key] = _city


def about(key, name, *words):
    NAMES[key] = name
    WORDS[key] = list(words)


def r1(v): return f"{round(v, 1):g}"


def put(d, k, dx, dy, flip=False):
    """把只有 M L Q C Z 的路徑縮放、平移；flip 是左右翻"""
    out, i = "", 0
    for t in re.findall(r"[MLQCZ]|-?[\d.]+", d):
        if t.isalpha():
            out += t
        else:
            v = float(t)
            out += r1((-v if flip else v) * k + dx) + " " if i % 2 == 0 else r1(v * k + dy) + " "
            i += 1
    return out.replace(" Z", "Z").strip()


def mirror(*pieces):
    """左右對稱：原本的加上翻過去的"""
    out = list(pieces)
    for kind, a, ink in pieces:
        if kind == "rect":
            out.append(rect(round(100 - a[0] - a[2], 1), *a[1:], ink))
        elif kind == "oval":
            out.append(oval(round(100 - a[0], 1), *a[1:], ink))
        else:
            out.append((kind, (put(a[0], 1, 100, 0, True), *a[1:]), ink))
    return out


def fuji(cx, top, base, w, ink="night"):
    """富士山：半寬 w，山頂在 top，山腳在 base"""
    h = base - top
    t = w * .13

    def p(x, y): return f"{r1(cx + x * w)} {r1(top + y * h)}"
    return [shape(f"M{p(-1, 1)}Q{p(-.42, .74)} {r1(cx - t)} {r1(top)}L{r1(cx + t)} {r1(top)}Q{p(.42, .74)} {p(1, 1)}Z", ink),
            shape(f"M{r1(cx - t)} {r1(top)}L{r1(cx + t)} {r1(top)}Q{p(.22, .28)} {p(.33, .47)}L{p(.2, .38)}L{p(.12, .56)}L{p(0, .4)}"
                  f"L{p(-.12, .58)}L{p(-.2, .38)}L{p(-.33, .47)}Q{p(-.22, .28)} {r1(cx - t)} {r1(top)}Z", "cream")]


# ---------- 峴港（含會安） ----------
_city = "峴港（含會安）"

scene("l18_02", "Danang", "橋上一條噴火的黃色鋼龍",
      bg("night"),
      rect(0, 50, 9, 16, "roof"), rect(9, 42, 10, 24, "roof"), rect(22, 52, 12, 14, "roof"), rect(38, 46, 8, 20, "roof"),
      rect(12, 47, 3, 4, "yellow"), rect(26, 56, 3, 3, "yellow"),
      rect(53, 70, 9, 16, "cream"), rect(85, 70, 9, 16, "cream"),
      line("M104 50Q97 48 92 66Q90 74 87 66Q74 14 61 66Q58 76 54 66Q50 54 52 36", 8, "yellow"),
      rect(0, 64, 100, 7, "cream"),
      shape("M32 29Q14 8 -4 14V46Q16 44 32 32Z", "orange"), shape("M32 30Q18 19 5 22Q0 30 8 38Q20 38 32 31.5Z", "yellow"),
      line("M52 18L63 6M46 15L54 4", 4, "orange"),
      shape("M57 40L64 34L58 30L65 24L57 20L50 15Q42 12 36 18L24 21L26 27L40 28L28 35L42 41Z", "yellow"),
      oval(42, 21, 2.6, 2.6, "brown"),
      line("M10 82H26M34 91H52M66 84H80M78 94H94M4 95H16", 3, "yellow"))
about("l18_02", "龍橋", "龍橋", "龙桥", "Cầu Rồng", "Cau Rong", "Dragon Bridge")

scene("l18_04", "Danang", "有瓦頂的彎彎木橋和石橋墩",
      bg("yellow"),
      oval(6, 40, 18, 18, "green"), oval(94, 40, 18, 18, "green"),
      rect(0, 48, 20, 36, "pink"), rect(80, 48, 20, 36, "pink"), rect(0, 45, 20, 4, "cream"), rect(80, 45, 20, 4, "cream"),
      shape("M13 62Q50 44 87 62V86H13Z", "cream"),
      *[shape(f"M{x} 86V{y}Q{x} {y - 9} {x + w / 2:g} {y - 9}Q{x + w} {y - 9} {x + w} {y}V86Z", "brown") for x, y, w in ((19, 73, 13), (41, 68, 18), (68, 73, 13))],
      shape("M13 42Q50 24 87 42V61Q50 43 13 61Z", "brown"),
      line("M23 47V52M32 43V48M41 41V45M50 40V44M59 41V45M68 43V48M77 47V52", 4, "orange"),
      line("M14 60Q50 43 86 60", 4, "brick"),
      shape("M6 47Q50 23 94 47L85 32Q50 13 15 32Z", "roof"),
      line("M12 31Q50 9 88 31", 4, "cream"), line("M12 31L6 25M88 31L94 25", 4, "cream"),
      rect(0, 84, 100, 16, "green"), line("M10 91H30M44 94H62M72 90H90", 3, "leaf"))
about("l18_04", "會安日本橋", "日本橋（會安）", "會安日本橋", "来远桥", "來遠橋", "Chùa Cầu", "Chua Cau", "Japanese Covered Bridge", "Japanese Bridge")

def pinkish(*polys):
    """粉紅色牆面。polys 是凸多邊形的點"""
    return [shape("M" + "L".join(f"{x} {y}" for x, y in pts) + "Z", "pink") for pts in polys]


scene("l18_05", "Danang", "一座尖塔的粉紅色教堂",
      bg("leaf"),
      *pinkish([(9, 90), (9, 62), (38, 46), (62, 46), (91, 62), (91, 90)]),
      *mirror(line("M9 61L38 45", 3, "cream"), shape("M5 64L10 46L15 64Z", "pink"), shape("M21 57L26 38L31 52Z", "pink"),
              rect(6, 63, 8, 27, "pink"), shape("M20 90L20 76Q20 70 25 66Q30 70 30 76L30 90Z", "cream")),
      *pinkish([(36, 90), (36, 40), (64, 40), (64, 90)], [(35, 40), (50, 10), (65, 40)]),
      line("M35 41L50 11L65 41", 2.6, "cream"), line("M36 42V90M64 42V90M36 66H64", 2.6, "cream"),
      oval(50, 54, 9.5, 9.5, "cream"), oval(50, 54, 5.5, 5.5, "night"), shape("M45.5 39V33Q45.5 28 50 25Q54.5 28 54.5 33V39Z", "night"),
      shape("M40 90V80Q40 73 50 68Q60 73 60 80V90Z", "cream"), shape("M43 90V81Q43 75 50 71.5Q57 75 57 81V90Z", "night"),
      line("M50 12V6", 2.5, "brown"), shape("M43 6Q43 1 47 3Q50 5 54 0Q59 3 54 7Q48 10 43 6Z", "brown"),
      rect(0, 88, 100, 12, "green"))
about("l18_05", "粉紅教堂（峴港大教堂）", "峴港粉紅教堂", "岘港粉红教堂", "峴港大教堂", "岘港大教堂", "峴港主教座堂", "Nhà thờ chính tòa Đà Nẵng", "Da Nang Cathedral", "Danang Cathedral", "Da Nang Pink Church")

scene("l18_06", "Danang", "石灰岩小山，陽光照進山洞",
      bg("sky"),
      shape("M-8 92L-2 50Q4 38 10 44L22 92Z", "green"), shape("M80 92L88 40Q94 30 100 36L108 92Z", "green"),
      shape("M4 94L10 60L18 46L20 28L32 16L42 8L56 5L66 14L78 22L82 40L90 56L96 94Z", "roof"),
      *[oval(x, y, rx, ry, "green") for x, y, rx, ry in ((26, 20, 11, 6), (13, 50, 8, 6), (50, 7, 11, 5), (76, 22, 9, 6), (87, 50, 8, 6))],
      shape("M15 94L20 62L28 44L44 32L62 30L74 42L82 64L86 94Z", "brown"),
      shape("M52 28L68 29L70 37L62 42L50 38Z", "sky"),
      shape("M52 38L56 40L30 88H19Z", "yellow"), shape("M58 41L62 41L54 88H42Z", "yellow"), shape("M64 40L68 38L78 88H66Z", "yellow"),
      shape("M12 92L20 84H80L90 92Z", "cream"),
      rect(38, 76, 18, 12, "brick"), shape("M32 77Q39 76 42 69H52Q55 76 62 77Z", "orange"), rect(44, 80, 6, 8, "brown"),
      rect(0, 91, 100, 9, "leaf"))
about("l18_06", "五行山", "五行山", "大理石山", "玄空洞", "Ngũ Hành Sơn", "Ngu Hanh Son", "Marble Mountains", "Marble Mountain", "Huyen Khong")

scene("l18_08", "Danang", "海邊山坡上很高的白色觀音像和寺門",
      bg("sky"),
      rect(0, 50, 100, 30, "night"), line("M6 58H18M24 66H34M4 72H14", 2.5, "sky"),
      shape("M26 100Q40 58 70 54Q92 52 104 62V100Z", "green"), oval(100, 60, 12, 11, "green"), oval(46, 70, 10, 9, "green"),
      shape("M56 60H86L82 53H60Z", "cream"), oval(71, 52, 12, 3.5, "roof"),
      shape("M71 2Q74 2 74 6Q79 8 79 15Q79 19 82 25Q86 36 82 51H60Q56 36 60 25Q63 19 63 15Q63 8 68 6Q68 2 71 2Z", "cream"),
      line("M65 20Q67 36 64 48M77 20Q75 36 78 48M71 30V49", 2, "sky"),
      rect(0, 86, 100, 14, "leaf"),
      rect(7, 70, 7, 22, "cream"), rect(20, 64, 7, 28, "cream"), rect(39, 64, 7, 28, "cream"), rect(52, 70, 7, 22, "cream"),
      rect(7, 68, 52, 5, "brown"), rect(20, 58, 26, 7, "brown"),
      shape("M0 65Q6 69 14 61H24V71H4Z", "roof"), shape("M66 65Q60 69 52 61H42V71H62Z", "roof"),
      shape("M11 51Q19 56 26 46H40Q47 56 55 51L49 60H17Z", "roof"),
      rect(0, 92, 100, 8, "cream"))
about("l18_08", "靈應寺（山茶半島）", "靈應寺", "灵应寺", "山茶半島", "山茶半岛", "Chùa Linh Ứng", "Linh Ung", "Lady Buddha")

# ---------- 富國島 ----------
_city = "富國島"

scene("l19_01", "PhuQuoc", "跨過海面的纜車和高高的塔柱",
      bg("sky"),
      rect(0, 60, 100, 40, "green"), oval(82, 61, 30, 11, "leaf"), rect(48, 61, 60, 12, "green"),
      shape("M67 84L71 16H78L82 84Z", "cream"), rect(60, 14, 29, 6, "cream"), line("M71 44H78M70 62H80", 3, "sky"),
      oval(74.5, 86, 14, 4, "cream"),
      line("M-4 4L62 15L104 32", 2.5, "brown"), line("M-4 -4L88 15L104 22", 2.5, "brown"),
      line("M28 10V28", 4, "roof"),
      shape("M12 26H44Q48 26 48 31V46Q46 56 38 56H18Q10 56 8 46V31Q8 26 12 26Z", "brick"),
      rect(12, 31, 15, 13, "yellow"), rect(29, 31, 15, 13, "yellow"),
      line("M95 28V34", 2.5, "roof"), rect(90, 33, 10, 9, "brick"),
      *[p for x, y in ((14, 72), (42, 82), (20, 92)) for p in (shape(f"M{x - 9} {y}H{x + 9}L{x + 6} {y + 5}H{x - 6}Z", "night"), rect(x - 3, y - 5, 7, 5, "yellow"))],
      line("M54 94H66M84 95H94M32 72H40", 2.5, "leaf"))
about("l19_01", "跨海纜車（香島）", "跨海纜車", "跨海缆车", "香島纜車", "香島", "香岛", "Hòn Thơm", "Hon Thom", "Hon Thom Cable Car", "Sun World Hon Thom")

scene("l19_02", "PhuQuoc", "夕陽下的紅磚鐘樓和海邊彩色房子",
      bg("orange"),
      oval(80, 36, 12, 12, "yellow"), rect(0, 40, 100, 24, "night"), line("M72 46H90M8 48H22M76 53H86", 2.5, "yellow"),
      *[p for x, y, w, c, t in ((-2, 58, 18, "cream", "brick"), (15, 52, 19, "yellow", "brick"), (66, 54, 18, "cream", "brick"), (83, 60, 19, "sky", "brick"))
        for p in (rect(x, y, w, 40, c), roof(x - 1.5, y + 1, w + 3, 6, 4, t), rect(x + 4, y + 6, 4, 6, "brown"), rect(x + 11, y + 6, 4, 6, "brown"))],
      rect(39, 36, 22, 60, "brick"), line("M45.5 58V84M54.5 58V84", 2.5, "orange"),
      rect(36, 33, 28, 5, "cream"), rect(39, 21, 22, 13, "cream"), rect(43, 24, 5, 10, "brown"), rect(52, 24, 5, 10, "brown"),
      shape("M37 22L50 3L63 22Z", "cream"), line("M50 5V22", 2, "orange"),
      oval(50, 46, 8, 8, "cream"), line("M50 41V46L53.5 48", 2, "brown"),
      *[p for x, y, w, c, t in ((-4, 80, 23, "leaf", "orange"), (18, 76, 21, "cream", "orange"), (61, 78, 20, "yellow", "orange"), (80, 82, 24, "cream", "orange"))
        for p in (rect(x, y, w, 30, c), roof(x - 1.5, y + 1, w + 3, 7, 4, t), rect(x + 5, y + 7, 4, 7, "brown"), rect(x + 13, y + 7, 4, 7, "brown"))],
      rect(38, 92, 24, 8, "cream"))
about("l19_02", "日落小鎮", "日落小鎮", "日落小镇", "Thị trấn Hoàng Hôn", "Sunset Town")

scene("l19_03", "PhuQuoc", "海上兩段差一點接起來的橋",
      bg("yellow"),
      oval(50, 42, 20, 20, "brick"), rect(0, 54, 100, 46, "night"),
      line("M42 62H58M45 70H55M40 78H60M46 87H54", 3, "orange"),
      *mirror(line("M9 74L9 90M24 56L24 74M36 46L36 60", 4, "roof"), line("M-4 84Q14 50 42 38", 8, "cream"), line("M-4 80Q14 46 41 34", 2, "orange")))
about("l19_03", "親吻橋", "親吻橋", "亲吻桥", "吻橋", "吻桥", "Cầu Hôn", "Cau Hon", "Kiss Bridge")

scene("l19_04", "PhuQuoc", "運河兩旁的彩色樓房和竹子大建築",
      bg("sky"),
      shape("M30 62Q32 30 50 20Q68 30 70 62Z", "yellow"),
      line("M50 22Q40 38 38 60M50 22Q60 38 62 60M50 22V60M35 44Q50 36 65 44", 2.5, "brown"), shape("M44 62V54Q44 48 50 48Q56 48 56 54V62Z", "brown"),
      shape("M38 60H62L104 96V104H-4V96Z", "night"),
      shape("M0 4L16 14V82L0 95Z", "brick"), shape("M16 20L28 27V72L16 82Z", "yellow"), shape("M28 32L38 38V64L28 72Z", "green"),
      shape("M100 4L84 14V82L100 95Z", "orange"), shape("M84 20L72 27V72L84 82Z", "cream"), shape("M72 32L62 38V64L72 72Z", "brick"),
      *[rect(x, y, 5, 9, "cream") for x in (5, 90) for y in (18, 36, 54)], *[rect(x, y, 4, 7, "brown") for x in (20, 76) for y in (32, 46, 59)],
      *[rect(x, y, 3, 5, "yellow") for x in (31.5, 65.5) for y in (42, 54)],
      shape("M22 70Q26 82 36 82H66Q76 82 79 66Q85 92 66 92H36Q18 92 22 70Z", "brown"), line("M36 83H64", 3.5, "yellow"),
      line("M8 98H24M78 97H92", 2.5, "sky"))
about("l19_04", "富國大世界", "富國大世界", "富国大世界", "大世界（富國）", "Grand World Phú Quốc", "Grand World", "Huyền Thoại Tre", "Bamboo Legend")

scene("l19_05", "PhuQuoc", "面向海的橘瓦寺門和龍紋石階",
      bg("sky"),
      rect(0, 34, 100, 26, "night"), line("M4 42H14M86 40H96M90 47H98", 2.5, "sky"),
      oval(6, 60, 18, 15, "green"), oval(94, 60, 18, 15, "green"), rect(0, 60, 100, 40, "green"),
      shape("M28 66H72L98 100H2Z", "cream"), line("M24 72H76M19 79H81M14 86H86M8 93H92", 2, "roof"),
      shape("M42 66H58L68 100H32Z", "night"), line("M50 69Q42 74 50 79T50 89T49 99", 5, "yellow"),
      rect(22, 48, 7, 19, "brown"), rect(37, 40, 7, 27, "brown"), rect(56, 40, 7, 27, "brown"), rect(71, 48, 7, 19, "brown"),
      rect(22, 48, 56, 5, "yellow"), rect(37, 36, 26, 6, "yellow"),
      shape("M12 43Q21 47 28 38H42V50H18Z", "orange"), shape("M88 43Q79 47 72 38H58V50H82Z", "orange"),
      shape("M24 25Q35 32 42 19H58Q65 32 76 25L69 38H31Z", "orange"), line("M42 19H58", 4, "brick"))
about("l19_05", "護國寺", "護國寺", "护国寺", "竹林護國禪院", "Thiền viện Trúc Lâm Hộ Quốc", "Chùa Hộ Quốc", "Ho Quoc", "Ho Quoc Pagoda")

scene("l19_06", "PhuQuoc", "白沙灘上歪著的椰子樹和鞦韆",
      bg("sky"),
      oval(94, 52, 24, 9, "green"), rect(0, 52, 100, 14, "green"), rect(0, 58, 100, 14, "leaf"),
      shape("M0 72Q30 64 60 70T100 70V100H0Z", "cream"),
      line("M10 92Q30 78 44 54T66 24", 7, "brown"),
      line("M54 44V80M72 27V80", 2, "brown"), line("M52 81H74", 5, "brick"),
      *[shape(put(d, 1, 66, 22), "green") for d in ("M0 0Q-14 -16 -34 -4Q-18 -6 0 5Z", "M0 0Q-20 2 -26 20Q-14 8 2 6Z", "M0 0Q-6 -18 6 -26Q4 -14 5 1Z",
                                                  "M0 0Q14 -18 32 -8Q18 -8 2 5Z", "M0 0Q20 0 28 18Q14 8 0 6Z")],
      oval(64, 27, 3.5, 3.5, "orange"), oval(70, 27, 3.5, 3.5, "orange"),
      oval(63, 91, 17, 3, "yellow"))
about("l19_06", "星星沙灘", "星星沙灘", "星星沙滩", "Bãi Sao", "Bai Sao", "Sao Beach", "Star Beach")

# ---------- 富士山・河口湖 ----------
_city = "富士山・河口湖"


def pagoda5(cx, top, k):
    """紅色五重塔（忠靈塔），k 是大小"""
    out = [line(f"M{cx} {r1(top + 6 * k)}V{r1(top - 12 * k)}", r1(2.6 * k) and round(2.6 * k, 1), "brown")]
    for i in range(5):
        y, w = top + i * 14 * k, (15 + i * 2.2) * k
        out += [rect(round(cx - w * .62, 1), round(y + 3 * k, 1), round(w * 1.24, 1), round(11 * k, 1), "brick"),
                shape(f"M{r1(cx - w - 3 * k)} {r1(y + 4 * k)}Q{r1(cx - w * .7)} {r1(y + 2 * k)} {r1(cx - w * .45)} {r1(y - 3 * k)}H{r1(cx + w * .45)}"
                      f"Q{r1(cx + w * .7)} {r1(y + 2 * k)} {r1(cx + w + 3 * k)} {r1(y + 4 * k)}L{r1(cx + w)} {r1(y + 7 * k)}H{r1(cx - w)}Z", "roof"),
                line(f"M{r1(cx - w * .5)} {r1(y + 10.5 * k)}H{r1(cx + w * .5)}", round(1.8 * k, 1), "cream")]
    return out


scene("l20_02", "Fuji", "紅色五重塔、櫻花和後面的富士山",
      bg("sky"),
      *fuji(34, 24, 80, 58),
      shape("M0 78Q30 70 100 80V100H0Z", "green"),
      *pagoda5(72, 18, 1),
      *[oval(x, y, r, r, "pink") for x, y, r in ((6, 84, 13), (22, 92, 14), (40, 88, 12), (56, 95, 12), (92, 93, 14), (76, 98, 11), (97, 78, 8), (36, 99, 12))],
      *[oval(x, y, 1.9, 1.9, "cream") for x, y in ((5, 80), (13, 90), (23, 87), (29, 95), (40, 84), (46, 92), (57, 91), (90, 88), (97, 95), (77, 95), (97, 77))])
about("l20_02", "新倉富士淺間神社（忠靈塔）", "新倉富士淺間神社", "新倉富士浅間神社", "新仓富士浅间神社", "新倉山淺間公園", "新倉山浅間公園", "忠靈塔", "忠霊塔", "忠灵塔", "Chureito Pagoda", "Arakurayama Sengen Park")

scene("l20_03", "Fuji", "清澈的泉池、水車和茅草屋",
      bg("leaf"),
      *fuji(66, 12, 58, 46),
      rect(0, 54, 100, 46, "green"),
      rect(12, 46, 40, 18, "cream"), rect(18, 50, 7, 14, "brown"), rect(30, 50, 12, 8, "brown"),
      shape("M2 48L20 22Q32 18 44 22L62 48Q32 42 2 48Z", "brown"), line("M20 22Q32 18 44 22", 5, "yellow"), line("M5 48Q32 42 59 48", 3.5, "yellow"),
      oval(52, 82, 56, 20, "sky"), oval(58, 84, 34, 12, "night"), oval(60, 85, 20, 6, "green"),
      line("M10 80H24M82 74H94", 2.5, "cream"),
      ring(70, 60, 13, 13, 4, "brown"), line("M70 47V73M57 60H83M61 51L79 69M79 51L61 69", 2.5, "brown"), oval(70, 60, 3.5, 3.5, "orange"),
      *[oval(x, y, rx, ry, "roof") for x, y, rx, ry in ((4, 94, 13, 7), (22, 99, 13, 6), (95, 95, 12, 8), (92, 66, 9, 5))])
about("l20_03", "忍野八海", "忍野八海", "Oshino Hakkai", "おしのはっかい")

scene("l20_04", "Fuji", "山坡上正中框住富士山的紅鳥居",
      bg("sky"),
      *fuji(50, 30, 76, 54),
      rect(0, 74, 100, 20, "green"), oval(14, 76, 20, 8, "green"), oval(88, 76, 18, 8, "green"),
      shape("M0 88Q40 78 100 86V100H0Z", "yellow"), line("M8 94L10 89M22 96L24 90M68 95L70 89M88 96L90 90M44 97L46 92", 2.5, "orange"),
      line("M22 20L15 90M78 20L85 90", 6, "brick"),
      line("M10 34H90", 5, "brick"), line("M50 18V34", 5, "brick"),
      shape("M2 9Q50 17 98 9L95 19Q50 26 5 19Z", "brick"))
about("l20_04", "河口淺間神社天空鳥居", "天空鳥居", "天空鸟居", "天空の鳥居", "河口淺間神社", "河口浅間神社", "河口浅间神社", "Tenku no Torii", "Kawaguchi Asama Shrine")

scene("l20_05", "Fuji", "很高的雲霄飛車和富士山",
      bg("yellow"),
      *fuji(30, 40, 88, 56),
      line("M64 90V30M76 90V12M88 90V30M64 32L88 50M88 32L64 50M64 52L88 70M88 52L64 70M64 72L88 90M88 72L64 90", 2, "roof"),
      rect(0, 87, 100, 13, "green"),
      line("M-4 82H12Q46 82 54 46Q58 9 76 9Q94 9 96 50Q97 74 104 80", 7, "brick"),
      line("M-4 82H12Q46 82 54 46Q58 9 76 9Q94 9 96 50Q97 74 104 80", 1.8, "cream"),
      *[shape(put(d, 1, x, y), "night") for x, y, d in (
          (47.5, 47, "M4 6L-7 3L-4 -8L7 -5Z"), (50.5, 33, "M5 6L-6 4L-4 -8L7 -5Z"), (56, 19, "M6 5L-5 0L1 -10L11 -4Z"))],
      *[oval(x, y, 2, 2, "yellow") for x, y in ((47, 46), (50.5, 32), (59, 16.5))])
about("l20_05", "富士急樂園", "富士急樂園", "富士急乐园", "富士急", "富士急ハイランド", "Fuji-Q", "Fuji-Q Highland", "FujiQ")


def lavender(x, top, k=1):
    """一枝薰衣草"""
    out = [line(f"M{x} {r1(top + 6)}V100", 2, "leaf"), oval(x, round(top - 1.5, 1), round(2.2 * k, 1), round(3.2 * k, 1), "purple")]
    for i in range(5):
        y, w = top + 3 + i * 5 * k, (2.4 + min(i, 3) * .5) * k
        out += [oval(round(x - w * .75, 1), round(y, 1), round(w, 1), round(2.7 * k, 1), "purple"), oval(round(x + w * .75, 1), round(y, 1), round(w, 1), round(2.7 * k, 1), "purple")]
    return out


scene("l20_06", "Fuji", "湖邊的薰衣草花帶和對岸的富士山",
      bg("orange"),
      *fuji(50, 6, 44, 60, "roof"),
      rect(0, 42, 100, 5, "green"), rect(0, 46, 100, 30, "sky"), line("M6 52H22M42 51H58M80 53H94", 2.5, "cream"),
      shape("M0 68Q50 60 100 68V100H0Z", "leaf"), shape("M0 84Q50 78 100 84V100H0Z", "green"),
      *[p for x, t, k in ((5, 62, 1), (17, 55, 1.1), (29, 63, 1), (41, 56, 1.1), (53, 64, 1), (65, 56, 1.1), (77, 63, 1), (89, 55, 1.1), (99, 64, 1)) for p in lavender(x, t, k)])
about("l20_06", "大石公園", "大石公園", "大石公园", "河口湖自然生活館", "Oishi Park")

# ---------- 高山・白川鄉 ----------
_city = "高山・白川鄉"

scene("l21_02", "Takayama", "深色木格子老街，屋簷掛著杉葉球",
      bg("sky"),
      oval(50, 54, 30, 18, "green"),
      *mirror(shape("M-2 6L42 42L42 72L-2 100Z", "brown"),
              line("M5 58L5 90M12 60L12 86M19 60L19 81M26 60L26 77M33 60L33 73", 2.2, "orange"),
              line("M5 24L5 42M12 28L12 44M19 32L19 46M26 37L26 48M33 42L33 50", 2.2, "orange"),
              shape("M-2 -2L46 40L46 45L-2 12Z", "roof"), shape("M-2 42L46 52L46 57L-2 54Z", "roof")),
      shape("M42 72H58L102 100H-2Z", "cream"),
      shape("M42 71L-2 96V104H4L45 72Z", "sky"), shape("M58 71L102 96V104H96L55 72Z", "sky"),
      line("M27 50V58", 2.5, "cream"), oval(27, 68, 12, 12, "green"), line("M20 64L24 61M22 72L27 68M30 63L34 66M30 74L34 71", 2.5, "leaf"))
about("l21_02", "高山老街", "高山老街", "三町老街", "三町筋", "上三之町", "高山 三町", "Takayama Old Town", "Sanmachi Suji", "Sanmachi")

scene("l21_03", "Takayama", "雙層車廂的纜車和雪山",
      bg("night"),
      shape("M-4 74L12 40L20 48L36 22L50 42L62 26L78 46L88 34L104 62V80H-4Z", "cream"),
      shape("M20 48L36 22L40 38L34 52L28 46ZM62 26L78 46L72 60L66 48L60 54ZM88 34L104 62L92 58ZM4 58L12 40L16 60L10 66Z", "sky"),
      shape("M0 76Q12 64 24 72T50 72T78 70T100 72V100H0Z", "green"),
      line("M-4 24L104 0", 2.6, "sky"), line("M-4 31L104 7", 2.6, "sky"),
      rect(40, 11, 22, 6, "orange"), line("M51 16V22L44 28V40M51 22L58 28V40", 4, "orange"),
      shape("M30 40H72Q77 40 77 45V80Q76 90 67 90H35Q26 90 25 80V45Q25 40 30 40Z", "cream"),
      rect(25, 62, 52, 5, "orange"), shape("M25.5 82H76.5Q75 90 67 90H35Q27 90 25.5 82Z", "orange"),
      *[rect(x, y, w, 13, "roof") for y in (46, 69) for x, w in ((29, 12), (44, 14), (61, 12))])
about("l21_03", "新穗高纜車", "新穗高纜車", "新穗高缆车", "新穗高", "新穂高ロープウェイ", "新穂高", "Shinhotaka Ropeway", "Shinhotaka")

scene("l21_04", "Takayama", "兩面高高的雪牆中間開著巴士",
      bg("sky"),
      shape("M0 4Q20 12 28 30L42 50V68L0 96Z", "cream"), shape("M100 -2Q82 10 72 28L58 50V68L100 96Z", "cream"),
      line("M0 26L40 56M0 48L40 61M0 72L40 65", 2.5, "sky"), line("M100 22L60 56M100 46L60 61M100 72L60 65", 2.5, "sky"),
      shape("M42 66H58L104 98V104H-4V98Z", "roof"), line("M50 84V98", 3, "yellow"),
      shape("M41 50Q41 47 44 47H56Q59 47 59 50V74H41Z", "brick"), rect(43.5, 51, 13, 9, "night"), rect(41, 63, 18, 3, "cream"),
      oval(45, 69.5, 1.8, 1.8, "yellow"), oval(55, 69.5, 1.8, 1.8, "yellow"), rect(42, 74, 4, 4, "brown"), rect(54, 74, 4, 4, "brown"))
about("l21_04", "立山黑部雪牆（富山）", "立山黑部", "立山黒部", "黑部立山", "雪之大谷", "雪の大谷", "雪牆", "雪墙", "雪壁", "室堂", "Tateyama Kurobe", "Alpine Route", "Yuki no Otani")

scene("l21_05", "Takayama", "清澈河上的木吊橋和帶雪的岩山",
      bg("sky"),
      shape("M-4 66L14 34L22 40L38 14L48 26L58 10L74 34L84 28L104 62V70H-4Z", "roof"),
      shape("M38 14L48 26L46 42L40 32L34 46L30 30ZM58 10L74 34L68 48L62 32L56 40L54 18ZM14 34L22 40L18 54L12 46L6 52ZM84 28L94 45L86 52L80 40Z", "cream"),
      oval(4, 62, 24, 20, "green"), oval(96, 62, 24, 20, "green"), rect(0, 62, 100, 12, "green"),
      shape("M0 78Q50 70 100 78V100H0Z", "cream"), shape("M20 74H80Q74 84 104 92V104H-4V92Q26 84 20 74Z", "leaf"),
      line("M34 84H48M54 91H72M18 95H34", 2.5, "cream"),
      line("M17 34V84M83 34V84", 6, "brown"), line("M11 38H23M77 38H89", 4, "brown"),
      line("M-4 60L17 37Q50 74 83 37L104 60", 2.6, "brown"),
      line("M27 48V66M37 55V64M50 57V63M63 55V64M73 48V66", 2, "brown"),
      line("M-4 70Q50 60 104 70", 6, "orange"), line("M-4 62Q50 53 104 62", 2.4, "orange"))
about("l21_05", "上高地河童橋（長野）", "上高地", "河童橋", "河童桥", "Kamikochi", "Kappa Bridge", "Kappabashi Bridge", "Kappa-bashi")

scene("l21_06", "Takayama", "江戶時代官署的木造玄關，掛著深藍布幕",
      bg("yellow"),
      line("M88 60V84", 5, "brown"), oval(88, 26, 11, 8, "green"), oval(84, 40, 15, 9, "green"), oval(90, 54, 17, 10, "green"),
      rect(0, 54, 100, 30, "cream"), line("M8 56V82M20 56V82", 3, "brown"), rect(0, 70, 22, 14, "brown"), rect(78, 70, 22, 14, "brown"), line("M80 56V82M92 56V82", 3, "brown"),
      shape("M-6 56L10 38H90L106 56Z", "roof"),
      rect(24, 48, 52, 36, "brown"),
      shape("M12 54L50 14L88 54L80 57L50 27L20 57Z", "brown"), shape("M22 54L50 25L78 54Z", "cream"),
      line("M50 28V54M36 42H64M28 50H72", 3, "brown"), rect(18, 52, 64, 5, "roof"), line("M50 17V8", 4, "roof"),
      shape("M26 58H74V74Q68 72 62 74T50 74T38 74T26 74Z", "night"), *[p for x in (35, 50, 65) for p in (oval(x, 65, 4.2, 4.2, "cream"), oval(x, 65, 1.6, 1.6, "night"))],
      rect(0, 84, 100, 16, "leaf"), shape("M36 84H64L76 100H24Z", "cream"))
about("l21_06", "高山陣屋", "高山陣屋", "高山阵屋", "Takayama Jinya")

# ---------- 橫濱・鎌倉・箱根 ----------
_city = "橫濱・鎌倉・箱根"


def warehouse(x, y, k):
    """一棟紅磚倉庫的長邊：深色屋頂、三個山牆、三排窗"""
    def p(a, b): return f"{r1(x + a * k)} {r1(y + b * k)}"
    out = [shape(f"M{p(0, 4)}L{p(4, -6)}L{p(92, -6)}L{p(96, 4)}Z", "roof"), rect(x, round(y + 3 * k, 1), round(96 * k, 1), round(45 * k, 1), "brick")]
    for a in (6, 38, 70):
        out += [shape(f"M{p(a, 48)}L{p(a, 0)}L{p(a + 10, -11)}L{p(a + 20, 0)}L{p(a + 20, 48)}Z", "brick"),
                line(f"M{p(a, 0)}L{p(a + 10, -11)}L{p(a + 20, 0)}", round(2.6 * k, 1), "roof")]
    return out


scene("l22_01", "Yokohama", "兩棟長長的紅磚倉庫，中間是廣場",
      bg("sky"),
      rect(0, 58, 100, 42, "cream"), line("M72 66H92M66 82H90M12 95H34M60 94H82", 2.5, "yellow"),
      *warehouse(48, 28, .64),
      *[rect(x, y, 3.6, 5, "brown") for y in (36, 46) for x in (56, 66, 76, 86, 96)],
      *warehouse(-32, 38, 1),
      line("M-4 57H64M-4 72H64", 2, "orange"),
      *[p for y in (45, 60) for x in (-3, 13.5, 21.5, 33.5, 45.5, 53.5) for p in (rect(x, y + 2.5, 5, 6.5, "brown"), oval(x + 2.5, y + 2.5, 2.5, 2.5, "brown"))],
      *[rect(x, 76, w, 13, "yellow") for x, w in ((-4, 7), (13, 14), (32, 8), (45, 14))])
about("l22_01", "橫濱紅磚倉庫", "橫濱紅磚倉庫", "横滨红砖仓库", "横浜赤レンガ倉庫", "Yokohama Red Brick Warehouse")

scene("l22_02", "Yokohama", "中心有大電子鐘的海邊摩天輪和高樓",
      bg("orange"),
      shape("M4 82V34L8 28V20H24V28L28 34V82Z", "night"), *[rect(x, y, 4, 3, "yellow") for x in (9, 18) for y in (34, 42, 50, 58, 66)],
      rect(27, 50, 12, 32, "roof"), rect(84, 60, 18, 24, "roof"), rect(88, 65, 4, 3, "yellow"),
      line("M62 46L48 84M62 46L76 84", 5, "brown"),
      line("".join(f"M62 44L{r1(62 + 33 * math.cos(math.radians(a)))} {r1(44 + 33 * math.sin(math.radians(a)))}" for a in range(0, 360, 30)), 1.8, "cream"),
      ring(62, 44, 33, 33, 3.5, "cream"),
      *[oval(round(62 + 33 * math.cos(math.radians(a)), 1), round(44 + 33 * math.sin(math.radians(a)), 1), 4.2, 4.2, c)
        for a, c in zip(range(0, 360, 30), ("brick", "yellow", "green", "night") * 3)],
      rect(47, 35, 30, 18, "cream"), rect(49.5, 37.5, 25, 13, "night"),
      line("M54 41V47M58.5 41V47M65.5 41V47M70 41V47", 2.6, "yellow"), oval(62, 42, 1.2, 1.2, "yellow"), oval(62, 46, 1.2, 1.2, "yellow"),
      rect(0, 82, 100, 18, "night"), line("M8 88H22M44 90H78M26 95H40M84 94H94", 2.6, "yellow"))
about("l22_02", "橫濱港未來摩天輪", "橫濱港未來", "横滨港未来", "港未來摩天輪", "港未来摩天轮", "みなとみらい", "コスモクロック21", "コスモワールド", "Cosmo Clock 21", "Cosmo Clock", "Cosmo World", "Minato Mirai")

scene("l22_03", "Yokohama", "綠瓦紅柱的中華街大牌樓",
      bg("yellow"),
      rect(0, 40, 15, 60, "cream"), rect(85, 40, 15, 60, "cream"), rect(3, 50, 8, 7, "roof"), rect(3, 64, 8, 7, "roof"), rect(89, 50, 8, 7, "roof"), rect(89, 64, 8, 7, "roof"),
      rect(0, 90, 100, 10, "roof"),
      rect(20, 46, 8, 46, "brick"), rect(72, 46, 8, 46, "brick"), rect(17, 88, 14, 6, "cream"), rect(69, 88, 14, 6, "cream"),
      rect(18, 52, 64, 8, "night"), line("M22 56H78", 2.5, "orange"), rect(28, 26, 44, 22, "brick"),
      shape("M4 39Q14 46 24 34H36V48H12Z", "green"), shape("M96 39Q86 46 76 34H64V48H88Z", "green"),
      line("M12 48H36M64 48H88", 3, "orange"),
      rect(36, 32, 28, 17, "orange"), rect(39, 35, 22, 11, "night"),
      shape("M14 13Q28 22 36 7H64Q72 22 86 13L77 28H23Z", "green"), line("M23 28H77", 3.5, "orange"), line("M36 7H64", 4, "orange"),
      oval(14, 13, 3, 3, "orange"), oval(86, 13, 3, 3, "orange"),
      *[p for x in (36, 64) for p in (line(f"M{x} 60V65", 2, "brown"), oval(x, 70, 6.5, 5.5, "brick"), line(f"M{x} 76V81", 2.5, "orange"))])
about("l22_03", "橫濱中華街", "橫濱中華街", "横滨中华街", "横浜中華街", "善隣門", "善鄰門", "Yokohama Chinatown", "Zenrinmon")

scene("l22_04", "Yokohama", "露天青銅大佛的背影和石台",
      bg("sky"),
      # 後面的樹和迴廊
      oval(6, 50, 24, 26, "green"), oval(94, 50, 24, 26, "green"),
      rect(0, 62, 100, 22, "cream"), roof(-6, 64, 112, 7, 4, "roof"),
      # 盤腿往兩邊伸出去的膝蓋
      shape("M4 82Q4 69 18 67L36 64H64L82 67Q96 69 96 82Z", "green"), line("M12 76Q22 70 32 72M88 76Q78 70 68 72", 2.4, "leaf"),
      # 寬肩、微微駝背的上半身（背影，不畫臉）
      shape("M20 82L18 54Q18 40 32 37L42 34V28H58V34L68 37Q82 40 82 54L80 82Z", "leaf"),
      # 從兩肩垂下來的衣褶
      line("M30 44Q34 62 31 78M41 42Q44 60 42 78M70 44Q66 62 69 78M59 42Q56 60 58 78M50 46V78", 2.4, "green"),
      line("M36 37Q50 45 64 37", 2.8, "green"),
      # 頭：螺髮、頭頂的肉髻、長耳朵
      oval(37.6, 25, 2.6, 6, "leaf"), oval(62.4, 25, 2.6, 6, "leaf"),
      shape("M38 22Q38 8 50 8Q62 8 62 22Q62 33 50 33Q38 33 38 22Z", "green"), shape("M43 11Q43 3 50 3Q57 3 57 11Z", "green"),
      *[oval(x, y, 1.3, 1.3, "leaf") for x, y in ((50, 7), (45, 13), (50, 13), (55, 13), (42, 19), (47, 19), (53, 19), (58, 19), (44, 25), (50, 25), (56, 25))],
      # 石台
      rect(8, 80, 84, 6, "roof"), rect(2, 85, 96, 11, "cream"), line("M2 90.5H98M22 86.5V90M46 86.5V90M70 86.5V90M34 91.5V95.5M58 91.5V95.5M82 91.5V95.5", 1.6, "roof"),
      rect(0, 95, 100, 5, "yellow"))
about("l22_04", "鎌倉大佛（高德院）", "鎌倉大佛", "镰仓大佛", "鎌倉大仏", "高德院", "高徳院", "Kotoku-in", "Kotokuin", "Kamakura Daibutsu", "Great Buddha of Kamakura")

scene("l22_05", "Yokohama", "綠色和奶油色的小電車開過海邊平交道",
      bg("sky"),
      rect(0, 40, 100, 30, "night"), line("M80 47H92M74 54H82", 2.5, "sky"), rect(0, 66, 100, 8, "leaf"),
      line("M-4 11H104", 1.8, "brown"), line("M18 26L28 12L38 26M22 12H34", 2.2, "brown"),
      shape("M-4 26H60Q66 26 68 32H-4Z", "roof"),
      rect(-4, 31, 74, 41, "green"), rect(-4, 36, 74, 20, "cream"),
      *[rect(x, 39, 11, 13, "night") for x in (1, 16, 31)], rect(47, 39, 8, 28, "green"), rect(49, 41, 4, 10, "night"), rect(59, 38, 11, 15, "night"),
      oval(66, 63, 2.6, 2.6, "yellow"),
      rect(-4, 72, 74, 4, "brown"), oval(10, 77, 5, 5, "brown"), oval(24, 77, 5, 5, "brown"), oval(54, 77, 5, 5, "brown"),
      rect(0, 80, 100, 20, "roof"), line("M-4 82H104", 2.5, "cream"),
      line("M86 24V94", 5, "yellow"), line("M86 38V44M86 54V60M86 70V76M86 86V92", 5, "brown"),
      line("M78 12L94 28M94 12L78 28", 4.5, "yellow"), oval(79, 36, 4, 4, "brick"), oval(93, 36, 4, 4, "brick"), line("M80 36H92", 3, "brown"),
      line("M86 84L4 90", 4, "yellow"), line("M70 85.2L62 85.8M48 86.8L40 87.4M26 88.4L18 89", 4, "brown"))
about("l22_05", "江之電鎌倉高校前平交道", "江之電", "江之电", "江ノ電", "江ノ島電鉄", "鎌倉高校前", "镰仓高校前", "灌籃高手平交道", "Enoden", "Enoshima Electric Railway", "Kamakurakokomae", "Kamakura-Kokomae")

scene("l22_06", "Yokohama", "長橋連到有燈塔的小島",
      bg("yellow"),
      rect(0, 64, 100, 36, "night"),
      shape("M61 50L64 32L58 15H78L72 32L75 50Z", "cream"), line("M62 21L73 30M74 21L63 30M64 34L73 44M72 34L63 44", 1.8, "roof"),
      rect(55, 11, 26, 6, "roof"), rect(61, 5, 14, 6, "cream"), oval(68, 4.5, 4, 3, "orange"),
      shape("M30 72Q34 50 50 46Q56 34 68 36Q80 34 86 48Q100 54 104 72Z", "green"),
      *[oval(x, y, rx, ry, "leaf") for x, y, rx, ry in ((52, 58, 7, 4), (76, 50, 8, 4), (88, 62, 7, 4))],
      shape("M28 72Q40 66 54 71T80 71T104 70V77H28Z", "cream"),
      rect(38, 64, 8, 7, "brick"), rect(48, 66, 7, 6, "orange"),
      line("M10 84V92M22 79V87M33 75V82", 4, "roof"), line("M-6 92L42 71", 6, "cream"), line("M-6 88L41 67.5", 1.8, "orange"),
      line("M50 84H66M74 92H92M32 94H46", 2.6, "sky"))
about("l22_06", "江之島", "江之島", "江之岛", "江の島", "江ノ島", "江島神社", "Enoshima", "Enoshima Island", "Sea Candle", "シーキャンドル")

scene("l22_07", "Yokohama", "立在湖水裡的紅色鳥居",
      bg("cream"),
      shape("M0 50Q16 32 34 46T64 48T100 38V60H0Z", "leaf"),
      rect(0, 56, 100, 44, "night"),
      line("M24 90V98M76 90V98M36 95H64M10 74H18M82 72H92M44 66H56", 3, "sky"),
      *mirror(rect(15, 50, 6, 40, "brick"), rect(13, 46, 10, 5, "brown"), rect(20, 60, 12, 4, "brick"), rect(20, 76, 12, 4, "brick"),
              shape("M29 22L36 22L35 88L27 88Z", "brick")),
      rect(18, 30, 64, 6, "brick"), rect(46, 22, 8, 10, "yellow"),
      shape("M10 15Q50 23 90 15L87 23Q50 30 13 23Z", "brick"), shape("M6 8Q50 18 94 8L91 17Q50 25 9 17Z", "brown"),
      shape("M42 86H58L64 100H36Z", "cream"),
      *mirror(oval(-2, 24, 13, 18, "green"), oval(0, 48, 11, 14, "green"), line("M3 30L3 100", 5, "brown")))
about("l22_07", "箱根神社平和鳥居", "箱根神社", "平和鳥居", "平和鸟居", "平和の鳥居", "Hakone Shrine", "Heiwa no Torii", "Hakone-jinja")

scene("l22_08", "Yokohama", "冒白煙的山谷、纜車和黑色溫泉蛋",
      bg("sky"),
      shape("M-4 60L14 30L28 22L46 34L66 14L82 24L104 48V100H-4Z", "yellow"),
      line("M15 36L6 60M29 30L20 62M66 22L60 40M98 48L102 60", 4, "orange"),
      *[oval(x, y, r, round(r * .8, 1), "cream") for x, y, r in ((42, 60, 11), (50, 48, 11), (41, 36, 10), (51, 24, 11), (43, 11, 12))],
      line("M-4 4L104 14", 2.4, "brown"), line("M80 12V20", 2.6, "brown"), rect(70, 19, 20, 15, "brick"), rect(73, 22, 6, 6, "cream"), rect(81, 22, 6, 6, "cream"),
      rect(0, 84, 100, 16, "orange"),
      shape("M28 54Q46 56 47 77Q47 95 28 95Q9 95 9 77Q10 56 28 54Z", "brown"), line("M17 75Q18 67 25 63", 3.4, "cream"),
      oval(71, 77, 20, 18, "brown"), oval(71, 77, 16.5, 14.5, "cream"), oval(72, 78, 8.5, 8, "orange"))
about("l22_08", "箱根大涌谷", "大涌谷", "黑蛋", "黑玉子", "黒たまご", "箱根空中纜車", "箱根ロープウェイ", "Owakudani", "Hakone Ropeway")

# ---------- 仙台・松島 ----------
_city = "仙台・松島"


def pine_isle(cx, y, k, twin=True):
    """一座白色岩石小島，上面歪著一兩棵松樹"""
    def p(a, b): return f"{r1(cx + a * k)} {r1(y + b * k)}"
    def leaf(a, b, rx, ry): return oval(round(cx + a * k, 1), round(y + b * k, 1), round(rx * k, 1), round(ry * k, 1), "green")
    out = [line(f"M{p(-6, -12)}Q{p(-10, -24)} {p(-3, -36)}" + (f"M{p(12, -12)}Q{p(16, -18)} {p(14, -25)}" if twin else ""), round(3 * k, 1), "brown"),
           leaf(-2, -39, 8, 4), leaf(-9, -31, 10, 3.8), leaf(3, -26, 9, 3.8)]
    if twin:
        out += [leaf(14, -28, 7, 3.6), leaf(19, -21, 8, 3.6)]
    return out + [shape(f"M{p(-30, 2)}L{p(-26, -3)}L{p(-22, -4)}L{p(-20, -12)}Q{p(0, -19)} {p(18, -12)}L{p(21, -6)}L{p(28, -4)}L{p(32, 2)}Z", "cream"),
                  shape(f"M{p(-21, -9)}Q{p(-18, -19)} {p(-4, -17)}Q{p(12, -20)} {p(19, -9)}Q{p(8, -13)} {p(0, -8)}Q{p(-10, -13)} {p(-21, -9)}Z", "green"),
                  line(f"M{p(-22, 6)}L{p(22, 6)}", round(2 * k, 1), "sky")]


scene("l23_01", "Sendai", "海灣裡長著松樹的小島",
      bg("orange"),
      oval(50, 24, 9, 9, "yellow"), rect(0, 38, 100, 62, "night"),
      line("M44 44H56M46 51H54M6 62H16M52 72H66M74 62H86M4 95H14M58 95H70", 2.6, "sky"),
      *pine_isle(13, 46, .4), *pine_isle(82, 54, .62), *pine_isle(33, 90, .98), *pine_isle(84, 90, .62, False))
about("l23_01", "松島", "松島", "松岛", "松島灣", "松島湾", "五大堂", "福浦橋", "Matsushima", "Matsushima Bay")

HORSE = ("M14 38L17 31L26 21L27 16L31 21Q39 26 44 36L64 36Q74 36 77 45Q78 54 74 60L78 70L74 86L67 86L70 71L62 60Q54 60 46 57"
         "L44 72L46 86L39 86L37 70L34 57L22 60L24 71L18 72L15 56L31 47Q30 40 28 36L20 41Z")
scene("l23_02", "Sendai", "石垣高台上的騎馬武將銅像剪影",
      bg("leaf"),
      *[rect(x, y, w, 40, "sky") for x, y, w in ((0, 60, 12), (14, 52, 10), (76, 56, 10), (88, 48, 14))],
      oval(4, 84, 20, 14, "green"), oval(98, 84, 18, 14, "green"),
      shape(put(HORSE, .82, 13, 2), "night"), shape(put("M75 40Q88 42 86 66Q80 60 72 48Z", .82, 13, 2), "night"),
      shape(put("M62 60L70 58L66 72L60 84L54 84L60 70Z", .82, 13, 2), "night"),
      shape(put("M44 40L46 18Q52 14 60 18L64 40Z", .82, 13, 2), "night"), oval(56, 10.5, 5.5, 5.5, "night"),
      line(put("M48 22L36 33M54 38L48 54L43 55", .82, 13, 2), 4.5, "night"), shape("M48 13H64L62 9H50Z", "night"),
      line("M47 6Q56 9 68 1", 2.6, "yellow"), line("M61 32L78 42", 2.6, "night"),
      rect(20, 72, 62, 6, "cream"), rect(25, 78, 52, 12, "cream"), rect(43, 80, 16, 7, "orange"),
      rect(0, 89, 100, 11, "roof"), line("M8 94H20M30 96H44M56 94H70M80 96H92", 2.4, "cream"))
about("l23_02", "仙台城跡", "仙台城跡", "仙台城遗址", "仙台城", "青葉城", "青叶城", "伊達政宗騎馬像", "伊达政宗", "Sendai Castle", "Aoba Castle", "Date Masamune")

scene("l23_03", "Sendai", "杉林裡屋簷滿是彩色雕刻的黑色小殿",
      bg("green"),
      line("M8 0V90M24 0V60M78 0V60M93 0V90", 5, "brown"), oval(2, 12, 16, 14, "leaf"), oval(98, 14, 16, 14, "leaf"), oval(30, 4, 12, 8, "leaf"), oval(72, 3, 12, 8, "leaf"),
      rect(20, 50, 60, 32, "brown"),
      *[rect(x, 57, 3.5, 25, "yellow") for x in (22, 36, 60.5, 74.5)],
      rect(41, 58, 18, 24, "yellow"), rect(43, 60, 6.5, 22, "brown"), rect(50.5, 60, 6.5, 22, "brown"),
      oval(46.2, 68, 2, 3, "yellow"), oval(53.8, 68, 2, 3, "yellow"), oval(31, 68, 3.5, 5, "brick"), oval(69, 68, 3.5, 5, "brick"),
      *[rect(14 + i * 6, 49, 6, 8, c) for i, c in enumerate(("brick", "yellow", "sky", "leaf", "yellow", "brick", "yellow", "leaf", "sky", "yellow", "brick", "yellow"))],
      rect(12, 45, 76, 5, "yellow"),
      shape("M2 40Q22 38 38 18H62Q78 38 98 40L92 47H8Z", "roof"), line("M38 18H62", 5, "yellow"), line("M38 20Q26 36 12 42M62 20Q74 36 88 42", 2.4, "yellow"),
      oval(50, 13, 3, 4, "yellow"),
      rect(16, 80, 68, 7, "cream"), rect(34, 85, 32, 15, "cream"), line("M34 90H66M34 95H66", 2, "roof"))
about("l23_03", "瑞鳳殿", "瑞鳳殿", "瑞凤殿", "Zuihoden", "ずいほうでん")

def icetree(x, y, k, lean=1):
    """被冰雪包住的針葉樹：一層層下垂的雪，縫裡露出針葉，樹尖往下風處彎"""
    out = [shape(put("M-13 0L-9 -34L4 -52L11 -30L13 0Z", k, x, y, lean < 0), "green")]
    for w, top, bot, dx in ((19, -26, 0, 0), (15, -38, -15, 1), (11, -49, -28, 3), (7, -62, -40, 6)):
        out.append(shape(put(f"M{dx - 2} {top}Q{dx + 3} {top - 2} {dx + 4} {top + 3}Q{dx + w * .7} {(top + bot) / 2} {dx + w} {bot - 2}Q{dx + w} {bot + 2} {dx + w * .6} {bot}Q{dx + w * .35} {bot - 4} {dx} {bot + 1}"
                             f"Q{dx - w * .35} {bot - 4} {dx - w * .6} {bot}Q{dx - w} {bot + 2} {dx - w} {bot - 2}Q{dx - w * .7} {(top + bot) / 2} {dx - 2} {top}Z", k, x, y, lean < 0), "cream"))
        out.append(shape(put(f"M{dx + 3} {top + 3}Q{dx + w * .7} {(top + bot) / 2} {dx + w} {bot - 2}Q{dx + w} {bot + 2} {dx + w * .6} {bot}Q{dx + w * .45} {(top + bot) / 2} {dx + 3} {top + 3}Z", k, x, y, lean < 0), "sky"))
    return out


scene("l23_04", "Sendai", "一群被冰雪包住的樹，像白色大怪物",
      bg("night"),
      line("M-4 16L104 4", 2.2, "sky"), line("M50 10V15", 2.4, "sky"), rect(40, 14, 20, 13, "brick"), rect(43, 17, 6, 5, "cream"), rect(51, 17, 6, 5, "cream"),
      # 雪坡從左下往右上，一整坡都是
      shape("M-2 62Q30 56 58 48T102 34V102H-2Z", "sky"),
      *[p for x, y, k in ((22, 64, .46), (40, 60, .46), (60, 54, .46), (82, 48, .5), (6, 76, .6), (30, 80, .66), (56, 76, .7), (92, 72, .7)) for p in icetree(x, y, k)],
      shape("M-2 88Q30 78 60 84T102 74V102H-2Z", "cream"),
      *icetree(20, 98, 1.05), *icetree(72, 97, 1.2),
      *[oval(x, y, 1.5, 1.5, "cream") for x, y in ((8, 30), (26, 32), (72, 22), (90, 20))])
about("l23_04", "藏王樹冰（宮城、山形）", "藏王樹冰", "藏王树冰", "蔵王の樹氷", "蔵王樹氷", "蔵王ロープウェイ", "Snow Monsters", "Zao Snow Monsters")

scene("l23_05", "Sendai", "火山口裡翡翠綠的圓形湖",
      bg("sky"),
      oval(78, 12, 13, 5, "cream"), oval(67, 9, 8, 4.5, "cream"),
      shape("M-4 36Q10 14 26 20Q40 26 50 44L40 70L-4 84Z", "brown"),
      shape("M22 60L34 42Q46 24 60 28Q80 30 104 48V90H10Z", "cream"),
      shape("M46 34L40 50L52 40L54 56L62 36L70 56L74 38L84 58L86 44L96 62L104 60V48Q80 30 60 28Q52 27 46 34Z", "roof"),
      shape("M8 72Q12 58 34 57Q60 52 82 60Q98 66 92 76Q82 88 52 88Q14 88 8 72Z", "green"),
      shape("M20 68Q32 61 54 62Q70 62 70 66Q58 71 38 71Q22 73 20 68Z", "leaf"),
      shape("M-4 70Q8 72 16 82Q30 90 56 88Q84 88 104 74V104H-4Z", "orange"), line("M20 88L14 98M40 92L36 99M62 92L64 99M84 88L90 96", 2.6, "brick"),
      shape("M-4 82Q8 84 18 94L22 104H-4Z", "leaf"), shape("M104 86Q88 90 80 104H104Z", "leaf"))
about("l23_05", "藏王御釜", "藏王御釜", "御釜", "五色沼（藏王）", "蔵王の御釜", "Okama Crater", "Okama", "Zao Okama")

scene("l23_06", "Sendai", "雪夜小河兩旁的木造老旅館",
      bg("night"),
      shape("M20 66Q34 34 50 34Q66 34 80 66Z", "cream"),
      *[shape(f"M{x} {y}L{x + 5} {y + 13}H{x - 5}Z", "green") for x, y in ((50, 30), (43, 38), (57, 38), (50, 44))],
      shape("M40 62H60L82 100H18Z", "sky"), line("M48 72H54M44 84H52M54 92H62", 2.4, "cream"),
      *mirror(rect(-2, 18, 36, 74, "brown"),
              *[rect(x, y, 8, 9, "yellow") for x in (2, 13, 24) for y in (24, 43, 62)],
              *[line(f"M{x} {y}L{x} {y + 9}", 1.6, "brown") for x in (6, 17, 28) for y in (24, 43, 62)],
              shape("M-4 18L-4 8L28 8L40 18L40 21L-4 21Z", "cream"), rect(-2, 35, 41, 5, "cream"), rect(-2, 54, 41, 5, "cream"),
              shape("M-4 76L36 76L22 104L-4 104Z", "cream")),
      line("M20 78Q50 62 80 78", 6, "brick"), line("M22 68Q50 53 78 68M30 65V74M43 60V69M57 60V69M70 65V74", 2.6, "brick"),
      *mirror(line("M22 68L22 92", 3.2, "roof"), shape("M17 58L27 58L25 69L19 69Z", "orange"), rect(16, 55, 12, 3.5, "roof")),
      *[oval(x, y, 1.6, 1.6, "cream") for x, y in ((46, 8), (56, 13), (44, 24), (57, 27), (64, 6))])
about("l23_06", "銀山溫泉（山形）", "銀山溫泉", "银山温泉", "銀山温泉", "Ginzan Onsen", "Ginzan")


def tanabata(x, y, w, end, ball, strips, dots):
    """一串吹流：上面一顆紙花圓球，接一圈紙筒，下面整排直直垂下的長紙條"""
    n = w * 2 / 5
    out = [line(f"M{x} -4V{y}", 1.8, "brown")]
    out += [rect(round(x - w + i * n, 1), y + 12, round(n + .2, 1), end - y - 12 + (4, -2, 5, 0, 3)[i], strips[i % len(strips)]) for i in range(5)]
    out += [oval(x, y, w + 1, w + 1, ball), rect(x - w, y + w - 3, w * 2, 6, ball), rect(x - w, y + w + 3, w * 2, 5, "yellow")]
    out += [oval(round(x + a * w, 1), round(y + b * w, 1), round(w * .19, 1), round(w * .19, 1), dots)
            for a, b in ((-.3, -.62), (.3, -.62), (-.66, -.12), (0, -.12), (.66, -.12), (-.33, .4), (.33, .4))]
    return out


scene("l23_07", "Sendai", "商店街垂下來的彩色圓球和長紙條",
      bg("cream"),
      rect(0, 0, 100, 14, "sky"), line("M-4 14H104M16 0V12M50 0V12M84 0V12", 2.4, "roof"),
      *tanabata(38, 24, 9, 74, "green", ("leaf", "green"), "cream"), *tanabata(64, 28, 9, 80, "orange", ("orange", "cream", "brick"), "cream"),
      *tanabata(14, 34, 12, 88, "brick", ("brick", "orange", "cream"), "cream"), *tanabata(88, 32, 12, 92, "night", ("night", "sky"), "sky"))
about("l23_07", "仙台七夕吹流", "仙台七夕", "仙台七夕まつり", "七夕吹流", "Sendai Tanabata")


# ---------- 預覽 ----------

def svg(pieces):
    from build import svg_piece
    return '<svg viewBox="0 0 100 100">' + "".join(svg_piece(*p) for p in pieces) + "</svg>"


def page(dark):
    body = ""
    for city in dict.fromkeys(CITY.values()):
        keys = [k for k in SCENES if CITY[k] == city]
        body += f'<h2>{city}　{len(keys)} 張</h2><div class="grid">'
        for k in keys:
            art = svg(SCENES[k])
            body += (f'<div class="cell"><div class="card"><div class="art">{art}</div><b>{NAMES[k]}</b><i>{k}</i></div>'
                     f'<div class="side"><div class="t64">{art}</div><div class="t44">{art}</div></div><p>{LABELS[k]}</p></div>')
        body += "</div>"
    paper, card, ink, sub = ("#000", "#1C1C1E", "#F2F2F2", "#A0A0A6") if dark else ("#F7F4EE", "#fff", "#1D1D1F", "#66666D")
    return f"""<!doctype html><meta charset="utf-8"><style>
body{{margin:0;padding:20px;background:{paper};color:{ink};font-family:"Microsoft JhengHei",sans-serif;width:1160px}}
h2{{font-size:16px;margin:0 0 10px}} .grid+h2{{margin-top:22px}}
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
    from build import CHROME
    import shutil
    box = HERE.parents[2] / ".claude/tmp/l4/shot"   # 自己的暫存夾，不跟別批互蓋，也不佔 C 槽
    box.mkdir(parents=True, exist_ok=True)
    tmp = box / "a.html"
    tmp.write_text(html, "utf8")
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--user-data-dir={box / 'chrome'}",
                    f"--force-device-scale-factor={scale}", f"--window-size={w},{h}", f"--screenshot={png}", tmp.as_uri()],
                   check=True, capture_output=True)
    shutil.rmtree(box, ignore_errors=True)


def check():
    import json
    from scenes import SCENES as seoul
    want = {"l" + r["id"].replace("-", "_") for r in json.loads((HERE / "地標分批.json").read_text("utf8"))["L4"]}
    assert set(SCENES) | set(ALIAS) == want, set(SCENES) ^ want
    assert not set(SCENES) & set(seoul), "代號跟首爾的撞名"
    assert set(SCENES) == set(NAMES) == set(WORDS), "有圖沒寫名稱或比對字"
    assert all(ink in INK for v in SCENES.values() for _, _, ink in v), "用了色票以外的顏色"
    for k, v in SCENES.items():
        for kind, a, _ in v:
            assert kind not in ("shape", "line") or re.fullmatch(r"[MLHVQTCZ\d\s.\-]+", a[0]), (k, a[0])
    words = [w.lower() for v in WORDS.values() for w in v]
    assert len(words) == len(set(words)), "同一個比對字給了兩張圖"


if __name__ == "__main__":
    check()
    shoot(page(False), HERE / "預覽-l4-淺色.png", 1200, 1880)
    shoot(page(True), HERE / "預覽-l4-深色.png", 1200, 1880)
    print(len(SCENES), "張")
