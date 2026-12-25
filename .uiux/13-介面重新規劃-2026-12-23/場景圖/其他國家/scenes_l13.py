# L13 批：巴塞隆納、維也納、佛羅倫斯、威尼斯米蘭、阿姆斯特丹、布達佩斯、瑞士、冰島、葡萄牙、西班牙的真的地標的場景圖座標。
# 格式、顏色、函式都沿用上一層的 scenes.py（那份不改）。
# 跑法：python scenes_l13.py，重出 預覽-l13-淺色.png、預覽-l13-深色.png。還沒進 app。
# 路徑只用大寫 M L H V Q T C Z，之後可以直接交給 build.py 轉 Swift。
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


def house(x, y, w, h, wall, top, rise=6, eye="night"):
    """小房子：x 左邊、y 牆頂、h 牆高，屋頂在牆上面"""
    k = 2 if w >= 9 else 1
    win = [rect(n5(x + (i + 1) * w / (k + 1) - 1.2), n5(y + 3 + j * 6), 2.4, 3, eye) for i in range(k) for j in range(max(1, int((h - 2) // 6)))]
    return [rect(x, y, w, h, wall), shape(f"M{n(x - 1.4)} {n(y + .6)}L{n(x + w / 2)} {n(y - rise)}L{n(x + w + 1.4)} {n(y + .6)}Z", top), *win]


# ---------- 巴塞隆納 ----------

def mask(x, y):
    """往外鼓的骨頭形陽台，後面是窗"""
    return [rect(x - 6, y - 8, 12, 9, "cream"), rect(x - 4.8, y - 7, 4.2, 9, "night"), rect(n5(x + .6), y - 7, 4.2, 9, "night"),
            shape(f"M{x - 8} {y}Q{x} {y - 2.6} {x + 8} {y}Q{x + 8} {y + 6.5} {x} {y + 6.5}Q{x - 8} {y + 6.5} {x - 8} {y}Z", "cream"),
            *[rect(n5(x + k * 4 - 1), n5(y + .8), 2, 3.4, "brown") for k in (-1, 0, 1)]]


scene("l77_03", "L13", "龍背一樣的彩色屋頂，牆上是鼓鼓的陽台",
      bg("orange"),
      rect(0, 40, 13, 60, "yellow"), rect(87, 46, 13, 54, "yellow"),
      rect(13, 34, 74, 62, "sky"),
      shape("M11 39Q11 26 22 27Q34 30 41 21Q52 9 68 15Q86 22 89 39Q70 34 50 36Q30 38 11 39Z", "green"),
      *[oval(x, y, 3.4, 2.7, c) for x, y, c in ((42, 29, "leaf"), (51, 24, "leaf"), (61, 22, "purple"), (71, 25, "purple"), (47, 32, "purple"), (57, 29.5, "leaf"), (67, 30, "leaf"), (78, 31, "purple"))],
      line("M36 26Q41 22 44 18Q54 10 68 14Q82 19 88 34", 4.4, "brick"),
      rect(22, 17, 9, 20, "cream"), dome(26.5, 12, 8, 19, "cream"), line("M26.5 9V2M23.4 5H29.6", 2.4, "cream"), rect(22, 22, 9, 3, "brick"),
      *[oval(x, y, 1.5, 1.5, c) for x, y, c in ((17, 45, "green"), (39, 42, "purple"), (62, 41, "green"), (83, 46, "yellow"), (17, 57, "yellow"), (39, 59, "green"), (61, 58, "purple"), (83, 60, "green"), (40, 50, "yellow"), (61, 49, "yellow"))],
      *[p for y in (48, 63) for x in (28, 50, 72) for p in mask(x, y)],
      rect(13, 73, 74, 23, "cream"),
      oval(27, 81, 8, 5, "night"), oval(50, 80, 11, 5.5, "night"), oval(73, 81, 8, 5, "night"), line("M27 75V87M46 74V87M54 74V87M73 75V87", 2.4, "cream"),
      *[arch(x, 9, 88, 97, "brown") for x in (17, 31, 45.5, 60, 74)],
      rect(0, 96, 100, 4, "roof"))
about("l77_03", "巴特婁之家", "巴特婁之家", "巴特羅之家", "巴特略之家", "巴約之家", "巴特洛公寓", "Casa Batlló", "Casa Batllo")


def finial(x, w, top, base, ink):
    """帶小尖角的尖塔"""
    out = [spike(x, w, top, base, ink)]
    for k in (.45, .7):
        y = top + (base - top) * k
        ww = w * k / 2 + 1.6
        out.append(shape(f"M{n(x - ww)} {n(y)}L{n(x)} {n(y - 5)}L{n(x + ww)} {n(y)}Z", ink))
    return out


scene("l77_04", "L13", "中間一根高尖塔、左右兩座短塔的哥德式教堂",
      bg("pink"),
      rect(0, 54, 9, 40, "orange"), rect(91, 50, 9, 44, "orange"),
      *finial(50, 17, 1, 40, "brown"), rect(41, 34, 18, 14, "brown"),
      *[p for x in (19, 81) for p in (rect(x - 8, 40, 16, 54, "brown"), *finial(x, 11, 16, 41, "brown"), spike(x - 7, 4, 32, 42, "brown"), spike(x + 7, 4, 32, 42, "brown"),
                                      gothic(x - 4.5, 9, 48, 68, "sky"), line(f"M{x} 51V68", 1.6, "brown"), gothic(x - 4, 8, 76, 94, "roof"))],
      spike(33, 5, 26, 48, "brown"), spike(67, 5, 26, 48, "brown"),
      gothic(45, 4, 30, 44, "sky"), gothic(51, 4, 30, 44, "sky"),
      rect(27, 48, 46, 46, "brown"),
      shape("M28 76L50 41L72 76Z", "brown"), line("M29 74L50 42L71 74", 2.6, "cream"),
      gothic(33, 34, 53, 94, "cream"), gothic(37, 26, 60, 94, "orange"), gothic(40.5, 19, 67, 94, "cream"), gothic(44, 12, 74, 94, "brown"),
      line("M11 72H27M73 72H89", 2.4, "cream"), line("M11 45H27M73 45H89", 2, "cream"),
      rect(0, 93, 100, 7, "yellow"))
about("l77_04", "巴塞隆納主教座堂", "巴塞隆納主教座堂", "巴塞隆納大教堂", "巴塞羅那主教座堂", "巴塞羅那大教堂", "聖十字聖歐拉利亞", "哥德區大教堂", "哥德區", "哥特區",
      "Barcelona Cathedral", "Catedral de Barcelona", "Catedral de la Santa Creu", "Barri Gòtic", "Barrio Gótico", "Gothic Quarter")

scene("l77_05", "L13", "從空中看的大足球場，看台圍著綠色草皮",
      bg("leaf"),
      shape("M3 48H97V62Q92 94 50 95Q8 94 3 62Z", "cream"),
      line("M10 66V76M20 72V85M31 76V90M43 78V92M57 78V92M69 76V90M80 72V85M90 66V76", 3, "roof"),
      oval(50, 47, 47, 36, "cream"), oval(50, 47, 43.5, 32.5, "night"),
      ring(50, 47.5, 36.5, 26, 6, "brick"),
      oval(50, 48, 31, 21, "roof"),
      line("M50 14V28M50 68V80M7 47H20M80 47H93M19 23L31 34M81 23L69 34M19 71L31 62M81 71L69 62M33 17L39 29M67 17L61 29M33 77L39 67M67 77L61 67", 2, "cream"),
      shape("M31 35H69L76 61H24Z", "green"),
      line("M33.5 37.5H66.5L72.5 58.5H27.5ZM50 37.5V58.5M32 43H37.5L36 53H29M68 43H62.5L64 53H71", 1.7, "cream"), ring(50, 47.5, 6, 4.2, 1.7, "cream"))
about("l77_05", "諾坎普球場", "諾坎普", "諾坎普球場", "坎普諾", "魯營球場", "Camp Nou", "Nou Camp")

# ---------- 維也納（含薩爾斯堡、哈爾施塔特） ----------

scene("l78_02", "L13", "鵝黃色的長宮殿，窗邊是綠色，前面有噴泉",
      bg("sky"),
      rect(28, 24, 44, 50, "yellow"), rect(0, 36, 100, 38, "yellow"),
      roof(-6, 37, 36, 7, 4, "brick"), roof(70, 37, 36, 7, 4, "brick"),
      rect(26, 22, 48, 4, "cream"), rect(0, 35, 28, 3, "cream"), rect(72, 35, 28, 3, "cream"),
      *[p for x in (30, 40, 60, 70) for p in (spike(x, 4.4, 14, 23, "cream"), oval(x, 17.6, 1.7, 1.5, "cream"))],
      shape("M43 22V16Q50 9 57 16V22Z", "cream"), oval(50, 17, 3.4, 3.4, "brown"), line("M50 17V15.2M50 17H51.4", 1.1, "cream"),
      *[p for x in (3, 14, 78, 89) for y in (42, 57) for p in (rect(x, y, 8, 11, "cream"), rect(x + 1.6, y + 1.4, 4.8, 9.6, "green"))],
      *[p for x in (31, 40.3, 49.7, 59, 0) if x for p in (rect(x, 30, 9.5, 20, "cream"), arch(x + 1.9, 5.8, 32, 50, "green"))],
      line("M0 54H27M73 54H100M28 52H72", 2, "cream"),
      # 兩道往下的弧形樓梯
      shape("M18 74L35 56H65L82 74Z", "cream"), line("M22 72.4L36.4 57.6H63.6L78 72.4", 1.8, "orange"), *[arch(x, 5.4, 63, 74, "brown") for x in (38.6, 47.3, 56)],
      rect(0, 73, 100, 27, "leaf"),
      *[oval(x, 80, 8, 3.4, c) for x, c in ((8, "brick"), (92, "brick"), (24, "green"), (76, "green"))],
      oval(50, 88, 32, 9, "cream"), oval(50, 87.6, 28, 6.6, "night"),
      line("M50 87V79M50 79Q43 77 41 85.6M50 79Q57 77 59 85.6", 2.4, "cream"),
      line("M30 89H37M63 89H70", 2, "sky"))
about("l78_02", "熊布朗宮", "熊布朗宮", "美泉宮", "熊布朗皇宮", "申布倫宮", "Schönbrunn", "Schonbrunn", "Schoenbrunn")

scene("l78_03", "L13", "往內彎的宮殿正面，中間一個大綠圓頂",
      bg("yellow"),
      dome(50, 30, 10, 38, "green"), line("M39.5 37Q40 21 47.6 12M60.5 37Q60 21 52.4 12M50 12V36", 2.2, "leaf"), rect(47.4, 6, 5.2, 6, "orange"), line("M50 6V2", 2, "orange"),
      *[p for x in (11, 89) for p in (dome(x, 21, 9, 30, "green"), line(f"M{x} 11V28", 2, "leaf"), oval(x, 8.6, 2.4, 2.6, "orange"))],
      # 彎進去的牆面
      shape("M-2 26Q22 27 36 40H64Q78 27 102 26V94H-2Z", "cream"),
      line("M-2 28.6Q21 29.6 35 42M102 28.6Q79 29.6 65 42M-2 68Q20 67.4 34 65M102 68Q80 67.4 66 65", 2.6, "orange"),
      *[rect(n5(x if s > 0 else 100 - x - w), y, w, h, "roof") for s in (1, -1) for x, w, y, h in ((3, 5, 37, 9), (13, 4.6, 39, 8.4), (23, 4.2, 43, 7.4), (3, 5, 53, 9), (13, 4.6, 53.6, 8.4), (23, 4.2, 54.4, 7.4))],
      *[arch(n5(x if s > 0 else 100 - x - w), w, t, 90, "roof") for s in (1, -1) for x, w, t in ((2, 7, 73.6), (12.4, 6.4, 74), (22, 5.6, 74.4))],
      # 中間的大門
      rect(33, 37, 34, 55, "cream"), shape("M35 38L50 29L65 38Z", "cream"), line("M33 38.6H67", 2.6, "orange"),
      *[line(f"M{x} 43V60", 2.4, "orange") for x in (36, 44.6, 55.4, 64)], *[rect(x, 45, 4, 12, "roof") for x in (38.4, 48, 57.6)],
      arch(42, 16, 62, 92, "brown"), line("M46 72V90M50 69V90M54 72V90M43 79H57", 1.4, "yellow"), arch(34.4, 5.6, 73, 90, "brown"), arch(60, 5.6, 73, 90, "brown"),
      shape("M-2 92Q50 84 102 92V100H-2Z", "roof"), line("M10 96H26M42 94.6H58M74 96H90", 2.2, "cream"))
about("l78_03", "霍夫堡宮", "霍夫堡", "霍夫堡宮", "霍夫堡皇宮", "西西博物館", "Hofburg", "Sisi Museum")


def belvedere(wall, top, flip=False):
    """上美景宮的輪廓；flip 是水裡的倒影"""
    base, k = (68, 1) if not flip else (73, -.42)

    def y(v): return n(base - v * k)
    out = []
    for x0, x1, h, rise in ((6, 94, 21, 6), (20, 80, 31, 8), (35, 65, 40, 12)):
        out += [shape(f"M{x0} {y(0)}V{y(h)}H{x1}V{y(0)}Z", wall), shape(f"M{x0 - 1.5} {y(h - .5)}L{x0 + 4} {y(h + rise)}H{x1 - 4}L{x1 + 1.5} {y(h - .5)}Z", top)]
    for x in (8, 92):
        out += [shape(f"M{x - 7} {y(0)}V{y(27)}H{x + 7}V{y(0)}Z", wall), shape(f"M{x - 8.4} {y(26.5)}Q{x - 7} {y(39)} {x} {y(41)}Q{x + 7} {y(39)} {x + 8.4} {y(26.5)}Z", top)]
    return out


scene("l78_04", "L13", "白牆綠屋頂的宮殿倒映在水池裡",
      bg("pink"),
      rect(0, 56, 100, 14, "leaf"),
      *belvedere("cream", "green"), *[line(f"M{x} 28V22", 2.2, "yellow") for x in (8, 92)],
      line("M20 53H80M1 54H15M85 54H99", 2, "orange"),
      *[rect(x, y, 4, 9, "night") for x in (6, 90) for y in (44, 58)], *[rect(x, 57, 3.6, 8, "night") for x in (16.4, 80)],
      *[rect(x, y, 3.6, 8.4, "night") for x in (23.6, 29.6, 66.8, 72.8) for y in (41, 57)],
      *[arch(x, 5.6, 32, 47, "night") for x in (38.6, 47.2, 55.8)], *[arch(x, 6.4, 55, 68, "brown") for x in (38.2, 46.8, 55.4)],
      shape("M40 28.6Q50 15 60 28.6Z", "cream"), oval(50, 24.6, 2.4, 2.4, "orange"),
      rect(0, 73, 100, 27, "night"), *belvedere("purple", "green", True), rect(0, 67.6, 100, 5.6, "leaf"),
      line("M4 95H22M34 96H52M66 95H82M20 78H34M64 80H80", 2.4, "sky"))
about("l78_04", "美景宮", "美景宮", "貝爾維第宮", "貝爾維德雷宮", "麗城宮", "觀景宮", "Schloss Belvedere", "Belvedere Palace", "Belvedere Museum", "Upper Belvedere", "Oberes Belvedere")

def chevron(y):
    """屋頂上的一條鋸齒花紋，左右跟著屋頂的斜邊走"""
    a, b = 48 - (y - 17) * .294, 92 + (y - 17) * .294
    return "M" + "L".join(f"{n(a + (b - a) * i / 10)} {y + (0 if i % 2 else 6)}" for i in range(11))


scene("l78_05", "L13", "鋸齒花紋的彩色屋頂和一根高尖塔",
      bg("orange"),
      shape("M36 54L46 20H94L104 54Z", "cream"),
      *[line(chevron(d), 3.4, c) for d, c in ((22, "green"), (29, "roof"), (36, "yellow"), (43, "green"))],
      line("M46 20H92", 3, "roof"),
      rect(34, 54, 66, 38, "cream"), line("M34 55H100", 3, "roof"),
      *[p for x in (47, 66, 85) for p in (shape(f"M{x - 8} 62L{x} 47L{x + 8} 62Z", "cream"), line(f"M{x - 8} 61L{x} 48L{x + 8} 61", 1.8, "roof"), gothic(x - 4.5, 9, 62, 84, "brown"), line(f"M{x} 66V84", 1.5, "cream"))],
      # 南塔
      rect(10, 46, 24, 46, "cream"), rect(13, 30, 18, 20, "cream"), *finial(22, 17, 2, 32, "cream"),
      spike(11.5, 5, 32, 47, "cream"), spike(32.5, 5, 32, 47, "cream"),
      gothic(18, 8, 33, 47, "brown"), gothic(16.5, 11, 53, 72, "brown"), line("M22 56V72", 1.6, "cream"), gothic(17, 10, 78, 92, "brown"),
      line("M10 50H34M10 75H34", 2, "roof"), line("M22 3V1", 2, "yellow"),
      rect(0, 91, 100, 9, "roof"))
about("l78_05", "聖史蒂芬大教堂", "聖史蒂芬大教堂", "聖史蒂芬主教座堂", "聖斯德望主教座堂", "史蒂芬大教堂", "Stephansdom", "St. Stephen's Cathedral", "St Stephen's Cathedral", "Stephansplatz")

scene("l78_06", "L13", "湖邊的尖塔教堂和彩色小屋，後面是高山",
      bg("sky"),
      shape("M-4 70L14 22L26 36L40 8L60 40L70 28L104 70Z", "purple"), shape("M40 8L32 24L38 22L42 28L46 22L49.5 23Z", "cream"), shape("M14 22L9 35L14 32L18 36L20 29Z", "cream"),
      shape("M-2 74V46Q20 42 40 54Q66 58 102 40V74Z", "green"),
      *house(6, 52, 11, 12, "orange", "brown"), *house(22, 54, 11, 10, "cream", "brown"), *house(74, 50, 12, 13, "pink", "brown"), *house(88, 53, 11, 11, "yellow", "brown"),
      *house(-2, 62, 12, 12, "cream", "brick"), *house(12, 63, 12, 11, "yellow", "brown"), *house(27, 62, 12, 12, "brick", "brown", eye="cream"), *house(68, 62, 12, 12, "orange", "brown"), *house(83, 63, 13, 11, "cream", "brick"),
      # 湖邊教堂
      rect(56, 58, 14, 16, "cream"), shape("M54 59L58 50H70L73 59Z", "roof"),
      rect(45, 42, 11, 32, "cream"), spike(50.5, 15, 34, 43, "roof"), spike(50.5, 8, 8, 40, "roof"), oval(50.5, 48, 2.6, 2.6, "night"), gothic(48, 5, 56, 66, "night"), rect(60, 63, 3, 6, "night"),
      rect(0, 73, 100, 27, "night"), line("M0 73H100", 2.6, "leaf"),
      line("M45.6 78.6H64M46.6 83.6H56M48 88.6H54M49.6 93.4H52", 2.4, "cream"), line("M4 82H16M22 87H36M72 80H86M82 87H96M10 94H28M66 95H84", 2.6, "sky"))
about("l78_06", "哈爾施塔特", "哈爾施塔特", "哈修塔特", "Hallstatt", "哈爾施塔特湖", "哈爾施塔特湖區", "哈施塔特", "哈爾施塔特小鎮", "哈修塔特湖", "哈斯達特", "哈爾施塔特天空步道", "Hallstätter See", "Lake Hallstatt", "Hallstatt Skywalk", "Marktplatz Hallstatt")

scene("l78_07", "L13", "山頭上的白色長城堡，山腳是綠圓頂的大教堂",
      bg("yellow"),
      # 山頭和城堡腳下的岩壁
      shape("M-2 64Q4 46 12 41H88Q96 46 102 62V100H-2Z", "green"), shape("M9 40H91L95 47Q87 51 80 47.6Q71 54 61 49Q50 55 40 49Q30 54 21 47.6Q13 51 5 47Z", "roof"),
      # 長長的城牆，中間是最高的方樓
      rect(8, 30, 84, 13, "cream"), *[rect(n5(8 + i * 5.6), 27.4, 3.2, 3.4, "cream") for i in range(4)], *[rect(n5(71.6 + i * 5.6), 27.4, 3.2, 3.4, "cream") for i in range(4)],
      rect(28, 21, 14, 22, "cream"), rect(27, 19, 16, 3, "roof"),
      rect(40, 13, 29, 30, "cream"), shape("M38.6 14L41.6 9H67.4L70.4 14Z", "roof"),
      # 右邊的瞭望塔、左邊的圓堡
      rect(73, 17, 7.6, 24, "cream"), dome(76.8, 9.6, 10, 17.8, "roof"), line("M76.8 11V6", 1.8, "roof"), rect(4, 33, 11, 11, "cream"), rect(3, 31, 13, 3, "roof"),
      *[rect(x, y, 2.6, 4, "brown") for x in (44, 50, 56.4, 62.4) for y in (18, 25.4)], *[rect(x, 34, 2.6, 4, "brown") for x in (20, 47, 53.2, 59.4, 84)], *[rect(x, 25.4, 2.6, 4, "brown") for x in (31, 36)], rect(75.5, 22, 2.6, 4, "brown"),
      # 薩爾斯堡主教座堂
      rect(0, 80, 26, 20, "cream"), rect(74, 80, 26, 20, "cream"), rect(0, 78, 26, 3, "brick"), rect(74, 78, 26, 3, "brick"),
      *[rect(x, 87, 4, 6, "brown") for x in (4, 13, 82, 91)],
      dome(50, 24, 54, 77, "leaf"), rect(47.6, 50, 4.8, 6, "leaf"), line("M50 55V77M43 76Q44 64 48 57M57 76Q56 64 52 57", 1.8, "green"), rect(37, 75, 26, 25, "cream"),
      *[p for x in (31, 69) for p in (rect(x - 7, 68, 14, 32, "cream"), dome(x, 14, 58, 69, "leaf"), rect(x - 2, 54, 4, 6, "leaf"), arch(x - 2.5, 5, 72, 80, "brown"), arch(x - 2.5, 5, 86, 94, "brown"), line(f"M{x - 7} 83H{x + 7}", 1.8, "orange"))],
      shape("M37 80L50 72L63 80Z", "orange"), arch(45, 10, 84, 100, "brown"))
about("l78_07", "薩爾斯堡要塞", "薩爾斯堡要塞", "薩爾茨堡要塞", "薩爾斯堡城堡", "高地薩爾斯堡", "霍亨薩爾斯堡", "薩爾斯堡老城", "薩爾斯堡大教堂", "Hohensalzburg", "Festung Hohensalzburg", "Salzburg Cathedral", "Salzburger Dom")

# ---------- 佛羅倫斯（含比薩、五漁村） ----------

scene("l79_03", "L13", "橋上蓋滿黃色小房子的老石橋",
      bg("sky"),
      rect(0, 40, 100, 24, "green"),
      rect(0, 62, 100, 38, "night"),
      # 橋身和三個扁拱
      shape("M-2 54H102V86H95Q94 64 80 64Q67 64 66 86H63Q62 62 50 62Q38 62 37 86H34Q33 64 20 64Q6 64 5 86H-2Z", "brown"),
      line("M5.4 81Q7 64 20 64Q32 64 33.6 81M37.4 81Q39 62 50 62Q61 62 62.6 81M66.4 81Q68 64 80 64Q93 64 94.6 81", 2.2, "orange"),
      # 橋上的房子
      rect(-2, 26, 40, 28, "yellow"), rect(62, 26, 40, 28, "yellow"), rect(-2, 24, 104, 8, "orange"), rect(-2, 21, 104, 4, "brick"),
      *[rect(x, 26.4, 3, 3.4, "brown") for x in (4, 13, 22, 31, 41, 48.5, 56, 66, 75, 84, 93)],
      rect(38, 32, 24, 22, "cream"), *[arch(x, 5.6, 38, 54, "sky") for x in (40, 47.2, 54.4)],
      *[p for x, y, w, h, c, r in ((-2, 38, 10, 16, "cream", "brick"), (9, 35, 9, 20, "orange", "brown"), (19, 39, 9, 15, "brick", "brown"), (29, 36, 9, 18, "cream", "brown"),
                                   (62, 36, 9, 18, "orange", "brown"), (72, 39, 9, 15, "cream", "brick"), (82, 35, 9, 20, "brick", "brown"), (92, 38, 10, 16, "cream", "brown"))
        for p in (rect(x, y, w, h, c), rect(x - .6, y - 1.6, w + 1.2, 3, r), rect(n5(x + w / 2 - 2), y + 5, 4, 5, "green"))],
      line("M10 92H28M42 90H58M70 94H90M34 96H44", 2.6, "sky"))
about("l79_03", "佛羅倫斯老橋", "佛羅倫斯老橋", "維琪奧橋", "維奇歐橋", "維奇奧橋", "Ponte Vecchio")

scene("l79_04", "L13", "方正的石頭宮殿，屋頂上偏一邊的高鐘塔",
      bg("sky"),
      rect(0, 62, 13, 30, "yellow"), rect(87, 58, 13, 34, "brick"), rect(3, 69, 5, 8, "brown"), rect(91.5, 66, 5, 8, "brown"),
      # 主樓
      rect(17, 54, 66, 38, "orange"), rect(13, 49, 74, 9, "orange"), *[rect(n5(13 + i * 9.77), 44.6, 5.6, 5.4, "orange") for i in range(8)],
      line("M13 58.4H87", 2.4, "brown"), *[rect(n5(17 + i * 8.9), 51.6, 3.8, 3.8, "brown") for i in range(8)],
      *[p for y in (63, 77) for x in (22, 34.4, 46.8, 59.2, 71.6) if not (y == 77 and x == 46.8) for p in (arch(x, 6.4, y, y + 9, "brown"), line(f"M{x + 3.2} {y + 2}V{y + 9}", 1.3, "orange"))],
      line("M17 74H83", 1.8, "yellow"),
      # 塔
      rect(54.4, 20, 11, 30.6, "orange"), rect(51.4, 17, 17, 8, "orange"), *[rect(x, 13.4, 3.8, 4.6, "orange") for x in (51.4, 58, 64.6)],
      line("M51.6 25.6H68.2", 2.2, "brown"), *[rect(x, 19, 2.8, 4, "brown") for x in (54, 58.5, 63)],
      *[rect(x, 7, 2.6, 8, "orange") for x in (55.2, 62)], rect(54, 6, 11.8, 2.6, "orange"), spike(59.9, 11.8, 0, 6.6, "green"),
      oval(59.9, 40.4, 4.4, 4.4, "cream"), line("M59.9 40.4V37.8M59.9 40.4H62", 1.4, "brown"),
      # 大門和上面的藍底山牆
      arch(45, 10, 82.6, 92, "brown"), rect(43.6, 77.4, 12.8, 4.2, "sky"), shape("M41.6 78L50 73.2L58.4 78Z", "cream"),
      rect(0, 91, 100, 9, "brown"), line("M8 96H24M40 96H60M76 96H92", 2, "orange"))
about("l79_04", "領主廣場舊宮", "領主廣場", "佛羅倫斯舊宮", "維琪奧宮", "維奇歐宮", "維奇奧宮", "Palazzo Vecchio", "Piazza della Signoria")

scene("l79_05", "L13", "從山坡上看夕陽下的城市、紅圓頂和河",
      bg("orange"),
      oval(26, 26, 11, 11, "yellow"),
      shape("M-2 46Q18 30 40 40Q66 26 102 40V60H-2Z", "purple"),
      # 遠遠的城市
      rect(0, 48, 100, 14, "brown"), *[rect(x, y, w, 12, "brown") for x, y, w in ((2, 45, 8), (14, 46, 10), (44, 45, 9), (90, 45, 8))],
      rect(30, 28, 4.6, 26, "brown"), rect(28.6, 28, 7.4, 6, "brown"), spike(32.3, 6, 21, 28.6, "brown"),
      rect(56, 42, 32, 14, "cream"), dome(74, 23, 20, 43, "brick"), line("M74 21V42M67.5 42Q68 30 72.4 22M80.5 42Q80 30 75.6 22", 1.6, "cream"), rect(72.6, 14, 2.8, 7, "cream"),
      rect(54, 24, 6, 32, "cream"), line("M57 28V32M57 37V41", 2, "brown"),
      *[rect(x, 51, 2.6, 3, "yellow") for x in (6, 17, 38, 47, 93)], *[arch(x, 3, 47, 53, "brown") for x in (63, 70, 77, 84)],
      # 河和橋
      rect(0, 60, 100, 24, "sky"),
      shape("M-2 61H102V77H98Q97 67 88 67Q79 67 78 77H73Q72 67 62 67Q52 67 51 77H46Q45 67 36 67Q27 67 26 77H21Q20 67 11 67Q2 67 1 77H-2Z", "brick"), line("M-2 62H102", 2.4, "yellow"),
      line("M30 80H42M54 80H66", 2.2, "night"),
      oval(4, 84, 12, 8, "green"), oval(80, 85, 16, 7, "green"), oval(97, 82, 9, 10, "green"),
      # 觀景台的石欄杆和燈
      rect(0, 82, 100, 4, "cream"), *[shape(f"M{x} 85H{x + 5}L{x + 3.6} 90L{x + 5} 95H{x}L{x + 1.4} 90Z", "cream") for x in range(-1, 100, 9)], rect(0, 94, 100, 6, "cream"),
      line("M89 83V66", 2.6, "roof"), oval(89, 63, 4.2, 4.2, "cream"))
about("l79_05", "米開朗基羅廣場", "米開朗基羅廣場", "米開朗琪羅廣場", "米開蘭基羅廣場", "Piazzale Michelangelo", "Piazzale Michelangiolo")

scene("l79_06", "L13", "海邊懸崖上疊在一起的彩色房子",
      bg("sky"),
      shape("M34 60Q54 20 102 12V90H34Z", "green"), line("M66 34Q82 28 100 28M74 42Q88 38 100 40", 2.4, "leaf"),
      shape("M4 90L8 70L16 60L30 58L80 56L102 50V92H4Z", "roof"),
      *house(48, 24, 11, 20, "yellow", "brick", 4), *house(60, 28, 10, 18, "cream", "brick", 4), *house(37, 31, 11, 18, "pink", "brick", 4), *house(71, 34, 11, 18, "orange", "brown", 4),
      *house(26, 40, 11, 20, "orange", "brown", 4), *house(43, 42, 12, 20, "brick", "brown", 4, "cream"), *house(56, 43, 11, 20, "yellow", "brick", 4), *house(68, 47, 12, 17, "pink", "brown", 4), *house(82, 45, 12, 18, "cream", "brick", 4),
      *house(15, 50, 11, 18, "cream", "brick", 4), *house(33, 54, 12, 17, "yellow", "brick", 4), *house(47, 58, 12, 15, "orange", "brown", 4),
      shape("M3 90L10 67.4H29.6L31 70.4H45.4L46.4 72.6H61L64 63.4H102V92H3Z", "roof"),
      line("M16 73L14 81M34 75L33 82M50 77L51 82M68 69L70 81M84 68L83 79", 2.4, "brown"),
      rect(0, 84, 100, 16, "night"), line("M2 85Q12 81 24 85Q38 89 52 85Q66 81 80 85Q92 88 100 85", 2.8, "cream"), line("M8 93H24M40 95H58M74 93H92", 2.6, "sky"))
about("l79_06", "五漁村", "五漁村", "五鄉地", "五村鎮", "馬納羅拉", "韋爾納扎", "里奧馬焦雷", "蒙特羅索", "Cinque Terre", "Manarola", "Vernazza", "Riomaggiore", "Corniglia", "Monterosso al Mare")

# ---------- 威尼斯、米蘭 ----------

scene("l80_02", "L13", "紅磚高鐘樓，旁邊是好幾個圓頂的金色教堂",
      bg("yellow"),
      # 教堂
      *[p for x, w, t in ((44, 15, 41), (94, 15, 41), (56, 17, 37), (82, 17, 37), (69, 22, 30)) for p in (
          dome(x, w, t, 58, "roof"), dome(x, 5, t - 7, t + 1, "roof"), line(f"M{x} {t - 5}V{t - 10}", 1.8, "orange"))],
      rect(37, 56, 65, 36, "cream"),
      *[p for x in (42, 53, 85, 96) for p in (shape(f"M{n(x - 5.6)} 60Q{x - 4} 54 {x} 50Q{x + 4} 54 {n(x + 5.6)} 60Z", "cream"), arch(n5(x - 3.6), 7.2, 57, 66, "night"))],
      shape("M59 62Q62 50 69 45Q76 50 79 62Z", "cream"), arch(62, 14, 52, 66, "brown"), oval(69, 58, 3.6, 3.6, "orange"),
      line("M37 69H100", 3, "orange"),
      *[p for x in (43, 55, 83, 95) for p in (arch(x - 5, 10, 73, 92, "orange"), arch(x - 3, 6, 78, 92, "brown"))], arch(61, 16, 71, 92, "orange"), arch(64, 10, 76, 92, "brown"),
      # 鐘樓
      rect(9, 32, 20, 60, "brick"), line("M14 36V88M19 36V88M24 36V88", 1.6, "orange"),
      rect(7.5, 20, 23, 12, "cream"), *[arch(x, 3.6, 22.4, 32, "brown") for x in (9.6, 14.6, 19.6, 24.6)], rect(7.5, 31, 23, 2.6, "cream"),
      rect(9, 14, 20, 7, "brick"), spike(19, 21, 3, 15, "green"), line("M19 2V6", 2.4, "orange"),
      rect(0, 91, 100, 9, "purple"), line("M6 96H22M36 96H54M68 96H88", 2, "cream"))
about("l80_02", "聖馬可廣場", "聖馬可廣場", "聖馬可大教堂", "聖馬爾谷聖殿", "聖馬可鐘樓", "聖馬可教堂", "聖馬可大殿", "Piazza San Marco", "St. Mark's Square", "St Mark's Square", "Basilica di San Marco", "St. Mark's Basilica", "St Mark's Basilica", "Campanile di San Marco")


def rialto():
    out = []
    for s in (1, -1):
        def X(v): return n(50 - s * v)
        out.append(shape(f"M{X(10)} 24L{X(12)} 20L{X(48)} 39L{X(48)} 60L{X(10)} 41Z", "cream"))
        out.append(line(f"M{X(9)} 19.5L{X(49)} 40.5", 3.4, "brick"))
        for i in range(5):
            x, y = 14.5 + i * 6.8, 31 + i * 3.6
            out.append(shape(f"M{X(x)} {n(35.2 + x * .458)}V{n(y + 1)}Q{X(x)} {n(y - 2)} {X(x + 2.1)} {n(y - 2)}Q{X(x + 4.2)} {n(y - 2)} {X(x + 4.2)} {n(y + 2)}V{n(37.1 + x * .458)}Z", "brown"))
    return out


scene("l80_03", "L13", "水道上一座白色石拱橋，橋上兩排拱廊",
      bg("orange"),
      rect(0, 34, 12, 36, "brick"), rect(88, 34, 12, 36, "brick"),
      rect(0, 66, 100, 34, "green"),
      *rialto(),
      # 橋身的大圓拱
      shape("M-2 56L50 32L102 56V80H90Q86 47 50 47Q14 47 10 80H-2Z", "cream"),
      *rialto(),
      line("M-2 59L46 37H54L102 59", 2.4, "roof"), line("M10 79Q14 47 50 47Q86 47 90 79", 2.4, "roof"),
      # 中間的門廊
      rect(39, 16, 22, 22, "cream"), shape("M36 17L50 7L64 17Z", "cream"), line("M36.5 17L50 7.5L63.5 17Z", 1.8, "brick"), arch(43, 14, 20, 37, "orange"),
      # 橋下的小船
      shape("M30 84Q50 92 70 82Q68 91 58 91H42Q34 91 30 84Z", "brown"), line("M70 83L72 76", 2.6, "brown"), rect(46, 81, 9, 6, "brick"),
      line("M6 88H20M78 90H94M14 96H34M62 97H82", 2.6, "leaf"))
about("l80_03", "里阿爾托橋", "里阿爾托橋", "里亞托橋", "Ponte di Rialto", "Rialto Bridge", "里奧托橋", "利雅托橋", "雷雅托橋", "里亞爾托橋", "里阿爾托市場", "Ponte Rialto", "Rialto Market", "Mercato di Rialto")


def spired(x, base, h, w=4.4):
    return [rect(n5(x - w / 2), base - 4, w, 96 - base, "cream"), spike(x, w + .6, base - h, base - 3, "cream")]


scene("l80_04", "L13", "像山形的白色正面，頂上插滿尖塔的大教堂",
      bg("purple"),
      spike(50, 9, 3, 36, "cream"), rect(47, 24, 6, 14, "cream"), line("M50 8V2", 3, "yellow"),
      *[spike(x, 3.6, t, 50, "cream") for x, t in ((29, 24), (36, 18), (43, 14), (57, 14), (64, 18), (71, 24))],
      shape("M6 92V62L22 52L36 41L50 31L64 41L78 52L94 62V92Z", "cream"),
      *[p for x, b, h in ((7, 62, 20), (21, 53, 21), (36, 43, 20), (64, 43, 20), (79, 53, 21), (93, 62, 20)) for p in spired(x, b, h)],
      line("M7 63V92M21 54V92M36 44V92M64 44V92M79 54V92M93 63V92", 1.8, "pink"),
      line("M9 62L21 54L36 43L50 33L64 43L79 54L91 62", 1.8, "pink"),
      gothic(43.5, 13, 40, 60, "night"), line("M50 45V60M46 53H54", 1.6, "cream"),
      *[gothic(x, 6, 55, 67, "night") for x in (25.5, 68.5)], *[gothic(x, 5, 64, 72, "night") for x in (11.5, 83.5)],
      shape("M41 72L50 63L59 72Z", "pink"), *[shape(f"M{x - 5.5} 78L{x} 71L{x + 5.5} 78Z", "pink") for x in (28.5, 71.5, 14, 86)],
      rect(43, 72, 14, 20, "brown"), *[rect(x - 4, 78, 8, 14, "brown") for x in (28.5, 71.5)], *[rect(x - 3.4, 79, 6.8, 13, "brown") for x in (14, 86)],
      rect(0, 91, 100, 9, "roof"))
about("l80_04", "米蘭大教堂", "米蘭大教堂", "米蘭主教座堂", "米蘭主教堂", "Duomo di Milano", "Milan Cathedral", "Piazza del Duomo Milano")

# ---------- 阿姆斯特丹 ----------


def rijks_tower(x):
    return [rect(x - 9, 28, 18, 46, "brick"), shape(f"M{x - 11} 29L{x - 4} 9H{x + 4}L{x + 11} 29Z", "roof"), line(f"M{x - 3} 9V5M{x + 3} 9V5", 1.8, "roof"), rect(x - 2, 19, 4, 5, "cream"),
            line(f"M{x - 9} 32H{x + 9}M{x - 9} 46H{x + 9}M{x - 9} 60H{x + 9}", 2, "cream"), *[arch(cx, 4.6, y, y + 8.6, "night") for cx in (x - 6.4, x + 1.8) for y in (35, 49)]]


scene("l81_04", "L13", "紅磚博物館，兩座灰色尖頂方塔，前面是水池",
      bg("yellow"),
      rect(-2, 42, 104, 32, "brick"), roof(0, 43, 100, 11, 8, "roof"),
      *[p for x in (8, 92) for p in (rect(x - 10, 38, 20, 36, "brick"), shape(f"M{x - 11} 39L{x - 4} 25H{x + 4}L{x + 11} 39Z", "roof"))],
      line("M0 45H100M0 59H100", 2, "cream"),
      *[arch(x, 4.6, 48.4, 57, "night") for x in (3, 9, 18, 79, 86, 93)], *[arch(x, 4.6, 62.4, 72, "night") for x in (3, 9, 18, 79, 86, 93)],
      rect(40, 34, 20, 40, "brick"), shape("M38 36L50 19L62 36Z", "brick"), line("M38.6 35.6L50 20L61.4 35.6", 2.2, "cream"), oval(50, 30, 3, 3, "yellow"),
      *[arch(x, 5, 40, 55, "night") for x in (41.4, 47.5, 53.6)],
      *rijks_tower(32), *rijks_tower(68),
      *[arch(x, 7.4, 62, 74, "brown") for x in (28.3, 64.3)], arch(41, 8, 60, 74, "brown"), arch(51, 8, 60, 74, "brown"),
      rect(0, 73, 100, 7, "leaf"), rect(0, 79, 100, 21, "sky"), line("M0 79.6H100", 2, "cream"),
      line("M24 84H40M27 89H37M30 94H34M60 84H76M63 89H73M66 94H70", 3, "brick"),
      line("M6 86H16M45 90H55M84 86H95M8 95H20M80 95H94", 2.4, "cream"))
about("l81_04", "阿姆斯特丹國家博物館", "阿姆斯特丹國家博物館", "荷蘭國家博物館", "國立博物館 阿姆斯特丹", "阿姆斯特丹國立美術館", "Rijksmuseum")

# ---------- 布達佩斯 ----------


def turret(x, w, top, wall, base):
    """漁人堡的圓塔，錐形石頂"""
    return [rect(x - w / 2, wall, w, base - wall, "cream"), spike(x, w + 3, top, wall + 1, "cream"), rect(n5(x - w / 2 - 1.5), wall, w + 3, 2.6, "orange"),
            line(f"M{x} {top + 1}V{top - 3}", 1.8, "cream"), *[arch(n5(x + k * w * .26 - 1.6), 3.2, wall + 5, wall + 13, "brown") for k in (-1, 0, 1)]]


scene("l82_02", "L13", "白色石城牆上一座座尖錐頂的圓塔",
      bg("sky"),
      rect(0, 88, 100, 12, "green"),
      *turret(14, 13, 24, 44, 82), *turret(86, 13, 24, 44, 82),
      rect(14, 58, 72, 24, "cream"), line("M20 58H80", 2.4, "orange"), *[arch(x, 5.6, 63, 74, "brown") for x in (22, 30, 64.4, 72.4)],
      *turret(33, 10, 20, 40, 60), *turret(67, 10, 20, 40, 60),
      rect(38, 38, 24, 46, "cream"), *turret(50, 20, 5, 32, 60), line("M41 53H59", 2, "orange"),
      arch(43, 14, 58, 82, "brown"),
      # 往下的階梯和矮牆
      rect(0, 78, 40, 14, "cream"), rect(60, 78, 40, 14, "cream"), *[rect(x, 74.6, 5, 5, "cream") for x in (0, 9, 18, 27, 68, 77, 86, 95)],
      *[arch(x, 5, 83, 92, "orange") for x in (5, 15, 25, 70, 80, 90)],
      shape("M38 80H62L72 100H28Z", "cream"), line("M37 84H63M35 89H65M32 94H68", 2.2, "orange"))
about("l82_02", "漁人堡", "漁人堡", "漁夫堡", "Halászbástya", "Halaszbastya", "Fisherman's Bastion", "Fishermen's Bastion")


def pylon(x):
    return [rect(x - 9, 28, 18, 42, "cream"), rect(x - 11, 24, 22, 5, "cream"), rect(x - 8.5, 20, 17, 5, "cream"), arch(x - 4.4, 8.8, 38, 62, "night"), line(f"M{x - 9} 32H{x + 9}", 1.8, "orange"),
            rect(x - 11, 66, 22, 18, "cream"), line(f"M{x - 11} 72H{x + 11}M{x - 11} 78H{x + 11}", 1.6, "orange")]


scene("l82_03", "L13", "夜裡亮著燈的吊橋，兩座有拱門的石塔",
      bg("night"),
      shape("M-2 60Q20 46 44 56Q70 44 102 58V70H-2Z", "brown"), *[rect(x, y, 2.4, 2.6, "yellow") for x, y in ((8, 58), (34, 57), (50, 58), (57, 57), (90, 57))],
      line("M31 60V46M37 60V49.5M43 60V52M50 60V53M57 60V52M63 60V49.5M69 60V46M13 60V44M7 60V50M1 60V55M87 60V44M93 60V50M99 60V55", 1.6, "yellow"),
      line("M-6 56Q12 48 25 28Q50 78 75 28Q88 48 106 56", 3.2, "yellow"),
      *pylon(25), *pylon(75),
      rect(0, 59, 100, 6, "orange"), line("M0 58.4H100", 2, "cream"),
      *[oval(x, 55, 1.8, 1.8, "cream") for x in (4, 12, 40, 50, 60, 88, 96)],
      rect(0, 82, 100, 18, "sky"), line("M16 88H34M66 88H84M42 86H58M4 95H18M28 95H46M58 95H72M82 95H96", 2.6, "yellow"))
about("l82_03", "塞切尼鏈橋", "塞切尼鏈橋", "塞切尼鍊橋", "布達佩斯鏈橋", "布達佩斯鍊橋", "鏈子橋", "鎖鏈橋", "Széchenyi Chain Bridge", "Szechenyi Chain Bridge", "Széchenyi lánchíd", "Lánchíd")

def steam(x, y, h, w=3, k=.2):
    """從水面往上飄的一縷熱氣，y 是底、h 是高、k 是彎的程度"""
    return line(f"M{n(x)} {n(y)}C{n(x - h * k)} {n(y - h * .2)} {n(x - h * k)} {n(y - h * .3)} {n(x)} {n(y - h * .5)}C{n(x + h * k)} {n(y - h * .7)} {n(x + h * k)} {n(y - h * .8)} {n(x)} {n(y - h)}", w, "cream")


scene("l82_04", "L13", "鵝黃色圓頂宮殿前冒著熱氣的露天溫泉池",
      bg("brick"),
      dome(50, 28, 10, 34, "leaf"), rect(47, 5, 6, 7, "leaf"), line("M42 32Q43 20 48 12M58 32Q57 20 52 12", 1.8, "green"), rect(35, 32, 30, 32, "yellow"), rect(33, 31, 34, 3.4, "cream"),
      rect(0, 42, 100, 24, "yellow"), rect(0, 39.6, 100, 4, "cream"), *[rect(x, 35, 2.6, 5, "cream") for x in (4, 14, 24, 73, 83, 93)],
      *[p for x in (11, 89) for p in (rect(x - 9, 34, 18, 32, "yellow"), rect(x - 10, 32, 20, 3.4, "cream"), dome(x, 16, 20, 33, "leaf"), line(f"M{x} 21V16", 2, "leaf"))],
      *[arch(x, 7, 46, 62, "brown") for x in (7.5, 24, 69, 85.5)], arch(43.5, 13, 40, 64, "brown"), arch(37, 4, 46, 62, "brown"), arch(59, 4, 46, 62, "brown"),
      line("M21 42V64M34 42V64M66 42V64M79 42V64", 2.4, "cream"),
      rect(0, 63, 100, 37, "cream"), shape("M8 72Q8 68 16 68H84Q92 68 92 72L100 100H0Z", "sky"),
      line("M12 80H22M78 80H88M8 92H22M40 96H60M78 92H92", 2.6, "night"),
      # 熱氣
      steam(33, 88, 16, 3.8, .3), steam(50, 92, 20, 4.2, .3), steam(67, 88, 16, 3.8, .3))
about("l82_04", "塞切尼溫泉", "塞切尼溫泉", "塞切尼浴場", "塞切尼溫泉浴場", "塞切尼澡堂", "Széchenyi Baths", "Szechenyi Baths", "Széchenyi Thermal Bath", "Szechenyi Thermal Bath", "Széchenyi gyógyfürdő", "Szechenyi Spa")

# ---------- 瑞士 ----------

scene("l83_04", "L13", "有屋頂的木橋和水裡的八角石塔",
      bg("sky"),
      shape("M-2 54L18 26L30 38L46 18L64 42L82 28L102 50V62H-2Z", "purple"), shape("M46 18L38 28L43 27L47 31L51 26L54.6 29Z", "cream"), shape("M18 26L12 34.5L18 33L24 36L25 33Z", "cream"),
      rect(0, 54, 100, 10, "green"),
      rect(0, 62, 100, 38, "night"),
      # 水塔
      shape("M58 82V34H82V82Z", "cream"), shape("M75 82V34H82V82Z", "orange"), shape("M55 35L68 8L72 8L85 35Z", "brick"), line("M70 9V3", 2, "roof"),
      line("M55 83H85", 2.6, "sky"), rect(55, 33, 30, 3.4, "brown"), *[rect(x, 40, 3, 5, "brown") for x in (61, 68, 77)],
      # 木橋：屋頂、扶手、橋墩
      shape("M-2 56L56 50L102 57V66L56 58L-2 65Z", "brick"), line("M-2 65L56 58.4L102 66.4", 2, "brown"),
      shape("M-2 72L56 66L102 74V82L56 74L-2 80Z", "brown"),
      line("M4 64V73M14 63V72M24 62V71M34 61V70M44 60V69M54 59V68M64 60V69M74 62V71M84 63.6V73M94 65V75", 2.2, "brown"),
      line("M8 78V92M28 76V90M48 74V88M66 75V89M86 78V92", 3.4, "brown"),
      *[oval(x, y, 3, 2.5, c) for x, y, c in ((2, 73, "pink"), (9, 72.4, "yellow"), (16, 71.6, "pink"), (23, 71, "orange"), (30, 70, "pink"), (37, 69.4, "yellow"), (44, 68.8, "pink"), (51, 68, "orange"), (58, 68, "pink"), (65, 69, "yellow"), (72, 70.4, "pink"), (79, 71.6, "orange"), (86, 72.8, "pink"), (93, 74, "yellow"), (100, 75, "pink"))],
      line("M12 96H30M38 94H56M70 96H92", 2.6, "sky"))
about("l83_04", "卡貝爾橋", "卡貝爾橋", "卡佩爾橋", "卡佩爾木橋", "教堂橋 琉森", "琉森木橋", "盧塞恩廊橋", "琉森花橋", "Kapellbrücke", "Kapellbrucke", "Chapel Bridge")

scene("l83_05", "L13", "雪山岩峰上的觀景台，屋頂有銀色圓頂",
      bg("night"),
      shape("M-2 70L22 34L40 60L46 92H-2Z", "sky"), shape("M22 34L10 52L18 50L22 58L30 52L34 51Z", "cream"),
      # 岩峰
      shape("M18 100L34 70L42 58H82L90 72L102 84V100Z", "roof"),
      line("M46 62L40 80M58 62L56 84M70 62L74 82", 2.6, "brown"),
      shape("M42 58L34 70L22 92L31 84L35 76L41 72L47 58Z", "cream"), shape("M80 58H82L90 72L102 84V89L92 82L85 76L80 68L76 58Z", "cream"),
      # 觀景台建築
      rect(38, 53, 50, 6, "orange"), line("M37 47V54M45 47V54M81 47V54M89 47V54M36 47H46M80 47H90", 1.8, "cream"),
      rect(46, 32, 34, 22, "cream"), rect(46, 41, 34, 5.4, "sky"), line("M52 41V46M58 41V46M64 41V46M70 41V46M76 41V46", 1.6, "roof"),
      *[rect(x, 48.6, 4, 5, "roof") for x in (50, 60, 70)], rect(43, 31, 40, 3.4, "roof"), rect(50, 23, 20, 9, "cream"),
      dome(60, 19, 8, 25, "sky"), line("M60 9V24", 2, "roof"), rect(50, 23, 20, 2.6, "roof"),
      # 氣象天線
      line("M77 31V11M75.2 15H78.8M74 19.4H80M72.6 24H81.4", 1.8, "cream"),
      shape("M-2 84Q16 74 32 82Q50 92 70 88Q88 86 102 90V100H-2Z", "cream"), line("M8 92Q22 86 36 92M60 95Q74 91 88 95", 2.4, "sky"))
about("l83_05", "少女峰車站", "少女峰車站", "少女峰觀景台", "斯芬克斯觀景台", "歐洲屋脊", "歐洲之巔", "Jungfraujoch", "Top of Europe", "Sphinx Observatory", "Sphinx Observation")

# ---------- 冰島 ----------


scene("l84_03", "L13", "黑色火山岩圍著的淺藍色溫泉湖，水面冒白煙",
      bg("pink"),
      shape("M-2 44L20 28H32L54 44Z", "purple"), shape("M50 46L74 30L102 46Z", "purple"),
            shape("M-2 48Q6 38 14 43Q22 36 32 42Q42 38 50 44Q60 38 70 43Q80 36 88 42Q96 38 102 44V60H-2Z", "roof"),
      shape("M-2 56Q20 50 50 53Q80 50 102 56V100H-2Z", "sky"),
      line("M12 74Q21 71 30 74M68 73Q78 70 88 73M38 87Q48 84 58 87", 3, "cream"),
      # 前面的岩石
      shape("M-2 100V78Q6 72 13 79Q21 78 24 87Q32 90 33 100Z", "roof"), shape("M102 100V72Q92 68 86 77Q77 77 75 86Q66 89 65 100Z", "roof"),
      line("M-2 78Q6 72 13 79Q21 78 24 87Q32 90 33 100M102 72Q92 68 86 77Q77 77 75 86Q66 89 65 100", 2.6, "cream"),
      shape("M36 74Q38 66 45 68Q53 64 57 71Q63 72 61 77H36Z", "roof"), line("M35 77.6H62", 3, "cream"),
      steam(24, 66, 40, 4.4), steam(49, 62, 48, 5), steam(74, 66, 40, 4.4))
about("l84_03", "藍湖溫泉", "藍湖溫泉", "冰島藍湖", "藍潟湖", "藍色潟湖", "Blue Lagoon Iceland", "Blue Lagoon", "Bláa lónið")


def hallgrim():
    out = []
    for i in range(8, 0, -1):
        top = [30, 40, 49, 57, 64, 70, 75, 79][i - 1]
        for s in (-1, 1):
            x = 50 + s * (8 + (i - 1) * 4.6)
            x0 = x if s > 0 else x - 4.8
            out += [rect(n5(x0), top, 4.8, 92 - top, "cream"), line(f"M{n(x0 if s < 0 else x0 + 4.8)} {top + 1}V92", 1.4, "roof")]
    return out


scene("l84_04", "L13", "像玄武岩柱往兩邊階梯狀展開的白色尖塔教堂",
      bg("night"),
      *hallgrim(),
      shape("M41 92V30L44 22L47 18V12L50 4L53 12V18L56 22L59 30V92Z", "cream"), line("M50 6V1M48 3H52", 1.6, "yellow"),
      line("M45.4 25V68M54.6 25V68", 1.4, "roof"), *[rect(48.4, y, 3.2, 6, "night") for y in (18,)], *[rect(48.6, y, 2.8, 5, "roof") for y in (40, 48, 56)],
      oval(50, 32, 4, 4, "roof"), oval(50, 32, 2.4, 2.4, "yellow"),
      gothic(44, 12, 64, 92, "roof"), gothic(46.4, 7.2, 70, 92, "yellow"),
      rect(0, 91, 100, 9, "leaf"), shape("M43 91H57L64 100H36Z", "cream"),
      *[oval(x, y, 1.3, 1.3, "cream") for x, y in ((12, 16), (26, 30), (80, 12), (90, 34), (70, 28), (8, 46))])
about("l84_04", "哈爾格林姆教堂", "哈爾格林姆教堂", "哈爾格林姆斯教堂", "哈爾格林姆大教堂", "雷克雅維克大教堂", "Hallgrímskirkja", "Hallgrimskirkja")


def basalt():
    """一根根高低不同的六角石柱"""
    tops = [22, 15, 9, 14, 23, 31, 38, 46, 53, 60, 66, 71]
    out = []
    for i, t in enumerate(tops):
        x = -3 + i * 5.6
        out += [rect(n5(x), t + 2, 6, 90 - t, "brown"), shape(f"M{n(x)} {t + 2}L{n(x + 1.6)} {t}H{n(x + 4.4)}L{n(x + 6)} {t + 2}L{n(x + 4.4)} {t + 4}H{n(x + 1.6)}Z", "purple"), line(f"M{n(x + 5.8)} {t + 4}V88", 1.6, "roof")]
    return out


scene("l84_05", "L13", "黑沙灘上一根根的六角石柱，海裡立著尖岩",
      bg("yellow"),
      rect(0, 56, 100, 30, "sky"),
      shape("M66 60L70 40L73 36L77 48L80 60Z", "roof"), shape("M80 60L84 30L87 26L90 38L95 60Z", "roof"), shape("M58 60L60 50L63 48L65 60Z", "roof"),
      line("M58 61H98", 2.2, "cream"), line("M74 68H92M66 74H80", 2.4, "night"),
      shape("M-2 82Q30 76 60 79Q84 80 102 74V100H-2Z", "cream"),
      *basalt(),
      shape("M-2 87Q30 80 62 84Q86 86 102 80V100H-2Z", "roof"), *[oval(x, y, 2.4, 1.6, "brown") for x, y in ((16, 92), (34, 90), (52, 94), (70, 91), (86, 94), (92, 88))])
about("l84_05", "雷尼斯黑沙灘", "雷尼斯黑沙灘", "雷尼斯夫拉", "雷尼斯法拉", "冰島黑沙灘", "維克黑沙灘", "黑沙灘 維克", "雷尼斯岩", "Reynisfjara", "Reynisdrangar", "Vik Black Sand Beach", "Black Sand Beach Iceland")

scene("l84_06", "L13", "湖面漂著藍白色大冰塊，後面是冰河",
      bg("orange"),
      shape("M-2 46L16 18L28 32L42 14L56 32L72 20L102 46Z", "roof"),
      shape("M30 47Q34 34 42 27Q54 34 58 26Q72 34 78 47Z", "cream"), line("M42 32L38 46M50 34V46M58 32L64 46", 1.8, "sky"),
      rect(0, 45, 100, 55, "night"),
      shape("M6 50L12 43H26L32 50Z", "cream"), shape("M72 50L78 42L88 44L94 50Z", "cream"),
      # 大冰塊
      shape("M16 74L24 52L33 45L41 54L50 50L60 62L64 74Z", "cream"), shape("M33 45L41 54L38 74H30L28 60Z", "sky"), shape("M50 50L60 62L64 74H52L48 62Z", "sky"),
      shape("M20 77H60L52 88L40 92L28 86Z", "purple"),
      shape("M66 84L72 68L80 62L88 72L96 84Z", "cream"), shape("M80 62L88 72L96 84H84L79 72Z", "sky"), shape("M70 87H92L84 95H76Z", "purple"),
      shape("M2 90L7 82L14 80L20 90Z", "cream"), shape("M14 80L20 90H13L11 84Z", "sky"),
      line("M4 66H12M70 56H84M28 96H46M56 98H66", 2.4, "sky"))
about("l84_06", "傑古沙龍冰河湖", "傑古沙龍", "傑古沙龍冰河湖", "傑古沙隆", "冰島冰河湖", "鑽石冰沙灘", "鑽石沙灘", "Jökulsárlón", "Jokulsarlon", "Glacier Lagoon", "Diamond Beach Iceland")

# ---------- 里斯本、波多 ----------


def bartizan(x, y, w):
    """瓜稜小圓頂的角塔"""
    return [rect(n5(x - w / 2), y, w, 11, "cream"), dome(x, w + 1.4, y - 7, y + .6, "cream"), line(f"M{x} {y - 6}V{y - 9.6}", 1.6, "cream"), line(f"M{x} {y - 6}V{y - 1}", 1.2, "orange"),
            shape(f"M{n(x - w / 2)} {y + 10.6}H{n(x + w / 2)}L{x} {y + 16}Z", "cream"), rect(n5(x - 1.2), y + 3, 2.4, 5, "brown")]


scene("l85_02", "L13", "站在河邊的白色石塔，四角是小圓頂的崗亭",
      bg("orange"),
      oval(84, 20, 8, 8, "yellow"),
      rect(0, 72, 100, 28, "night"),
      # 塔身
      rect(26, 24, 34, 60, "cream"), rect(23, 32, 40, 6, "cream"), *[rect(n5(27.6 + i * 6.7), 28, 4, 5, "cream") for i in range(5)],
      rect(30, 12, 26, 16, "cream"), *[rect(n5(29.6 + i * 6), 8.6, 4, 4, "cream") for i in range(5)],
      *[p for x in (30, 56) for p in bartizan(x, 11, 5.4)],
      *[p for x in (24, 62) for p in bartizan(x, 27, 6.4)],
      *[arch(x, 4.6, 17, 25, "brown") for x in (36, 44.6)], line("M24 38.4H62", 2, "orange"),
      rect(30, 48, 26, 9, "orange"), *[arch(x, 4.4, 42, 52, "brown") for x in (31.4, 37.6, 43.8, 50)], line("M29 53H57", 2.6, "cream"),
      # 前面的稜堡
      rect(12, 66, 76, 22, "cream"), *[rect(x, 62, 5, 5, "cream") for x in (20, 29, 38, 47.5, 57, 66, 75)], line("M17 71H83", 2.2, "orange"),
      *[arch(x, 5, 76, 84, "brown") for x in (21.5, 34.5, 47.5, 60.5, 73.5)], *bartizan(12, 60, 7), *bartizan(88, 60, 7),
      shape("M4 88H96L100 92H0Z", "yellow"), line("M8 96H28M42 96H60M74 96H94", 2.6, "sky"))
about("l85_02", "貝倫塔", "貝倫塔", "貝林塔", "貝倫區", "Torre de Belém", "Torre de Belem", "Belém Tower", "Belem Tower")


def eiffel_bridge():
    """拱圈裡的斜桿"""
    import math as m
    d = ""
    pts = []
    for i in range(13):
        a = m.pi * i / 12
        pts.append((50 - 41 * m.cos(a), 78 - 46 * m.sin(a), 50 - 34 * m.cos(a), 78 - 36 * m.sin(a)))
    for i, (a, b, c, e) in enumerate(pts[:-1]):
        a2, b2, c2, e2 = pts[i + 1]
        d += f"M{n(c)} {n(e)}L{n(a2)} {n(b2)}" if i % 2 else f"M{n(a)} {n(b)}L{n(c2)} {n(e2)}"
    return d


scene("l85_03", "L13", "上下兩層橋面的大鐵拱橋，橋下是河邊彩色房子",
      bg("yellow"),
      shape("M-2 46Q10 40 18 60V84H-2Z", "green"), shape("M102 40Q88 38 82 58V84H102Z", "green"),
      *house(18, 60, 9, 18, "brick", "brown", 4, "cream"), *house(27, 56, 9, 22, "cream", "brick", 4), *house(36, 61, 9, 17, "orange", "brown", 4), *house(45, 57, 9, 21, "sky", "brick", 4), *house(54, 61, 9, 17, "cream", "brown", 4), *house(63, 57, 9, 21, "pink", "brick", 4), *house(72, 61, 9, 17, "orange", "brown", 4),
      rect(0, 78, 100, 22, "night"),
      # 橋
      line("M8 80Q8 32 50 32Q92 32 92 80", 3.4, "roof"), line("M15 80Q16 42 50 42Q84 42 85 80", 3, "roof"), line(eiffel_bridge(), 1.6, "roof"),
      line("M14 28V56M24 28V42M76 28V42M86 28V56", 2.4, "roof"), line("M36 44V72M64 44V72", 1.6, "roof"),
      rect(0, 24, 100, 6, "roof"), rect(6, 70, 88, 4.6, "roof"),
      rect(0, 72, 12, 14, "cream"), rect(88, 72, 12, 14, "cream"), line("M0 78H12M88 78H100", 1.6, "orange"),
      # 上層的電車
      rect(30, 13, 38, 10, "cream"), rect(33, 15.4, 32, 4, "night"), rect(30, 20.4, 38, 2.6, "brick"), rect(47.6, 14, 2.8, 8, "cream"), line("M0 23.8H100", 2, "brown"),
      line("M18 86H36M52 84H72M20 95H34M44 93H62M74 95H90", 2.6, "sky"))
about("l85_03", "路易一世大橋", "路易一世", "路易一世橋", "路易一世大橋", "路易斯一世", "波多鐵橋", "Ponte Dom Luís", "Ponte de Dom Luís", "Ponte Luís I", "Dom Luis I Bridge", "Dom Luís I Bridge", "Luís I Bridge", "Luis I Bridge")

# ---------- 馬德里、安達魯西亞 ----------


def crenel(x, y, w, ink, k):
    s = w / (2 * k - 1)
    return [rect(n5(x + i * 2 * s), y - 3.4, n5(s), 4, ink) for i in range(k)]


scene("l86_02", "L13", "雪山前的紅色方塔宮殿，立在長滿樹的山丘上",
      bg("sky"),
      shape("M-2 44L14 24L26 32L42 12L58 28L72 16L102 40V56H-2Z", "purple"), shape("M42 12L26 32L32 31L38 36L44 29L50 34L58 28Z", "cream"), shape("M72 16L58 28L64 29L70 26L76 31L86 27Z", "cream"), shape("M14 24L4 37L12 35L18 38L26 32Z", "cream"),
      rect(4, 50, 92, 20, "orange"), *crenel(4, 50, 92, "orange", 12),
      # 右邊的文藝復興方樓、左邊的堡壘
      rect(4, 38, 14, 30, "brick"), *crenel(4, 38, 14, "brick", 3), rect(20, 44, 11, 24, "orange"), *crenel(20, 44, 11, "orange", 3),
      rect(36, 32, 22, 38, "brick"), *crenel(36, 32, 22, "brick", 4), *[arch(x, 4, 48, 57, "brown") for x in (39, 45, 51)], *[rect(x, 38, 2.6, 4, "brown") for x in (40, 45.7, 51.4)],
      rect(62, 48, 18, 20, "cream"), roof(60, 49, 22, 6, 4, "brown"), *[arch(x, 3.6, 54, 63, "brown") for x in (64, 69.4, 74.8)],
      rect(84, 40, 12, 30, "brick"), *crenel(84, 40, 12, "brick", 3), rect(88.6, 47, 3, 6, "brown"), rect(9.4, 45, 3, 6, "brown"),
      *[shape(f"M{x} {t}Q{x + 4.4} {t + 9} {x + 3.4} {t + 20}H{x - 3.4}Q{x - 4.4} {t + 9} {x} {t}Z", "green") for x, t in ((20, 54), (60, 57), (82, 52))],
      shape("M-2 72Q14 60 30 67Q44 61 58 68Q74 60 88 67Q96 64 102 68V100H-2Z", "green"),
      *[shape(f"M{x} {t}Q{x + 5} {t + 8} {x + 3.6} {t + 16}H{x - 3.6}Q{x - 5} {t + 8} {x} {t}Z", "leaf") for x, t in ((10, 73), (28, 70), (46, 72), (64, 71), (82, 72), (97, 74), (1, 84), (19, 82), (37, 83), (55, 83), (73, 82), (90, 84))])
about("l86_02", "阿爾罕布拉宮", "阿爾罕布拉", "阿罕布拉", "阿蘭布拉宮", "紅宮 格拉納達", "赫內拉利費宮", "Alhambra", "Generalife", "Mirador de San Nicolás")

scene("l86_03", "L13", "半圓形的磚紅宮殿，兩端是高塔，運河上有彩磚橋",
      bg("leaf"),
      # 弧形長廊
      shape("M12 40Q50 30 88 40V72Q50 60 12 72Z", "orange"), line("M12 40Q50 30 88 40", 3.6, "brick"),
      *[arch(x, 4.6, t, t + 13, "brown") for x, t in ((20, 48.5), (27, 47.5), (34, 46.6), (61.4, 46.6), (68.4, 47.5), (75.4, 48.5))],
      rect(41, 26, 18, 38, "orange"), rect(39, 25, 22, 3, "brick"), shape("M42 26L50 18L58 26Z", "brick"), arch(44.6, 10.8, 40, 64, "brown"), *[rect(x, 31, 3, 5, "brown") for x in (43.4, 48.5, 53.6)],
      # 兩端的塔
      *[p for x in (11, 89) for p in (rect(x - 8, 30, 16, 46, "brick"), rect(x - 9.4, 29, 18.8, 3, "cream"), rect(x - 6, 17, 12, 13, "orange"), arch(x - 2.4, 4.8, 19.6, 29, "brown"), rect(x - 7, 16, 14, 2.6, "cream"),
                                      dome(x, 9, 7, 17, "sky"), line(f"M{x} 8V2", 2, "cream"), arch(x - 3, 6, 38, 50, "brown"), arch(x - 3, 6, 58, 72, "brown"), line(f"M{x - 8} 54H{x + 8}", 2, "cream"))],
      # 廣場和運河
      shape("M-2 78Q50 62 102 78V100H-2Z", "yellow"), shape("M-2 86Q50 70 102 86V100H-2Z", "night"), line("M-2 85Q50 69 102 85", 2.8, "cream"),
      # 彩磚拱橋
      shape("M24 96Q30 72 50 72Q70 72 76 96H66Q62 84 50 84Q38 84 34 96Z", "cream"), line("M27 88Q33 75 50 75Q67 75 73 88", 3.4, "sky"),
      *[oval(x, y, 1.6, 1.6, "orange") for x, y in ((30, 84), (36, 78.6), (43, 75.8), (50, 75), (57, 75.8), (64, 78.6), (70, 84))],
      line("M4 93H18M82 93H96M42 95H58", 2.6, "sky"))
about("l86_03", "塞維亞西班牙廣場", "塞維亞西班牙廣場", "塞維利亞西班牙廣場", "西班牙廣場 塞維亞", "西班牙廣場 塞維利亞", "Plaza de España Sevilla", "Plaza de España de Sevilla", "Plaza de España Seville", "Plaza de Espana Sevilla")

scene("l86_04", "L13", "四方廣場裡的紅色長樓，兩支細長的灰色尖塔",
      bg("sky"),
      *[p for x in (27, 73) for p in (rect(x - 6, 24, 12, 12, "brick"), rect(x - 7, 22.6, 14, 3, "cream"), shape(f"M{x - 6} 23L{x - 3} 17H{x + 3}L{x + 6} 23Z", "roof"), rect(x - 2.6, 11, 5.2, 7, "roof"), spike(x, 5, -2, 12, "roof"))],
      roof(-6, 37, 112, 8, 5, "roof"), *[p for x in (6, 16, 37, 45.6, 54.4, 63, 84, 94) for p in (shape(f"M{x - 3} 37V32.6L{x} 29.6L{x + 3} 32.6V37Z", "cream"), rect(x - 1.1, 33, 2.2, 3.4, "brown"))],
      rect(0, 36, 100, 46, "brick"), rect(20, 36, 60, 46, "orange"), line("M0 37H100M0 50H100M0 63.4H100", 2.4, "cream"),
      *[p for y in (40, 53) for x in (4, 12, 23, 31, 39, 47.6, 56.4, 64.4, 72.4, 84, 92) for p in (rect(x, y, 4.4, 8, "cream"), rect(x + 1, y + 1, 2.4, 7, "brown"))],
      *[arch(x, 7, 66.4, 82, "brown") for x in (2.5, 11.5, 21.5, 31, 41, 51.4, 61.5, 71.4, 81.5, 90.6)],
      rect(0, 80, 100, 20, "yellow"), line("M10 82L-2 92M34 82L26 100M66 82L74 100M90 82L102 92M0 90H100", 1.8, "orange"),
      # 廣場上的路燈
      line("M50 92V60M43 64H57", 2.6, "roof"), oval(43, 61, 3, 3.4, "yellow"), oval(57, 61, 3, 3.4, "yellow"), oval(50, 57, 3, 3.4, "yellow"), rect(45, 90, 10, 4, "roof"))
about("l86_04", "馬德里主廣場", "馬德里主廣場", "馬約爾廣場 馬德里", "馬德里馬約爾廣場", "馬約廣場", "Plaza Mayor Madrid", "Plaza Mayor de Madrid", "Casa de la Panadería")


# ---------- 預覽 ----------

CITIES = {"77": "巴塞隆納", "78": "維也納（含薩爾斯堡・哈爾施塔特）", "79": "佛羅倫斯（含比薩・五漁村）", "80": "威尼斯・米蘭", "81": "阿姆斯特丹", "82": "布達佩斯",
          "83": "瑞士（因特拉肯・琉森・策馬特）", "84": "冰島", "85": "里斯本・波多", "86": "馬德里・安達魯西亞"}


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
    box_root = HERE.parents[3] / ".claude/tmp/l13"  # C 槽空間少，暫存放專案這邊
    box_root.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=box_root, ignore_cleanup_errors=True) as box:
        tmp = Path(box) / "l13.html"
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
    shoot(page(False), HERE / "預覽-l13-淺色.png", 1200, 2420)
    shoot(page(True), HERE / "預覽-l13-深色.png", 1200, 2420)
    print(len(SCENES), "張")
