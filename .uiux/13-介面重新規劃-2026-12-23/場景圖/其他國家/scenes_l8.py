# L8 批 39 個地標的色塊座標：普吉、清萊、芽莊、大叻、宿霧薄荷島、雪梨、伊斯坦堡卡帕多奇亞。
# 格式跟上一層的 scenes.py 一樣（100×100，由下往上疊），還沒進 app。
# 改完在這個資料夾跑 `python scenes_l8.py`，重出 預覽-l8-淺色.png、預覽-l8-深色.png。
# 不畫人、佛像不畫臉、不寫字、不放商標；只用 scenes.py 的 INK 那十個顏色。
import math
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from scenes import INK, bg, line, oval, rect, ring, roof, shape  # noqa: E402

SCENES = {}
LABELS = {}   # 給旁白讀的一句話
FILES = {}
NAMES = {}    # 地標中文名
WORDS = {}    # 站名裡出現這些字就用這張圖（比對時不分大小寫）
ALIAS = {}    # 共用別張圖的（這一批沒有）


def scene(key, file, label, *pieces):
    SCENES[key] = list(pieces)
    LABELS[key] = label
    FILES[key] = file


def n(v):
    return f"{round(v, 1):g}"


def poly(ink, *pts):
    return shape("M" + "L".join(f"{n(x)} {n(y)}" for x, y in pts) + "Z", ink)


def arch(x, base, w, h, ink):
    """圓拱的門窗，x 是中心"""
    r = w / 2
    return shape(f"M{n(x - r)} {n(base)}V{n(base - h + r)}A{n(r)} {n(r)} 0 0 1 {n(x + r)} {n(base - h + r)}V{n(base)}Z", ink)


def ogive(x, base, w, h, ink):
    """尖拱的門窗"""
    r = w / 2
    return shape(f"M{n(x - r)} {n(base)}V{n(base - h * .55)}Q{n(x - r)} {n(base - h * .8)} {n(x)} {n(base - h)}"
                 f"Q{n(x + r)} {n(base - h * .8)} {n(x + r)} {n(base - h * .55)}V{n(base)}Z", ink)


def dome(x, base, w, h, ink):
    """半顆圓頂"""
    return shape(f"M{n(x - w / 2)} {n(base)}A{n(w / 2)} {n(h)} 0 0 1 {n(x + w / 2)} {n(base)}Z", ink)


def burst(x, y, r, inner, count, ink):
    """有尖角的圓，當扇葉棕櫚的葉子或光芒"""
    pts = []
    for i in range(count * 2):
        a = math.pi * i / count - math.pi / 2
        k = r if i % 2 == 0 else r * inner
        pts.append((x + k * math.cos(a), y + k * math.sin(a)))
    return poly(ink, *pts)


def petal(x, y, deg, length, w, ink):
    """從 (x, y) 往 deg 方向長出去的一片花瓣，0 度朝上"""
    a = math.radians(deg)
    ux, uy, vx, vy = math.sin(a), -math.cos(a), math.cos(a), math.sin(a)

    def p(u, v):
        return f"{n(x + ux * u + vx * v)} {n(y + uy * u + vy * v)}"
    return shape(f"M{p(0, 0)}Q{p(length * .55, w)} {p(length, 0)}Q{p(length * .55, -w)} {p(0, 0)}Z", ink)


def minaret(x, base, top, w, ink="cream", tip="roof", band="roof"):
    """細尖的宣禮塔，中間兩圈陽台"""
    h = base - top
    return [rect(x - w / 2, top + h * .22, w, h * .78, ink),
            poly(tip, (x - w * .62, top + h * .23), (x, top), (x + w * .62, top + h * .23)),
            rect(x - w * .85, top + h * .4, w * 1.7, 2.4, band), rect(x - w * .85, top + h * .62, w * 1.7, 2.4, band)]


# ---------- 普吉 ----------

scene("l45_01", "Phuket", "紅屋頂的佛殿和一座高高的白金色佛塔",
      bg("sky"),
      oval(24, 66, 44, 24, "green"), rect(0, 86, 100, 14, "leaf"),
      # 佛殿
      rect(5, 60, 38, 28, "cream"),
      poly("yellow", (24, 16), (47, 66), (1, 66)), poly("brick", (24, 23), (43.5, 64), (4.5, 64)),
      line("M24 34L37 62M24 34L11 62", 2.2, "yellow"), oval(24, 54, 4, 5, "yellow"),
      line("M2 66L-2 60M46 66L49 60M24 18V11", 3, "yellow"),
      rect(9, 66, 5, 22, "brick"), rect(34, 66, 5, 22, "brick"), arch(24, 88, 11, 18, "brown"),
      # 佛塔
      rect(48, 68, 48, 20, "cream"), rect(46, 65, 52, 4, "yellow"),
      rect(54, 50, 36, 16, "cream"), rect(52, 47, 40, 4, "yellow"),
      shape("M59 48Q60 36 66 30L70 24H74L78 30Q84 36 85 48Z", "cream"),
      rect(64, 28, 16, 3.5, "orange"), poly("yellow", (67, 29), (72, 3), (77, 29)),
      *[arch(x, 88, 8, 14, "orange") for x in (56, 88)], arch(72, 88, 10, 16, "brown"),
      arch(63, 66, 6, 10, "orange"), arch(81, 66, 6, 10, "orange"), arch(72, 66, 7, 12, "brown"),
      line("M49 64V57M95 64V57M55 46V40M89 46V40", 3, "yellow"))

scene("l45_02", "Phuket", "山頂上白色大坐佛的背影，前面是海",
      bg("orange"),
      oval(82, 22, 9, 9, "yellow"),
      rect(0, 54, 100, 46, "night"), oval(8, 55, 16, 5, "green"), oval(94, 55, 13, 4, "green"),
      line("M4 68H16M84 66H98M80 74H90", 3, "sky"),
      shape("M-2 102V92Q22 74 50 74Q78 74 102 92V102Z", "green"),
      shape("M18 78Q18 70 30 70H70Q82 70 82 78L78 84H22Z", "cream"),
      oval(50, 66, 32, 9, "cream"),
      shape("M43 32H57V38Q70 39 72 50L75 68H25L28 50Q30 39 43 38Z", "cream"),
      oval(50, 25, 10.5, 12, "cream"), oval(50, 12.5, 5, 5, "cream"), poly("cream", (47, 11), (50, 4), (53, 11)),
      line("M38 40Q48 56 71 59M36 48Q46 64 68 67", 2.6, "sky"),
      line("M24 77H76", 2.6, "sky"),
      oval(8, 98, 16, 10, "leaf"), oval(92, 98, 18, 11, "leaf"))


def shop_left(x0, x1, ink, trim, flip=False):
    """老街一側的一間房子，越裡面越小；flip 是右側"""
    def px(x):
        return 100 - x if flip else x

    def top(x):
        return 8 + x * .78

    def mid(x):
        return 58 + x * .02

    def low(x):
        return 100 - x * .82

    def q(xa, xb, fa, fb, ink2):
        return poly(ink2, (px(xa), fa(xa)), (px(xb), fa(xb)), (px(xb), fb(xb)), (px(xa), fb(xa)))

    def mixf(t):
        return lambda x: top(x) + (mid(x) - top(x)) * t
    w = x1 - x0
    out = [q(x0, x1, top, low, ink), q(x0, x1, top, mixf(.12), trim), q(x0, x1, mixf(.92), lambda x: mid(x) + 3, trim)]
    for a, b in ((.14, .42), (.58, .86)):
        out.append(q(x0 + w * a, x0 + w * b, mixf(.3), mixf(.78), "brown"))
    # 騎樓的拱
    xa, xb = x0 + w * .14, x0 + w * .86
    ya, yb = mid(xa) + 14, mid(xb) + 11
    out.append(shape(f"M{n(px(xa))} {n(low(xa))}V{n(ya)}Q{n(px((xa + xb) / 2))} {n(min(ya, yb) - 12)} {n(px(xb))} {n(yb)}"
                     f"V{n(low(xb))}Z", "brown"))
    return out


scene("l45_03", "Phuket", "兩排粉彩色的中葡式老屋，樓下是拱廊",
      bg("sky"),
      oval(50, 52, 20, 12, "green"),
      poly("roof", (0, 100), (38, 66), (62, 66), (100, 100)),
      *shop_left(-1, 17, "yellow", "cream"), *shop_left(17, 30, "leaf", "cream"), *shop_left(30, 39, "orange", "cream"),
      *shop_left(-1, 17, "orange", "cream", True), *shop_left(17, 30, "cream", "brick", True),
      *shop_left(30, 39, "yellow", "cream", True),
      line("M50 72V78M50 85V96", 3, "cream"),
      line("M17 20Q50 40 83 20", 1.8, "brown"),
      *[oval(x, y, 4, 4.6, "brick") for x, y in ((34, 28.5), (50, 31.5), (66, 28.5))])

scene("l45_04", "Phuket", "高高的石灰岩壁圍住的小白沙灘",
      bg("sky"),
      shape("M22 58V38Q30 28 38 36Q46 26 54 34Q64 26 72 36L80 40V58Z", "green"),
      rect(0, 56, 100, 44, "leaf"), rect(30, 56, 40, 5, "sky"),
      shape("M-2 4Q10 0 20 10Q32 16 32 34L36 50L33 64H-2Z", "roof"), shape("M102 0Q88 0 80 12Q70 18 70 34L65 52L68 64H102Z", "roof"),
      shape("M-2 2Q12 -2 22 10Q32 16 31 26Q22 20 16 26Q8 18 -2 26Z", "green"),
      shape("M102 -2Q86 0 79 12Q71 18 71 28Q80 20 86 27Q94 20 102 26Z", "green"),
      line("M8 34V50M18 34V56M26 40V52M92 36V54M82 34V50M74 42V56", 3.4, "cream"),
      line("M38 70H52M58 66H68M44 76H50", 3, "cream"),
      shape("M-2 66Q8 92 50 90Q92 92 102 66V102H-2Z", "cream"),
      line("M4 80Q16 94 50 94T96 80", 2.4, "yellow"))

scene("l45_05", "Phuket", "海中一根上寬下窄的石柱",
      bg("yellow"),
      shape("M-2 62V38Q6 28 14 36Q22 34 26 48L32 62Z", "green"), shape("M102 62V30Q92 22 86 34Q78 38 78 50L74 62Z", "green"),
      rect(0, 60, 100, 40, "sky"),
      shape("M34 16Q40 10 52 12Q64 8 70 18Q74 28 68 40Q66 54 60 62L58 76H46L44 62Q36 50 35 40Q30 26 34 16Z", "roof"),
      shape("M31 22Q32 8 44 9Q52 3 60 8Q72 8 73 22Q67 17 63 23Q58 16 52 21Q46 16 42 23Q37 17 31 22Z", "green"),
      line("M43 30V44M52 28V52M61 30V42M50 60V66", 3.4, "cream"),
      oval(52, 77, 13, 4, "night"),
      line("M10 72H28M74 70H92M18 84H40M62 88H84", 3, "cream"))

scene("l45_06", "Phuket", "長著棕櫚的海岬伸進夕陽的海裡",
      bg("orange"),
      oval(74, 40, 15, 15, "yellow"),
      rect(0, 50, 100, 50, "night"),
      line("M64 57H88M68 64H84M72 71H80", 3.4, "yellow"),
      oval(94, 51, 9, 3, "green"),
      shape("M-2 48Q14 46 26 56Q40 66 56 70Q70 74 76 80Q62 84 52 90Q44 96 42 102H-2Z", "green"),
      shape("M44 76Q60 74 76 80Q62 84 52 90Q50 80 44 76Z", "brown"),
      shape("M-2 78Q16 74 24 86L28 102H-2Z", "leaf"),
      line("M14 54V26M27 62V38M39 70V52M50 74V62", 3.4, "brown"),
      burst(14, 22, 13, .5, 13, "brown"), burst(27, 35, 11, .5, 13, "brown"), burst(39, 50, 9, .5, 12, "brown"),
      burst(50, 61, 6.5, .5, 11, "brown"))

# ---------- 清萊 ----------


def gable(cx, top, base, half, edge, face, w=3.2):
    """往下掃開的泰式山牆：外框一色、面一色，兩邊屋角翹起"""
    h = base - top
    d = (f"M{n(cx)} {n(top)}Q{n(cx + half * .28)} {n(top + h * .62)} {n(cx + half)} {n(base)}H{n(cx - half)}"
         f"Q{n(cx - half * .28)} {n(top + h * .62)} {n(cx)} {n(top)}Z")
    return [shape(d, face), line(f"M{n(cx - half)} {n(base)}Q{n(cx - half * .28)} {n(top + h * .62)} {n(cx)} {n(top)}"
                                 f"Q{n(cx + half * .28)} {n(top + h * .62)} {n(cx + half)} {n(base)}", w, edge),
            line(f"M{n(cx - half)} {n(base)}Q{n(cx - half - 5)} {n(base)} {n(cx - half - 5)} {n(base - 7)}"
                 f"M{n(cx + half)} {n(base)}Q{n(cx + half + 5)} {n(base)} {n(cx + half + 5)} {n(base - 7)}", w, edge)]


def dragon(x, y, k, flip, body, crest):
    """龍頭：往上捲的鼻子、張開的嘴、火焰形的冠；(x, y) 是脖子頂，預設朝右"""
    def f(d):
        nums = iter(d.replace("M", " M ").replace("L", " L ").replace("Q", " Q ").replace("Z", " Z ").split())
        out = ""
        for tok in nums:
            if tok in "MLQZ":
                out += tok
            else:
                out += f"{n(x + float(tok) * k * (-1 if flip else 1))} {n(y + float(next(nums)) * k)} "
        return out
    ex = x + (-3 if flip else 3) * k
    return [shape(f("M-7 1 Q-19 -3 -19 -14 Q-11 -11 -4 -9 Z M-5 -6 Q-15 -16 -10 -28 Q-4 -19 2 -12 Z M0 -11 Q-1 -23 9 -29 Q6 -20 10 -12 Z"), crest),
            shape(f("M-7 3 Q-9 -9 0 -12 L10 -13 Q17 -15 19 -21 Q26 -15 23 -8 L11 -5 L23 0 Q18 6 10 5 Q4 8 -7 3 Z"), body),
            shape(f("M20 -7.5 L18 -3.5 L15 -6.5 Z M19 -1.5 L17 -5 L15 -3.2 Z"), "cream"),
            oval(ex, y - 7.5 * k, 2.4 * k, 2.4 * k, "cream"), oval(ex, y - 7.5 * k, 1.2 * k, 1.2 * k, "brown")]


def naga(flip):
    """門口的藍色神龍，S 形的身體"""
    def m(v):
        return 100 - v if flip else v
    body = f"M{m(34)} 97Q{m(9)} 98 {m(9)} 86Q{m(9)} 77 {m(18)} 74Q{m(27)} 71 {m(22)} 62"
    return [line(body, 10, "sky"), line(body, 2.2, "cream"), *dragon(m(22), 60, .86, not flip, "sky", "green")]


scene("l46_02", "ChiangRai", "寶藍色配金邊的寺，門口有藍色神龍",
      bg("yellow"),
      rect(0, 90, 100, 10, "cream"),
      rect(24, 58, 52, 34, "night"),
      *gable(50, 8, 54, 34, "orange", "night"), *gable(50, 24, 64, 27, "orange", "night"),
      line("M50 10V3", 3, "orange"),
      shape("M50 36L58 54Q50 60 42 54Z", "orange"), oval(50, 52, 4, 4, "yellow"),
      rect(27, 66, 5, 26, "orange"), rect(68, 66, 5, 26, "orange"),
      ogive(50, 92, 20, 26, "orange"), ogive(50, 92, 13, 20, "brown"),
      *naga(False), *naga(True))

scene("l46_03", "ChiangRai", "黑色柚木大屋，屋頂很陡、屋角像牛角翹起",
      bg("leaf"),
      oval(6, 62, 18, 22, "green"), oval(96, 60, 18, 24, "green"), rect(0, 86, 100, 14, "cream"),
      rect(20, 60, 60, 26, "brown"),
      *[p for top, base, half in ((6, 46, 23), (18, 57, 32), (30, 68, 41))
        for p in (shape(f"M50 {top}Q{n(50 + half * .3)} {n(top + (base - top) * .6)} {50 + half} {base}H{50 - half}"
                        f"Q{n(50 - half * .3)} {n(top + (base - top) * .6)} 50 {top}Z", "roof" if top != 18 else "brown"),
                  line(f"M50 {top}Q{n(50 + half * .3)} {n(top + (base - top) * .6)} {50 + half} {base}M50 {top}"
                       f"Q{n(50 - half * .3)} {n(top + (base - top) * .6)} {50 - half} {base}", 2.4, "brick"))],
      line("M50 8Q43 5 44 -2M50 8Q57 5 56 -2", 3.4, "brown"),
      line("M9 68Q2 66 3 56M91 68Q98 66 97 56M18 57Q12 55 13 47M82 57Q88 55 87 47", 3.6, "brown"),
      poly("brown", (50, 42), (68, 68), (32, 68)),
      rect(26, 68, 48, 18, "brown"), rect(42, 66, 16, 20, "orange"), rect(45, 69, 10, 17, "brown"),
      line("M31 70V84M37 70V84M63 70V84M69 70V84", 2.4, "brick"),
      poly("roof", (40, 86), (60, 86), (66, 96), (34, 96)))

scene("l46_04", "ChiangRai", "圓環中央雕花很密的金色鐘塔",
      bg("night"),
      rect(0, 84, 100, 16, "roof"), oval(50, 88, 36, 8, "green"), oval(50, 85, 30, 6, "orange"),
      poly("orange", (28, 84), (34, 68), (66, 68), (72, 84)), rect(30, 74, 40, 4, "yellow"),
      shape("M34 70Q28 64 26 54Q34 58 38 62H62Q66 58 74 54Q72 64 66 70Z", "yellow"),
      rect(37, 38, 26, 28, "yellow"),
      shape("M37 42Q30 38 28 28Q36 32 40 36H60Q64 32 72 28Q70 38 63 42Z", "orange"),
      shape("M40 36Q41 28 46 24H54Q59 28 60 36Z", "yellow"),
      shape("M46 26Q39 24 38 17Q44 19 47 21H53Q56 19 62 17Q61 24 54 26Z", "orange"),
      poly("yellow", (45, 22), (50, 2), (55, 22)),
      oval(50, 52, 11, 11, "brown"), oval(50, 52, 8.6, 8.6, "cream"), line("M50 47V52L54 54", 2.2, "brown"),
      line("M24 82V70M76 82V70", 3, "yellow"), oval(24, 68, 3, 4, "yellow"), oval(76, 68, 3, 4, "yellow"),
      line("M6 94H18M82 94H94", 3, "yellow"))

scene("l46_05", "ChiangRai", "從金色牌坊看出去，兩條河在沙洲前匯合",
      bg("sky"),
      shape("M-2 44Q12 28 28 38Q42 24 58 36Q76 24 102 42V56H-2Z", "green"),
      rect(0, 48, 100, 52, "leaf"),
      # 左邊細的是美賽河，右邊寬的是湄公河
      shape("M-2 54Q22 54 36 64Q46 72 56 66Q70 58 78 47H102V60Q86 66 78 78Q72 88 72 102H34Q36 84 26 74Q16 64 -2 64Z", "orange"),
      shape("M36 64Q46 72 56 66Q62 63 66 59Q58 80 50 81Q42 78 36 64Z", "yellow"),
      line("M14 60H22M76 62H84M52 88H64M40 94H50", 2.6, "cream"),
      rect(8, 26, 8, 70, "brick"), rect(84, 26, 8, 70, "brick"), rect(5, 90, 14, 10, "yellow"), rect(81, 90, 14, 10, "yellow"),
      rect(4, 23, 92, 6, "brick"),
      shape("M-4 24Q8 22 14 13H86Q92 22 104 24Z", "yellow"), shape("M26 14Q38 12 50 0Q62 12 74 14Z", "yellow"),
      line("M16 14H84", 2.6, "brick"), rect(8, 34, 8, 4, "yellow"), rect(84, 34, 8, 4, "yellow"))

# ---------- 芽莊 ----------


def cham(cx, base, w, tiers, ink, shade, door=True):
    """占婆塔：四方塔身，上面一層一層縮小，每層邊角有小尖"""
    body = w * 1.05
    y = base - body
    out = [rect(cx - w / 2, y, w, body, ink), rect(cx - w * .56, y - 2.5, w * 1.12, 4.5, shade)]
    ww = w * .84
    for _ in range(tiers):
        h = ww * .42
        y -= h
        out += [poly(ink, (cx - ww / 2, y + h - 2), (cx - ww * .44, y), (cx + ww * .44, y), (cx + ww / 2, y + h - 2)),
                poly(ink, (cx - ww * .56, y + h - 2), (cx - ww * .52, y + h * .1), (cx - ww * .36, y + h - 2)),
                poly(ink, (cx + ww * .56, y + h - 2), (cx + ww * .52, y + h * .1), (cx + ww * .36, y + h - 2)),
                rect(cx - ww * .44, y + h * .55, ww * .88, 2, shade)]
        ww *= .74
    out.append(shape(f"M{n(cx - ww * .45)} {n(y + 1)}Q{n(cx - ww * .3)} {n(y - ww * .4)} {n(cx)} {n(y - ww * .8)}"
                     f"Q{n(cx + ww * .3)} {n(y - ww * .4)} {n(cx + ww * .45)} {n(y + 1)}Z", ink))
    if door:
        out += [ogive(cx, base, w * .5, body * .86, shade), ogive(cx, base, w * .28, body * .6, "brown")]
    return out


scene("l47_01", "NhaTrang", "山丘上的紅磚占婆古塔和前面的磚柱",
      bg("yellow"),
      oval(50, 84, 74, 28, "green"),
      *cham(80, 70, 20, 2, "orange", "brick"),
      poly("orange", (54, 58), (63, 32), (72, 58)), rect(55, 56, 16, 16, "orange"),
      *cham(32, 72, 34, 3, "brick", "orange"),
      poly("cream", (30, 74), (70, 74), (84, 102), (16, 102)), line("M28 82H72M24 91H76", 2.4, "orange"),
      *[p for x, y, h in ((9, 98, 26), (23, 88, 20), (77, 88, 20), (91, 98, 26))
        for p in (rect(x - 4.5, y - h, 9, h + 4, "brick"), rect(x - 6, y - h - 2, 12, 4, "orange"))])

scene("l47_02", "NhaTrang", "跨海纜車的鐵塔支柱，通往有摩天輪的小島",
      bg("sky"),
      shape("M52 66Q60 50 74 52Q88 42 102 50V68H52Z", "green"),
      ring(83, 34, 14, 14, 3, "orange"), line("M83 20V48M69 34H97M73 24L93 44M93 24L73 44", 1.6, "orange"),
      line("M83 34L76 54M83 34L90 54", 3, "brick"), oval(83, 34, 3, 3, "yellow"),
      *[oval(83 + 14 * math.cos(a), 34 + 14 * math.sin(a), 2.6, 2.6, "yellow") for a in [round(i * math.pi / 4, 3) for i in range(8)]],
      rect(0, 64, 100, 36, "night"),
      line("M-4 10Q14 22 31 16Q58 36 72 52", 2.4, "brown"),
      rect(18, 82, 26, 8, "yellow"),
      line("M22 84L30 34M40 84L32 34", 4.6, "brick"),
      line("M25.2 64L36.8 64M27 53L35 53", 3.6, "cream"), line("M23.8 74L38 60M38.4 74L25 60M27 50L34 42M35 50L28 42", 2.4, "cream"),
      line("M31 36L22 18M31 36L40 18", 4.2, "brick"), line("M16 17H26M36 17H46", 4, "roof"),
      line("M6 15V23M57 36V42", 2, "brown"), rect(0, 22, 13, 11, "orange"), rect(2.5, 24, 8, 4.5, "cream"),
      rect(51, 41, 12, 10, "brick"), rect(53.5, 43, 7, 4, "cream"),
      line("M52 76H68M76 84H92M56 92H70M4 94H16", 3, "sky"))

scene("l47_03", "NhaTrang", "小山上的灰色石造教堂，方形鐘塔",
      bg("leaf"),
      shape("M-2 102V84Q24 72 50 72T102 84V102Z", "brown"),
      rect(12, 50, 76, 30, "roof"), poly("roof", (30, 52), (50, 34), (70, 52)),
      rect(10, 47, 80, 4, "cream"),
      *[ogive(x, 80, 9, 22, "cream") for x in (19, 81)], *[ogive(x, 80, 5.5, 17, "night") for x in (19, 81)],
      rect(34, 20, 32, 60, "roof"), rect(31, 16, 38, 5, "cream"), rect(31, 40, 38, 3.5, "cream"),
      *[rect(x, 11, 5, 6, "cream") for x in (31, 64)],
      poly("roof", (37, 17), (50, 9), (63, 17)), line("M50 10V2.5M46.5 5.5H53.5", 2.4, "brown"),
      *[arch(x, 38, 6.5, 14, "cream") for x in (41, 50, 59)],
      oval(50, 51, 7.5, 7.5, "cream"), line("M50 47V51L53 53", 2, "brown"),
      ogive(50, 80, 17, 20, "cream"), ogive(50, 80, 11, 15, "brown"),
      poly("cream", (40, 80), (60, 80), (70, 102), (30, 102)), line("M38 87H62M35 94H65", 2.4, "roof"))

scene("l47_04", "NhaTrang", "山腳的寺，長階梯通往山頂的白色大佛",
      bg("sky"),
      shape("M-2 102V60Q20 32 50 32T102 60V102Z", "green"),
      poly("cream", (46, 34), (54, 34), (62, 70), (38, 70)), line("M44.5 42H55.5M43 49H57M41 56H59", 2.2, "leaf"),
      # 山頂白色坐佛，遠遠的外形，不畫臉
      shape("M32 36Q34 29 41 29H59Q66 29 68 36Z", "yellow"),
      shape("M34 30Q34 25 42 24L43 17Q44 13 50 13Q56 13 57 17L58 24Q66 25 66 30Z", "cream"),
      oval(50, 8.5, 5.2, 5.8, "cream"), oval(50, 2.6, 2.4, 2.4, "cream"),
      oval(12, 66, 16, 13, "leaf"), oval(88, 66, 16, 13, "leaf"),
      # 寺
      rect(30, 62, 40, 12, "yellow"), shape("M22 66Q30 64 34 54H66Q70 64 78 66Z", "brick"),
      rect(14, 80, 72, 20, "yellow"),
      shape("M2 84Q14 82 20 70H80Q86 82 98 84Z", "brick"),
      line("M3 84Q-1 80 3 74M97 84Q101 80 97 74M23 66Q18 63 21 57M77 66Q82 63 79 57", 3.4, "leaf"),
      line("M38 53Q43 46 47 52M62 53Q57 46 53 52", 3, "leaf"),
      *[rect(x, 84, 5, 16, "brick") for x in (18, 34, 61, 77)], rect(43, 85, 14, 15, "brown"))

scene("l47_05", "NhaTrang", "海灘廣場上像蓮花花苞的粉橘色塔",
      bg("sky"),
      rect(0, 58, 100, 20, "night"), line("M4 65H18M80 65H96M8 72H16M86 72H94", 2.6, "sky"),
      rect(0, 76, 100, 24, "yellow"),
      poly("cream", (14, 92), (22, 82), (78, 82), (86, 92)), rect(8, 91, 84, 5, "cream"),
      shape("M50 2Q61 16 61 36H39Q39 16 50 2Z", "orange"), rect(41, 24, 18, 4, "night"),
      shape("M28 84Q18 48 38 22Q44 32 50 40Q56 32 62 22Q82 48 72 84Z", "orange"),
      shape("M28 84Q18 48 38 22Q42 28 44 33Q30 52 36 84Z", "brick"),
      shape("M72 84Q82 48 62 22Q58 28 56 33Q70 52 64 84Z", "brick"),
      shape("M42 84Q38 58 50 38Q62 58 58 84Z", "sky"), line("M50 44V84M43 60H57M42 71H58", 2, "night"),
      oval(24, 82, 11, 9, "cream"), oval(76, 82, 11, 9, "cream"),
      line("M20 82Q20 77 25 77T29 82T25 85M80 82Q80 77 75 77T71 82T75 85", 2.4, "orange"))

# ---------- 大叻 ----------

scene("l48_01", "Dalat", "三個並排尖三角的黃色老火車站",
      bg("sky"),
      oval(6, 60, 14, 16, "green"), oval(95, 60, 14, 16, "green"),
      rect(0, 86, 100, 14, "roof"), line("M-2 94H102", 3, "cream"),
      rect(2, 62, 96, 26, "yellow"),
      poly("brick", (-2, 64), (10, 46), (90, 46), (102, 64)),
      *[p for x in (24, 50, 76) for p in (
          shape(f"M{x - 14} 72V36L{x} {14 if x == 50 else 18}L{x + 14} 36V72Z", "yellow"),
          line(f"M{x - 14.5} 37L{x} {14 if x == 50 else 18}L{x + 14.5} 37", 4, "brick"),
          rect(x - 9, 46, 18, 21, "cream"), line(f"M{x - 3} 47V66M{x + 3} 47V66M{x - 8} 56H{x + 8}", 1.8, "brown"))],
      line("M37 38V70M63 38V70", 2.4, "orange"),
      oval(50, 34, 7.5, 7.5, "cream"), line("M50 30V34L53 36", 2, "brown"),
      oval(24, 35, 3, 3, "brick"), oval(76, 35, 3, 3, "brick"),
      rect(-2, 69, 104, 6, "brick"),
      *[rect(x, 75, 9, 13, "brown") for x in (12, 28, 45.5, 63, 79)])

scene("l48_02", "Dalat", "像老樹幹長出來的房子，窗洞歪歪的",
      bg("green"),
      oval(8, 94, 22, 14, "leaf"), oval(94, 94, 22, 14, "leaf"),
      shape("M56 98Q64 70 60 52Q56 42 50 38L61 38L62 24L70 36L80 16L81 36L94 30Q87 44 90 60Q93 80 100 98Z", "roof"),
      shape("M4 98Q18 80 15 58Q12 44 2 36L15 38L12 18L24 32L28 3L36 26L48 10L47 30L60 26Q52 38 54 54Q57 78 72 98Z", "cream"),
      shape("M24 42Q23 32 31 32Q39 34 36 42Q31 49 24 42Z", "brown"),
      shape("M40 54Q46 48 50 55Q51 65 45 66Q38 62 40 54Z", "yellow"),
      shape("M20 62Q24 56 28 61Q29 70 24 72Q18 70 20 62Z", "brown"), oval(45, 39, 3, 4.4, "brown"), oval(33, 56, 2.6, 3.6, "brown"),
      shape("M22 98Q19 82 30 78Q41 78 41 98Z", "brown"),
      shape("M71 48Q77 42 82 50Q82 60 75 60Q69 56 71 48Z", "yellow"), oval(68, 66, 3.4, 4.6, "brown"),
      line("M12 98Q19 86 18 76M50 76Q53 88 60 98M20 54Q21 46 18 40M52 42Q50 48 51 52", 2.6, "roof"),
      line("M100 94Q84 94 84 84T70 76T48 70", 5.5, "orange"),
      line("M94 88V97M87 80L80 88M78 73L73 81M66 69L63 78M56 68L54 76", 2.2, "brown"))

scene("l48_03", "Dalat", "粉橘色教堂，高尖塔頂上有公雞",
      bg("leaf"),
      rect(0, 88, 100, 12, "green"),
      rect(12, 62, 76, 28, "orange"), poly("roof", (8, 64), (18, 48), (82, 48), (92, 64)),
      *[arch(x, 84, 8, 16, "cream") for x in (22, 78)], *[arch(x, 84, 5, 13, "brown") for x in (22, 78)],
      rect(34, 44, 32, 46, "orange"), rect(31, 42, 38, 4, "cream"), rect(34, 62, 32, 3, "cream"),
      poly("brick", (33, 43), (50, 20), (67, 43)), poly("orange", (39, 44), (50, 28), (61, 44)), oval(50, 39, 3, 3, "cream"),
      *[arch(x, 60, 7, 13, "brown") for x in (43, 57)],
      oval(50, 71, 4.5, 4.5, "cream"), arch(50, 90, 12, 14, "brown"),
      line("M50 23V16", 2.4, "brown"),
      # 風向公雞
      shape("M35 5Q34 13 40 16Q50 21 58 15L59 9L65 8L60 5Q56 3 53 7Q48 11 43 8Q41 3 35 5Z", "brown"),
      shape("M54 6Q53 1 56.5 2Q58 -1 59.5 2Q63 1.5 61 6Z", "brick"))


def dalat_pine(x, base, h, r):
    """大叻松樹：光光的高樹幹，樹冠一層一層"""
    return [line(f"M{x} {base}V{n(base - h + r)}", 3.4, "brown"), oval(x, base - h + r * 1.7, r * 1.15, r * .62, "green"),
            oval(x, base - h + r * .95, r * .9, r * .6, "green"), oval(x, base - h + r * .3, r * .55, r * .5, "green")]


scene("l48_04", "Dalat", "彎彎的湖，岸邊有松樹和水上白色小館",
      bg("cream"),
      shape("M-2 44Q14 28 34 34Q56 22 78 34T102 36V52H-2Z", "night"),
      rect(0, 44, 100, 56, "green"), *[oval(x, 45, 9, 7, "green") for x in (6, 22, 40, 60, 78, 94)],
      shape("M102 50Q62 48 40 54Q16 62 34 72Q58 80 44 102H102Z", "sky"),
      shape("M-2 58Q12 52 26 56Q12 64 26 74Q46 82 34 102H-2Z", "leaf"),
      shape("M102 90Q84 82 72 102H102Z", "leaf"),
      # 水上小館
      line("M56 66V72M66 66V72M76 66V72M84 66V72", 2.4, "brown"), rect(52, 58, 36, 9, "cream"),
      poly("brick", (48, 59), (56, 51), (84, 51), (92, 59)), rect(66, 45, 8, 7, "cream"), poly("brick", (63, 46), (70, 39), (77, 46)),
      *[rect(x, 61, 5, 4, "brown") for x in (56, 65, 74, 82)],
      line("M56 80H72M62 88H70M80 76H94", 3, "cream"),
      *dalat_pine(13, 86, 74, 14), *dalat_pine(28, 96, 50, 10))

scene("l48_05", "Dalat", "向日葵形的黃玻璃屋和朝鮮薊花苞形的綠玻璃屋",
      bg("night"),
      # 向日葵
      *[petal(36, 82, a, 44, 13, "orange") for a in (-78, -52, -26, 0, 26, 52, 78)],
      *[petal(36, 82, a, 40, 12, "yellow") for a in (-90, -65, -39, -13, 13, 39, 65, 90)],
      rect(0, 82, 100, 18, "cream"), line("M4 92H34M44 92H96", 3, "orange"),
      dome(36, 83, 36, 17, "brown"), dome(36, 83, 25, 11, "orange"),
      # 朝鮮薊
      shape("M66 84Q58 62 80 30Q102 62 94 84Z", "green"),
      petal(80, 58, 0, 30, 9, "leaf"), petal(72, 68, -8, 26, 8, "leaf"), petal(88, 68, 8, 26, 8, "leaf"),
      petal(80, 78, 0, 28, 10, "green"), line("M80 78Q74.5 63 80 51Q85.5 63 80 78", 2.2, "leaf"),
      petal(69, 84, -10, 22, 8, "green"), petal(91, 84, 10, 22, 8, "green"),
      line("M70 82Q62 72 65.5 62M90 82Q98 72 94.5 62", 2.2, "leaf"),
      rect(66, 82, 28, 4, "brown"))

scene("l48_07", "Dalat", "貼滿碎瓷的七層高塔和一條長龍",
      bg("brick"),
      rect(0, 88, 100, 12, "cream"),
      *[p for i in range(7) for p in (
          rect(66 - (17 - i * 1.7), 79 - i * 10.6, (17 - i * 1.7) * 2, 10, "cream"),
          *[oval(66 + k * (10 - i * 1.0), 84.5 - i * 10.6, 1.9, 2.4, c) for k, c in ((-1, "sky"), (0, "night"), (1, "sky"))],
          shape(f"M{n(66 - 27 + i * 2.5)} {n(75.5 - i * 10.6)}Q{n(66 - 20 + i * 2)} {n(80 - i * 10.6)} {n(66 - 15 + i * 1.6)} {n(74 - i * 10.6)}"
                f"H{n(66 + 15 - i * 1.6)}Q{n(66 + 20 - i * 2)} {n(80 - i * 10.6)} {n(66 + 27 - i * 2.5)} {n(75.5 - i * 10.6)}"
                f"L{n(66 + 18 - i * 1.9)} {n(82 - i * 10.6)}H{n(66 - 18 + i * 1.9)}Z", "yellow"))],
      poly("yellow", (60, 12), (66, 0), (72, 12)),
      # 長龍
      line("M98 93Q84 84 72 92T46 92T24 90Q8 86 11 72Q13 64 17 58", 9, "green"),
      line("M96 94Q84 88 72 95T46 95T24 93", 2.4, "yellow"),
      line("M7 70L1 69M6 79L0 82M12 88L8 94", 3, "yellow"),
      *dragon(18, 52, 1.05, False, "green", "yellow"))

# ---------- 宿霧・薄荷島 ----------

scene("l49_02", "Cebu", "八角形小亭，裡面立著木頭十字架",
      bg("green"),
      rect(0, 88, 100, 12, "leaf"),
      poly("cream", (14, 46), (34, 48), (34, 90), (14, 86)), poly("cream", (86, 46), (66, 48), (66, 90), (86, 86)),
      rect(33, 48, 34, 42, "cream"), line("M33.5 50V89M66.5 50V89", 2, "orange"),
      shape("M18 86V66Q18 58 23 58Q29 58 29 67V88Z", "brown"), shape("M82 86V66Q82 58 77 58Q71 58 71 67V88Z", "brown"),
      arch(50, 90, 24, 35, "brown"),
      line("M50 60V89M43 68H57", 4.4, "orange"),
      shape("M6 50Q30 38 44 18H56Q70 38 94 50L68 53H32Z", "brick"),
      line("M45 20L33 52M55 20L67 52", 2.4, "orange"),
      rect(43, 14, 14, 5, "orange"), line("M50 14V4M46 8H54", 2.6, "cream"))

scene("l49_03", "Cebu", "淺色石造老教堂，右邊一座圓頂鐘塔",
      bg("orange"),
      rect(0, 88, 100, 12, "green"),
      rect(4, 46, 62, 44, "cream"),
      shape("M4 48Q12 46 14 40Q22 38 26 32L35 22L44 32Q48 38 56 40Q58 46 66 48Z", "cream"),
      line("M35 22V14M31.5 17H38.5", 2.4, "brown"),
      line("M4 48H66M4 66H66", 2.6, "yellow"),
      *[rect(x, 48, 3.4, 42, "yellow") for x in (4, 20, 46.6, 62.6)],
      oval(35, 38, 4, 4, "brown"), *[arch(x, 63, 7, 11, "brown") for x in (13.5, 35, 56.5)],
      arch(35, 90, 13, 19, "brown"), *[arch(x, 90, 7, 13, "brown") for x in (13.5, 56.5)],
      # 鐘塔
      rect(66, 34, 28, 56, "cream"), rect(63, 32, 34, 4, "yellow"), rect(63, 54, 34, 3.4, "yellow"),
      rect(69, 20, 22, 13, "cream"), rect(66, 18, 28, 3.4, "yellow"), dome(80, 19, 20, 10, "brick"),
      line("M80 10V2.5M77 5.5H83", 2.2, "brown"),
      arch(80, 31, 7, 9, "brown"), arch(80, 52, 11, 15, "brown"), line("M80 40V46", 3, "yellow"), oval(80, 46.5, 3.2, 2.6, "yellow"),
      arch(80, 84, 8, 16, "brown"))


def fish(x, y, deg, size, ink):
    a = math.radians(deg)

    def p(u, v):
        return f"{n(x + size * (u * math.cos(a) - v * math.sin(a)))} {n(y + size * (u * math.sin(a) + v * math.cos(a)))}"
    return shape(f"M{p(1, 0)}Q{p(.2, -.62)} {p(-.6, -.08)}L{p(-1.1, -.42)}L{p(-1.1, .42)}L{p(-.6, .08)}Q{p(.2, .62)} {p(1, 0)}Z", ink)


def school(cx, cy):
    """五條往外捲的螺旋，魚頭都朝同一個方向"""
    out = []
    for arm in range(5):
        t = .9
        k = 0
        while t < 4.5:
            r = 5 + t * 9.4 + (1.6 if k % 2 else -1.6)
            a = t + arm * 2 * math.pi / 5
            x, y = cx + r * math.cos(a), cy + r * .76 * math.sin(a)
            if math.hypot((x - 72) / 34, (y - 84) / 20) < 1:  # 讓出海龜的位置
                t += .2
                continue
            deg = math.degrees(math.atan2(.76 * math.cos(a), -math.sin(a))) + 14
            out.append(fish(x, y, deg, 3.6 + t * .5, "cream" if (k + arm) % 3 == 0 else "sky"))
            t += (10.5 + t * 1.1) / r
            k += 1
    return out


scene("l49_04", "Cebu", "一大群沙丁魚聚成漩渦，旁邊有海龜",
      bg("night"),
      *school(48, 42),
      # 海龜
      line("M62 78Q52 72 44 78M74 90Q68 98 60 98M88 78Q94 72 96 66", 6, "leaf"), oval(54, 84, 7, 5.4, "leaf"), oval(52, 83, 1.3, 1.3, "brown"),
      oval(76, 82, 19, 11.5, "green"), line("M68 76L74 84L68 90M74 84H84M84 75L84 90", 2, "leaf"))

scene("l49_05", "Cebu", "樹林裡的瀑布，亮藍綠色的潭水上有竹筏",
      bg("green"),
      shape("M12 62V22Q24 8 50 10T90 24V62Z", "brown"),
      *[oval(x, y, r, r * .8, "green") for x, y, r in ((6, 14, 18), (28, 6, 16), (54, 2, 16), (78, 8, 16), (98, 20, 18), (4, 44, 14), (98, 48, 13))],
      *[oval(x, y, r, r * .7, "leaf") for x, y, r in ((14, 24, 8), (86, 26, 8), (36, 12, 7))],
      shape("M50 16H66Q68 40 76 62H44Q50 40 50 16Z", "cream"), line("M56 24V54M63 34V58", 2.6, "sky"),
      shape("M27 24H32Q33 44 35 62H25Q28 44 27 24Z", "cream"),
      shape("M-2 60Q50 54 102 60V102H-2Z", "sky"),
      *[oval(x, 61, r, 4.6, "cream") for x, r in ((30, 9), (50, 9), (62, 11), (74, 8))],
      line("M10 72H24M78 74H92M70 94H84", 3, "cream"),
      # 竹筏
      poly("orange", (18, 82), (56, 76), (68, 86), (28, 94)),
      line("M21 83.5L58 77.6M24 87.2L62 80.8M27 91L66 84.4", 2.8, "yellow"), line("M28 80L37 92M48 77L58 88", 2.4, "brown"))

scene("l49_06", "Cebu", "淺水裡露出的彎月形白沙洲，旁邊停著螃蟹船",
      bg("sky"),
      rect(0, 0, 100, 24, "yellow"), rect(0, 24, 100, 12, "night"),
      oval(74, 27, 20, 5, "green"), line("M66 26V14M76 26V10M85 26V16", 2.2, "brown"),
      burst(66, 13, 6, .5, 7, "green"), burst(76, 9, 7, .5, 7, "green"), burst(85, 15, 5.5, .5, 7, "green"),
      shape("M96 36Q30 38 20 62Q14 86 66 98Q34 80 44 66Q54 48 96 36Z", "cream"),
      line("M14 48Q4 66 16 84M48 80Q56 88 68 90", 2.6, "cream"),
      # 螃蟹船
            shape("M46 64H96Q92 74 86 74H56Q50 74 46 64Z", "brick"), line("M47 64H95", 2.6, "cream"),
      rect(56, 50, 32, 4.4, "orange"), line("M60 54V64M72 54V64M84 54V64", 2.2, "brown"),
      line("M58 66Q50 70 50 82M84 66Q92 70 92 82", 2.6, "brown"), line("M44 83H98", 3.6, "yellow"))

scene("l49_07", "Cebu", "抱著樹枝的眼鏡猴，兩隻大圓眼睛",
      bg("leaf"),
      shape("M66 -2Q86 20 102 14V34Q84 32 72 22Z", "green"), shape("M-2 76Q18 70 24 102H-2Z", "green"),
      line("M56 78Q66 94 60 104", 4, "brown"),
      line("M30 104L74 -4", 11, "brown"),
      oval(56, 70, 20, 22, "orange"), oval(60, 74, 11, 14, "cream"),
      petal(32, 34, -42, 33, 15, "orange"), petal(68, 34, 42, 33, 15, "orange"), petal(28, 28, -42, 20, 8, "brick"), petal(72, 28, 42, 20, 8, "brick"),
      oval(50, 36, 30, 25, "orange"),
      oval(36, 36, 14, 14, "brown"), oval(64, 36, 14, 14, "brown"), oval(36, 36, 11.6, 11.6, "yellow"), oval(64, 36, 11.6, 11.6, "yellow"),
      oval(36, 36, 4.6, 4.6, "brown"), oval(64, 36, 4.6, 4.6, "brown"),
      oval(50, 48, 4, 3, "brown"), line("M44 54Q50 58 56 54", 2.4, "brown"),
      line("M66 68Q50 66 40 70M68 88Q50 90 36 86", 7, "orange"),
      line("M41 67L34 64M40 70.5L32 71M41 74L35 78M37 83L30 80M36 86.5L28 87M37 90L32 94", 3.2, "orange"))

# ---------- 雪梨 ----------

scene("l50_03", "Sydney", "弧形沙灘，岩石邊一座白邊的海水泳池",
      bg("night"),
      rect(0, 0, 100, 18, "sky"),
      shape("M-2 14Q20 6 46 9T102 12V28L50 20L-2 24Z", "green"),
      *[p for x, y in ((10, 13), (25, 10), (41, 10), (57, 11), (73, 13), (89, 15)) for p in (
          rect(x - 5, y, 10, 7, "cream"), poly("brick", (x - 7, y + 1), (x, y - 6), (x + 7, y + 1)))],
      # 弧形沙灘
      shape("M-2 22Q50 14 102 26V46Q88 34 60 33Q30 33 14 50L-2 56Z", "yellow"),
      line("M102 47Q88 36 60 35.5Q32 36 17 51", 4, "cream"),
      line("M62 46H76M44 52H54M80 54H92", 3, "sky"),
      shape("M-2 50Q8 46 18 53L36 60L92 72L84 102H-2Z", "brown"),
      # 泳池
      poly("cream", (12, 62), (84, 75), (74, 101), (0, 88)), poly("sky", (18, 67.5), (76, 78), (69, 95), (9, 84)),
      line("M15 73L74 83.5M12 78.5L71.5 89.5", 1.8, "night"),
      # 浪打進來
      *[oval(x, y, r, r, "cream") for x, y, r in ((82, 73, 7), (90, 79, 8), (86, 89, 8), (76, 70, 4.5), (95, 69, 4), (94, 93, 6))],
      line("M86 62L84 57M94 63L96 57M75 64L71 60", 3, "cream"))

scene("l50_04", "Sydney", "山谷邊並排的三根砂岩柱，遠處是藍色森林",
      bg("cream"),
      shape("M-2 34H30L38 38H70L78 34H102V60H-2Z", "sky"), shape("M-2 48Q30 42 60 50T102 46V94H-2Z", "night"),
      line("M54 60Q62 56 70 60M80 58Q88 54 96 58M72 68Q80 64 90 68", 2.6, "sky"),
      shape("M-2 26Q8 24 14 34L18 60L24 78V102H-2Z", "green"),
      shape("M18 80L20 40L25 20L31 11L39 15L43 32L45 50L48 52L49 34L54 24L62 26L66 44L67 58L70 60L72 46L77 38L84 42L87 60L92 82Z", "orange"),
      shape("M39 15L43 32L45 50L46 82H36L38 50L35 30ZM62 26L66 44L67 58L68 82H58L60 52ZM84 42L87 60L92 82H80L81 58Z", "brick"),
      line("M24 38H33M23 50H34M51 44H57M50 56H57M73 56H79M22 64H33M51 67H57M73 68H79", 2.4, "brown"),
      shape("M-2 74Q14 70 26 78Q44 72 58 80Q78 74 102 88V102H-2Z", "green"),
      *[oval(x, y, r, r * .8, "leaf") for x, y, r in ((10, 90, 10), (34, 92, 9), (60, 94, 10), (86, 96, 9))])

scene("l50_05", "Sydney", "高樓中間一根細柱，撐著金色的圓塔頂",
      bg("night"),
      rect(4, 62, 20, 40, "brick"), rect(78, 54, 20, 48, "brick"), rect(18, 74, 16, 28, "sky"), rect(66, 72, 16, 30, "sky"),
      *[rect(x, y, 4, 4, "yellow") for x, y in ((8, 67), (15, 67), (8, 77), (82, 60), (89, 60), (82, 70), (89, 70))],
      *[rect(x, y, 4, 4, "night") for x, y in ((21, 80), (27, 80), (21, 89), (70, 78), (76, 78), (76, 88))],
      line("M50 14V2", 2.6, "cream"),
      line("M38 100Q50 66 40 40M62 100Q50 66 60 40M44 100Q51 66 45 40M56 100Q49 66 55 40", 1.8, "cream"),
      rect(46.5, 38, 7, 64, "cream"),
      rect(43, 11, 14, 8, "orange"), rect(38, 17, 24, 5, "yellow"),
      shape("M30 22H70V32L61 44H39L30 32Z", "yellow"), rect(30, 25, 40, 4.4, "brown"), line("M33 34.5H67M37 39.5H63", 2.2, "orange"))

scene("l50_06", "Sydney", "整條街長的砂岩大樓，中間一個銅綠大圓頂",
      bg("sky"),
      rect(0, 90, 100, 10, "roof"),
      rect(0, 50, 100, 42, "orange"), rect(0, 47, 100, 4, "cream"), rect(0, 67, 100, 2.6, "cream"),
      *[p for x in (8, 27, 73, 92) for p in (rect(x - 5, 40, 10, 9, "orange"), dome(x, 41, 13, 11, "green"), line(f"M{x} 31V26", 2, "green"))],
      rect(35, 36, 30, 14, "orange"), rect(33, 34, 34, 4, "cream"), *[arch(x, 48, 4.4, 8, "brown") for x in (41, 50, 59)],
      shape("M33 35Q32 11 50 10Q68 11 67 35Z", "green"), line("M50 12V33M42 14Q38 22 39 33M58 14Q62 22 61 33", 2, "leaf"),
      rect(46, 5, 8, 6, "cream"), dome(50, 6, 9, 5, "green"), line("M50 2V-2", 2, "green"),
      *[arch(x, 66, 8, 13, "brown") for x in (8, 22, 36, 64, 78, 92)], arch(50, 66, 13, 15, "yellow"),
      rect(0, 76, 100, 5, "green"), *[rect(x, 81, 11, 10, "brown") for x in (2.5, 16.5, 30.5, 58.5, 72.5, 86.5)], rect(44, 80, 12, 11, "yellow"))


def deco(x):
    """月神樂園入口的裝飾藝術尖塔：鱗片一層層收上去"""
    out = [rect(x - 10, 46, 20, 46, "cream"), line(f"M{x - 5} 50V88M{x} 50V88M{x + 5} 50V88", 2.4, "orange")]
    for w, y, c in ((24, 48, "sky"), (20, 39, "cream"), (16, 30, "sky"), (11, 21, "cream")):
        out.append(shape(f"M{n(x - w / 2)} {y}V{y - 5}Q{n(x - w / 2)} {y - 13} {x} {y - 15}Q{n(x + w / 2)} {y - 13} {n(x + w / 2)} {y - 5}V{y}Z", c))
    return out + [poly("yellow", (x - 3, 10), (x, -2), (x + 3, 10))]


scene("l50_07", "Sydney", "港邊老遊樂園，兩座尖塔夾著放射光芒的入口",
      bg("night"),
      ring(50, 26, 19, 19, 2.6, "brick"), line("M50 7V45M31 26H69M36.5 12.5L63.5 39.5M63.5 12.5L36.5 39.5", 1.6, "brick"),
      *[oval(50 + 19 * math.cos(a), 26 + 19 * math.sin(a), 3, 3, c) for a, c in
        [(round(i * math.pi / 4, 3), ("orange", "leaf")[i % 2]) for i in range(8)]],
      *[petal(50, 84, a, 45, 5, c) for a, c in ((-60, "orange"), (-45, "yellow"), (-30, "orange"), (-15, "yellow"), (0, "orange"),
                                              (15, "yellow"), (30, "orange"), (45, "yellow"), (60, "orange"))],
      dome(50, 92, 48, 34, "brick"), dome(50, 92, 38, 26, "yellow"), dome(50, 92, 28, 19, "brown"),
      *deco(17), *deco(83),
      rect(0, 90, 100, 10, "sky"), line("M8 95H24M40 95H60M76 95H92", 2.4, "night"))

# ---------- 伊斯坦堡・卡帕多奇亞 ----------

scene("l51_01", "Istanbul", "一層層往上疊的灰圓頂，六座細尖宣禮塔",
      bg("sky"),
      oval(50, 96, 70, 16, "green"),
      *minaret(22, 84, 6, 4.6), *minaret(78, 84, 6, 4.6), *minaret(35, 60, 6, 4), *minaret(65, 60, 6, 4),
      rect(16, 66, 68, 22, "cream"), rect(26, 54, 48, 14, "cream"), rect(35, 40, 30, 14, "cream"),
      dome(28, 68, 18, 10, "roof"), dome(72, 68, 18, 10, "roof"),
      dome(38, 55, 20, 12, "roof"), dome(62, 55, 20, 12, "roof"), dome(50, 68, 30, 15, "roof"),
      rect(36, 38, 28, 4, "cream"), dome(50, 39, 30, 19, "roof"), line("M50 20V13", 2.2, "yellow"),
      line("M39 41.5H61", 1.8, "sky"),
      *[arch(x, 82, 6, 10, "night") for x in (23, 33, 67, 77)], arch(50, 88, 12, 17, "night"),
      line("M16 69.5H84", 2, "sky"),
      *minaret(8, 92, 18, 5), *minaret(92, 92, 18, 5),
      *[oval(x, 94, 14, 8, "green") for x in (8, 32, 68, 92)])

scene("l51_02", "Istanbul", "淡紅色牆上扁扁的大圓頂，四角各一座宣禮塔",
      bg("leaf"),
      *minaret(26, 80, 14, 5), *minaret(74, 80, 14, 5),
      rect(18, 56, 64, 34, "brick"), rect(28, 40, 44, 20, "brick"),
      rect(27, 36, 46, 6, "cream"), *[rect(x, 36, 2.6, 6, "brown") for x in (31, 37, 43, 49, 55, 61, 67)],
      dome(50, 37, 48, 18, "roof"), line("M50 19V12", 2.6, "yellow"),
      poly("orange", (28, 42), (35, 42), (30, 88), (17, 88)), poly("orange", (72, 42), (65, 42), (70, 88), (83, 88)),
      dome(50, 56, 26, 12, "cream"), *[arch(x, 56, 4.4, 8, "brown") for x in (43, 50, 57)],
      rect(10, 72, 80, 18, "orange"), dome(22, 73, 18, 9, "roof"), dome(78, 73, 18, 9, "roof"), dome(50, 73, 24, 10, "roof"),
      *[arch(x, 88, 6.5, 11, "brown") for x in (20, 33, 67, 80)], arch(50, 90, 10, 14, "brown"),
      *minaret(7, 90, 6, 7, "brick"), *minaret(93, 90, 6, 7),
      rect(0, 89, 100, 11, "green"))

scene("l51_04", "Istanbul", "石造圓塔，上面一圈拱窗和尖錐屋頂",
      bg("night"),
      oval(16, 18, 7, 7, "yellow"),
      poly("sky", (34, 31), (50, 5), (66, 31)), line("M50 7V1", 2.4, "yellow"),
      rect(37, 30, 26, 8, "cream"), *[arch(x, 37.5, 3.6, 5.6, "brown") for x in (41, 47, 53, 59)],
      rect(31, 37, 38, 4, "orange"),
      rect(34, 41, 32, 60, "cream"), *[arch(x, 55, 5.6, 11, "yellow") for x in (39, 46.4, 53.6, 61)],
      rect(32, 57, 36, 3.6, "orange"),
      *[arch(x, y, 4.4, 7, "brown") for x, y in ((43, 71), (57, 71), (50, 82))],
      line("M37 66H40M59 78H63M38 77H42", 2, "orange"),
      *[p for x, y, w, c in ((-4, 78, 26, "brick"), (76, 76, 28, "orange"), (14, 88, 21, "yellow"), (64, 87, 21, "brick")) for p in (
          rect(x, y, w, 26, c), poly("roof", (x - 3, y + 1), (x + w / 2, y - 9), (x + w + 3, y + 1)),
          rect(x + w * .24, y + 5, 4, 5, "cream"), rect(x + w * .6, y + 5, 4, 5, "cream"))])


def lamp(x, y, r, a, b):
    """吊著的土耳其玻璃燈"""
    return [line(f"M{x} -2V{n(y - r)}", 1.8, "brown"), poly("orange", (x - r * .5, y - r * .8), (x, y - r * 1.5), (x + r * .5, y - r * .8)),
            oval(x, y, r, r, a), poly(b, (x - r * .7, y), (x, y - r * .7), (x + r * .7, y), (x, y + r * .7)),
            oval(x, y, r * .28, r * .28, "cream"), poly("orange", (x - r * .35, y + r * .9), (x, y + r * 1.5), (x + r * .35, y + r * .9))]


scene("l51_05", "Istanbul", "拱頂長廊的市集，掛滿彩色玻璃燈和地毯",
      bg("yellow"),
      *[arch(50, 100, w, h, c) for w, h, c in ((100, 100, "orange"), (88, 92, "yellow"), (74, 82, "orange"), (62, 74, "yellow"),
                                             (50, 65, "orange"), (40, 58, "yellow"), (30, 50, "brown"))],
      arch(50, 72, 14, 20, "cream"),
      poly("cream", (0, 100), (40, 72), (60, 72), (100, 100)), line("M50 78V80M50 88V94", 3, "orange"),
      # 兩側地毯
      poly("brick", (-2, 44), (18, 50), (18, 88), (-2, 102)), poly("night", (21, 54), (32, 57), (32, 78), (21, 86)),
      poly("green", (102, 44), (82, 50), (82, 88), (102, 102)), poly("brick", (79, 54), (68, 57), (68, 78), (79, 86)),
      poly("yellow", (8, 56), (14, 70), (8, 86), (2, 72)), poly("cream", (92, 56), (98, 72), (92, 86), (86, 70)),
      poly("sky", (26.5, 60), (30, 68), (26.5, 77), (23, 69)), poly("yellow", (73.5, 60), (77, 69), (73.5, 77), (70, 68)),
      *lamp(24, 26, 9, "sky", "brick"), *lamp(76, 26, 9, "green", "yellow"), *lamp(50, 20, 10.5, "night", "sky"),
      *lamp(38, 42, 5.4, "brick", "yellow"), *lamp(62, 42, 5.4, "night", "leaf"))

scene("l51_06", "Istanbul", "城門兩側各一座八角尖頂石塔",
      bg("sky"),
      oval(8, 46, 18, 22, "green"), oval(94, 44, 18, 24, "green"),
      rect(60, 20, 12, 30, "cream"), poly("roof", (58, 21), (66, 4), (74, 21)), rect(63.5, 25, 5, 8, "brown"),
      rect(-2, 54, 104, 34, "cream"), *[rect(x, 48, 6, 8, "cream") for x in (0, 10, 84, 94)],
      line("M0 62H14M88 62H100M2 76H14M88 74H98", 2.2, "orange"),
      rect(32, 44, 36, 44, "cream"), *[rect(x, 38, 5, 8, "cream") for x in (33.5, 43.5, 53.5, 62)],
      line("M34 48H66", 2.4, "orange"),
      arch(50, 90, 24, 33, "orange"), arch(50, 90, 18, 27, "brown"), rect(41, 63, 18, 5, "green"),
      *[p for x in (24, 76) for p in (
          rect(x - 9, 34, 18, 54, "cream"), rect(x + 3, 34, 6, 54, "orange"), rect(x - 11, 32, 22, 5, "brown"),
          poly("roof", (x - 11, 33), (x, 6), (x + 11, 33)), line(f"M{x} 8V2", 2.2, "yellow"),
          rect(x - 5, 44, 4, 9, "brown"), rect(x - 5, 64, 4, 9, "brown"))],
      rect(0, 87, 100, 13, "leaf"), poly("cream", (40, 87), (60, 87), (72, 102), (28, 102)))


def terrace(x, y, rx, drop):
    """一階石灰池：白色的盆、淺藍的水、往下掛的石灰"""
    ry = rx * .27
    marks = "".join(f"M{n(x + rx * k)} {n(y + ry * (1 - k * k) ** .5 + 4)}V{n(y + ry * (1 - k * k) ** .5 + drop * h)}"
                    for k, h in ((-.72, .7), (-.42, 1), (-.12, .75), (.18, 1), (.48, .8), (.76, .65)))
    return [shape(f"M{n(x - rx)} {n(y)}Q{n(x - rx * .9)} {n(y + drop + ry)} {n(x)} {n(y + drop + ry)}"
                  f"T{n(x + rx)} {n(y)}Z".replace("T", f"Q{n(x + rx * .9)} {n(y + drop + ry)} "), "cream"),
            line(marks, 2.4, "sky"), oval(x, y, rx, ry, "cream"), oval(x, y, rx - 2.2, ry - 1.4, "night"),
            oval(x, y + 1.2, rx - 2.2, ry - 2.4, "sky")]


scene("l51_07", "Istanbul", "雪白的石灰台地，一階一階的淺藍水池",
      bg("orange"),
      oval(82, 14, 8, 8, "yellow"),
      shape("M-2 40Q30 28 60 36T102 30V60H-2Z", "brick"),
      shape("M-2 10Q18 8 34 19Q48 30 66 36Q84 42 102 44V102H-2Z", "cream"),
      *terrace(14, 25, 21, 13), *terrace(52, 42, 24, 14), *terrace(8, 52, 23, 14), *terrace(90, 58, 24, 14),
      *terrace(50, 71, 28, 15), *terrace(4, 84, 24, 14), *terrace(94, 88, 25, 14))


def column(x, w, top, base, ink, shade):
    return [rect(x - w / 2, top, w, base - top, ink), rect(x + w * .14, top, w * .36, base - top, shade),
            poly(ink, (x - w * .95, top - w * .5), (x + w * .95, top - w * .5), (x + w * .5, top + w * .35), (x - w * .5, top + w * .35)),
            rect(x - w * .75, base - w * .4, w * 1.5, w * .4, ink)]


scene("l51_08", "Istanbul", "地下一排排石柱站在淺水裡，黃紅燈光倒映水面",
      bg("brown"),
      # 拱頂
      *[arch(x, 60, 30, 56, "brick") for x in (17, 50, 83)], *[arch(x, 60, 23, 50, "brown") for x in (17, 50, 83)],
      arch(50, 60, 17, 38, "orange"), arch(50, 60, 11, 31, "yellow"),
      *[p for x in (10, 24, 76, 90) for p in column(x, 5, 30, 60, "brick", "orange")],
      rect(0, 60, 100, 40, "night"),
      poly("orange", (44, 60), (56, 60), (59, 84), (41, 84)), poly("yellow", (47, 60), (53, 60), (54, 76), (46, 76)),
      *[rect(x - 2.5, 61, 5, 16, "brick") for x in (10, 24, 76, 90)],
      *[p for x in (0.5, 33.5, 66.5, 99.5) for p in (rect(x - 4.5, 68, 9, 26, "brick"), *column(x, 9, 24, 67, "yellow", "orange"))],
      line("M10 72H26M40 88H60M74 72H90M12 90H24M76 88H88M42 70H58", 2.6, "night"),
      line("M14 82H24M76 82H88M44 94H56", 2.4, "sky"))

# ---------- 名稱與比對字 ----------

NAMES.update({
    "l45_01": "查龍寺", "l45_02": "普吉大佛", "l45_03": "普吉老街", "l45_04": "皮皮島瑪雅灣", "l45_05": "攀牙灣 007 島",
    "l45_06": "神仙半島", "l46_02": "藍廟", "l46_03": "黑屋博物館", "l46_04": "清萊金色鐘樓", "l46_05": "金三角",
    "l47_01": "婆那加占婆塔", "l47_02": "珍珠島樂園纜車", "l47_03": "石頭教堂（芽莊大教堂）", "l47_04": "龍山寺",
    "l47_05": "芽莊海灘與香塔", "l48_01": "大叻火車站", "l48_02": "瘋狂屋", "l48_03": "雞教堂（大叻大教堂）", "l48_04": "春香湖",
    "l48_05": "林園廣場", "l48_07": "靈福寺", "l49_02": "麥哲倫十字架", "l49_03": "聖嬰大教堂", "l49_04": "沙丁魚風暴（墨寶）",
    "l49_05": "嘉華山瀑布", "l49_06": "處女島（薄荷島）", "l49_07": "眼鏡猴保護區", "l50_03": "邦代海灘", "l50_04": "藍山三姐妹岩",
    "l50_05": "雪梨塔", "l50_06": "維多利亞女王大廈", "l50_07": "月神樂園", "l51_01": "藍色清真寺", "l51_02": "聖索菲亞大教堂",
    "l51_04": "加拉達塔", "l51_05": "大市集", "l51_06": "托普卡匹皇宮", "l51_07": "棉堡", "l51_08": "地下水宮殿",
})

WORDS.update({
    "l45_01": ["查龍寺", "查隆寺", "查龙寺", "วัดฉลอง", "วัดไชยธาราราม", "Wat Chalong", "Wat Chaiyathararam", "Chalong Temple"],
    "l45_02": ["普吉大佛", "普吉島大佛", "普吉岛大佛", "พระใหญ่เมืองภูเก็ต", "พระใหญ่ภูเก็ต", "Phuket Big Buddha", "Big Buddha Phuket",
               "พระพุทธมิ่งมงคลเอกนาคคีรี"],
    "l45_03": ["普吉老街", "普吉鎮老街", "普吉古城", "普吉老城", "普吉镇老街", "เมืองเก่าภูเก็ต", "ถนนถลาง", "ซอยรมณีย์", "Phuket Old Town",
               "Old Phuket Town", "Thalang Road", "Soi Romanee"],
    "l45_04": ["瑪雅灣", "瑪雅海灘", "玛雅湾", "玛雅海滩", "小皮皮島", "小皮皮岛", "อ่าวมาหยา", "เกาะพีพีเล", "Maya Bay", "Phi Phi Leh", "Phi Phi Le"],
    "l45_05": ["007島", "007 島", "007岛", "007 岛", "詹姆士龐德島", "龐德島", "詹姆斯邦德岛", "攀牙灣", "攀牙湾", "เขาตะปู", "เกาะตะปู", "เขาพิงกัน",
               "อ่าวพังงา", "Ko Tapu", "Koh Tapu", "Khao Phing Kan", "James Bond Island", "Phang Nga Bay", "Phang-nga Bay"],
    "l45_06": ["神仙半島", "神仙半岛", "แหลมพรหมเทพ", "Promthep Cape", "Phromthep Cape", "Laem Phromthep", "Laem Promthep"],
    "l46_02": ["藍廟", "蓝庙", "龍蘇町寺", "วัดร่องเสือเต้น", "Wat Rong Suea Ten", "Wat Rong Sua Ten", "Blue Temple"],
    "l46_03": ["黑屋博物館", "黑屋博物馆", "พิพิธภัณฑ์บ้านดำ", "บ้านดำ", "Baan Dam", "Ban Dam Museum", "Black House Museum", "Black House Chiang Rai"],
    "l46_04": ["清萊金色鐘樓", "清萊鐘樓", "清萊鐘塔", "金色鐘樓", "清莱钟楼", "金色钟楼", "หอนาฬิกาเชียงราย", "หอนาฬิกาเฉลิมพระเกียรติ",
               "Chiang Rai Clock Tower", "Golden Clock Tower"],
    "l46_05": ["金三角", "สามเหลี่ยมทองคำ", "สบรวก", "Golden Triangle", "Sop Ruak"],
    "l47_01": ["婆那加", "占婆塔", "天依女神廟", "天依女神庙", "Tháp Bà Ponagar", "Tháp Bà", "Ponagar", "Po Nagar"],
    "l47_02": ["珍珠島", "珍珠岛", "珍珠樂園", "珍珠乐园", "VinWonders Nha Trang", "Vinpearl Land Nha Trang", "Vinpearl Cable Car", "Cáp treo Vinpearl",
               "Hòn Tre", "Vinpearl Harbour"],
    "l47_03": ["芽莊大教堂", "芽莊石頭教堂", "石頭教堂", "芽庄大教堂", "石头教堂", "Nhà thờ Núi", "Nhà thờ Đá Nha Trang", "Nhà thờ chánh tòa Kitô Vua",
               "Nha Trang Cathedral", "Christ the King Cathedral", "Nha Trang Stone Church"],
    "l47_04": ["芽莊龍山寺", "隆山寺", "龍山寺（芽莊", "芽庄龙山寺", "Chùa Long Sơn", "Long Son Pagoda", "Long Son Temple"],
    "l47_05": ["香塔", "沉香塔", "芽莊海灘", "芽庄海滩", "Tháp Trầm Hương", "Quảng trường 2 tháng 4", "Bãi biển Nha Trang", "Tram Huong Tower",
               "Agarwood Tower", "Nha Trang Beach"],
    "l48_01": ["大叻火車站", "大叻火车站", "大叻車站", "Ga Đà Lạt", "Da Lat Railway Station", "Dalat Railway Station", "Dalat Train Station", "Da Lat Station"],
    "l48_02": ["瘋狂屋", "疯狂屋", "瘋狂旅館", "Biệt thự Hằng Nga", "Hằng Nga", "Hang Nga Guesthouse", "Hang Nga Villa", "Crazy House"],
    "l48_03": ["雞教堂", "鸡教堂", "公雞教堂", "大叻大教堂", "大叻主教座堂", "Nhà thờ Con Gà", "Nhà thờ chính tòa Đà Lạt", "Da Lat Cathedral",
               "Dalat Cathedral", "Chicken Church", "St. Nicholas Cathedral, Da Lat"],
    "l48_04": ["春香湖", "Hồ Xuân Hương", "Xuan Huong Lake", "Ho Xuan Huong"],
    "l48_05": ["林園廣場", "林圓廣場", "林苑廣場", "林园广场", "Quảng trường Lâm Viên", "Lam Vien Square"],
    "l48_07": ["靈福寺", "灵福寺", "靈福塔", "碎瓷寺", "碎玻璃寺", "Chùa Linh Phước", "Chùa Ve Chai", "Linh Phuoc"],
    "l49_02": ["麥哲倫十字架", "麦哲伦十字架", "Krus ni Magallanes", "Magellan's Cross", "Magellan’s Cross", "Magellan Cross"],
    "l49_03": ["聖嬰大教堂", "聖嬰聖殿", "圣婴大教堂", "圣婴圣殿", "Basilica Minore del Santo Niño", "Basilica del Santo Niño", "Basilica del Santo Nino",
               "Santo Niño de Cebu", "Santo Nino Church"],
    "l49_04": ["沙丁魚風暴", "沙丁鱼风暴", "墨寶", "墨宝", "莫阿爾博阿爾", "Moalboal", "Sardine Run", "Panagsama"],
    "l49_05": ["嘉華山瀑布", "卡瓦山瀑布", "川山瀑布", "嘉华山瀑布", "卡瓦山瀑布溯溪", "Kawasan Falls", "Kawasan Canyoneering", "Badian Canyoneering"],
    "l49_06": ["處女島", "处女岛", "Virgin Island", "Pungtud", "Isola di Francesco"],
    "l49_07": ["眼鏡猴", "眼镜猴", "Tarsier", "Mamag"],
    "l50_03": ["邦代海灘", "邦迪海灘", "邦迪海滩", "邦代海滩", "冰山泳池", "Bondi Beach", "Bondi Icebergs", "Icebergs Pool"],
    "l50_04": ["三姐妹岩", "三姊妹岩", "藍山國家公園", "蓝山国家公园", "回聲角", "回声谷", "Three Sisters", "Blue Mountains", "Echo Point"],
    "l50_05": ["雪梨塔", "悉尼塔", "Sydney Tower", "Centrepoint Tower"],
    "l50_06": ["維多利亞女王大廈", "維多利亞女皇大廈", "维多利亚女王大厦", "维多利亚女皇大厦", "Queen Victoria Building"],
    "l50_07": ["月神樂園", "月神公園", "月神乐园", "月神公园", "Luna Park Sydney", "Luna Park"],
    "l51_01": ["藍色清真寺", "蓝色清真寺", "蘇丹艾哈邁德清真寺", "苏丹艾哈迈德清真寺", "Sultanahmet Camii", "Sultan Ahmet Camii", "Blue Mosque", "Sultan Ahmed Mosque"],
    "l51_02": ["聖索菲亞", "圣索菲亚", "Ayasofya", "Hagia Sophia", "Aya Sofya"],
    "l51_04": ["加拉達塔", "加拉塔塔", "加拉太塔", "加拉塔石塔", "Galata Kulesi", "Galata Tower"],
    "l51_05": ["大市集", "大巴扎", "大巴札", "Kapalıçarşı", "Kapali Carsi", "Grand Bazaar"],
    "l51_06": ["托普卡匹", "托普卡帕", "托普卡珀", "Topkapı", "Topkapi"],
    "l51_07": ["棉堡", "棉花堡", "帕穆克卡萊", "帕慕卡萊", "希拉波利斯", "Pamukkale", "Hierapolis"],
    "l51_08": ["地下水宮殿", "地下水宮", "地下水宫", "耶萊巴坦", "Yerebatan Sarnıcı", "Yerebatan", "Basilica Cistern"],
})


# ---------- 預覽 ----------

GROUPS = (("Phuket", "普吉"), ("ChiangRai", "清萊"), ("NhaTrang", "芽莊"), ("Dalat", "大叻"), ("Cebu", "宿霧・薄荷島"),
          ("Sydney", "雪梨"), ("Istanbul", "伊斯坦堡・卡帕多奇亞"))


def svg(pieces):
    from build import svg_piece
    return '<svg viewBox="0 0 100 100">' + "".join(svg_piece(*p) for p in pieces) + "</svg>"


def page(dark):
    body = ""
    for file, title in GROUPS:
        keys = [k for k in SCENES if FILES[k] == file]
        body += f"<h2>{title} {len(keys)} 個</h2><div class='grid'>"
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
    prof = Path(tempfile.mkdtemp(prefix="_chrome_l8_", dir=HERE))  # 自己的設定檔，同時有別的 Chrome 在跑才不會互相卡住
    tmp = HERE / "_tmp_l8.html"  # 跟別區的腳本分開，才不會互相蓋掉
    tmp.write_text(html, "utf8")
    Path(png).unlink(missing_ok=True)
    p = subprocess.Popen([CHROME, "--headless=new", "--disable-gpu", "--no-first-run", "--hide-scrollbars", f"--user-data-dir={prof}",
                          f"--force-device-scale-factor={scale}", f"--window-size={w},{h}", f"--screenshot={png}", tmp.as_uri()],
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        p.wait(timeout=60)
    except subprocess.TimeoutExpired:  # 有時圖存好了 Chrome 還不肯結束，只關自己開的這一個
        subprocess.run(["taskkill", "/PID", str(p.pid), "/T", "/F"], capture_output=True)
    finally:
        tmp.unlink()
        for _ in range(10):  # Chrome 剛關，檔案要過一下才放開
            shutil.rmtree(prof, ignore_errors=True)
            if not prof.exists():
                break
            time.sleep(.5)
    assert Path(png).exists(), f"沒有出圖：{png}"


if __name__ == "__main__":
    assert set(SCENES) == set(NAMES) == set(WORDS) and all(WORDS.values())
    assert all(ink in INK for v in SCENES.values() for _, _, ink in v)
    flat = [w.lower() for v in WORDS.values() for w in v]
    assert len(flat) == len(set(flat)), sorted({w for w in flat if flat.count(w) > 1})
    shoot(page(False), HERE / "預覽-l8-淺色.png", 1200, 1720)
    shoot(page(True), HERE / "預覽-l8-深色.png", 1200, 1720)
    print(len(SCENES), "個")
