# 地標第 2 批 36 張：曼谷、香港、札幌、福岡、京都（都含周邊）。格式跟上一層的 scenes.py 一樣（100×100，由下往上疊）。
# 代號 l<城市號>_<地標號>，對應 地標分批.json 的 L2。還沒進 app。
# 改完在這個資料夾跑 `python scenes_l2.py`，重出 預覽-l2-淺色.png、預覽-l2-深色.png。
# 不畫人、不畫佛像神像的臉、不寫字、不放商標和國旗；只用 scenes.py 的 INK 那十個顏色。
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
NAMES = {}
WORDS = {}
ALIAS = {}    # 這一批沒有共用的


def scene(key, file, label, *pieces):
    SCENES[key] = list(pieces)
    LABELS[key] = label
    FILES[key] = file


def n(v):
    return f"{round(v, 1):g}"


def palm(x, base, top, ink="green", trunk="brown", s=1.0):
    """棕櫚樹：樹幹加六片垂葉"""
    d = "".join(f"M{n(x)} {n(top)}Q{n(x + dx * .6 * s)} {n(top + dy1 * s)} {n(x + dx * s)} {n(top + dy2 * s)}"
                for dx, dy1, dy2 in ((-11, -6, 5), (11, -6, 5), (-9, -11, -4), (9, -11, -4), (-6, 1, 11), (6, 1, 11)))
    return [line(f"M{n(x)} {n(base)}V{n(top)}", 2.6 * s, trunk), line(d, 3 * s, ink)]


def pine(x, base, h, w, ink="green"):
    """針葉樹：兩層三角"""
    return [rect(n_(x - 1.2), n_(base - h * .2), 2.4, n_(h * .2), "brown"),
            shape(f"M{n(x)} {n(base - h)}L{n(x + w * .38)} {n(base - h * .5)}H{n(x - w * .38)}Z"
                  f"M{n(x)} {n(base - h * .75)}L{n(x + w * .5)} {n(base - h * .14)}H{n(x - w * .5)}Z", ink)]


def n_(v):
    return round(v, 1)


# ---------- 曼谷 ----------

def chedi(x, top, base, w, ink, band):
    """臥佛寺的尖佛塔：階梯狀的底座、一圈一圈收上去、細長塔尖"""
    h = base - top
    y = lambda k: n(top + h * k)  # noqa: E731
    p = lambda k: n(x + w * k)    # noqa: E731
    return [
        shape(f"M{n(x)} {y(0)}L{p(.07)} {y(.3)}L{p(.17)} {y(.46)}L{p(.23)} {y(.58)}H{p(-.23)}L{p(-.17)} {y(.46)}L{p(-.07)} {y(.3)}Z", ink),
        shape(f"M{p(-.3)} {y(.58)}H{p(.3)}V{y(.68)}H{p(.38)}V{y(.8)}H{p(.46)}V{y(1)}H{p(-.46)}V{y(.8)}H{p(-.38)}V{y(.68)}H{p(-.3)}Z", ink),
        line(f"M{p(-.1)} {y(.36)}H{p(.1)}M{p(-.17)} {y(.47)}H{p(.17)}M{p(-.28)} {y(.59)}H{p(.28)}M{p(-.36)} {y(.7)}H{p(.36)}", 2, band),
        *[oval(n_(x + w * k), n_(top + h * .86), 1.7, 1.7, band) for k in (-.28, 0, .28)]]


scene("l06_01", "Bangkok", "金色佛塔和橘綠色層疊屋頂的王宮",
      bg("sky"),
      # 後面的細長金塔尖
      shape("M58 10L60.5 30L64 42H52L55.5 30Z", "yellow"), shape("M84 14L86 32L89 42H79L82 32Z", "yellow"),
      # 三層疊起來的屋頂：綠邊、橘心
      shape("M34 73L42 57H100V73Z", "green"), shape("M43 68L46.5 61H100V68Z", "orange"),
      shape("M42 59L50 43H94L102 59Z", "green"), shape("M51 54L54.5 47H89.5L93 54Z", "orange"),
      shape("M52 45L60 29H84L92 45Z", "green"), shape("M61 40L64.5 33H79.5L83 40Z", "orange"),
      line("M60 29Q57 26 58 22M84 29Q87 26 86 22M50 43Q46 41 45 37M94 43Q98 41 98 37", 2.4, "yellow"),
      rect(42, 73, 58, 12, "cream"), *[rect(x, 76, 5, 7, "brown") for x in (52, 64, 76, 88)],
      # 金色鐘形佛塔
      shape("M23 5L25.5 32L28 40Q29 53 38 64H8Q17 53 18 40L20.5 32Z", "yellow"),
      rect(5, 63, 36, 7, "yellow"), rect(1, 70, 44, 15, "yellow"),
      line("M19 38H27M17 47H29M9 64H37M3 71H43", 2.6, "orange"),
      # 白色宮牆
      rect(0, 85, 100, 15, "cream"), rect(0, 84, 100, 3, "roof"), rect(0, 95, 100, 5, "leaf"))

scene("l06_03", "Bangkok", "四座貼滿彩色瓷片的尖佛塔",
      bg("orange"),
      *chedi(38, 14, 82, 26, "cream", "brick"), *chedi(64, 14, 82, 26, "yellow", "brick"),
      *chedi(14, 4, 88, 32, "green", "yellow"), *chedi(87, 4, 88, 32, "night", "sky"),
      rect(0, 85, 100, 15, "cream"), shape("M0 80H100V87H0Z", "brick"), line("M0 88H100", 2, "green"))

scene("l06_04", "Bangkok", "表面像被咬掉一圈方塊的玻璃高樓",
      bg("yellow"),
      rect(0, 74, 18, 26, "brick"), rect(84, 66, 16, 34, "brick"), rect(16, 84, 13, 16, "orange"), rect(72, 82, 14, 18, "orange"),
      # 樓身：右邊上段、左邊下段各被咬掉一塊，邊緣是階梯狀的方塊
      shape("M30 4H70V22H64V28H58V40H64V46H70V100H30V80H36V74H42V60H36V54H30Z", "night"),
      line("M40 9V50M50 9V96M60 9V22M60 52V96", 1.4, "sky"), line("M34 14H66M34 24H60", 1.4, "sky"),
      # 由右上繞到左下的一圈方塊
      *[rect(x, y, 6, 6, c) for x, y, c in (
          (64, 22, "sky"), (58, 28, "cream"), (52, 28, "sky"), (58, 40, "sky"), (52, 34, "cream"), (52, 40, "brick"), (46, 40, "cream"), (64, 46, "cream"),
          (46, 46, "sky"), (52, 48, "cream"), (40, 48, "cream"), (46, 54, "cream"), (36, 54, "sky"), (42, 60, "sky"), (48, 62, "sky"),
          (42, 68, "cream"), (36, 74, "cream"), (48, 72, "cream"), (42, 78, "sky"), (30, 80, "sky"))],
      rect(0, 95, 100, 5, "green"))


def ruin(x, top, base, w, ink="brick"):
    """大城的小尖塔：一圈圈紅磚往上收"""
    h = base - top
    return [shape(f"M{n(x)} {n(top)}L{n(x + w * .16)} {n(top + h * .3)}L{n(x + w * .34)} {n(top + h * .66)}L{n(x + w * .5)} {n(base)}"
                  f"H{n(x - w * .5)}L{n(x - w * .34)} {n(top + h * .66)}L{n(x - w * .16)} {n(top + h * .3)}Z", ink),
            line(f"M{n(x - w * .12)} {n(top + h * .38)}H{n(x + w * .12)}M{n(x - w * .22)} {n(top + h * .56)}H{n(x + w * .22)}"
                 f"M{n(x - w * .32)} {n(top + h * .76)}H{n(x + w * .32)}", 1.8, "brown")]


scene("l06_07", "Bangkok", "河邊的紅磚高塔遺跡，圍著一圈小尖塔",
      bg("cream"),
      oval(80, 20, 10, 10, "orange"),
      # 中央玉米形的高塔
      line("M50 12V5", 2.4, "brown"),
      shape("M50 9Q60 13 61 30L63 54L68 72H32L37 54L39 30Q40 13 50 9Z", "brick"),
      line("M43 21H57M41.5 30H58.5M41 39H59M39.5 48H60.5", 2.2, "brown"), shape("M46 66V58Q46 53 50 53Q54 53 54 58V66Z", "brown"),
      *ruin(27, 36, 78, 17, "orange"), *ruin(73, 36, 78, 17, "orange"), *ruin(9, 46, 78, 15), *ruin(91, 46, 78, 15),
      rect(36, 71, 28, 7, "brick"), rect(0, 77, 100, 8, "brown"), rect(0, 83, 100, 5, "leaf"),
      rect(0, 87, 100, 13, "night"), line("M14 93H32M54 95H78", 2.4, "sky"))

scene("l06_08", "Bangkok", "路口掛滿黃色花串的金色小神龕",
      bg("night"),
      rect(0, 18, 20, 66, "roof"), rect(82, 8, 18, 76, "roof"),
      *[rect(x, y, 4, 5, "sky") for x in (4, 12) for y in (26, 38, 50)], *[rect(x, y, 4, 5, "sky") for x in (86, 93) for y in (16, 28, 40, 52)],
      # 金色尖頂
      shape("M50 2L53 16L58 24H42L47 16Z", "yellow"), shape("M38 24H62L68 33H32Z", "yellow"), shape("M30 33H70L78 43H22Z", "yellow"),
      line("M39 25H61M31 34H69", 2, "brick"),
      line("M32 33Q28 32 27 28M68 33Q72 32 73 28M22 43Q18 42 17 37M78 43Q82 42 83 37", 2.6, "yellow"),
      rect(28, 43, 44, 27, "brown"), rect(27, 43, 6, 28, "yellow"), rect(67, 43, 6, 28, "yellow"),
      # 花串和供花
      line("M33 45Q42 60 50 46Q58 60 67 45", 4.5, "orange"), line("M37 47V62M63 47V62", 4, "orange"),
      oval(37, 63, 3.2, 3.2, "brick"), oval(63, 63, 3.2, 3.2, "brick"),
      line("M50 58V66", 2.4, "cream"), oval(50, 55, 2.2, 3, "yellow"),
      rect(18, 69, 64, 8, "cream"), rect(12, 76, 76, 9, "brick"),
      *[oval(x, 75, 5.5, 4.5, c) for x, c in ((16, "orange"), (27, "yellow"), (38, "orange"), (50, "yellow"), (62, "orange"), (73, "yellow"), (84, "orange"))],
      # 路口斑馬線
      rect(0, 84, 100, 16, "roof"), *[shape(f"M{x} 88H{x + 9}L{x + 7} 100H{x - 4}Z", "cream") for x in (6, 25, 44, 63, 82)])

scene("l06_09", "Bangkok", "很高的紅色門形架子，頂上一條雕花橫樑",
      bg("leaf"),
      oval(16, 26, 13, 5, "cream"), oval(25, 22, 9, 5, "cream"), oval(86, 40, 12, 4.5, "cream"),
      # 遠處寺廟
      shape("M-4 84L4 68H24L30 84Z", "green"), shape("M3 80L8 72H20L23 80Z", "orange"), rect(0, 82, 26, 8, "cream"),
      rect(76, 74, 24, 16, "yellow"), rect(74, 71, 26, 4, "orange"), *[rect(x, 79, 4, 6, "brown") for x in (80, 89)],
      shape("M39 20H43.5L40 88H33.5Z", "brick"), shape("M56.5 20H61L66.5 88H60Z", "brick"),
      line("M30.5 88L33 70M69.5 88L67 70", 3, "brick"),
      # 雕花橫樑
      rect(36, 21, 28, 3, "brick"), shape("M33 11Q50 15 67 11L64 18H36Z", "brick"),
      line("M34 12.5Q29 11 30 5M66 12.5Q71 11 70 5", 3, "brick"), shape("M45 13L50 4L55 13Z", "brick"),
      line("M39 15H61", 1.5, "yellow"),
      oval(50, 90, 34, 6, "cream"), rect(16, 90, 68, 5, "cream"), rect(0, 94, 100, 6, "roof"))

# ---------- 香港 ----------

scene("l07_03", "HongKong", "長石階通往山頂的大佛",
      bg("orange"),
      oval(50, 30, 27, 27, "yellow"),
      oval(8, 74, 34, 30, "leaf"), oval(92, 74, 34, 30, "leaf"),
      # 只有輪廓的坐佛
      oval(50, 6.5, 3, 3, "roof"), oval(50, 13, 6.2, 7.5, "roof"),
      shape("M46.5 18H53.5Q63 20 64.5 30L66 37Q76 38 76 42Q75 46 68 46H32Q25 46 24 42Q24 38 34 37L35.5 30Q37 20 46.5 18Z", "roof"),
      shape("M28 45H72L67 51H33Z", "roof"),
      # 三層圓台
      rect(30, 50, 40, 6, "cream"), rect(25, 57, 50, 6, "cream"), rect(20, 64, 60, 7, "cream"),
      rect(30, 55.5, 40, 1.8, "brown"), rect(25, 62.5, 50, 1.8, "brown"),
      oval(4, 96, 30, 30, "green"), oval(96, 96, 30, 30, "green"),
      # 長石階
      shape("M43 66H57L74 100H26Z", "cream"),
      line("M41.5 71H58.5M39.5 76H60.5M37 81H63M34.5 86H65.5M32 91H68M29.5 96H70.5", 1.8, "roof"),
      line("M43 66L26 100M57 66L74 100", 2.4, "brown"))

scene("l07_04", "HongKong", "後面有青山的童話城堡",
      bg("yellow"),
      # 大嶼山
      shape("M-4 78L16 34Q22 26 29 36L42 56L62 18Q69 8 76 20L104 70V100H-4Z", "leaf"),
      shape("M-4 86V62L10 50Q17 45 24 54L38 74H64L82 48Q89 40 96 50L104 60V86Z", "green"),
      # 城堡
      rect(24, 60, 52, 28, "cream"), rect(20, 54, 11, 34, "cream"), rect(69, 54, 11, 34, "cream"),
      shape("M17 55L25.5 36L34 55Z", "brick"), shape("M66 55L74.5 36L83 55Z", "brick"),
      rect(34, 46, 10, 20, "cream"), rect(56, 46, 10, 20, "cream"), shape("M31 47L39 29L47 47Z", "brick"), shape("M53 47L61 29L69 47Z", "brick"),
      rect(43, 38, 14, 30, "cream"), shape("M39 39L50 12L61 39Z", "brick"),
      line("M50 12V6", 2, "brown"), shape("M50 4L60 7L50 10Z", "orange"),
      rect(47.5, 43, 5, 9, "night"), *[rect(x, 61, 4, 7, "night") for x in (23.5, 72.5)],
      shape("M42 88V74Q42 66 50 66Q58 66 58 74V88Z", "night"),
      rect(0, 86, 100, 14, "leaf"), shape("M43 86H57L68 100H32Z", "cream"),
      oval(12, 88, 11, 7, "green"), oval(88, 88, 11, 7, "green"))

scene("l07_05", "HongKong", "有白色大交叉線的三角切面玻璃高樓",
      bg("leaf"),
      oval(10, 92, 36, 34, "green"), oval(94, 94, 30, 24, "green"),
      line("M54 18V2M61 22V6", 2, "cream"),
      # 右半高、左半矮，頂都是斜的
      shape("M50 12L74 36V94H50Z", "night"), shape("M26 58L50 34V94H26Z", "night"),
      shape("M50 36L74 60V36L50 12Z", "sky"), shape("M26 58L50 34V58Z", "sky"),
      shape("M26 94V58L50 76Z", "roof"), shape("M50 94L74 60V94Z", "roof"),
      line("M50 12L74 36L50 60M50 36L74 60L50 34", 2.4, "cream"),
      line("M26 58L74 94M74 60L26 94M26 58L50 34", 2.8, "cream"),
      line("M50 12V94M26 58V94M74 36V94", 2.4, "cream"),
      rect(18, 92, 64, 8, "cream"), *[rect(x, 94, 6, 6, "brown") for x in (24, 35, 46, 57, 68)])

scene("l07_06", "HongKong", "港邊獨立的紅磚鐘樓",
      bg("sky"),
      # 對岸
      rect(0, 58, 9, 24, "roof"), rect(9, 50, 8, 32, "night"), rect(84, 54, 8, 28, "night"), rect(92, 62, 8, 20, "roof"),
      line("M50 10V2", 2, "brown"),
      shape("M43 18Q43 9 50 9Q57 9 57 18Z", "cream"), rect(41, 17, 18, 3, "cream"),
      rect(43, 20, 14, 8, "brown"), *[rect(x, 20, 2.6, 8, "cream") for x in (42, 48.7, 55.4)],
      rect(38, 27, 24, 5, "cream"),
      rect(38, 32, 24, 60, "brick"), rect(38, 32, 4, 60, "cream"), rect(58, 32, 4, 60, "cream"),
      rect(36, 48, 28, 4, "cream"),
      oval(50, 40, 7, 7, "cream"), ring(50, 40, 6, 6, 1.8, "brown"), line("M50 40V36.5M50 40H52.8", 1.6, "brown"),
      *[rect(48, y, 4, 7, "brown") for y in (56, 67)], shape("M45 88V81Q45 77 50 77Q55 77 55 81V88Z", "brown"),
      *palm(20, 86, 44, s=1.25), *palm(80, 86, 44, s=1.25),
      rect(0, 85, 100, 4, "cream"), rect(0, 88, 100, 12, "night"), line("M10 94H28M58 95H84", 2.4, "sky"))

scene("l07_09", "HongKong", "牌樓門後面一排亮燈的攤位",
      bg("night"),
      rect(0, 0, 14, 80, "roof"), rect(86, 0, 14, 80, "roof"),
      rect(0, 22, 12, 22, "orange"), rect(2.5, 25, 7, 16, "cream"), rect(89, 30, 11, 16, "sky"), rect(91.5, 33, 7, 10, "night"),
      # 門後的攤位
      *[p for x, c in ((26, "orange"), (41, "yellow"), (56, "orange"))
        for p in (shape(f"M{x + 3} 56H{x + 13}L{x + 17} 66H{x - 1}Z", c), rect(x + 1, 66, 14, 12, "brown"), oval(x + 8, 69.5, 3, 3, "yellow"))],
      line("M24 47Q50 56 76 47", 1.6, "roof"), *[oval(x, y, 2.4, 2.4, "yellow") for x, y in ((33, 50.5), (44, 52), (56, 52), (67, 50.5))],
      # 牌樓
      rect(18, 34, 8, 56, "brick"), rect(74, 34, 8, 56, "brick"), rect(15, 86, 14, 7, "cream"), rect(71, 86, 14, 7, "cream"),
      rect(16, 36, 68, 9, "brick"), rect(36, 24, 28, 14, "brick"), rect(41, 27, 18, 9, "yellow"),
      shape("M8 37Q14 35 17 28H37V37Z", "green"), shape("M92 37Q86 35 83 28H63V37Z", "green"),
      shape("M28 25Q35 22 38 13H62Q65 22 72 25Z", "green"),
      line("M38 13H62M17 28H36M64 28H83", 2.4, "yellow"),
      rect(0, 90, 100, 10, "brown"), shape("M36 78H64L76 100H24Z", "orange"))

scene("l07_10", "HongKong", "彩虹色的整面公寓，前面是籃球場和棕櫚樹",
      bg("sky"),
      # 照片裡顏色是一段一段樓層換，正中間一條紅色樓梯間
      *[rect(0, 6 + i * 10, 100, 10, c) for i, c in enumerate(("leaf", "sky", "cream", "yellow", "orange", "cream", "leaf"))],
      rect(0, 0, 100, 6, "cream"),
      *[rect(x, 9 + i * 10, 7, 4, "roof") for i in range(7) for x in (2, 13, 24, 35, 58, 69, 80, 91)],
      rect(44, 0, 12, 76, "brick"), *[rect(47, 9 + i * 10, 6, 4, "cream") for i in range(6)],
      *palm(18, 78, 54, s=1.05), *palm(82, 78, 54, s=1.05),
      # 球場
      rect(0, 74, 100, 26, "night"), shape("M20 74H80L100 100H0Z", "orange"),
      line("M50 74V100", 2, "cream"), ring(50, 88, 15, 6.5, 2.2, "cream"),
      line("M32 84V56", 3, "brown"), rect(23, 47, 18, 12, "cream"), rect(28, 51, 8, 5, "brick"), line("M28 61H36", 2.6, "brick"))

# ---------- 札幌 ----------

scene("l08_01", "Sapporo", "有大電子鐘的紅色鐵架塔和長條公園",
      bg("yellow"),
      line("M50 18V3", 2.4, "brick"),
      line("M47 18L44 46L33 80M53 18L56 46L67 80", 4, "brick"),
      line("M47 20H53M46 28L54 20M46 20L54 28M42 56L59 66M58 56L41 66M38 68L63 78M62 68L37 78M42 56H58M39 67H61", 2, "brick"),
      # 展望台、電子鐘
      shape("M40 27H60L57 35H43Z", "roof"), rect(42, 29, 16, 3, "sky"),
      rect(38, 39, 24, 13, "brown"),
      *[rect(x, 42, 3, 7, "orange") for x in (41, 45.5, 51.5, 56)], oval(50, 44, .9, .9, "orange"), oval(50, 47.4, .9, .9, "orange"),
      # 塔腳的綠色房子
      rect(30, 76, 40, 8, "green"), rect(30, 78, 40, 2.4, "cream"),
      # 大通公園
      rect(0, 83, 100, 17, "leaf"), shape("M44 83H56L70 100H30Z", "sky"), line("M44 83L30 100M56 83L70 100", 2.4, "cream"),
      *[p for x, r in ((8, 15), (92, 15), (24, 9), (76, 9)) for p in (rect(x - 1.2, 80, 2.4, 10, "brown"), oval(x, 74, r * .8, r, "green"))],
      *[oval(x, y, 3, 2.4, c) for x, y, c in ((18, 93, "brick"), (10, 97, "orange"), (27, 98, "cream"), (82, 93, "brick"), (90, 97, "orange"), (74, 98, "cream"))])

scene("l08_02", "Sapporo", "白木牆紅屋頂的兩層木屋，頂上有方形鐘塔",
      bg("sky"),
      oval(4, 66, 15, 26, "green"), oval(96, 66, 15, 26, "green"),
      # 左右兩翼
      rect(10, 56, 80, 34, "cream"), shape("M4 58L16 40H84L96 58Z", "brick"),
      # 中央正面
      shape("M26 90V50L50 32L74 50V90Z", "cream"), line("M22 53L50 31L78 53", 5, "brick"),
      line("M12 62H25M12 78H25M12 84H25M75 62H88M75 78H88M75 84H88M31 86H38M62 86H69", 1.3, "leaf"),
      # 鐘塔
      rect(40, 13, 20, 22, "cream"), shape("M35 15L50 3L65 15Z", "brick"), rect(37, 33, 26, 3.5, "brick"),
      oval(50, 24, 7.5, 7.5, "cream"), ring(50, 24, 7, 7, 2, "brown"), line("M50 24V19.8M50 24H53.2", 1.8, "brown"),
      *[rect(x, y, 6, 8, "roof") for x, y in ((33, 56), (47, 47), (61, 56), (14, 66), (80, 66), (32, 73), (62, 73))],
      shape("M39 70L50 62L61 70Z", "brick"), rect(43, 70, 14, 20, "brown"), rect(40, 70, 2.4, 20, "cream"), rect(57.6, 70, 2.4, 20, "cream"),
      rect(0, 89, 100, 11, "leaf"), shape("M43 89H57L62 100H38Z", "cream"))

scene("l08_03", "Sapporo", "正中央有銅綠色圓頂塔的紅磚大樓",
      bg("cream"),
      line("M50 12V3", 2, "brown"),
      # 兩翼
      rect(6, 52, 88, 32, "brick"), shape("M2 53L10 38H90L98 53Z", "roof"),
      *[rect(x, 32, 5, 9, "brick") for x in (14, 29, 66, 81)],
      rect(2, 48, 18, 36, "brick"), rect(80, 48, 18, 36, "brick"), shape("M-1 50L11 34L23 50Z", "roof"), shape("M77 50L89 34L101 50Z", "roof"),
      # 中央與八角塔
      rect(34, 44, 32, 40, "brick"), shape("M30 46L40 32H60L70 46Z", "roof"),
      rect(41, 24, 18, 10, "cream"), *[rect(x, 26, 3, 7, "brown") for x in (43, 48.5, 54)],
      shape("M38 25Q39 11 50 10Q61 11 62 25Z", "green"), line("M50 11V24M44.5 13.5L43.5 24M55.5 13.5L56.5 24", 1.4, "leaf"),
      *[rect(x, y, 4.6, 8, "cream") for x in (8, 24.5, 38, 57.4, 71, 87.4) for y in (55, 69)], rect(47.7, 51, 4.6, 8, "cream"),
      shape("M43 84V73Q43 65 50 65Q57 65 57 73V84Z", "brown"), rect(0, 65, 100, 1.8, "orange"),
      rect(0, 83, 100, 17, "leaf"), shape("M44 83H56L66 100H34Z", "cream"),
      oval(16, 90, 13, 7, "green"), oval(84, 90, 13, 7, "green"))

scene("l08_05", "Sapporo", "山上看下去，夾在兩邊海灣中間的城市燈光",
      bg("night"),
      shape("M0 26Q20 16 38 22T72 18T100 24V34H0Z", "roof"),
      # 收腰的市區
      shape("M0 30H100V37Q72 40 65 54Q62 66 76 78Q88 88 100 90V100H0V92Q18 86 28 74Q38 62 33 52Q26 40 0 38Z", "brown"),
      line("M4 34H96", 2.6, "yellow"),
      line("M36 42Q50 58 44 74T36 96M62 42Q48 58 56 74T70 96", 2.2, "orange"),
      line("M34 66H64M28 80H74M16 92H88M38 52H60", 1.8, "orange"),
      # 岸邊一圈燈
      line("M6 40Q28 43 34 53Q38 63 28 75Q18 86 4 92M94 39Q72 42 66 54Q63 66 77 78Q86 86 97 89", 2, "yellow"),
      *[oval(x, y, 1.9, 1.9, "yellow") for x, y in (
          (12, 36), (24, 37), (37, 39), (50, 38), (63, 39), (76, 36), (88, 35), (44, 46), (54, 47), (41, 58), (50, 55), (58, 60), (50, 66),
          (38, 73), (50, 75), (62, 72), (32, 86), (43, 84), (56, 85), (68, 86), (24, 95), (48, 95), (60, 94), (80, 95))],
      *[oval(x, y, 1.6, 1.6, "cream") for x, y in ((30, 34.5), (57, 34.5), (82, 38), (46, 51), (45, 90), (72, 92), (53, 80))],
      line("M6 62H16M10 72H18M80 56H92M84 66H94", 2, "sky"),
      shape("M0 100V97Q50 91 100 97V100Z", "green"))


def star(cx, cy, r, k, turn=0):
    import math
    pts = []
    for i in range(10):
        a = math.radians(-90 + turn + i * 36)
        q = r if i % 2 == 0 else r * k
        pts.append(f"{n(cx + q * math.cos(a))} {n(cy + q * math.sin(a))}")
    return "M" + "L".join(pts) + "Z"


scene("l08_06", "Sapporo", "從高處看的五角星形護城河和綠地",
      bg("leaf"),
      # 旁邊的街區
      *[rect(x, y, w, 5, c) for x, y, w, c in ((2, 4, 14, "cream"), (4, 13, 9, "orange"), (84, 4, 14, "cream"), (88, 13, 9, "brick"),
                                               (2, 84, 11, "brick"), (2, 92, 17, "cream"), (86, 84, 12, "orange"), (81, 92, 17, "cream"))],
      shape(star(50, 53, 50, .56), "cream"), shape(star(50, 53, 47, .56), "night"),
      shape("M38 88L50 99L62 88L50 80Z", "night"), shape("M43 89L50 95L57 89L50 84Z", "green"),
      shape(star(50, 53, 35, .56), "cream"), shape(star(50, 53, 32, .56), "green"),
      shape(star(50, 53, 23, .58), "leaf"), line("M50 58V88", 3.4, "cream"), line("M50 74V80", 3.4, "orange"),
      rect(42, 46, 16, 12, "cream"), rect(44, 48, 12, 8, "brown"),
      line("M16 45L22 47M80 47L86 45", 2, "sky"))

scene("l08_08", "Sapporo", "乳藍色水面上立著一根根枯樹幹",
      bg("leaf"),
      *[shape(f"M{x} {y}L{x + 13} 52H{x - 13}Z", "green") for x, y in ((2, 8), (18, 2), (35, 10), (52, 0), (69, 9), (85, 1), (99, 7))],
      rect(0, 40, 100, 10, "green"),
      rect(0, 48, 100, 52, "sky"),
      # 白樹幹，水裡是綠色倒影
      *[line(f"M{x} {y}V{y + h}", w, "green") for x, y, h, w in ((13, 68, 13, 3), (29, 58, 9, 2.6), (45, 78, 14, 3.6), (62, 61, 10, 2.6), (77, 72, 13, 3.2), (92, 58, 8, 2.4))],
      *[line(f"M{x} {y}V{t}", w, "cream") for x, y, t, w in ((13, 68, 20, 3.6), (29, 58, 27, 2.8), (45, 78, 15, 4.2), (62, 61, 25, 2.8), (77, 72, 18, 3.8), (92, 58, 28, 2.6))],
      line("M13 34L6 27M13 42L20 35M45 36L53 28M45 47L37 40M77 37L84 30M77 47L70 40M29 40L24 35M62 38L67 33", 2.2, "cream"),
      line("M4 90H20M58 92H84M26 96H36M86 82H96", 2.4, "cream"))

scene("l08_09", "Sapporo", "冒白煙的紅褐色山谷和木棧道",
      bg("sky"),
      shape("M-4 48L14 24L28 32L46 12L62 26L78 16L104 44V80H-4Z", "brick"),
      shape("M46 12L62 26L54 46L44 34L34 48L28 32Z", "orange"), shape("M78 16L104 44V60L88 40L78 52L72 34Z", "orange"),
            shape("M-4 66Q20 52 44 62Q70 72 104 56V100H-4Z", "cream"), shape("M-4 78Q24 66 48 74Q74 82 104 70V100H-4Z", "roof"),
      oval(20, 74, 12, 4, "leaf"), oval(82, 72, 11, 4, "leaf"),
      # 白煙
      *[oval(x, y, r, r, "cream") for x, y, r in ((20, 64, 7), (15, 53, 8), (23, 43, 8), (17, 32, 7), (25, 23, 5.5),
                                                 (82, 62, 7), (88, 51, 8), (80, 41, 8), (87, 30, 7), (80, 21, 5))],
      # 木棧道
      shape("M46 64H54L74 100H26Z", "orange"),
      line("M44.5 69H55.5M42 75H58M38 82H62M34 90H66M30 97H70", 1.8, "brown"),
      line("M46 58L20 88M54 58L80 88M46 58V64M54 58V64M37 68.4V80M63 68.4V80M26 81V98M74 81V98", 2.8, "brown"))


def penguin(x, y, s):
    """朝左走路的國王企鵝，y 是腳底"""
    q = lambda a, b: f"{n(x + a * s)} {n(y + b * s)}"  # noqa: E731
    return [
        shape(f"M{q(8, -6)}L{q(17, 0)}L{q(6, -1)}Z", "night"),
        shape(f"M{q(-8, -4)}Q{q(-14, -24)} {q(-6, -40)}Q{q(-10, -50)} {q(-3, -54)}Q{q(6, -57)} {q(8, -47)}Q{q(8, -43)} {q(6, -40)}Q{q(16, -24)} {q(9, -4)}Q{q(0, 1)} {q(-8, -4)}Z", "night"),
        shape(f"M{q(-7, -5)}Q{q(-12, -23)} {q(-5, -37)}Q{q(6, -30)} {q(3, -4)}Q{q(-2, -2)} {q(-7, -5)}Z", "cream"),
        shape(f"M{q(-5.5, -38)}Q{q(1, -40)} {q(3, -47)}Q{q(6, -40)} {q(0, -33)}L{q(-7, -33)}Z", "yellow"),
        shape(f"M{q(-6, -51)}L{q(-16, -47.5)}L{q(-7, -46.5)}Z", "orange"),
        oval(n_(x - 1.5 * s), n_(y - 50 * s), n_(1.4 * s), n_(1.4 * s), "cream"),
        line(f"M{q(6, -33)}Q{q(14, -24)} {q(13, -14)}", 4.4 * s, "night"),
        oval(n_(x - 6 * s), n_(y - .5 * s), n_(4.5 * s), n_(2 * s), "orange"), oval(n_(x + 4 * s), n_(y - 1 * s), n_(4 * s), n_(2 * s), "orange")]


scene("l08_10", "Sapporo", "雪地上一排走路的企鵝",
      bg("sky"),
      *pine(6, 50, 36, 22), *pine(30, 48, 26, 17), *pine(94, 50, 38, 22), *pine(72, 47, 24, 16),
      shape("M0 46Q30 38 56 44T100 42V100H0Z", "cream"),
      *penguin(83, 74, .74), *penguin(55, 80, .92), *penguin(23, 88, 1.12),
      line("M42 92H50M58 90H66M74 87H80M88 84H94", 2.6, "sky"),
      *[oval(x, y, 1.7, 1.7, "cream") for x, y in ((18, 12), (42, 8), (54, 22), (84, 8), (62, 10), (44, 27))])

# ---------- 福岡 ----------

scene("l09_01", "Fukuoka", "池上連續的紅色拱橋，後面是厚屋頂的本殿和梅樹",
      bg("sky"),
      oval(50, 48, 64, 24, "green"),
      # 本殿
      rect(26, 32, 48, 24, "brick"), *[rect(x, 40, 5, 16, "brown") for x in (32, 41, 54, 63)],
      shape("M12 41Q24 34 29 12H71Q76 34 88 41L84 44Q68 39 62 40Q56 32 50 32Q44 32 38 40Q32 39 16 44Z", "brown"),
      line("M29 13H71", 4, "roof"), line("M38 40Q44 32 50 32T62 40", 2.4, "yellow"),
      # 梅樹
      *[p for x, d in ((10, 1), (90, -1)) for p in (
          line(f"M{x} 60V40M{x} 50L{x + 7 * d} 42", 3, "brown"),
          *[oval(x + dx * d, y, 5, 5, c) for dx, y, c in ((-5, 38, "cream"), (3, 33, "brick"), (9, 40, "cream"), (-4, 46, "brick"), (4, 44, "cream"))])],
      rect(0, 58, 100, 42, "night"), rect(0, 56, 100, 4, "leaf"),
      # 兩段拱橋
      line("M12 80V91M31 80V91M69 80V91M88 80V91", 4, "cream"),
      line("M-4 86Q21 60 42 82H58Q79 60 104 86", 6, "brick"),
      line("M-4 74Q21 48 42 70H58Q79 48 104 74", 3, "brick"),
      line("M3 68V80M12 62V73M21 60V71M31 62V73M42 70V82M50 70V82M58 70V82M69 62V73M79 60V71M88 62V73M97 68V80", 2.4, "brick"),
      *[oval(x, y, 2, 2, "yellow") for x, y in ((42, 68), (58, 68))],
      line("M8 95H26M44 94H58M74 95H92", 2.4, "sky"))

scene("l09_02", "Fukuoka", "海邊的三角柱鏡面高塔",
      bg("orange"),
      oval(80, 58, 12, 12, "yellow"),
      line("M50 18V2", 2.2, "brown"), rect(48, 9, 4, 9, "brown"),
      rect(0, 70, 100, 14, "night"), line("M8 76H24M74 76H92", 2.2, "yellow"),
      shape("M0 82Q50 76 100 82V100H0Z", "yellow"),
      # 兩個鏡面
      shape("M41 20L51 15V90H41Z", "sky"), shape("M51 15L59 20V90H51Z", "night"),
      *[rect(41, y, 10, 1.6, "cream") for y in (32, 44, 56, 68)], *[rect(51, y, 8, 1.6, "sky") for y in (26, 38, 50, 62, 74)],
      line("M43.5 64L48.5 24", 2.4, "cream"),
      rect(29, 80, 42, 12, "cream"), *[rect(x, 84, 5, 8, "brown") for x in (34, 47.5, 61)],
      *palm(14, 93, 66, s=.9), *palm(87, 93, 66, s=.9))

scene("l09_03", "Fukuoka", "彎曲的紅橘色樓層圍著水道和噴水",
      bg("night"),
      # 一層一層往下凹的弧形樓層
      *[line(f"M-6 {y}Q50 {y + 34} 106 {y}", w, c) for y, w, c in (
          (6, 9, "orange"), (15, 9, "brown"), (24, 9, "brick"), (33, 9, "brown"), (42, 9, "orange"), (51, 9, "brown"), (60, 9, "brick"))],
      *[oval(x, y, 1.8, 1.8, "yellow") for base in (15, 33, 51) for x, y in (
          (6, base + 3.6), (20, base + 10.5), (35, base + 15), (50, base + 17), (65, base + 15), (80, base + 10.5), (94, base + 3.6))],
      line("M-6 60Q50 94 106 60", 9, "brick"),
      # 兩岸和水道
      shape("M-6 66Q50 100 106 66V100H-6Z", "cream"),
      shape("M0 86Q50 74 100 86V100H0Z", "sky"),
      line("M50 86V42M42 86Q41 62 34 54M58 86Q59 62 66 54M34 87Q32 74 24 68M66 87Q68 74 76 68", 3.6, "cream"),
      *[oval(x, y, 2.6, 2.6, "cream") for x, y in ((50, 40), (33, 52), (67, 52), (23, 67), (77, 67))],
      line("M34 88H66M8 94H24M74 94H92", 2.6, "night"))

scene("l09_05", "Fukuoka", "左右對稱的兩層木造老站房",
      bg("sky"),
      # 兩翼平房
      rect(2, 62, 96, 24, "yellow"), shape("M-4 63L8 50H92L104 63Z", "roof"),
      *[rect(x, 67, 5, 12, "brown") for x in (5, 14, 81, 90)],
      # 中央兩層
      rect(28, 34, 44, 52, "yellow"), shape("M34 36L38 26H62L66 36Z", "roof"),
      # 左右兩座方頂塔
      *[p for x in (23, 61) for p in (rect(x, 30, 16, 56, "orange"), shape(f"M{x - 3} 32L{x + 3} 16H{x + 13}L{x + 19} 32Z", "roof"),
                                      rect(x + 2, 13, 12, 3.4, "cream"), line(f"M{x + 8} 13V7", 2, "roof"),
                                      oval(x + 8, 25, 3, 3, "cream"), rect(x + 5, 38, 6, 13, "brown"), rect(x + 5, 66, 6, 13, "brown"),
                                      rect(x - 2, 31, 20, 3, "cream"))],
      rect(23, 56, 54, 3, "cream"), *[rect(x, 40, 5, 12, "brown") for x in (42, 53)],
      shape("M36 66L50 59L64 66Z", "roof"), rect(41, 66, 18, 20, "brown"), rect(44, 69, 12, 17, "orange"),
      rect(0, 85, 100, 15, "cream"), line("M10 92H30M42 95H60M72 92H90", 2.4, "leaf"))

scene("l09_06", "Fukuoka", "大池裡用橋接起來的小島和紅色水上亭子",
      bg("yellow"),
      shape("M0 40Q20 34 40 38T80 36T100 38V50H0Z", "leaf"),
      rect(0, 46, 100, 54, "sky"),
      # 一串小島和橋
      line("M-4 52Q5 44 14 52M40 52Q49 43 58 52M82 52Q92 43 104 52", 3.4, "brown"),
      oval(27, 54, 16, 5, "green"), oval(70, 54, 15, 5, "green"),
      *[p for x, t in ((20, 34), (32, 28), (64, 30), (76, 35)) for p in (
          line(f"M{x} 52V{t}", 2.4, "brown"), oval(x, t, 8, 5, "green"), oval(x + 1, t + 8, 9, 4.5, "green"))],
      # 水上紅亭
      line("M69 80V92M57 80V92M44 80V92M30 80V92M16 80V92", 3, "brown"),
      rect(0, 78, 46, 4.5, "brick"), line("M0 71H44M6 71V79M18 71V79M30 71V79", 2.6, "brick"),
      rect(40, 77, 34, 6, "brick"), line("M44 77V56M57 77V56M70 77V56", 3.6, "brick"), line("M44 70H70", 2.6, "brick"),
      shape("M32 60Q46 54 53 42H61Q68 54 82 60L78 63H36Z", "roof"), oval(57, 40, 3, 3.4, "yellow"),
      line("M82 74H95M80 88H96M46 96H70M6 96H24", 2.6, "cream"))

scene("l09_07", "Fukuoka", "神社裡好幾層高、裝飾華麗的山笠花車",
      bg("leaf"),
      oval(6, 48, 20, 34, "green"), oval(94, 48, 20, 34, "green"),
      # 高高的白色棚架
      shape("M24 16H76L82 90H18Z", "brown"), shape("M12 17L26 5H74L88 17Z", "roof"), line("M27 5H73", 3, "yellow"),
      # 一層一層堆上去的裝飾
      *[oval(x, y, r, r, c) for x, y, r, c in (
          (38, 72, 8, "brick"), (62, 72, 8, "orange"), (50, 70, 9, "yellow"), (32, 62, 6, "sky"), (68, 62, 6, "sky"),
          (42, 58, 8, "orange"), (59, 57, 8, "brick"), (50, 50, 8, "sky"), (38, 46, 6, "yellow"), (62, 45, 6, "yellow"),
          (45, 38, 6, "brick"), (56, 37, 6, "orange"))],
      *[p for x, y, w in ((50, 57, 22), (50, 42, 17), (50, 30, 13)) for p in (
          rect(x - w * .3, y - 4, w * .6, 6, "cream"), shape(f"M{n(x - w * .6)} {y - 3}L{n(x - w * .28)} {y - 9}H{n(x + w * .28)}L{n(x + w * .6)} {y - 3}Z", "green"))],
      line("M30 67Q36 60 42 66T54 66T66 66T72 64", 3.4, "cream"),
      # 紫色布幕（用夜藍）與白柱
      shape("M27 17H73V26Q66 22 61.5 27Q55 22 50 27Q45 22 38.5 27Q34 22 27 26Z", "night"),
      *[oval(x, 20.5, 1.9, 1.9, "cream") for x in (35, 45, 55, 65)],
      shape("M20 16H29L26 92H14Z", "cream"), shape("M80 16H71L74 92H86Z", "cream"),
      # 紅欄杆
      rect(26, 79, 48, 3, "brick"), *[rect(x, 77, 3.4, 13, "brick") for x in (27, 34.4, 41.8, 49.2, 56.6, 64, 70)],
      rect(10, 89, 80, 5, "cream"), rect(4, 94, 92, 6, "roof"))

scene("l09_08", "Fukuoka", "冒大量白煙的藍色熱泉池和紅色小鳥居",
      bg("leaf"),
      oval(14, 40, 34, 32, "green"), oval(78, 44, 42, 26, "green"), rect(0, 50, 100, 20, "green"),
      # 小鳥居
      line("M71 30V56M85 30V56", 3.6, "brick"), line("M69 38H87", 2.8, "brick"), shape("M62 25Q78 31 94 25L92 32Q78 35 64 32Z", "brick"),
      # 池
      oval(52, 80, 56, 24, "roof"), oval(52, 81, 49, 20, "sky"), line("M30 88H46M62 84H82M54 94H68", 2.6, "cream"),
      # 大團白煙
      *[oval(x, y, r, r, "cream") for x, y, r in ((24, 74, 11), (12, 65, 11), (32, 60, 12), (17, 48, 13), (34, 40, 12), (21, 28, 12), (37, 19, 10), (26, 9, 9),
                                                 (55, 72, 8), (62, 64, 6), (52, 60, 7), (57, 50, 6), (51, 42, 4.5))],
      *[oval(x, y, rx, ry, "brown") for x, y, rx, ry in ((6, 94, 14, 9), (94, 92, 13, 10), (28, 100, 14, 6), (76, 100, 14, 6))])

scene("l09_09", "Fukuoka", "清晨起霧的小湖，有茅草屋和水中鳥居",
      bg("cream"),
      shape("M-4 48L22 14Q30 6 40 18L56 34L74 20Q82 13 90 22L104 36V62H-4Z", "leaf"),
      line("M-4 30H30M66 27H104", 5, "cream"),
      oval(2, 56, 18, 13, "green"), oval(50, 58, 10, 8, "green"), oval(98, 54, 10, 12, "green"),
      # 茅草屋
      rect(62, 48, 28, 14, "yellow"), *[rect(x, 51, 5, 11, "brown") for x in (66, 73.5, 81)],
      shape("M53 51Q63 44 67 31H85Q89 44 99 51L97 53H55Z", "brown"), line("M67 31H85", 4.4, "orange"),
      rect(0, 62, 100, 38, "sky"), rect(0, 60, 100, 4, "green"),
      # 水中鳥居
      line("M21 48V86M39 48V86", 4.2, "roof"), line("M16 58H44", 3.4, "roof"), shape("M8 43Q30 50 52 43L49 50Q30 54 11 50Z", "roof"),
      line("M15 88H27M33 88H45M24 93H36", 2.6, "night"),
      # 晨霧
      line("M-4 74H12M48 73H88M60 80H104", 5, "cream"), line("M50 92H78M-4 97H14", 4, "cream"))


def tulip(x, y, ink):
    return [line(f"M{x} {y}V{y + 12}", 2, "green"),
            shape(f"M{x - 5} {y - 7}L{n(x - 2.4)} {y - 4}L{x} {y - 8}L{n(x + 2.4)} {y - 4}L{x + 5} {y - 7}Q{x + 6} {y + 3} {x} {y + 3}Q{x - 6} {y + 3} {x - 5} {y - 7}Z", ink)]


scene("l09_10", "Fukuoka", "運河旁的荷蘭磚房、風車和鬱金香",
      bg("leaf"),
      # 階梯山牆磚房
      shape("M46 70V34H50V28H55V22H60V16H72V22H77V28H82V34H86V70Z", "brick"), shape("M84 70V44H88V39H92V34H104V70Z", "orange"),
      line("M50 28H55M55 22H60M60 16H72M72 22H77M77 28H82M46 34H50M82 34H86", 2.2, "cream"),
      *[rect(x, y, 6, 8, "cream") for x, y in ((63, 23), (53, 37), (63, 37), (73, 37), (53, 52), (73, 52), (91, 46), (91, 58))],
      rect(62, 54, 8, 16, "brown"),
      # 深色風車
      shape("M18 34H32L38 70H12Z", "roof"), shape("M16 35Q17 25 25 25Q33 25 34 35Z", "brown"), rect(9, 56, 32, 3, "brown"), rect(22, 61, 6, 9, "yellow"),
      line("M25 31L9 11M25 31L45 15M25 31L41 51M25 31L5 47", 2.2, "brown"),
      line("M20 20L12 10M35 27L45 19M30 42L38 52M15 35L5 43", 5, "cream"), oval(25, 31, 2.6, 2.6, "yellow"),
      rect(0, 69, 100, 4, "cream"), rect(0, 72, 100, 13, "night"), line("M12 78H28M50 77H64M78 80H92", 2.2, "sky"),
      rect(0, 84, 100, 16, "green"),
      *[p for i, x in enumerate((6, 20, 34, 48, 62, 76, 90)) for p in tulip(x, 90, ("brick", "yellow", "orange")[i % 3])])

# ---------- 京都 ----------

scene("l10_01", "Kyoto", "山坡上用高木柱撐起來的大舞台",
      bg("yellow"),
      oval(6, 62, 30, 26, "leaf"), oval(92, 40, 24, 30, "green"),
      # 厚厚的檜皮屋頂
      shape("M22 40Q38 32 46 12H80Q86 30 100 38V44H24Z", "roof"), shape("M14 47Q24 42 30 34H52V47Z", "roof"),
      line("M46 12H80", 4, "brown"), line("M24 42H100", 2.4, "brown"),
      rect(30, 44, 70, 12, "orange"), *[rect(x, 44, 3, 12, "brown") for x in (32, 44, 56, 68, 80, 92)],
      # 舞台
      line("M16 50H100M20 50V57M32 50V57M44 50V57M56 50V57M68 50V57M80 50V57M92 50V57", 2, "brown"),
      rect(12, 56, 88, 5, "brown"),
      # 高木柱架
      rect(20, 61, 80, 39, "leaf"),
      *[rect(x, 61, 4, 39, "brown") for x in (20, 32, 44, 56, 68, 80, 92)], *[rect(20, y, 80, 2.8, "brown") for y in (68, 77, 86)],
      # 楓葉
      *[oval(x, y, rx, ry, c) for x, y, rx, ry, c in ((4, 86, 20, 16, "brick"), (22, 98, 18, 11, "orange"), (48, 102, 18, 10, "brick"), (74, 101, 17, 9, "orange"), (98, 98, 16, 12, "brick"))])


def gate(cx, top, base, half, w, ink):
    """千本鳥居的一座：兩柱、一橫樑，柱腳黑色"""
    foot = (base - top) * .16
    return [shape(f"M{n(cx - half)} {n(top)}H{n(cx + half)}V{n(base)}H{n(cx + half - w)}V{n(top + w)}H{n(cx - half + w)}V{n(base)}H{n(cx - half)}Z", ink),
            rect(n_(cx - half), n_(base - foot), n_(w), n_(foot), "brown"), rect(n_(cx + half - w), n_(base - foot), n_(w), n_(foot), "brown")]


scene("l10_02", "Kyoto", "一座接一座的橘紅色鳥居隧道",
      bg("green"),
      shape("M46 58H60L84 100H14Z", "cream"), oval(53, 50, 8, 10, "leaf"),
      *gate(53, 40, 61, 9, 3, "brick"), *gate(53, 36, 65, 13, 4, "orange"), *gate(52, 31, 70, 18, 5, "brick"),
      *gate(51, 26, 77, 24, 6, "orange"), *gate(50, 20, 86, 31, 7.5, "brick"),
      # 最前面一座完整的鳥居
      rect(8, 14, 10, 86, "orange"), rect(82, 14, 10, 86, "orange"), rect(6, 84, 14, 16, "brown"), rect(80, 84, 14, 16, "brown"),
      rect(2, 19, 96, 6, "orange"), shape("M-2 3Q50 12 102 3V12Q50 19 -2 12Z", "orange"), shape("M-2 0H102V4Q50 12 -2 4Z", "brown"),
      line("M40 74H62M36 82H66M30 91H72", 1.8, "roof"))

scene("l10_05", "Kyoto", "從老街石板坡盡頭冒出來的五重塔",
      bg("orange"),
      oval(72, 22, 10, 10, "yellow"),
      # 五重塔
      line("M50 14V2", 2.4, "brown"),
      *[p for i, y in enumerate((20, 30, 40, 50, 60)) for p in (
          rect(44 - i, y - 1, 12 + i * 2, 9, "brown"),
          shape(f"M{32 - i * 2} {y + 1}Q{40 - i} {y - 1} {44 - i} {y - 6}H{56 + i}Q{60 + i} {y - 1} {68 + i * 2} {y + 1}L{66 + i * 2} {y + 3}H{34 - i * 2}Z", "roof"))],
      oval(50, 72, 26, 8, "green"),
      # 石板坡
      shape("M43 70H57L92 100H8Z", "cream"), line("M43 76H57M38 83H62M32 91H68M50 70V76M46 76V83M55 83V91M43 91V100M60 91V100", 1.6, "roof"),
      # 兩邊町家
      shape("M0 44L30 62V79L20 100H0Z", "brown"), shape("M-2 34L36 60L34 65L-2 46Z", "roof"), shape("M-2 66L32 73L30 78L-2 74Z", "roof"),
      shape("M100 40L70 60V79L80 100H100Z", "brown"), shape("M102 28L64 58L66 63L102 41Z", "roof"), shape("M102 64L68 72L70 77L102 73Z", "roof"),
      shape("M4 52L14 57V65L4 63Z", "yellow"), shape("M96 48L86 54V63L96 61Z", "yellow"),
      rect(4, 80, 11, 20, "yellow"), rect(85, 80, 11, 20, "yellow"), line("M9.5 80V100M90.5 80V100", 1.8, "brown"),
      oval(24, 84, 3.6, 4.6, "brick"), oval(76, 84, 3.6, 4.6, "brick"))

scene("l10_07", "Kyoto", "深色兩層木樓閣，前面一座平頂白砂堆",
      bg("leaf"),
      oval(8, 42, 24, 30, "green"), oval(94, 46, 20, 26, "green"), rect(0, 56, 100, 14, "green"),
      # 樓閣
      line("M56 9V4", 2.4, "yellow"), line("M52 5L56 7L61 3", 2.2, "yellow"),
      shape("M32 28Q46 22 53 9H59Q66 22 80 28L78 31H34Z", "roof"),
      rect(40, 30, 32, 14, "brown"), *[shape(f"M{x} 42V37Q{x} 33 {x + 3} 32Q{x + 6} 33 {x + 6} 37V42Z", "cream") for x in (43, 53, 63)],
      line("M37 44H75", 2.4, "orange"),
      shape("M24 53Q34 49 38 44H74Q78 49 88 53L86 56H26Z", "roof"),
      rect(33, 55, 46, 17, "brown"), rect(38, 59, 16, 13, "cream"), line("M46 59V72M38 65H54", 1.6, "brown"), rect(60, 59, 14, 13, "yellow"), line("M67 59V72", 1.6, "brown"),
      # 銀沙灘與向月台
      shape("M0 73Q50 67 100 73V100H0Z", "roof"),
      line("M62 77Q82 77 104 81M68 85Q86 86 104 89M68 94Q86 95 104 97M-4 78H10M-4 87H4", 3, "cream"),
      shape("M22 62H46L64 91Q34 101 4 91Z", "cream"), oval(34, 62.5, 12, 3.4, "cream"),
      shape("M40 65.4Q45 64.6 46 62.5L64 91Q56 95 47 96.4Z", "sky"))

scene("l10_08", "Kyoto", "水池前左右對稱、紅柱灰瓦的大殿",
      bg("sky"),
      oval(4, 50, 18, 18, "green"), oval(96, 50, 18, 18, "green"),
      # 左右翼廊
      *[p for a, b in ((0, 1), (100, -1)) for p in (
          *[rect(min(a + b * x, a + b * (x + 3)), 50, 3, 14, "brick") for x in (6, 13, 20, 27)],
          shape(f"M{a + b * 0} 51L{a + b * 4} 44H{a + b * 34}V51Z", "roof"),
          rect(min(a + b * 7, a + b * 17), 36, 10, 9, "brick"), shape(f"M{a + b * 0} 37Q{a + b * 7} 35 {a + b * 10} 28H{a + b * 14}Q{a + b * 17} 35 {a + b * 24} 37Z", "roof"))],
      # 中堂
      rect(34, 44, 32, 20, "cream"), *[rect(x, 44, 3.4, 20, "brick") for x in (34, 42, 54.6, 62.6)], rect(45.4, 50, 9.2, 14, "brown"),
      shape("M25 47Q33 44 36 38H64Q67 44 75 47L73 49H27Z", "roof"), rect(37, 32, 26, 7, "brick"),
      shape("M24 34Q36 30 41 17H59Q64 30 76 34L74 37H26Z", "roof"), line("M41 17H59", 3, "brown"),
      # 一對鳳凰
      *[shape(f"M{x} 16L{x - 2 * s} 13Q{x - 7 * s} 11 {x - 9 * s} 3Q{x - 4 * s} 4 {x - 1 * s} 9L{x + 1 * s} 4L{x + 5 * s} 5L{x + 3 * s} 7Q{x + 5 * s} 12 {x + 2 * s} 14V16Z", "yellow") for x, s in ((41, 1), (59, -1))],
      rect(0, 63, 100, 6, "cream"),
      # 池水倒影
      rect(0, 69, 100, 31, "night"),
      shape("M27 72H73L62 88H38Z", "roof"), rect(38, 70, 24, 5, "brick"), shape("M2 72H22L15 80H9Z", "roof"), shape("M98 72H78L85 80H91Z", "roof"),
      line("M10 87H28M70 87H92M34 94H64M30 79H70", 2.4, "sky"))

scene("l10_09", "Kyoto", "河面上低矮的長木橋，後面是圓圓的嵐山",
      bg("cream"),
      oval(8, 60, 40, 24, "leaf"), oval(66, 62, 62, 48, "green"), oval(22, 64, 30, 18, "green"),
      # 山腳的楓紅
      *[oval(x, y, rx, ry, c) for x, y, rx, ry, c in (
          (30, 52, 7, 5, "orange"), (42, 46, 6, 5, "brick"), (55, 50, 8, 6, "orange"), (70, 46, 6, 5, "brick"), (82, 51, 8, 6, "orange"),
          (96, 47, 6, 5, "brick"), (12, 53, 6, 4, "brick"))],
      rect(0, 57, 100, 43, "sky"),
      # 橋：低低的、很多橋腳
      *[line(f"M{x} 66V84", 4, "brown") for x in (6, 20.7, 35.3, 50, 64.7, 79.3, 94)], line("M-4 75H104", 2, "brown"),
      line("M-4 66Q50 62 104 66", 6, "orange"), line("M-4 70Q50 66 104 70", 2.6, "brown"),
      line("M-4 56Q50 52 104 56", 2.8, "brown"),
      *[line(f"M{x} 55V64", 2.2, "brown") for x in (4, 14, 24, 34, 45, 55, 66, 76, 86, 96)],
      line("M4 91H20M40 93H62M76 90H94M24 98H36M66 98H80", 2.6, "cream"))

scene("l10_10", "Kyoto", "白色蠟燭形的塔，上段有橘紅色圓盤展望台",
      bg("night"),
      oval(82, 18, 7, 7, "yellow"),
      line("M50 14V3", 2.8, "brick"),
      shape("M47 12H53L55 24H45Z", "cream"),
      # 塔身往下微微張開
      shape("M45.5 34H54.5Q54.5 58 60 74H40Q45.5 58 45.5 34Z", "cream"), shape("M50 34H54.5Q54.5 58 60 74H50Z", "sky"),
      # 圓盤展望台
      shape("M32 28H68L58 40H42Z", "brick"), oval(50, 28, 20, 5.5, "orange"), rect(38, 22, 24, 6, "cream"), rect(38, 24, 24, 2.4, "brown"),
      line("M33 31H67", 2.2, "yellow"), oval(50, 21.5, 13, 3, "brick"),
      # 塔下的大樓
      shape("M36 73H64L68 79H32Z", "roof"), rect(16, 78, 68, 22, "cream"),
      *[rect(16, y, 68, 3.4, "roof") for y in (82, 88, 94)],
      rect(0, 84, 16, 16, "brown"), rect(84, 80, 16, 20, "brown"), *[rect(x, y, 4, 4, "yellow") for x, y in ((3, 88), (9, 93), (87, 84), (93, 90))])

# ---------- 比對字 ----------

for _k, _name, _words in (
    ("l06_01", "大皇宮與玉佛寺", ["大皇宮", "大皇宫", "玉佛寺", "พระบรมมหาราชวัง", "วัดพระแก้ว", "วัดพระศรีรัตนศาสดาราม", "Grand Palace", "Wat Phra Kaew", "Emerald Buddha"]),
    ("l06_03", "臥佛寺", ["臥佛寺", "卧佛寺", "菩提寺 曼谷", "วัดโพธิ์", "วัดพระเชตุพน", "Wat Pho", "Wat Phra Chetuphon", "Reclining Buddha"]),
    ("l06_04", "王權瑪哈納功大樓", ["瑪哈納功", "玛哈那空", "王權大樓", "王權摩天大樓", "王权大厦", "大京都大廈", "大京都大厦", "มหานคร สกายวอล์ค", "คิง เพาเวอร์ มหานคร", "Mahanakhon", "MahaNakhon SkyWalk"]),
    ("l06_07", "大城柴瓦塔那蘭寺", ["柴瓦塔那蘭寺", "柴瓦塔那兰寺", "柴瓦塔納蘭寺", "วัดไชยวัฒนาราม", "Wat Chaiwatthanaram", "Chai Watthanaram"]),
    ("l06_08", "四面佛", ["四面佛", "伊拉萬神祠", "伊拉旺神祠", "愛侶灣四面佛", "ศาลท้าวมหาพรหม", "ศาลพระพรหม", "Erawan Shrine", "Thao Maha Phrom"]),
    ("l06_09", "大鞦韆", ["大鞦韆", "大秋千", "เสาชิงช้า", "Giant Swing", "Sao Chingcha"]),
    ("l07_03", "天壇大佛", ["天壇大佛", "天坛大佛", "大嶼山大佛", "大屿山大佛", "寶蓮寺大佛", "寶蓮禪寺", "宝莲禅寺", "Tian Tan Buddha", "Po Lin Monastery", "Big Buddha Hong Kong"]),
    ("l07_04", "香港迪士尼樂園", ["香港迪士尼", "香港迪士尼樂園", "香港迪士尼乐园", "Hong Kong Disneyland", "HK Disneyland"]),
    ("l07_05", "中銀大廈", ["中銀大廈", "中银大厦", "香港中銀", "Bank of China Tower", "BOC Tower"]),
    ("l07_06", "尖沙咀鐘樓", ["尖沙咀鐘樓", "尖沙咀钟楼", "前九廣鐵路鐘樓", "前九广铁路钟楼", "九廣鐵路鐘樓", "Tsim Sha Tsui Clock Tower", "TST Clock Tower", "Former KCR Clock Tower", "Kowloon-Canton Railway Clock Tower"]),
    ("l07_09", "廟街夜市", ["廟街", "庙街", "Temple Street Night Market", "Temple Street"]),
    ("l07_10", "彩虹邨", ["彩虹邨", "彩虹村籃球場", "Choi Hung Estate", "Choi Hung Rainbow"]),
    ("l08_01", "札幌電視塔", ["札幌電視塔", "札幌电视塔", "さっぽろテレビ塔", "札幌テレビ塔", "Sapporo TV Tower"]),
    ("l08_02", "札幌時計台", ["札幌時計台", "札幌市時計台", "札幌鐘樓", "札幌钟楼", "札幌时计台", "Sapporo Clock Tower"]),
    ("l08_03", "北海道廳舊本廳舍", ["北海道廳舊本廳舍", "北海道厅旧本厅舍", "北海道舊道廳", "北海道舊廳舍", "紅磚廳舍", "北海道庁旧本庁舎", "赤れんが庁舎", "赤レンガ庁舎", "Former Hokkaido Government Office", "Red Brick Office"]),
    ("l08_05", "函館山夜景", ["函館山", "函馆山", "函館夜景", "函馆夜景", "函館の夜景", "Mount Hakodate", "Mt. Hakodate", "Hakodate Ropeway", "Hakodate Night View"]),
    ("l08_06", "五稜郭", ["五稜郭", "五棱郭", "五稜郭タワー", "Goryokaku", "Goryōkaku"]),
    ("l08_08", "白金青池（美瑛）", ["白金青池", "美瑛青池", "青い池", "Shirogane Blue Pond", "Blue Pond Biei", "Biei Blue Pond"]),
    ("l08_09", "登別地獄谷", ["登別地獄谷", "登别地狱谷", "登別 地獄谷", "Noboribetsu Jigokudani", "Noboribetsu Hell Valley"]),
    ("l08_10", "旭山動物園", ["旭山動物園", "旭山动物园", "旭川動物園", "旭川市旭山動物園", "Asahiyama Zoo"]),
    ("l09_01", "太宰府天滿宮", ["太宰府天滿宮", "太宰府天满宫", "太宰府天満宮", "Dazaifu Tenmangu", "Dazaifu Tenmangū", "Dazaifu Shrine"]),
    ("l09_02", "福岡塔", ["福岡塔", "福冈塔", "福岡タワー", "Fukuoka Tower"]),
    ("l09_03", "博多運河城", ["博多運河城", "博多运河城", "福岡運河城", "キャナルシティ", "キャナルシティ博多", "Canal City"]),
    ("l09_05", "門司港車站", ["門司港車站", "門司港站", "门司港站", "门司港车站", "門司港駅", "Mojiko Station", "Mojikō Station"]),
    ("l09_06", "大濠公園", ["大濠公園", "大濠公园", "Ohori Park", "Ōhori Park", "Ohorikoen"]),
    ("l09_07", "櫛田神社", ["櫛田神社", "栉田神社", "博多祇園山笠", "飾り山笠", "Kushida Shrine", "Kushida Jinja", "Hakata Gion Yamakasa"]),
    ("l09_08", "別府海地獄（大分）", ["別府海地獄", "别府海地狱", "海地獄", "海地狱", "別府地獄", "別府地獄めぐり", "Umi Jigoku", "Hells of Beppu", "Beppu Hells"]),
    ("l09_09", "金鱗湖（由布院）", ["金鱗湖", "金鳞湖", "Lake Kinrin", "Kinrin Lake", "Kinrinko"]),
    ("l09_10", "豪斯登堡（長崎）", ["豪斯登堡", "ハウステンボス", "Huis Ten Bosch"]),
    ("l10_01", "清水寺", ["清水寺", "清水の舞台", "音羽山清水寺", "Kiyomizu-dera", "Kiyomizudera", "Kiyomizu Temple"]),
    ("l10_02", "伏見稻荷大社", ["伏見稻荷", "伏見稻荷大社", "伏见稻荷大社", "伏見稲荷大社", "千本鳥居", "千本鸟居", "Fushimi Inari", "Senbon Torii"]),
    ("l10_05", "八坂塔（法觀寺）", ["八坂塔", "八坂之塔", "法觀寺", "法观寺", "八坂の塔", "法観寺", "Yasaka Pagoda", "Yasaka-no-to", "Hokan-ji", "Hōkan-ji"]),
    ("l10_07", "銀閣寺", ["銀閣寺", "银阁寺", "東山慈照寺", "Ginkaku-ji", "Ginkakuji", "Silver Pavilion", "Jisho-ji"]),
    ("l10_08", "平等院鳳凰堂", ["平等院", "平等院鳳凰堂", "平等院凤凰堂", "Byodo-in", "Byodoin", "Byōdō-in", "Phoenix Hall"]),
    ("l10_09", "渡月橋", ["渡月橋", "渡月桥", "Togetsukyo", "Togetsu-kyo", "Togetsukyō"]),
    ("l10_10", "京都塔", ["京都塔", "京都タワー", "Kyoto Tower"]),
):
    NAMES[_k] = _name
    WORDS[_k] = _words


# ---------- 預覽 ----------

GROUPS = (("Bangkok", "曼谷（含大城）"), ("HongKong", "香港"), ("Sapporo", "札幌（含函館、美瑛、登別、旭川）"),
          ("Fukuoka", "福岡（含北九州、大分、長崎）"), ("Kyoto", "京都（含宇治）"))


def svg(pieces):
    from build import svg_piece
    return '<svg viewBox="0 0 100 100">' + "".join(svg_piece(*p) for p in pieces) + "</svg>"


def page(dark):
    body = ""
    for file, title in GROUPS:
        keys = [k for k in SCENES if FILES[k] == file]
        body += f"<h2>{title} {len(keys)} 張</h2><div class='grid'>"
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
    tmp = HERE / "_tmp_l2.html"  # 跟別批的腳本分開，才不會互相蓋掉
    tmp.write_text(html, "utf8")
    png.unlink(missing_ok=True)
    try:
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--force-device-scale-factor={scale}",
                        f"--window-size={w},{h}", f"--screenshot={png}", tmp.as_uri()], check=True, capture_output=True, timeout=50)
    except subprocess.TimeoutExpired:  # 電腦很忙時 Chrome 會存好圖卻不結束，有圖就算成功
        if not png.exists():
            raise
    finally:
        tmp.unlink()


if __name__ == "__main__":
    import json
    want = {"l" + r["id"].replace("-", "_") for r in json.loads((HERE / "地標分批.json").read_text("utf8"))["L2"]}
    assert set(SCENES) | set(ALIAS) == want == set(NAMES) == set(WORDS), want ^ set(SCENES)
    assert all(ink in INK for v in SCENES.values() for _, _, ink in v)
    flat = [w.lower() for v in WORDS.values() for w in v]
    assert len(flat) == len(set(flat)), sorted({w for w in flat if flat.count(w) > 1})
    shoot(page(False), HERE / "預覽-l2-淺色.png", 1200, 1700)
    shoot(page(True), HERE / "預覽-l2-深色.png", 1200, 1700)
    print(len(SCENES), "張")
