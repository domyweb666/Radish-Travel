# L17 批：首爾 app 第一版用的站，各畫一張專屬圖。格式、顏色、函式都沿用上一層的 scenes.py（那份不改）。
# 跑法：python scenes_l17.py，重出 預覽-l17-淺色.png、預覽-l17-深色.png。
# 哪一站用哪張寫在 app 的 scenes.json（手寫的），check() 會對；比對字只有首爾附近算，照 城市與地標.json 首爾那一段的 existing 接進去。
# 路徑只用大寫 M L H V Q T C Z，之後可以直接交給 build.py 轉 Swift。
import json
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
NAMES = {}    # 地點的中文名
WORDS = {}    # 站名裡有這些字就用這張圖
PLACE = {}    # seoul.json 的地點代號 → 圖的代號
ALIAS = {}


def scene(key, file, label, *pieces):
    SCENES[key] = list(pieces)
    LABELS[key] = label
    FILES[key] = file


def about(key, place, name, *words):
    PLACE[place] = key
    NAMES[key] = name
    WORDS[key] = list(words)


def n(v): return f"{round(v, 1):g}"


def poly(ink, *pts):
    return shape("M" + "L".join(f"{n(x)} {n(y)}" for x, y in pts) + "Z", ink)


def arch(x, w, top, bottom, ink):
    """圓拱的門窗，x 是左邊"""
    r = w / 2
    return shape(f"M{n(x)} {n(bottom)}V{n(top + r)}Q{n(x)} {n(top)} {n(x + r)} {n(top)}Q{n(x + w)} {n(top)} {n(x + w)} {n(top + r)}V{n(bottom)}Z", ink)


def kroof(cx, top, bottom, half, ridge, ink="roof", lift=4):
    """韓式屋頂：屋脊平、屋簷兩端往上翹"""
    m = top + (bottom - top) * .72
    return shape(f"M{n(cx - half)} {n(bottom - lift)}Q{n(cx - ridge - (half - ridge) * .35)} {n(m)} {n(cx - ridge)} {n(top)}H{n(cx + ridge)}"
                 f"Q{n(cx + ridge + (half - ridge) * .35)} {n(m)} {n(cx + half)} {n(bottom - lift)}Q{n(cx + half * .6)} {n(bottom)} {n(cx)} {n(bottom)}"
                 f"Q{n(cx - half * .6)} {n(bottom)} {n(cx - half)} {n(bottom - lift)}Z", ink)


# ---------- 老房子與古蹟 ----------

scene("s_changdeok", "Seoul", "池邊的小亭子，兩根石柱踩在水裡，倒影在池面上",
      bg("leaf"),
      oval(10, 26, 24, 26, "green"), oval(88, 24, 26, 28, "green"), oval(50, 12, 26, 18, "green"),
      rect(0, 56, 100, 44, "sky"), rect(0, 50, 100, 7, "orange"), line("M0 58H100", 2.4, "roof"),
      # 倒影
      shape("M27 74H69Q74 80 70 84Q64 94 48 94Q32 94 26 84Q22 80 27 74Z", "night"), line("M22 81H42M50 87H74", 2.4, "sky"),
      # 亭子
      rect(29, 54, 7, 17, "cream"), rect(60, 54, 7, 17, "cream"), line("M24 71.5H40M56 71.5H72", 2.2, "cream"),
      rect(24, 50, 48, 5, "brown"), rect(26, 34, 44, 17, "brick"),
      *[rect(x, 37, 7, 11, "leaf") for x in (30, 39.5, 49.5, 59)],
      kroof(48, 12, 36, 37, 13), line("M35 12H61", 4, "brown"), oval(48, 10, 3.4, 3.4, "brown"),
      # 荷葉
      oval(82, 74, 12, 5, "green"), oval(92, 84, 13, 5.5, "green"), oval(74, 91, 13, 5.5, "green"), oval(10, 88, 13, 5.5, "green"),
      oval(83, 71, 4.4, 4, "pink"), oval(12, 84, 4.4, 4, "pink"))
about("s_changdeok", "p6", "昌德宮與後苑", "昌德宮", "昌德宫", "창덕궁", "芙蓉池", "芙蓉亭", "부용지", "부용정", "Changdeokgung", "Huwon Secret Garden")

scene("s_ikseon", "Seoul", "矮矮的瓦屋小店，藍綠色牆上兩扇圓窗，門口擺著盆栽",
      bg("orange"),
      line("M-4 8Q50 26 104 6", 1.6, "brown"), *[oval(x, y, 3.4, 3.4, "yellow") for x, y in ((10, 14), (28, 18), (50, 19), (72, 17), (90, 13))],
      rect(4, 48, 92, 42, "sky"), rect(4, 80, 92, 10, "roof"),
      rect(38, 50, 24, 40, "brown"), rect(41, 54, 8, 36, "yellow"), rect(51, 54, 8, 36, "yellow"), line("M41 66H49M51 66H59M41 78H49M51 78H59", 1.8, "brown"),
      *[p for x in (21, 79) for p in (oval(x, 64, 11.5, 11.5, "brown"), oval(x, 64, 9, 9, "pink"), line(f"M{x} 55V73M{x - 9} 64H{x + 9}", 1.8, "brown"), ring(x, 64, 4.4, 4.4, 1.8, "brown"))],
      shape("M-6 44Q8 42 16 28H84Q92 42 106 44V50Q50 54 -6 50Z", "roof"), line("M15 28H85", 5, "brown"),
      line("M26 31L20 47M38 31L35 48M50 31V48M62 31L65 48M74 31L80 47", 2, "brown"),
      *[oval(x, 50, 3.6, 3.6, "cream") for x in range(2, 100, 12)],
      rect(0, 90, 100, 10, "brick"),
      *[p for x in (10, 30, 70, 90) for p in (oval(x, 82, 6, 7, "green"), poly("cream", (x - 5, 86), (x + 5, 86), (x + 3.6, 95), (x - 3.6, 95)))])
about("s_ikseon", "p7", "益善洞韓屋巷", "益善洞", "익선동", "Ikseon-dong", "Ikseondong")


def hill_house(cx, y, k):
    """坡道旁的一戶韓屋：y 是牆腳，k 是大小（1 是最近的那戶）"""
    w = 27 * k
    out = [rect(round(cx - w, 1), round(y - 27 * k, 1), round(w * 2, 1), round(27 * k, 1), "cream"), rect(round(cx - w, 1), round(y - 11 * k, 1), round(w * 2, 1), round(11 * k, 1), "brick"),
           line(f"M{n(cx - w)} {n(y - 5.5 * k)}H{n(cx + w)}", 1.4 * k, "orange")]
    for d in (-15, 0, 15):
        out += [rect(round(cx + (d - 4.6) * k, 1), round(y - 23 * k, 1), round(9.2 * k, 1), round(10 * k, 1), "brown"),
                rect(round(cx + (d - 3) * k, 1), round(y - 21.4 * k, 1), round(6 * k, 1), round(6.8 * k, 1), "orange")]
    out += [kroof(cx, y - 47 * k, y - 25 * k, 35 * k, 19 * k, "roof", 5 * k), line(f"M{n(cx - 19 * k)} {n(y - 47 * k)}H{n(cx + 19 * k)}", 3.4 * k, "brown")]
    out.append(line("".join(f"M{n(cx + a * k)} {n(y - 44 * k)}L{n(cx + b * k)} {n(y - 28 * k)}" for a, b in ((-14, -20), (-5, -7), (5, 7), (14, 20))), 1.5 * k, "purple"))
    return out


scene("s_bukchon", "Seoul", "坡道兩邊一層一層的瓦屋頂，遠處看得到山上的塔",
      bg("sky"),
      oval(50, 46, 40, 18, "green"), line("M50 30V16", 2.6, "cream"), rect(46.8, 18, 6.4, 4, "roof"), line("M50 16V9", 1.4, "brick"),
      rect(0, 48, 100, 52, "green"),
      poly("yellow", (47, 46), (53, 46), (74, 104), (26, 104)), line("M46 56H54M43 66H57M39 78H61M35 91H65", 1.6, "orange"),
      *[p for y, d, k in ((55, 19, .42), (72, 29, .66), (99, 43, 1)) for s in (-1, 1) for p in hill_house(50 + s * d, y, k)])
about("s_bukchon", "p2", "北村韓屋村", "北村韓屋", "北村韩屋", "북촌한옥마을", "北村八景", "Bukchon Hanok Village", "Bukchon")

# ---------- 市場 ----------

scene("s_tongin", "Seoul", "黑色便當盒裝滿小菜，旁邊三枚方孔銅錢",
      bg("leaf"),
      shape("M10 12H90Q96 12 96 18V60Q96 66 90 66H10Q4 66 4 60V18Q4 12 10 12Z", "roof"),
      rect(9, 17, 38, 21, "brown"), rect(51, 17, 40, 21, "brown"), rect(9, 42, 26, 19, "brown"), rect(39, 42, 24, 19, "brown"), rect(67, 42, 24, 19, "brown"),
      # 辣炒年糕
      line("M15 24L27 22M31 23L42 26M15 32L25 31M30 33L42 32M22 27L34 28", 5, "brick"),
      # 海苔飯捲
      *[p for x in (59, 71, 83) for p in (oval(x, 27.5, 6.4, 7.4, "green"), oval(x, 27.5, 4.8, 5.8, "cream"), oval(x, 27.5, 2.2, 2.6, "orange"))],
      # 煎餅、青菜、煎蛋捲
      oval(18, 52, 7, 6, "yellow"), oval(27, 51, 6.4, 6, "orange"),
      line("M43 47Q50 53 58 47M43 53Q50 59 59 53M45 57Q52 50 58 57", 3, "leaf"),
      *[rect(x, 45, 5, 13, "yellow") for x in (69.5, 76.5, 83.5)],
      # 銅錢
      *[p for x, y in ((24, 81), (50, 84), (76, 80)) for p in (oval(x, y, 13, 13, "orange"), oval(x, y, 11, 11, "yellow"), ring(x, y, 8.6, 8.6, 1.6, "orange"), rect(x - 3.4, y - 3.4, 6.8, 6.8, "brown"))])
about("s_tongin", "p3", "通仁市場", "通仁市場", "通仁市场", "통인시장", "銅錢便當", "엽전 도시락", "Tongin Market")

scene("s_gwangjang", "Seoul", "大鐵盤上煎得金黃的綠豆煎餅，旁邊一把鍋鏟",
      bg("night"),
      line("M34 14Q28 8 34 2M50 12Q44 6 50 0M66 14Q60 8 66 2", 3.6, "cream"),
      oval(50, 60, 47, 38, "roof"), oval(50, 58, 43, 34, "brown"),
      *[p for x, y, r in ((29, 50, 17), (68, 44, 17), (48, 74, 17))
        for p in (oval(x, y + 2.4, r + 1, r * .8, "brick"), oval(x, y, r, r * .8, "orange"), ring(x, y, r - 1.6, r * .8 - 1.6, 2, "yellow"), oval(x - 5, y + 1, 5, 3.4, "yellow"), oval(x + 6, y - 2, 4.4, 3, "yellow"),
                  line(f"M{x - 8} {y - 4}L{x - 2} {y - 6}M{x + 3} {y + 5}L{x + 9} {y + 2}M{x - 7} {y + 5}L{x - 3} {y + 3}", 2.6, "green"),
                  line(f"M{x + 2} {y - 7}L{x + 7} {y - 6}M{x - 1} {y}L{x + 3} {y + 1}M{x - 2} {y + 8}L{x + 2} {y + 8}", 2.2, "cream"))],
      line("M83 72L101 90", 6, "orange"), poly("cream", (68, 66), (78, 56), (88, 70), (82, 76)), line("M74 65L80 71M78 61L84 67", 1.6, "roof"))
about("s_gwangjang", "p9", "廣藏市場", "廣藏市場", "广藏市场", "광장시장", "綠豆煎餅", "빈대떡", "Gwangjang Market")


def alley(s):
    """南大門市場一側的攤子：條紋棚子和貨堆"""
    def x(v): return 50 + s * v
    out = [poly("brown", (x(52), 20), (x(24), 40), (x(24), 74), (x(52), 100))]
    cols = ("orange", "cream") * 3
    for i, c in enumerate(cols):
        a, b = i / 6, (i + 1) / 6
        def top(t): return (x(52 - 26 * t), 14 + 22 * t)
        def bot(t): return (x(43 - 24 * t), 40 + 10 * t)
        out.append(poly("brick" if c == "orange" and s > 0 else c, top(a), top(b), bot(b), bot(a)))
    out += [oval(x(40), 50, 3.6, 3.6, "yellow"), oval(x(28), 53, 2.6, 2.6, "yellow")]
    goods = ((46, 74, 9, "yellow"), (36, 70, 7, "green"), (28.5, 67, 5, "pink")) if s < 0 else ((46, 74, 9, "sky"), (36, 70, 7, "yellow"), (28.5, 67, 5, "leaf"))
    out += [oval(x(v), y, r, r, c) for v, y, r, c in goods]
    out.append(poly("orange", (x(54), 74), (x(23), 67), (x(23), 76), (x(54), 100)))
    return out


scene("s_namdaemun", "Seoul", "兩排棚子的市場街，街底是石頭底座的城門樓",
      bg("sky"),
      poly("roof", (22, 70), (78, 70), (110, 104), (-10, 104)),
      # 崇禮門
      poly("cream", (24, 52), (76, 52), (78, 74), (22, 74)), line("M23 60H77M23 67H77", 1.4, "orange"), arch(44, 12, 57, 74, "brown"),
      rect(34, 40, 32, 12, "brick"), rect(38, 26, 24, 8, "brick"), rect(36, 46, 28, 3, "green"),
      kroof(50, 32, 43, 27, 14), kroof(50, 13, 29, 25, 11), line("M39 13H61", 3, "brown"),
      *alley(-1), *alley(1))
about("s_namdaemun", "p12", "南大門市場", "南大門市場", "南大门市场", "남대문시장", "Namdaemun Market")


def nugget(x, y, r, ink, turn=1):
    """醬燒炸雞塊：不規則的一塊，turn 是左右翻"""
    def q(a, b): return f"{n(x + turn * a * r)} {n(y + b * r)}"
    d = f"M{q(-.95, .15)}Q{q(-1.05, -.55)} {q(-.45, -.6)}Q{q(-.2, -1.1)} {q(.35, -.85)}Q{q(1.1, -.75)} {q(.9, -.1)}Q{q(1.15, .6)} {q(.45, .7)}Q{q(-.1, 1.05)} {q(-.5, .7)}Q{q(-1, .7)} {q(-.95, .15)}Z"
    return [shape(d, ink), line(d, 1.6, "brown"), line(f"M{q(-.5, -.2)}L{q(-.1, -.5)}", 2.2, "yellow"), oval(x + turn * r * .4, y - r * .2, 1.3, 1.1, "cream"),
            oval(x, y + r * .3, 1.3, 1.1, "cream"), oval(x + turn * r * .55, y + r * .35, 1.3, 1.1, "cream")]


scene("s_mangwon", "Seoul", "市場拱頂下，一杯插著竹籤的醬燒炸雞塊",
      bg("green"),
      *[line(f"M{50 - r} 104V{52}Q{50 - r} {52 - r} 50 {52 - r}Q{50 + r} {52 - r} {50 + r} 52V104", 3, "leaf") for r in (48, 38)],
      rect(0, 86, 100, 14, "brown"),
      *nugget(32, 40, 12, "brick"), *nugget(68, 40, 12, "brick", -1), *nugget(50, 27, 13, "brick"),
      line("M44 24L30 4M66 38L82 12", 2.6, "yellow"), oval(30, 4, 2.6, 2.6, "yellow"), oval(82, 12, 2.6, 2.6, "yellow"),
      *nugget(41, 46, 11, "orange", -1), *nugget(59, 46, 11, "orange"),
      poly("cream", (22, 50), (78, 50), (69, 94), (31, 94)), poly("orange", (24.6, 62), (75.4, 62), (72, 80), (28, 80)),
      shape("M20 47H80Q82 47 82 50Q82 53 80 53H20Q18 53 18 50Q18 47 20 47Z", "cream"),
      line("M34 71H66", 2.6, "yellow"))
about("s_mangwon", "p19", "望遠市場", "望遠市場", "望远市场", "망원시장", "Mangwon Market")

# ---------- 逛街 ----------


def shops(s, tones, signs):
    """街道一側的樓：由遠到近三棟，牆上掛空白直招牌"""
    def x(v): return 50 + s * v
    out = []
    for (v0, v1, y, b), c in zip(((13, 22, 34, 73), (20, 34, 22, 82), (32, 54, 4, 100)), tones):
        out.append(poly(c, (x(v0), y + 3), (x(v1), y), (x(v1), b + 6), (x(v0), b)))
    for (v, y, w, h), c in zip(((13.5, 44, 4.5, 14), (22, 34, 6, 18), (31, 18, 9, 28), (31, 54, 9, 18)), signs):
        out.append(rect(round(min(x(v - w / 2), x(v + w / 2)), 1), y, w, h, c))
    for (v, y, w, h), c in zip(((26, 62, 7, 14), (44, 12, 8, 10), (44, 28, 8, 10), (44, 48, 10, 8), (44, 66, 12, 26)), ("yellow", "sky", "sky", "sky", "yellow")):
        out.append(rect(round(min(x(v - w / 2), x(v + w / 2)), 1), y, w, h, c))
    return out


scene("s_myeongdong", "Seoul", "兩邊掛滿招牌的購物街，街底是山上的觀景塔",
      bg("sky"),
      oval(50, 60, 34, 24, "green"), poly("cream", (48.4, 38), (51.6, 38), (52.6, 20), (47.4, 20)), rect(44, 16, 12, 5, "roof"), rect(45.5, 21, 9, 3, "brick"), line("M50 16V5", 2, "brick"),
      poly("pink", (36, 70), (64, 70), (106, 104), (-6, 104)), line("M50 74V100M42 76L26 100M58 76L74 100", 1.6, "cream"),
      *shops(-1, ("purple", "roof", "brick"), ("yellow", "pink", "cream", "green")), *shops(1, ("orange", "brown", "night"), ("cream", "leaf", "orange", "pink")),
      # 購物袋
      line("M43 76V72Q43 66 48 66T53 72V76", 2.6, "brown"), rect(37, 75, 22, 21, "yellow"), rect(37, 82, 22, 5, "orange"))
about("s_myeongdong", "p10", "明洞逛街", "明洞逛街", "明洞購物", "明洞商圈", "明洞大街", "명동거리", "명동 쇼핑", "Myeongdong Shopping")

scene("s_hongdae", "Seoul", "街頭表演的麥克風、木吉他和音箱",
      bg("purple"),
      rect(0, 30, 20, 54, "night"), rect(78, 20, 22, 64, "night"), *[rect(x, y, 5, 6, "yellow") for x, y in ((4, 38), (12, 50), (84, 28), (92, 40), (84, 52))],
      line("M-4 14Q26 30 50 14Q76 30 104 10", 1.8, "roof"), *[oval(x, y, 3.2, 3.2, "yellow") for x, y in ((10, 19), (26, 23), (41, 19), (60, 19), (76, 22), (91, 17))],
      rect(0, 80, 100, 20, "brick"), line("M0 89H100M20 80L14 100M44 80L42 100M66 80L70 100M88 80L96 100", 1.6, "orange"),
      # 音箱
      rect(58, 52, 34, 38, "roof"), rect(61, 55, 28, 6, "brown"), oval(75, 75, 11, 11, "brown"), oval(75, 75, 5, 5, "cream"), oval(66, 58, 1.8, 1.8, "yellow"), oval(72, 58, 1.8, 1.8, "yellow"),
      # 吉他
      line("M37 60L56 20", 5, "brown"), line("M55 23L59 14", 8, "roof"),
      oval(27, 80, 16, 14, "orange"), oval(35, 63, 11.5, 11, "orange"), oval(32, 70, 5.4, 5.4, "brown"), line("M20 85L27 88.5", 3, "brown"), line("M25 85L54 24", 1.4, "cream"),
      # 麥克風架
      line("M6 94L14 88L22 94M14 90V46L24 36", 3, "cream"), line("M24 36L30 30", 6, "roof"), oval(33, 27, 6.4, 6.4, "cream"), line("M29 25L35 31M32 21L39 28", 1.4, "roof"))
about("s_hongdae", "p17", "弘大商圈", "弘大商圈", "弘大逛街", "弘大購物", "弘大街頭表演", "홍대거리", "홍대 걷고싶은거리", "Hongdae Street", "Hongdae Shopping")

scene("s_seongsu", "Seoul", "鋸齒屋頂的紅磚舊工廠，鐵格大窗裡亮著店裡的燈",
      bg("leaf"),
      rect(82, 4, 9, 40, "brown"), rect(80, 2, 13, 5, "roof"),
      rect(4, 42, 92, 48, "brick"),
      *[p for x in (4, 34.7, 65.4) for p in (poly("brick", (x, 44), (x, 20), (x + 30.6, 42), (x + 30.6, 44)), poly("sky", (x + 2, 38), (x + 2, 26), (x + 17, 38)), line(f"M{n(x)} 44V20L{n(x + 30.6)} 42", 4.4, "roof"))],
      line("M8 48H18M46 48H56M84 48H93M7 82H12M88 82H93M88 66H93M7 66H12", 2.2, "orange"),
      *[p for x in (15, 63) for p in (rect(x, 53, 23, 28, "roof"), rect(x + 2, 55, 19, 24, "yellow"), line(f"M{x + 2} 63H{x + 21}M{x + 2} 71H{x + 21}M{n(x + 8.3)} 55V79M{n(x + 14.7)} 55V79", 1.8, "roof"))],
      rect(42, 55, 17, 35, "roof"), rect(44, 58, 6, 32, "orange"), rect(51, 58, 6, 32, "orange"), rect(39, 50, 23, 5, "cream"),
      rect(0, 90, 100, 10, "roof"),
      *[p for x in (36, 65) for p in (oval(x, 82, 4.6, 6, "green"), rect(x - 3.6, 86, 7.2, 7, "cream"))])
about("s_seongsu", "p23", "聖水洞", "聖水洞逛街", "聖水洞商圈", "聖水洞", "圣水洞", "성수동", "大林倉庫", "대림창고", "Seongsu-dong", "Seongsudong")


def ledge(y, w, s):
    """白色圓角的樓層挑台"""
    def x(v): return 50 + s * v
    return [shape(f"M{n(x(54))} {y + 8}H{n(x(54 - w + 5))}V{y + 15}H{n(x(54))}Z", "roof"),
            shape(f"M{n(x(54))} {y}H{n(x(54 - w + 7))}Q{n(x(54 - w))} {y} {n(x(54 - w))} {n(y + 4.5)}Q{n(x(54 - w))} {y + 9} {n(x(54 - w + 7))} {y + 9}H{n(x(54))}Z", "cream"),
            oval(round(x(50), 1), y + 12, 1.4, 1.4, "yellow"), oval(round(x(42), 1), y + 12, 1.4, 1.4, "yellow")]


scene("s_hyundai", "Seoul", "玻璃天頂和紅色鋼架下，白色樓層圍著室內瀑布與綠樹",
      bg("sky"),
      line("M20 0V28M35 0V28M50 0V28M65 0V28M80 0V28M0 13H100", 1.6, "cream"),
      line("M-4 2L30 26L50 6L70 26L104 2", 5, "brick"), line("M-4 27H104", 4, "brick"),
      rect(0, 29, 100, 71, "yellow"),
      rect(36, 29, 28, 60, "night"), *[line(f"M{x} {30}V{86}", 2.4, c) for x, c in ((39.5, "sky"), (44, "cream"), (48, "sky"), (52, "cream"), (56, "sky"), (60.5, "cream"))],
      *[p for s in (-1, 1) for y, w in ((32, 37), (49, 33), (66, 29)) for p in ledge(y, w, s)],
      oval(50, 90, 26, 8, "cream"), oval(50, 89, 20, 5, "sky"),
      rect(0, 88, 100, 12, "green"), oval(50, 88, 17, 4, "sky"), line("M42 88H50M53 89.4H59", 1.6, "cream"),
      *[p for x, y, r in ((13, 74, 13), (87, 74, 13), (30, 82, 8), (70, 82, 8)) for p in (rect(x - 1.5, y, 3, 95 - y, "brown"), oval(x, y, r, r, "green"), oval(x - r * .3, y - r * .3, r * .4, r * .35, "leaf"))])
about("s_hyundai", "p37", "The Hyundai Seoul", "The Hyundai Seoul", "現代百貨 首爾", "汝矣島現代百貨", "더현대 서울", "더현대서울", "Hyundai Seoul Yeouido")

scene("s_dongdaemun", "Seoul", "晚上亮著的商場大樓前，一整排掛著的衣服",
      bg("night"),
      oval(84, 13, 7, 7, "yellow"),
      rect(4, 14, 24, 60, "purple"), rect(30, 26, 18, 50, "roof"), rect(52, 8, 20, 66, "brick"), rect(76, 30, 22, 46, "purple"),
      *[rect(x, y, 4, 4, "yellow") for x, y in ((8, 19), (15, 19), (22, 19), (8, 28), (22, 28), (34, 31), (41, 31), (56, 13), (63, 13), (56, 22), (63, 31), (80, 35), (88, 35))],
      rect(0, 90, 100, 10, "roof"),
      line("M10 44V93M90 44V93M4 94H16M84 94H96M6 44H94", 3.6, "cream"),
      # 上衣、洋裝、襯衫、褲子
      *[line(f"M{x} 45V50", 2, "yellow") for x in (22, 41, 60, 79)],
      poly("orange", (17, 50), (27, 50), (35, 58), (31, 64), (28, 62), (28, 80), (16, 80), (16, 62), (13, 64), (11, 58)),
      poly("pink", (37, 50), (45, 50), (46, 62), (52, 87), (30, 87), (36, 62)), rect(36, 61, 10, 3, "brick"),
      poly("sky", (55, 50), (65, 50), (73, 58), (69, 64), (66, 62), (66, 80), (54, 80), (54, 62), (51, 64), (49, 58)), line("M60 52V79", 1.8, "night"),
      poly("leaf", (73, 50), (85, 50), (87, 87), (80.5, 87), (79, 62), (77.5, 87), (71, 87)))
about("s_dongdaemun", "p41", "東大門商場", "東大門商場", "東大門購物", "東大門批發", "东大门商场", "동대문 패션타운", "동대문시장", "Dongdaemun Shopping", "Dongdaemun Market")

# ---------- 博物館 ----------

scene("s_nmk", "Seoul", "橫長的石造大樓，中間挖空的大門洞框住山和塔",
      bg("pink"),
      # 門洞裡的南山和塔
      rect(28, 30, 44, 50, "sky"), shape("M28 66Q40 52 50 52Q60 52 72 66V80H28Z", "green"),
      poly("cream", (48, 54), (52, 54), (51.4, 42), (48.6, 42)), rect(45.6, 38.6, 8.8, 4.4, "roof"), line("M50 38V33", 1.8, "brick"),
      # 大樓
      oval(16, 25, 10, 6, "roof"), rect(4, 24, 92, 10, "cream"), rect(4, 24, 24, 50, "cream"), rect(72, 24, 24, 50, "cream"),
      rect(24, 34, 4, 40, "orange"), rect(28, 34, 44, 2.6, "orange"),
      line("M8 44H20M8 54H20M8 64H20M77 44H92M77 54H92M77 64H92", 1.4, "orange"), rect(80, 47, 9, 4.4, "roof"), rect(9, 57, 9, 4.4, "roof"),
      # 階梯
      *[rect(28 - i * 1.6, 67 + i * 3, 44 + i * 3.2, 3, "cream" if i % 2 == 0 else "roof") for i in range(4)],
      rect(0, 74, 26, 5, "green"), rect(74, 74, 26, 5, "green"), rect(0, 79, 100, 21, "night"),
      rect(4, 83, 20, 7, "sky"), rect(76, 83, 20, 7, "sky"), line("M34 85H48M54 90H68M30 95H44M10 95H18M80 95H92", 2, "sky"))
about("s_nmk", "p44", "國立中央博物館", "國立中央博物館", "国立中央博物馆", "국립중앙박물관", "National Museum of Korea")


def flags(xs, tones):
    out = []
    for x, c in zip(xs, tones):
        out += [line(f"M{x} 50V20", 1.8, "roof"), rect(x, 19, 8, 6.4, c)]
    return out


scene("s_warmemorial", "Seoul", "一排旗桿和長廊的紀念館，草地上停著一架老飛機",
      bg("sky"),
      *flags((3, 14, 25), ("brick", "yellow", "night")), *flags((67, 78, 89), ("orange", "green", "brick")),
      shape("M38 32Q38 20 50 20Q62 20 62 32Z", "roof"), rect(36, 30, 28, 6, "cream"),
      rect(3, 40, 94, 24, "cream"), rect(34, 35, 32, 30, "cream"), rect(2, 39, 32, 3, "orange"), rect(66, 39, 32, 3, "orange"),
      *[rect(x, 46, 3.4, 16, "roof") for x in (6, 12.5, 19, 25.5, 71, 77.5, 84, 90.5)], rect(40, 42, 20, 22, "brown"), rect(46, 42, 2.6, 22, "cream"), rect(52, 42, 2.6, 22, "cream"),
      rect(0, 62, 100, 38, "green"),
      # 四引擎的老運輸機
      poly("roof", (80, 74), (92, 54), (98, 54), (95, 76)), shape("M6 80Q8 71 24 71H80Q94 72 98 77Q90 86 72 88H22Q8 88 6 80Z", "cream"),
      line("M10 80H92", 2.4, "brick"), *[oval(x, 75.6, 1.6, 1.6, "night") for x in (28, 36, 44, 52, 60, 68)], shape("M11 77L15 73.4H22V77Z", "night"),
      poly("roof", (40, 81), (58, 81), (80, 96), (68, 96)), oval(38, 85, 8, 3.4, "orange"), line("M29 78V92", 2.2, "yellow"),
      line("M18 87V92M51 88V93", 2.4, "brown"), oval(18, 93, 3.4, 3.4, "brown"), oval(51, 94, 4, 4, "brown"))
about("s_warmemorial", "p45", "戰爭紀念館", "戰爭紀念館", "战争纪念馆", "전쟁기념관", "War Memorial of Korea")

scene("s_mmca", "Seoul", "紅磚老樓接著淺色方盒子展館，旁邊露出瓦屋頂",
      bg("sky"),
      # 宗親府的瓦屋頂
      rect(70, 40, 40, 20, "brick"), kroof(92, 24, 42, 30, 14),
      # 新館
      rect(54, 50, 50, 36, "cream"), line("M58 58H100M58 66H100", 1.4, "orange"), rect(70, 62, 26, 24, "roof"), rect(74, 66, 18, 20, "sky"), line("M83 66V86", 1.8, "roof"),
      # 紅磚老樓
      rect(4, 28, 58, 58, "brick"), rect(2, 24, 62, 6, "cream"), rect(24, 20, 18, 66, "brick"), rect(23, 17, 20, 5, "cream"),
      *[p for y in (35, 52) for x in (8, 15.5, 45, 52.5) for p in (rect(x, y, 5.6, 10, "cream"), rect(x + 1, y + 1, 3.6, 8, "night"))],
      *[p for y in (28, 46) for x in (26.5, 34) for p in (rect(x, y, 5.6, 12, "cream"), rect(x + 1, y + 1, 3.6, 10, "night"))],
      line("M5 48.5H23M43 48.5H61M5 66H61", 1.8, "orange"), *[rect(x, 70, 13, 9, "night") for x in (8, 45)], rect(22, 65, 22, 4, "cream"), rect(27, 69, 12, 17, "yellow"), line("M33 69V86", 1.8, "brown"),
      rect(0, 86, 100, 14, "leaf"), shape("M25 86H41L48 100H18Z", "roof"), oval(66, 86, 6, 6, "green"), oval(8, 87, 7, 5, "green"))
about("s_mmca", "p1", "國立現代美術館 首爾館", "國立現代美術館", "国立现代美术馆", "국립현대미술관", "MMCA Seoul", "MMCA")

# ---------- 戶外 ----------

scene("s_seoulforest", "Seoul", "高高的樹林裡，一隻背上有白點的梅花鹿",
      bg("leaf"),
      *[rect(x, 0, w, 84, "green") for x, w in ((4, 9), (24, 6), (78, 6), (90, 9))], oval(14, 4, 26, 14, "green"), oval(84, 2, 28, 14, "green"),
      rect(0, 80, 100, 20, "green"),
      # 角
      line("M66 27Q60 18 62 6M63 17Q56 15 55 8M73 26Q80 18 80 7M78 16Q85 14 87 8", 3, "brown"),
      # 身體
      *[line(d, 5.4, "brown") for d in ("M29 62L27 91", "M56 62L58 91")],
      *[line(d, 5.4, "orange") for d in ("M22 60L19 92", "M50 62V92")],
      shape("M17 50Q18 41 32 41H48Q56 40 59 30L64 25L76 26Q84 30 88 36Q87 41 80 40L72 41Q70 56 60 65Q48 70 34 67Q18 68 17 50Z", "orange"),
      shape("M66 28Q56 24 54 19Q64 18 70 26Z", "brown"), shape("M24 66Q40 72 58 65Q48 62 34 63Z", "cream"), shape("M17 48Q10 48 10 55Q15 57 19 54Z", "cream"),
      *[oval(x, y, 2.3, 2, "cream") for x, y in ((25, 49), (33, 46), (41, 48), (49, 46), (29, 56), (37, 55), (45, 56), (53, 54), (57, 46))],
      oval(86.4, 36.6, 2.4, 2, "brown"),
      line("M8 96V90M12 96V88M70 96V89M74 96V87M88 97V91", 2.4, "leaf"))
about("s_seoulforest", "p25", "首爾林", "首爾林", "首尔林", "서울숲", "Seoul Forest")


def blossom(pts):
    return [oval(x, y, r, r * .85, "pink") for x, y, r in pts] + [oval(x - r * .3, y - r * .25, r * .28, r * .24, "cream") for x, y, r in pts]


scene("s_seokchon", "Seoul", "開滿櫻花的湖邊，對岸一座又尖又高的塔",
      bg("sky"),
      rect(22, 46, 9, 16, "roof"), rect(33, 40, 8, 22, "purple"), rect(80, 44, 10, 18, "roof"), rect(91, 38, 9, 24, "purple"),
      shape("M52 62Q54 26 61 3L62.4 9H64L65.4 3Q72 26 74 62Z", "cream"), shape("M65.4 3Q72 26 74 62H67.5Q67.5 28 65.4 3Z", "purple"), line("M63 14V60", 1.4, "sky"),
      rect(0, 60, 100, 40, "night"),
      *blossom(((30, 59, 6), (40, 60, 5.4), (50, 60, 6), (61, 60, 5.6), (72, 60, 6), (83, 59, 6), (95, 59, 7))),
      shape("M55 69H71L66 91Q63 95 60 91Z", "cream"), line("M50 76H60M66 83H78M54 88H62M84 74H94M80 92H92", 2.4, "sky"),
      # 近處的櫻花樹和步道
      shape("M0 72Q26 76 44 100H0Z", "green"), shape("M0 82Q16 84 26 100H0Z", "orange"),
      line("M10 88Q13 60 8 40M11 56Q20 44 30 38M10 48Q4 38 -2 34", 5, "brown"),
      *blossom(((6, 16, 15), (24, 24, 13), (4, 36, 12), (36, 34, 9), (20, 40, 9), (28, 10, 9))))
about("s_seokchon", "p29", "石村湖散步", "石村湖", "석촌호수", "Seokchon Lake", "Seokchonhosu")

scene("s_cheonggye", "Seoul", "大樓之間的溪流，一排石塊跳過水面",
      bg("sky"),
      rect(2, 8, 18, 44, "purple"), rect(22, 20, 14, 30, "cream"), rect(64, 14, 14, 36, "roof"), rect(80, 4, 18, 48, "brick"),
      *[rect(x, y, 4, 4, "yellow") for x, y in ((5, 14), (13, 14), (5, 24), (13, 24), (67, 20), (72.5, 20), (67, 29), (84, 11), (91, 11), (84, 21), (91, 21))], *[rect(x, 25, 3, 3, "night") for x in (25, 30)],
      # 兩岸的樹、石牆、步道
      *[oval(x, y, r, r, "green") for x, y, r in ((4, 46, 13), (22, 48, 9), (34, 48, 7), (96, 46, 13), (78, 48, 9), (66, 48, 7))],
      poly("cream", (-2, 54), (38, 50), (38, 57), (-2, 82)), poly("cream", (102, 54), (62, 50), (62, 57), (102, 82)),
      line("M0 63L38 53M0 72L38 55M100 63L62 53M100 72L62 55", 1.4, "orange"),
      poly("orange", (-2, 80), (38, 56), (42, 56), (6, 104), (-2, 104)), poly("orange", (102, 80), (62, 56), (58, 56), (94, 104), (102, 104)),
      poly("night", (41, 56), (59, 56), (95, 104), (5, 104)),
      # 拱橋
      shape("M34 56V48Q50 40 66 48V56H61Q58 50 50 50Q42 50 39 56Z", "roof"),
      line("M46 61H53M40 66H46M54 67H61M22 95H36M44 97H56M64 94H78", 2.2, "sky"),
      # 跳石
      *[p for x in (19, 34.5, 50, 65.5, 81) for p in (oval(x, 83, 7, 5, "roof"), oval(x, 80.6, 7, 4.4, "cream"))])
about("s_cheonggye", "p40", "清溪川散步", "清溪川", "청계천", "Cheonggyecheon")


def redwood(s, v, top, base, w):
    """水杉：直樹幹、尖長的樹冠"""
    x = 50 + s * v
    return [poly("brown", (x - w * .13, top + 8), (x + w * .13, top + 8), (x + w * .2, base), (x - w * .2, base)),
            poly("brick" if s < 0 else "orange", (x, top), (x + w * .62, base - (base - top) * .3), (x - w * .62, base - (base - top) * .3)),
            line(f"M{n(x)} {n(top + 10)}V{n(base - w * .2)}", max(1.2, w * .14), "brown")]


scene("s_nami", "Seoul", "兩排筆直的水杉夾著一條長長的路",
      bg("yellow"),
      rect(0, 62, 100, 38, "green"), poly("pink", (48, 60), (52, 60), (76, 104), (24, 104)),
      *[p for v, t, b, w in ((6, 45, 63, 7), (10, 36, 66, 10), (17, 22, 71, 15), (28, 2, 80, 23), (45, -30, 96, 36)) for s in (-1, 1) for p in redwood(s, v, t, b, w)],
      *[oval(x, y, 2, 1.3, "brick") for x, y in ((42, 84), (56, 78), (62, 92), (36, 95), (50, 97), (49, 72))])
about("s_nami", "p51", "南怡島", "南怡島", "南怡岛", "남이섬", "Nami Island", "Namiseom", "Nami Seom")

scene("s_yeouido", "Seoul", "江邊草地搭著帳篷，對面是金色的高樓",
      bg("sky"),
      rect(4, 40, 12, 24, "roof"), rect(18, 32, 10, 32, "purple"), rect(30, 44, 10, 20, "roof"), rect(84, 36, 12, 28, "purple"),
      # 63 大樓：金色、下面微微往外張
      shape("M54 6H76Q76 38 79 62H51Q54 38 54 6Z", "yellow"), shape("M54 6H61Q61 38 59 62H51Q54 38 54 6Z", "orange"), rect(54, 10, 22, 3, "brick"), line("M66 14V54M71 14V54", 1.6, "orange"), line("M61 6V1M69 6V1", 1.6, "brick"),
      rect(0, 58, 100, 20, "night"), rect(0, 54, 100, 4, "roof"), *[rect(x, 57, 4, 9, "roof") for x in (8, 28, 48, 68, 88)], line("M14 70H24M58 69H70M80 73H90", 2, "sky"),
      shape("M0 76Q50 68 100 76V100H0Z", "leaf"),
      # 帳篷、野餐墊
      poly("brick", (8, 94), (28, 64), (48, 94)), poly("brown", (20, 94), (28, 74), (36, 94)), line("M28 64L30 60", 2, "brown"), poly("orange", (28, 64), (28, 74), (36, 94), (48, 94)),
      poly("cream", (60, 84), (88, 84), (94, 95), (54, 95)), line("M70 84L66.6 95M79 84L81.4 95M57 89.5H91", 2.4, "brick"), oval(74, 85, 6, 5, "orange"), rect(82, 77, 4, 9, "green"))
about("s_yeouido", "p36", "汝矣島漢江公園", "汝矣島漢江公園", "汝矣岛汉江公园", "여의도한강공원", "63大樓", "63빌딩", "Yeouido Hangang Park", "63 Building")

scene("s_cruise", "Seoul", "傍晚江面上的雙層遊覽船，後面是大橋",
      bg("orange"),
      oval(78, 22, 10, 10, "yellow"),
      line("M-4 40H104", 4, "brick"), line("M-10 40Q16 12 42 40Q68 12 94 40", 3, "brick"), line("M4 40V28M16 40V27M28 40V28M56 40V28M68 40V27M80 40V28", 1.6, "brick"), rect(-2, 42, 6, 16, "roof"), rect(39, 42, 6, 16, "roof"), rect(91, 42, 6, 16, "roof"),
      rect(0, 56, 100, 44, "night"),
      poly("roof", (54, 28), (62, 28), (62, 38), (52, 38)), line("M34 38V24", 2, "roof"), poly("brick", (34, 24), (45, 27.5), (34, 31)),
      rect(26, 37, 46, 14, "cream"), rect(16, 50, 66, 15, "cream"),
      *[rect(x, 41, 6, 6, "sky") for x in (30, 39, 48, 57, 65)], *[rect(x, 54, 7, 7, "sky") for x in (20, 30.5, 41, 51.5, 62, 72)],
      rect(24, 35, 50, 3.4, "roof"), rect(14, 49, 70, 2.6, "brick"),
      shape("M4 64H98Q92 82 82 84H18Q8 82 4 64Z", "cream"), shape("M6.6 71H95Q91 82 82 84H18Q9 82 6.6 71Z", "brick"),
      line("M2 90H20M30 93H50M60 90H80M86 95H96", 2.6, "sky"))
about("s_cruise", "p38", "漢江遊船", "漢江遊船", "汉江游船", "한강유람선", "이랜드크루즈", "Han River Cruise", "Hangang Cruise", "E-Land Cruise")

# ---------- 樂園 ----------


def cone(x, w, top, y, bottom, ink):
    """有尖頂的圓塔"""
    return [rect(round(x - w / 2, 1), y, w, bottom - y, "cream"), poly(ink, (x, top), (x + w * .72, y + 1), (x - w * .72, y + 1)), line(f"M{n(x)} {top + 1}V{top - 4}", 1.6, "brown"),
            arch(x - w * .18, w * .36, y + 5, y + 5 + w * .7, "brown")]


scene("s_lotteworld", "Seoul", "湖中小島上的藍頂城堡，天上飄著熱氣球",
      bg("yellow"),
      # 熱氣球
      shape("M16 40L10 28Q4 6 19 6Q34 6 28 28L22 40Z", "brick"), shape("M17 40L15 28Q13 6 19 6Q25 6 23 28L21 40Z", "cream"), rect(15.5, 42, 7, 5, "brown"),
      *cone(37, 10, 24, 42, 72, "night"), *cone(75, 10, 24, 42, 72, "night"), *cone(56, 15, 6, 30, 72, "sky"),
      rect(28, 54, 56, 20, "cream"), *[rect(x, 50, 5, 6, "cream") for x in (28, 43, 64, 79)], *cone(28, 9, 38, 53, 74, "sky"), *cone(84, 9, 38, 53, 74, "sky"),
      arch(49, 14, 56, 74, "brown"), *[arch(x, 5, 59, 68, "sky") for x in (36.5, 70.5)],
      rect(0, 78, 100, 22, "night"), shape("M12 82Q14 72 30 72H84Q98 72 98 82Z", "green"), rect(47, 73, 18, 9, "orange"),
      line("M20 89H40M52 87H66M72 93H92M6 95H18", 2.4, "sky"))
about("s_lotteworld", "p27", "樂天世界", "樂天世界", "乐天世界", "롯데월드", "Lotte World", "魔幻島", "매직아일랜드", "Magic Island")


def lattice():
    # 木造雲霄飛車的軌道高度：爬升、陡降、再兩個小坡
    pts = [(-4, 60), (8, 48), (20, 28), (30, 14), (38, 14), (46, 34), (54, 56), (62, 46), (70, 36), (78, 40), (86, 54), (94, 48), (104, 42)]
    out = []
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        out.append(line(f"M{x1} {y1}V84", 1.7, "brown"))
        k = y0 if y0 > y1 else y1
        while k < 82:
            out.append(line(f"M{x0} {k}L{x1} {k + 11}M{x1} {k}L{x0} {k + 11}", 1, "brown"))
            out.append(line(f"M{x0} {k}H{x1}", 1, "brown"))
            k += 11
    out.append(line("M-4 60Q8 50 20 28Q28 12 34 12Q41 12 46 34Q51 57 55 57Q60 57 64 45Q69 35 73 35Q78 35 82 46Q86 56 90 53Q96 46 104 42", 4, "brown"))
    return out


def tulip(x, y, ink):
    return [line(f"M{x} {y + 4}V{y + 14}", 2, "leaf"), shape(f"M{n(x - 4)} {y - 5}L{n(x - 1.6)} {y - 1}L{x} {y - 6}L{n(x + 1.6)} {y - 1}L{n(x + 4)} {y - 5}V{y + 1}Q{n(x + 4)} {y + 6} {x} {y + 6}Q{n(x - 4)} {y + 6} {n(x - 4)} {y + 1}Z", ink)]


scene("s_everland", "Seoul", "綠色山坡上的木造雲霄飛車，前面一排鬱金香",
      bg("sky"),
      oval(78, 78, 60, 38, "leaf"), oval(10, 84, 40, 30, "leaf"),
      *lattice(),
      *[poly("brick", (x - 4.6, y - 3), (x + 1, y - 7), (x + 5, y), (x - .6, y + 4)) for x, y in ()],
      poly("brick", (39, 9), (45, 7), (49, 18), (43, 20)), poly("yellow", (43.4, 22), (49.4, 20), (52.4, 31), (46.4, 33)),
      rect(0, 82, 100, 18, "green"),
      *[p for x, c in zip(range(6, 100, 11), ("brick", "yellow", "pink") * 3) for p in tulip(x, 84, c)])
about("s_everland", "p50", "愛寶樂園", "愛寶樂園", "爱宝乐园", "에버랜드", "Everland", "T Express")


# ---------- 預覽 ----------


def svg(pieces):
    from build import svg_piece
    return '<svg viewBox="0 0 100 100">' + "".join(svg_piece(*p) for p in pieces) + "</svg>"


def page(dark):
    body = f"<h2>首爾　{len(SCENES)} 張</h2><div class='grid'>"
    back = {v: k for k, v in PLACE.items()}
    for k in SCENES:
        art = svg(SCENES[k])
        body += (f'<div class="cell"><div class="card"><div class="art">{art}</div><b>{NAMES[k]}</b><i>{k} {back[k]}</i></div>'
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
    box_root = HERE.parents[3] / ".claude/tmp/l17"  # C 槽空間少，暫存放專案這邊
    box_root.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=box_root, ignore_cleanup_errors=True) as box:
        tmp = Path(box) / "l17.html"
        tmp.write_text(html, "utf8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--user-data-dir={Path(box) / 'chrome'}",
                        f"--force-device-scale-factor={scale}", f"--window-size={w},{h}", f"--screenshot={png}", tmp.as_uri()],
                       check=True, capture_output=True)


def check():
    from scenes import SCENES as seoul
    assert not set(SCENES) & set(seoul), "代號跟首爾的撞名"
    assert set(SCENES) == set(NAMES) == set(WORDS) == set(PLACE.values()), "有圖沒寫名稱、比對字或地點"
    assert all(ink in INK for v in SCENES.values() for _, _, ink in v), "用了色票以外的顏色"
    for k, v in SCENES.items():
        for kind, a, _ in v:
            assert kind not in ("shape", "line") or re.fullmatch(r"[MLHVQTCZ\d\s.\-]+", a[0]), (k, a[0])
    app = json.loads((HERE.parents[3] / "ios/RadishCore/Sources/RadishCore/Resources/scenes.json").read_text("utf8"))["scenes"]
    assert all(p in app.get(k, []) for p, k in PLACE.items()), "app 的 scenes.json 還沒指到這幾張"
    words = [w.lower() for v in WORDS.values() for w in v]
    assert len(words) == len(set(words)), "同一個比對字給了兩張圖"


if __name__ == "__main__":
    check()
    shoot(page(False), HERE / "預覽-l17-淺色.png", 1200, 930)
    shoot(page(True), HERE / "預覽-l17-深色.png", 1200, 930)
    print(len(SCENES), "張")
