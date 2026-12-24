# C 區：中國、港澳、台灣 42 種場景圖的座標。格式、顏色、函式都沿用上一層的 scenes.py（那份不改）。
# 跑法：python scenes_c.py，重出 預覽-c-淺色.png、預覽-c-深色.png。還沒進 app。
# 路徑只用 M L H V Q C Z（大寫），之後可以直接交給 build.py 轉 Swift。
import math
import subprocess
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from build import CHROME, svg_piece  # noqa: E402
from scenes import INK, bg, line, oval, rect, ring, roof, shape  # noqa: E402

SCENES, LABELS, FILES = {}, {}, {}
NAMES = {}  # 種類的中文名
WORDS = {}  # 站名裡出現這些字就用這張圖（英文比對時不分大小寫）


def scene(key, file, label, *pieces):
    SCENES[key], LABELS[key], FILES[key] = list(pieces), label, file


def n(v):
    return f"{round(v, 1):g}"


def poly(cx, cy, pts, ink, turn=0, k=1):
    """以 (cx, cy) 為中心的多邊形，可以轉角度、放大"""
    a = math.radians(turn)
    out = [(cx + k * (x * math.cos(a) - y * math.sin(a)), cy + k * (x * math.sin(a) + y * math.cos(a))) for x, y in pts]
    return shape("M" + "L".join(f"{n(x)} {n(y)}" for x, y in out) + "Z", ink)


def box(cx, cy, w, h, ink, turn=0):
    return poly(cx, cy, ((-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)), ink, turn)


def leaf(x, y, dx, dy, fat, ink):
    """從 (x, y) 長到 (x+dx, y+dy) 的一片葉子"""
    mx, my, px, py = x + dx / 2, y + dy / 2, -dy * fat, dx * fat
    return shape(f"M{n(x)} {n(y)}Q{n(mx + px)} {n(my + py)} {n(x + dx)} {n(y + dy)}Q{n(mx - px)} {n(my - py)} {n(x)} {n(y)}Z", ink)


# ---------- 中國：古蹟 ----------

NAMES["c_altar"] = "圓形祭壇大殿"
WORDS["c_altar"] = ["天壇", "祈年殿", "天坛", "Temple of Heaven", "地壇公園", "Temple of Earth"]
scene("c_altar", "CSight", "三層藍色圓頂的祭壇大殿",
      bg("sky"),
      rect(0, 88, 100, 12, "leaf"),
      rect(37, 30, 26, 12, "brick"), rect(30, 48, 40, 12, "brick"), rect(23, 64, 54, 18, "brick"),
      *[rect(x, 68, 5, 14, "yellow") for x in (29, 40, 55, 66)], rect(46, 68, 8, 14, "brown"),
      shape("M50 11Q53 25 73 31Q50 38 27 31Q47 25 50 11Z", "night"),
      shape("M37 38H63Q68 46 81 49Q50 57 19 49Q32 46 37 38Z", "night"),
      shape("M30 56H70Q76 64 91 67Q50 76 9 67Q24 64 30 56Z", "night"),
      oval(50, 10, 4.5, 5.5, "yellow"),
      rect(15, 81, 70, 6, "cream"), rect(6, 89, 88, 7, "cream"))

NAMES["c_redgate"] = "紅牆宮門"
WORDS["c_redgate"] = ["故宮", "紫禁城", "故宫", "Forbidden City", "午門", "太和殿", "雍和宮", "Lama Temple", "恭王府", "瀋陽故宮", "明十三陵"]
scene("c_redgate", "CSight", "紅牆上釘滿金釘的宮門",
      bg("sky"),
      rect(0, 38, 100, 54, "brick"),
      shape("M6 10H94L106 34H-6Z", "yellow"),
      line("M20 13L14 32M35 13L32 32M50 13V32M65 13L68 32M80 13L86 32", 3, "orange"),
      line("M6 10H94", 5, "orange"),
      rect(0, 34, 100, 8, "green"),
      rect(17, 50, 66, 42, "cream"), rect(22, 55, 56, 37, "brown"),
      rect(23.5, 56, 25.5, 36, "brick"), rect(51, 56, 25.5, 36, "brick"),
      *[oval(x, y, 2.6, 2.6, "yellow") for x in (29, 36.2, 43.5, 56.5, 63.8, 71) for y in (62.5, 72, 81.5)],
      rect(0, 92, 100, 8, "cream"))

NAMES["c_hutong"] = "胡同灰牆門"
WORDS["c_hutong"] = ["胡同", "Hutong", "南鑼鼓巷", "什剎海", "四合院", "煙袋斜街", "五道營", "寬窄巷子", "Kuanzhai"]
scene("c_hutong", "CSight", "灰牆上的小紅門和一台腳踏車",
      bg("sky"),
      oval(82, 22, 25, 20, "green"),
      rect(0, 36, 100, 52, "roof"), rect(0, 32, 100, 5, "cream"),
      line("M68 48H76M84 48H92M74 58H84M92 58H98M0 48H6M0 62H5", 2.5, "cream"),
      rect(12, 28, 48, 60, "cream"), rect(19, 40, 34, 48, "brown"),
      rect(21.5, 43, 13.5, 45, "brick"), rect(37, 43, 13.5, 45, "brick"),
      oval(31.5, 66, 2.4, 2.4, "yellow"), oval(40.5, 66, 2.4, 2.4, "yellow"),
      shape("M4 33Q13 29 17 14H55Q59 29 68 33V38H4Z", "brown"), line("M15 14H57", 4, "orange"),
      rect(0, 88, 100, 12, "cream"),
      ring(69, 83, 8, 8, 2.8, "yellow"), ring(91, 83, 8, 8, 2.8, "yellow"),
      line("M69 83L76 70H88L80 83ZM88 70L91 83M74 66H79M88 70L86 64H91", 2.6, "orange"))

NAMES["c_plateau"] = "高原宮殿"
WORDS["c_plateau"] = ["布達拉宮", "布达拉宫", "Potala", "大昭寺", "Jokhang", "松贊林寺", "扎什倫布寺"]
scene("c_plateau", "CSight", "山上白牆紅牆的高原宮殿",
      bg("sky"),
      shape("M-2 60L18 24L34 50L76 18L102 54V100H-2Z", "night"), shape("M18 24L25 35L18 39L11 36ZM76 18L87 33L77 38L66 33L63 28Z", "cream"),
      shape("M-4 100L6 74H94L104 100Z", "brown"),
      shape("M2 82L8 52H92L98 82Z", "cream"),
      shape("M27 70L31 38H69L73 70Z", "brick"),
      rect(29, 36, 42, 5, "yellow"), roof(33, 36, 14, 7, 4, "yellow"), roof(53, 36, 14, 7, 4, "yellow"),
      *[rect(x, y, 5, 7, "brown") for y in (57, 70) for x in (12, 20, 75, 83)],
      *[rect(x, y, 5, 7, "cream") for y in (45, 57) for x in (36, 44, 52, 60)],
      line("M10 97L38 87L62 97L90 87", 4, "cream"))

NAMES["c_grotto"] = "石窟"
WORDS["c_grotto"] = ["石窟", "莫高窟", "千佛洞", "Mogao", "Grottoes", "龍門石窟", "雲岡", "麥積山", "大足石刻"]
scene("c_grotto", "CSight", "山崖上的石窟和一尊大佛",
      bg("sky"),
      shape("M-2 26L10 18L22 21L34 9L52 5L70 10L80 19L92 16L102 26V100H-2Z", "orange"),
      line("M-2 40L14 37L24 41M76 39L88 35L102 38M-2 66L18 63M82 65L102 62", 3, "brick"),
      shape("M22 92V46Q22 17 50 17Q78 17 78 46V92Z", "brown"),
      oval(50, 45, 18, 19, "brick"), oval(50, 45, 14, 15, "yellow"),
      oval(50, 33, 5, 5, "cream"), oval(50, 44, 8, 10, "cream"),
      shape("M31 80Q30 60 44 55H56Q70 60 69 80Z", "cream"), shape("M24 90Q24 76 50 76Q76 76 76 90Z", "cream"),
      line("M41 58Q46 72 62 74M36 84Q50 78 64 84", 2.6, "orange"),
      *[oval(x, y, w, w + 1.5, "brown") for x, y, w in ((8, 30, 4), (12, 52, 5.5), (5, 78, 5), (89, 27, 4), (91, 50, 6), (88, 77, 5))],
      rect(0, 90, 100, 10, "yellow"))

NAMES["c_warriors"] = "兵馬俑坑"
WORDS["c_warriors"] = ["兵馬俑", "兵马俑", "Terracotta", "秦始皇", "秦陵", "漢陽陵"]

scene("c_warriors", "CSight", "土坑裡一排排的陶俑",
      bg("brown"),
      rect(0, 0, 100, 9, "yellow"), rect(0, 9, 100, 4, "orange"),
      *[p for x, y, k, a, b in ((4, 33, .8, "brick", "brown"), (35, 33, .8, "brick", "brown"), (65, 33, .8, "brick", "brown"), (96, 33, .8, "brick", "brown"),
                                (19, 53, 1.15, "orange", "brown"), (50, 53, 1.15, "orange", "brown"), (81, 53, 1.15, "orange", "brown")) for p in (
          oval(x + 4 * k, y - 11 * k, 4 * k, 4.5 * k, a), shape(f"M{x - 7 * k:g} {y - 8 * k:g}Q{x:g} {y - 13 * k:g} {x + 7 * k:g} {y - 8 * k:g}L{x + 6 * k:g} {y + 5 * k:g}Q{x:g} {y + 13 * k:g} {x - 6 * k:g} {y + 5 * k:g}Z", a), rect(x - 3 * k, y + 5 * k, 6 * k, 8 * k, a),
          line(f"M{x - 6.5 * k:g} {y - 4 * k:g}H{x + 6.5 * k:g}", 2 * k, b),
          shape(f"M{x - 13 * k:g} {y + 20 * k:g}Q{x - 12 * k:g} {y + 12 * k:g} {x - 3 * k:g} {y + 11 * k:g}H{x + 3 * k:g}Q{x + 12 * k:g} {y + 12 * k:g} {x + 13 * k:g} {y + 20 * k:g}V{y + 50 * k:g}H{x - 13 * k:g}Z", a),
          line(f"M{x - 9 * k:g} {y + 22 * k:g}V{y + 50 * k:g}M{x + 9 * k:g} {y + 22 * k:g}V{y + 50 * k:g}", 1.8 * k, b),
          *[shape(f"M{x + dx * k - 2 * k:g} {y + dy * k:g}h{4 * k:g}v{3 * k:g}l{-2 * k:g} {2 * k:g}l{-2 * k:g} {-2 * k:g}Z", "yellow" if a == "orange" else "orange") for dy, xs in ((18, (-3, 3)), (25, (-3, 3)), (32, (-3, 3))) for dx in xs])],
      rect(0, 94, 100, 6, "yellow"))

NAMES["c_tulou"] = "圓形土樓"
WORDS["c_tulou"] = ["土樓", "土楼", "Tulou", "田螺坑", "雲水謠"]
scene("c_tulou", "CSight", "圓圓的一整圈土樓",
      bg("leaf"),
      oval(14, 26, 34, 22, "green"), oval(84, 24, 32, 24, "green"),
      shape("M8 46V68Q10 92 50 92Q90 92 92 68V46Z", "orange"),
      *[rect(x, y, 5, 5, "brown") for x, y in ((17, 70), (29, 76), (66, 76), (78, 70))],
      shape("M43 92V81Q43 75 50 75Q57 75 57 81V92Z", "brown"),
      oval(50, 44, 47, 25, "roof"), oval(50, 45, 29, 13.5, "brown"), oval(50, 48, 25, 10, "yellow"),
      oval(50, 47, 12, 5.5, "roof"), oval(50, 47, 6, 2.6, "cream"),
      line("M50 23V28M28 26L33 31M72 26L67 31M9 38L18 40M91 38L82 40M10 53L19 50M90 53L81 50M29 63L34 58M71 63L66 58M50 66V61", 2, "cream"))

# ---------- 中國：山水與城市 ----------

NAMES["c_westlake"] = "西湖拱橋"
WORDS["c_westlake"] = ["西湖", "West Lake", "斷橋殘雪", "雷峰塔", "蘇堤", "三潭印月", "大明湖"]
scene("c_westlake", "CView", "湖上的拱橋、柳樹和遠遠的塔",
      bg("orange"),
      oval(46, 22, 9, 9, "yellow"),
      oval(82, 60, 40, 20, "green"),
      rect(74, 18, 10, 26, "brick"), line("M79 16V9", 2.5, "brown"),
      *[roof(79 - w / 2, y, w, 5, 4, "brown") for y, w in ((20, 16), (28, 19), (36, 22), (44, 25))],
      rect(0, 58, 100, 42, "sky"),
      shape("M-4 72Q20 70 34 58Q50 46 66 58Q80 70 104 72V84H68Q67 65 50 65Q33 65 32 84H-4Z", "cream"),
      line("M-2 70Q20 67 34 55Q50 43 66 55Q80 67 102 70", 3, "brown"),
      line("M36 90H64M42 96H58", 3, "cream"),
      line("M-2 4Q14 0 30 6M4 4Q2 26 5 46M12 3Q9 22 12 38M20 4Q18 24 21 48M28 6Q27 20 29 32", 4, "green"),
      oval(12, 93, 11, 4, "green"), oval(88, 94, 11, 4, "green"), leaf(88, 92, 0, -12, .3, "brick"))

NAMES["c_watertown"] = "水鄉小船"
WORDS["c_watertown"] = ["水鄉古鎮", "江南水鄉", "烏鎮", "乌镇", "Wuzhen", "周莊", "Zhouzhuang", "西塘", "Xitang", "朱家角", "同里古鎮", "甪直", "南潯古鎮", "七里山塘", "平江路"]
scene("c_watertown", "CView", "白牆黑瓦的水邊人家和烏篷船",
      bg("sky"),
      rect(0, 22, 32, 40, "cream"), rect(32, 34, 34, 28, "cream"), rect(66, 26, 36, 36, "cream"),
      shape("M-4 24V14H6V10H18V14H34V20H36V24Z", "roof"), roof(30, 36, 38, 8, 6), shape("M64 28V20H72V15H84V11H104V28Z", "roof"),
      rect(8, 34, 12, 14, "brown"), rect(40, 44, 11, 18, "brown"), rect(78, 36, 12, 14, "brown"),
      line("M32 24V62M66 28V62", 2, "roof"),
      oval(59, 44, 3.5, 4.5, "brick"),
      rect(0, 60, 100, 40, "green"),
      line("M96 50L78 92", 3, "yellow"),
      shape("M2 70Q14 80 28 80H72Q86 80 98 70Q92 92 76 92H24Q8 92 2 70Z", "brown"),
      shape("M24 80V72Q26 56 50 56Q74 56 76 72V80Z", "roof"),
      line("M37 78V70Q38 61 41 59M63 78V70Q62 61 59 59M50 78V58", 2.5, "cream"),
      line("M6 97H24M70 97H92", 2.5, "leaf"))

NAMES["c_pine"] = "雲海奇松"
WORDS["c_pine"] = ["黃山風景區", "安徽黃山", "黄山风景区", "Huangshan", "迎客松", "廬山風景", "Lushan", "泰山風景", "Mount Taishan", "西嶽華山", "三清山", "峨眉山"]
scene("c_pine", "CView", "雲海上長在石頭上的松樹",
      bg("orange"),
      oval(22, 20, 10, 10, "yellow"),
      shape("M0 100L10 60L20 52L28 62L38 100Z", "brown"),
      shape("M42 100L50 66L60 58L66 48L82 46L90 56L104 62V100Z", "roof"),
      line("M66 64L62 84M82 58L84 80", 2.5, "brown"),
      line("M76 50Q68 38 76 22M72 42Q58 44 46 38M73 36L88 32", 5, "brown"),
      oval(74, 18, 22, 7.5, "green"), oval(42, 34, 21, 7, "green"), oval(90, 32, 13, 6, "green"),
      oval(8, 90, 22, 11, "cream"), oval(36, 88, 20, 12, "cream"), oval(66, 94, 20, 9, "cream"), oval(94, 90, 18, 11, "cream"),
      rect(0, 90, 100, 10, "cream"))

NAMES["c_pillars"] = "石柱山"
WORDS["c_pillars"] = ["張家界", "张家界", "Zhangjiajie", "武陵源", "天門山", "袁家界", "百龍天梯", "石林風景", "Stone Forest"]


def pillar(x, w, top, dark):
    """直上直下的石柱：左亮右暗，頂上幾棵尖尖的樹"""
    lit, shade = ("brown", "brown") if dark else ("orange", "brick")
    m, k = x + w * .6, .6 if dark else 1
    trees = "".join(f"M{n(x + w * p - 5 * k)} {top + 3}L{n(x + w * p)} {n(top - h * k)}L{n(x + w * p + 5 * k)} {top + 3}Z" for p, h in ((.2, 9), (.5, 15), (.8, 10)))
    return [shape(f"M{x} 100L{x + 2} {top + 40}L{x - 2} {top + 26}L{x} {top}H{x + w}L{x + w + 2} {top + 20}L{x + w - 1} {top + 34}L{x + w} 100Z", lit),
            shape(f"M{n(m)} {top}H{x + w}L{x + w + 2} {top + 20}L{x + w - 1} {top + 34}L{x + w} 100H{n(m)}L{n(m + 3)} {top + 40}L{n(m - 3)} {top + 26}Z", shade),
            shape(trees, "green"), shape(f"M{x} {top}H{x + w}L{x + w + 1} {top + 5}L{n(x + w * .6)} {top + 4}L{n(x + w * .4)} {top + 8}L{n(x + w * .2)} {top + 4}L{x - 1} {top + 6}Z", "green")]


scene("c_pillars", "CView", "一根一根從雲裡長出來的石柱",
      bg("sky"),
      *pillar(24, 10, 46, True), *pillar(68, 9, 40, True),
      *pillar(0, 21, 36, False), *pillar(37, 27, 22, False), *pillar(79, 24, 50, False),
      oval(12, 88, 24, 9, "cream"), oval(54, 90, 28, 10, "cream"), oval(92, 87, 20, 9, "cream"), rect(0, 90, 100, 10, "cream"))

NAMES["c_pools"] = "彩池"
WORDS["c_pools"] = ["九寨溝", "九寨沟", "Jiuzhaigou", "黃龍風景區", "五彩池", "五花海", "Huanglong", "白水台", "彩池"]
scene("c_pools", "CView", "山裡一階一階的彩色水池",
      bg("green"),
      oval(8, 12, 14, 13, "orange"), oval(24, 6, 12, 10, "yellow"), oval(92, 10, 15, 14, "brick"), oval(76, 4, 11, 9, "orange"),
      *[p for x, y, w, h, c in ((50, 18, 20, 9, "sky"), (27, 34, 25, 11, "leaf"), (72, 38, 27, 12, "yellow"),
                                (36, 58, 32, 14, "sky"), (82, 66, 26, 13, "leaf"), (40, 86, 42, 17, "night"))
        for p in (oval(x, y + 3, w, h, "cream"), oval(x, y, w - 4, h - 3, c))],
      line("M20 80Q34 74 48 78M30 90Q46 85 60 89", 3, "sky"))

NAMES["c_crescent"] = "沙漠月牙泉"
WORDS["c_crescent"] = ["月牙泉", "鳴沙山", "鸣沙山", "Crescent Lake", "Mingsha", "敦煌沙漠", "沙坡頭", "響沙灣"]
scene("c_crescent", "CView", "沙丘中間彎彎的泉水",
      bg("night"),
      shape("M20 6Q8 10 10 21Q15 32 27 27Q17 25 16 16Q16 10 20 6Z", "cream"),
      shape("M-2 48Q26 40 58 10Q74 32 102 40V100H-2Z", "yellow"),
      shape("M58 10Q74 32 102 40V58Q74 52 60 40Q48 28 58 10Z", "orange"),
      line("M78 52Q14 46 16 72Q20 98 90 92Q48 88 46 73Q46 60 78 52Z", 6, "green"),
      shape("M78 52Q14 46 16 72Q20 98 90 92Q48 88 46 73Q46 60 78 52Z", "sky"),
      line("M26 70Q28 80 40 84", 3, "cream"),
      rect(66, 68, 20, 14, "brick"), shape("M58 69Q68 66 71 57H81Q84 66 94 69Z", "roof"), rect(73, 73, 6, 9, "yellow"))

NAMES["c_raft"] = "竹筏山水"
WORDS["c_raft"] = ["桂林", "Guilin", "灕江", "漓江", "Li River", "陽朔", "阳朔", "Yangshuo", "遇龍河", "九曲溪", "武夷山", "竹筏"]


def hill(x, w, top, ink):
    return shape(f"M{x} 60Q{n(x + w * .12)} {top} {n(x + w * .5)} {top}Q{n(x + w * .88)} {top} {x + w} 60Z", ink)


scene("c_raft", "CView", "圓圓的山和江上的竹筏",
      bg("cream"),
      hill(-10, 34, 26, "leaf"), hill(30, 30, 16, "leaf"), hill(74, 36, 22, "leaf"),
      hill(10, 32, 34, "green"), hill(52, 34, 28, "green"),
      rect(0, 58, 100, 42, "sky"),
      line("M26 82V50M58 82V50", 3, "brown"), shape("M16 52Q42 36 68 52Z", "brick"),
      line("M6 82H78Q88 82 94 71", 5.5, "yellow"), line("M6 88H80Q92 88 97 77", 5.5, "orange"),
      line("M18 80V90M42 80V90M68 80V90", 3, "brown"),
      line("M10 97H34M56 97H84", 2.5, "cream"))

NAMES["c_yurt"] = "蒙古包"
WORDS["c_yurt"] = ["蒙古包", "Yurt", "內蒙古", "内蒙古", "呼倫貝爾", "錫林郭勒", "希拉穆仁", "草原營地", "那拉提"]
scene("c_yurt", "CView", "草原上的蒙古包",
      bg("sky"),
      oval(20, 66, 50, 22, "green"), rect(0, 72, 100, 28, "leaf"),
      rect(14, 54, 72, 32, "cream"), shape("M8 57Q18 32 44 25H56Q82 32 92 57Z", "cream"),
      line("M44 27Q30 36 25 54M50 27V54M56 27Q70 36 75 54", 2.5, "orange"),
      shape("M10 53H90L92 60H8Z", "night"), line("M16 56.5H22M30 56.5H36M64 56.5H70M78 56.5H84M47 56.5H53", 2.5, "yellow"),
      rect(14, 74, 72, 3.5, "orange"),
      shape("M42 26L44 18H56L58 26Z", "brick"),
      rect(38, 58, 24, 28, "yellow"), rect(41, 61, 8.5, 25, "brick"), rect(50.5, 61, 8.5, 25, "brick"))

NAMES["c_stilts"] = "吊腳樓夜景"
WORDS["c_stilts"] = ["洪崖洞", "Hongya", "吊腳樓", "鳳凰古城", "凤凰古城", "Fenghuang", "西江千戶苗寨", "苗寨", "芙蓉鎮"]


def eave(x, y, w):
    """翹起來的一層屋簷，下面是亮著的窗"""
    return [rect(x + 6, y, w - 12, 13, "yellow"),
            line("".join(f"M{n(x + 6 + (w - 12) * i / m)} {y}V{y + 13}" for m in (max(2, round((w - 12) / 10)),) for i in range(m + 1)), 2.5, "brown"),
            shape(f"M{x} {y - 5}Q{x + 3} {y - 2} {x + 9} {y - 9}H{x + w - 9}Q{x + w - 3} {y - 2} {x + w} {y - 5}Q{x + w - 1} {y + 3} {x + w - 6} {y + 3}H{x + 6}Q{x + 1} {y + 3} {x} {y - 5}Z", "brick")]


scene("c_stilts", "CView", "夜裡亮著燈、踩在水上的吊腳樓",
      bg("night"),
      line("M16 66V88M29 66V88M43 66V88M57 66V88M71 66V88M84 66V88M16 77H84", 3.5, "orange"),
      *eave(34, 16, 32), *eave(24, 34, 52), *eave(8, 53, 84),
      rect(12, 65, 76, 4, "brown"),
      rect(0, 84, 100, 16, "sky"), line("M12 90H28M40 90H60M72 90H88M24 96H38M62 96H78", 3, "yellow"))

NAMES["c_monorail"] = "輕軌穿樓"
WORDS["c_monorail"] = ["李子壩", "李子坝", "Liziba", "輕軌穿樓", "重慶輕軌", "Chongqing Rail"]
scene("c_monorail", "CView", "從大樓中間穿過去的輕軌",
      bg("leaf"),
      oval(10, 104, 40, 26, "green"),
      rect(40, 6, 50, 94, "cream"), rect(38, 4, 54, 5, "roof"),
      *[rect(x, y, 7, 8, "night") for y in (14, 27, 76, 89) for x in (45, 56, 67, 78)],
      rect(40, 40, 50, 30, "brown"),
      rect(14, 66, 9, 34, "roof"), rect(-2, 63, 104, 7, "roof"),
      shape("M4 63Q4 45 18 45H78V63Z", "orange"), rect(6, 57, 72, 3, "cream"),
      shape("M8 55Q10 48 18 48H22V55Z", "sky"), *[rect(x, 48, 9, 7, "sky") for x in (27, 40, 53, 66)])

NAMES["c_ice"] = "冰雕城"
WORDS["c_ice"] = ["冰雪大世界", "Ice and Snow World", "冰雕", "冰燈", "Ice Festival", "哈爾濱冰雪", "太陽島雪博會"]
scene("c_ice", "CView", "夜裡發亮的冰城堡",
      bg("night"),
      shape("M14 88V52L23 36L32 52V88Z", "sky"), shape("M68 88V52L77 36L86 52V88Z", "sky"),
      shape("M36 88V34L50 8L64 34V88Z", "sky"),
      shape("M50 8L64 34V88H50Z", "cream"), shape("M23 36L32 52V88H23Z", "cream"), shape("M77 36L86 52V88H77Z", "cream"),
      rect(30, 62, 40, 26, "leaf"), *[rect(x, 56, 7, 8, "leaf") for x in (30, 41, 52, 63)],
      line("M36 36H64", 4, "orange"), line("M14 54H32M68 54H86", 4, "yellow"),
      shape("M42 88V77Q42 68 50 68Q58 68 58 77V88Z", "yellow"),
      line("M33 70H37M63 70H67M33 79H37M63 79H67", 2.5, "cream"),
      shape("M-2 90Q24 80 50 87Q76 80 102 90V100H-2Z", "cream"),
      *[oval(x, y, 2, 2, "cream") for x, y in ((10, 20), (26, 12), (76, 14), (92, 26), (6, 44), (94, 48))])

# ---------- 中國：吃的喝的穿的 ----------

NAMES["c_duck"] = "烤鴨"
WORDS["c_duck"] = ["烤鴨", "烤鸭", "Peking Duck", "Roast Duck", "全聚德", "大董", "便宜坊", "四季民福", "鹽水鴨"]
scene("c_duck", "CFood", "盤子上油亮的烤鴨",
      bg("yellow"),
      oval(50, 71, 48, 24, "green"), oval(50, 68, 48, 23, "cream"),
      line("M70 48Q88 42 88 58", 9, "brick"), shape("M84 66L88 78L93 66Z", "orange"), oval(88, 62, 7, 7, "brick"),
      shape("M10 40Q6 30 14 26Q20 34 32 32Q58 20 74 38Q84 52 72 66Q54 78 32 72Q12 64 10 40Z", "brick"),
      shape("M36 42Q52 34 62 44Q58 58 44 58Q36 54 36 42Z", "orange"),
      line("M34 62Q24 70 18 74", 10, "orange"), line("M15 75.5L11 77", 6, "cream"),
      line("M24 42Q32 37 42 35", 3.5, "yellow"),
      oval(48, 82, 9, 5, "leaf"), oval(62, 80, 9, 5, "leaf"), oval(75, 76, 9, 5, "leaf"))

NAMES["c_xlb"] = "小籠湯包"
WORDS["c_xlb"] = ["小籠包", "小笼包", "小籠湯包", "Xiaolongbao", "Soup Dumpling", "湯包", "灌湯包", "南翔饅頭"]
scene("c_xlb", "CFood", "湯匙上的一顆小籠湯包",
      bg("green"),
      line("M80 64Q90 58 94 40", 13, "sky"),
      shape("M4 60H86Q84 92 46 92Q8 92 4 60Z", "sky"), oval(45, 61, 41, 14, "sky"), oval(45, 61, 36, 10.5, "orange"),
      shape("M14 58Q14 36 40 26Q41 18 45 18Q49 18 50 26Q76 36 76 58Q70 74 45 74Q20 74 14 58Z", "cream"),
      line("M42 28Q30 36 27 52M48 28Q60 36 63 52M44 29Q39 40 39 54M46 29Q51 40 51 54", 2.8, "orange"),
      line("M66 24Q61 18 66 13T66 3M80 28Q75 22 80 17T80 7", 4, "cream"))

NAMES["c_pullnoodle"] = "手拉麵"
WORDS["c_pullnoodle"] = ["蘭州拉麵", "兰州拉面", "兰州牛肉面", "手拉麵", "手工拉麵", "Hand-Pulled", "Lanzhou", "Biang", "刀削麵", "油潑麵"]
scene("c_pullnoodle", "CFood", "掛在木棍上、垂進鍋裡的手拉麵條",
      bg("brick"),
      rect(0, 88, 100, 12, "yellow"),
      line("M10 66H90", 8, "roof"), shape("M14 62H86V80Q86 92 74 92H26Q14 92 14 80Z", "roof"), oval(50, 62, 36, 9, "cream"), oval(50, 62, 31, 6, "orange"),
      line("M4 16H96", 7, "brown"),
      *[line(f"M{x} 62Q{x - 4} 48 {x} 36V15Q{x} 9 {x + 4} 9Q{x + 8} 9 {x + 8} 15V36Q{x + 4} 48 {x + 8} 62", 4.5, c)
        for x, c in ((28, "cream"), (46, "yellow"), (64, "cream"))],
      line("M37 62Q33 48 37 34V14M55 62Q51 48 55 34V14", 4.5, "yellow"))

NAMES["c_lamb"] = "羊肉串"
WORDS["c_lamb"] = ["羊肉串", "烤羊", "Lamb Skewer", "Yang Rou", "新疆烤肉", "烤串", "擼串", "孜然"]


def skewer(x, y, turn=-32):
    a = math.radians(turn)
    def at(t): return x + t * math.cos(a), y + t * math.sin(a)
    p, q = at(-47), at(46)
    out = [line(f"M{n(p[0])} {n(p[1])}L{n(q[0])} {n(q[1])}", 3.5, "roof")]
    for t, w, h, c in ((-24, 15, 17, "brick"), (-12.5, 7, 14, "cream"), (-1, 15, 17, "brick"), (10.5, 7, 14, "cream"), (22, 15, 17, "brick")):
        cx, cy = at(t)
        out.append(box(cx, cy, w, h, c, turn))
        if c == "brick":
            out.append(oval(round(cx - 2, 1), round(cy - 3, 1), 1.6, 1.6, "yellow"))
            out.append(oval(round(cx + 3, 1), round(cy + 3, 1), 1.6, 1.6, "yellow"))
    return out


scene("c_lamb", "CFood", "三串撒了香料的羊肉串",
      bg("leaf"),
      *skewer(38, 26), *skewer(50, 51), *skewer(62, 76))

NAMES["c_mapo"] = "麻婆豆腐"
WORDS["c_mapo"] = ["麻婆豆腐", "Mapo Tofu", "陳麻婆", "陈麻婆", "川菜", "四川菜", "Sichuan Cuisine"]


def tofu(x, y, k=1):
    return [poly(x, y, ((-9, 0), (0, 5), (0, 14), (-9, 9)), "yellow", 0, k), poly(x, y, ((9, 0), (0, 5), (0, 14), (9, 9)), "yellow", 0, k), line(f"M{n(x)} {n(y + 5 * k)}V{n(y + 13 * k)}", 2, "orange"),
            poly(x, y, ((0, -5), (9, 0), (0, 5), (-9, 0)), "cream", 0, k)]


scene("c_mapo", "CFood", "一碗紅油裡的豆腐塊",
      bg("sky"),
      rect(0, 84, 100, 16, "brown"),
      rect(36, 84, 28, 7, "night"), shape("M6 48H94Q92 86 62 87H38Q8 86 6 48Z", "night"),
      line("M20 66Q50 78 80 66", 4, "cream"),
      oval(50, 48, 44, 15, "cream"), oval(50, 48, 39, 12, "brick"), oval(50, 38, 30, 15, "brick"),
      *tofu(50, 20, 1.15), *tofu(29, 32, 1.15), *tofu(71, 32, 1.15), *tofu(50, 38, 1.15),
      line("M39 27L43 25M60 30L64 33M38 50L43 52M62 52L58 55M18 47L22 49M80 48L84 46", 3, "leaf"))

NAMES["c_jianbing"] = "煎餅果子"
WORDS["c_jianbing"] = ["煎餅果子", "煎饼果子", "Jianbing", "雜糧煎餅", "山東煎餅", "天津煎餅"]
scene("c_jianbing", "CFood", "鐵板上攤開的煎餅果子",
      bg("orange"),
      shape("M34 6L86 12Q92 13 91 20L82 66L22 56L28 11Q29 5 34 6Z", "yellow"),
      line("M37 15L83 20", 9, "brick"),
      *[oval(x, y, 7, 6, "green") for x, y in ((30, 21), (40, 19), (51, 22), (62, 22), (73, 25), (84, 26))],
      shape("M24 24L88 32Q92 33 91 38L80 78L16 66L18 29Q19 23 24 24Z", "yellow"),
      oval(41, 43, 13, 9, "cream"), oval(41, 43, 5, 4.4, "orange"),
      line("M61 38L66 41M77 38L80 43M66 54L72 52M57 47L60 51M26 32L24 37M27 54L31 57", 3.4, "green"),
      shape("M10 54L86 66L72 98Q40 100 16 90Z", "cream"), shape("M10 54L52 61L30 95L16 90Z", "sky"), line("M52 61L30 95", 3, "brick"))

NAMES["c_gaiwan"] = "蓋碗茶"
WORDS["c_gaiwan"] = ["蓋碗茶", "盖碗茶", "Gaiwan", "鶴鳴茶社", "老舍茶館", "成都茶館", "龍井茶館"]
scene("c_gaiwan", "CFood", "掀開蓋子的一碗蓋碗茶",
      bg("brick"),
      rect(0, 82, 100, 18, "brown"),
      oval(50, 85, 38, 7, "yellow"), rect(38, 74, 24, 9, "cream"),
      shape("M16 44H84Q82 74 60 78H40Q18 74 16 44Z", "cream"),
      oval(50, 44, 34, 9, "cream"), oval(50, 44, 29, 6.5, "green"),
      shape("M22 32Q22 12 50 8Q78 6 88 26Q56 24 22 32Z", "cream"), line("M24 31Q56 23 86 25", 3, "night"),
      shape("M44 9L43 2H57L57 8Z", "night"),
      line("M50 72V60", 2.5, "night"), leaf(50, 66, -17, -8, .35, "night"), leaf(50, 66, 17, -8, .35, "night"), leaf(50, 62, 0, -9, .4, "night"))

NAMES["c_qipao"] = "旗袍"
WORDS["c_qipao"] = ["旗袍", "Qipao", "Cheongsam", "漢服", "汉服", "Hanfu", "唐裝", "古裝體驗"]


def plum(x, y, r):
    return [*[oval(round(x + r * .62 * math.cos(math.radians(a)), 1), round(y + r * .62 * math.sin(math.radians(a)), 1), round(r * .48, 1), round(r * .48, 1), "cream")
              for a in (-90, -18, 54, 126, 198)], oval(x, y, round(r * .3, 1), round(r * .3, 1), "yellow")]


scene("c_qipao", "CFood", "掛起來的一件旗袍",
      bg("cream"),
      line("M50 10Q50 3 56 5", 3, "brown"), line("M34 18L50 10L66 18", 3.5, "brown"),
      shape("M43 14H57L68 20Q78 26 78 36L67 39Q62 48 63 54Q69 62 69 74L67 97H33L31 74Q31 62 37 54Q38 48 33 39L22 36Q22 26 32 20Z", "night"),
      shape("M43 12H57L55 22L50 25L45 22Z", "brick"),
      line("M50 24Q58 32 66 36", 3, "orange"), line("M23 34L33 37.5M77 34L67 37.5", 3.5, "orange"), line("M34 95.5H66", 3, "orange"), line("M58 95V76", 3, "orange"),
      line("M40 90Q38 72 52 58", 2.5, "leaf"),
      *plum(43, 72, 7.5), *plum(54, 60, 7.5), *plum(42, 42, 5.5))

# ---------- 香港、澳門 ----------

NAMES["c_hktea"] = "港式奶茶"
WORDS["c_hktea"] = ["港式奶茶", "絲襪奶茶", "丝袜奶茶", "茶餐廳", "冰室", "Cha Chaan Teng", "蘭芳園", "鴛鴦奶茶"]
scene("c_hktea", "CHongKong", "用布袋濾茶沖下來的奶茶",
      bg("green"),
      rect(0, 90, 100, 10, "yellow"),
      line("M50 10H78", 5.5, "roof"),
      shape("M10 11H46Q44 34 42 50Q40 65 34 67Q27 69 23 60Q14 40 10 11Z", "cream"), shape("M13 30H44L42 50Q40 65 34 67Q27 69 23 60Q16 44 13 30Z", "brown"),
      ring(28, 11, 17, 4.6, 4, "roof"),
      line("M33 68V80", 5, "orange"),
      rect(72, 26, 24, 34, "cream"), rect(72, 34, 24, 17, "brick"), oval(84, 26, 12, 4, "sky"), oval(84, 60, 12, 4, "cream"),
      line("M72 28Q58 34 56 74", 4, "cream"),
      line("M72 78Q88 76 85 83T68 89", 6, "cream"),
      shape("M12 74H76Q76 90 60 94H28Q12 90 12 74Z", "cream"), oval(44, 74, 32, 8, "cream"), oval(44, 74, 27, 5.4, "orange"), oval(56, 74, 7, 2, "cream"),
      oval(44, 95, 38, 4, "sky"))

NAMES["c_bolo"] = "菠蘿包"
WORDS["c_bolo"] = ["菠蘿包", "菠萝包", "菠蘿油", "Pineapple Bun", "Bolo Bun", "金華冰廳", "冰火菠蘿"]
scene("c_bolo", "CHongKong", "夾了一片奶油的菠蘿包",
      bg("sky"),
      oval(50, 86, 46, 8, "brick"),
      shape("M8 66H92Q92 86 72 86H28Q8 86 8 66Z", "orange"),
      box(56, 62, 84, 9, "cream", -2),
      shape("M7 58Q8 18 50 16Q92 18 93 58Q72 61 50 58Q28 61 7 58Z", "yellow"),
      line("M20 32L48 57M36 20L76 58M58 18L89 46M80 32L52 57M64 20L24 58M42 18L11 46", 3, "orange"))

NAMES["c_eggtart"] = "蛋塔"
WORDS["c_eggtart"] = ["蛋塔", "蛋撻", "蛋挞", "葡撻", "Egg Tart", "Pastel de Nata", "Pastéis", "安德魯餅店", "Lord Stow", "泰昌餅家"]


def tart(x, y, k):
    def p(dx, dy): return f"{n(x + dx * k)} {n(y + dy * k)}"
    return [shape(f"M{p(-24, 0)}L{p(-17, 18)}Q{p(0, 26)} {p(17, 18)}L{p(24, 0)}Z", "orange"),
            line(f"M{p(-14, 11)}L{p(-11, 17)}M{p(-5, 13)}L{p(-4, 20)}M{p(5, 13)}L{p(4, 20)}M{p(14, 11)}L{p(11, 17)}", round(2.4 * k, 1), "brick"),
            oval(x, y, round(24 * k, 1), round(11.5 * k, 1), "cream"), oval(x, y, round(20 * k, 1), round(8.6 * k, 1), "yellow"),
            oval(round(x - 7 * k, 1), round(y - 1.5 * k, 1), round(5 * k, 1), round(2.4 * k, 1), "brown"),
            oval(round(x + 7 * k, 1), round(y + 2 * k, 1), round(6 * k, 1), round(2.6 * k, 1), "brown"),
            oval(round(x + 5 * k, 1), round(y - 4 * k, 1), round(3 * k, 1), round(1.5 * k, 1), "brown")]


scene("c_eggtart", "CHongKong", "剛出爐的蛋塔",
      bg("roof"),
      *tart(27, 26, .92), *tart(76, 32, .92), *tart(50, 58, 1.6))

NAMES["c_siumei"] = "燒臘"
WORDS["c_siumei"] = ["燒臘", "烧腊", "燒味", "燒鵝", "叉燒", "Siu Mei", "Roast Goose", "Char Siu", "甘牌", "一樂燒鵝", "鏞記"]


def hung(x, body, wing):
    return [line(f"M{x} 12V22", 3, "roof"), line(f"M{x} 24V38", 7, body),
            shape(f"M{x} 32Q{x + 17} 44 {x + 16} 64Q{x + 14} 80 {x} 80Q{x - 14} 80 {x - 16} 64Q{x - 17} 44 {x} 32Z", body),
            leaf(x + 4, 46, 8, 22, .3, wing), leaf(x - 4, 46, -8, 22, .3, wing), line(f"M{x - 6} 79V86M{x + 6} 79V86", 4.5, wing)]


scene("c_siumei", "CHongKong", "掛在櫥窗裡的燒鵝和叉燒",
      bg("cream"),
      rect(0, 90, 100, 10, "brown"),
      line("M-2 10H102", 6, "roof"),
      *hung(20, "brick", "orange"), *hung(80, "orange", "brick"),
      line("M43 12V24M57 12V24", 3, "roof"), line("M43 30V68M57 30V76", 11, "brick"), line("M41 32V56M55 34V62", 3, "orange"),
      line("M43 70V72M57 78V79", 9, "brown"))

NAMES["c_tram"] = "叮叮車"
WORDS["c_tram"] = ["叮叮車", "叮叮车", "Ding Ding", "Hong Kong Tram", "香港電車", "雙層電車", "電車遊"]
scene("c_tram", "CHongKong", "一台綠色的雙層電車",
      bg("yellow"),
      rect(-2, 34, 16, 66, "orange"), rect(86, 26, 16, 74, "orange"),
      line("M-2 5H102", 2, "roof"), line("M50 14L62 6", 3, "roof"),
      shape("M18 22Q18 13 28 13H72Q82 13 82 22V86H18Z", "green"), rect(15, 47, 70, 6, "cream"),
      *[rect(x, 22, 14, 18, "sky") for x in (23, 43, 63)], *[rect(x, 58, 14, 14, "sky") for x in (23, 43)],
      rect(63, 58, 14, 28, "brown"), rect(22, 77, 36, 3.5, "cream"),
      rect(0, 90, 100, 10, "roof"), oval(33, 88, 7, 7, "brown"), oval(67, 88, 7, 7, "brown"), line("M-2 96H102", 2, "cream"))

NAMES["c_peak"] = "山頂夜景"
WORDS["c_peak"] = ["太平山頂", "山頂纜車", "Victoria Peak", "Peak Tram", "凌霄閣", "Peak Tower", "飛鵝山", "山頂夜景"]
scene("c_peak", "CHongKong", "爬上山的纜車和山下的城市夜景",
      bg("night"),
      oval(86, 14, 7, 7, "yellow"),
      *[rect(x, y, w, 90 - y, c) for x, y, w, c in ((-1, 42, 11, "roof"), (11, 28, 10, "sky"), (36, 34, 11, "roof"), (48, 22, 10, "sky"), (59, 36, 11, "roof"))],
      shape("M22 90V22L28.5 6L35 22V90Z", "cream"),
      *[rect(x, y, 4, 4, "yellow") for x, y in ((2.5, 48), (2.5, 57), (14, 34), (14, 43), (14, 52), (26.5, 28), (26.5, 38), (26.5, 48), (39.5, 40), (39.5, 50), (51, 28), (51, 37), (62.5, 42))],
      shape("M-2 90L102 44V100H-2Z", "green"), line("M-4 92L104 44", 4, "brown"),
      box(58, 53, 46, 23, "brick", -24), box(60, 58.5, 46, 4, "cream", -24),
      *[poly(56.4, 49.6, ((d - 4.5, -5), (d + 4.5, -5), (d + 4.5, 4), (d - 4.5, 4)), "yellow", -24) for d in (-15, -4, 7, 17)],
      oval(20, 96, 16, 9, "leaf"), oval(84, 84, 20, 12, "leaf"))

NAMES["c_senado"] = "葡式波浪地磚廣場"
WORDS["c_senado"] = ["議事亭前地", "议事亭", "Senado", "澳門老城", "澳門歷史城區", "葡式碎石", "Coloane", "官也街", "氹仔舊城"]
scene("c_senado", "CHongKong", "黑白波浪地磚和黃色的葡式房子",
      bg("sky"),
      shape("M34 18L50 6L66 18Z", "cream"), rect(4, 18, 92, 40, "yellow"), rect(1, 16, 98, 5, "cream"), rect(4, 35, 92, 4, "cream"),
      *[rect(x, 23, 9, 12, "green") for x in (12, 28.5, 45.5, 62.5, 79)],
      *[shape(f"M{x} 58V49Q{x} 42 {x + 7} 42Q{x + 14} 42 {x + 14} 49V58Z", "brown") for x in (9, 26, 43, 60, 77)],
      rect(0, 58, 100, 42, "cream"),
      line("M-4 64Q4 60 12 64T28 64T44 64T60 64T76 64T92 64T108 64", 3, "roof"),
      line("M-14 75Q-2 68 10 75T34 75T58 75T82 75T106 75", 5, "roof"),
      line("M-10 91Q8 80 26 91T62 91T98 91T134 91", 8, "roof"))

# ---------- 台灣 ----------

NAMES["c_boba"] = "珍珠奶茶"
WORDS["c_boba"] = ["珍珠奶茶", "珍奶", "手搖飲", "Bubble Tea", "Boba", "奶茶店", "버블티", "タピオカ"]
scene("c_boba", "CTaiwan", "插著吸管的珍珠奶茶",
      bg("green"),
      line("M56 26L64 4", 9, "brick"),
      shape("M22 30H78L70 96H30Z", "cream"),
      shape("M24.4 42Q36 36 48 43T75.8 42L70 96H30Z", "orange"),
      *[oval(x, y, 5, 5, "brown") for x, y in ((37, 89), (49, 90), (61, 89), (42, 80), (55, 80), (66, 79), (34, 78), (48, 71), (60, 70))],
      line("M34 48L36 64", 4, "cream"),
      shape("M20 30Q24 18 50 18Q76 18 80 30Z", "sky"), line("M56 26L59.5 16", 9, "brick"), rect(17, 27, 66, 7, "cream"))

NAMES["c_beefnoodle"] = "牛肉麵"
WORDS["c_beefnoodle"] = ["牛肉麵", "牛肉面", "Beef Noodle", "永康牛肉", "林東芳", "우육면"]
scene("c_beefnoodle", "CTaiwan", "一大碗紅燒牛肉麵",
      bg("yellow"),
      oval(50, 50, 46, 46, "night"), oval(50, 50, 41, 41, "cream"), oval(50, 50, 36, 36, "brick"),
      line("M20 58Q36 46 52 60T80 58M22 67Q38 56 54 69T77 67M29 76Q42 66 56 77T70 75", 4, "yellow"),
      line("M68 24L62 44M74 30L70 48", 7, "leaf"), leaf(66, 36, 6, -22, .6, "green"), leaf(70, 42, 13, -16, .6, "green"),
      box(32, 34, 20, 15, "brown", -18), box(53, 28, 19, 14, "brown", 12), box(49, 46, 20, 14, "brown", -8),
      line("M26 34L37 30.5M47 26L58 28.5M43 46L54 44.5", 3, "orange"))

NAMES["c_saltchicken"] = "鹽酥雞"
WORDS["c_saltchicken"] = ["鹽酥雞", "盐酥鸡", "鹹酥雞", "雞排", "鸡排", "Popcorn Chicken", "Fried Chicken Cutlet", "台式炸雞"]
scene("c_saltchicken", "CTaiwan", "紙袋裡的鹽酥雞和九層塔",
      bg("night"),
      line("M64 40L82 5", 3.5, "cream"),
      *[p for x, y, k, t, c in ((32, 38, 1.05, 10, "orange"), (68, 42, 1.05, -20, "orange"), (50, 26, 1.1, 25, "orange"), (74, 30, .8, 40, "yellow"),
                                (24, 50, .9, -10, "yellow"), (50, 47, 1.15, -8, "yellow"), (74, 53, .85, 15, "orange"))
        for p in (poly(x, y, ((-13, -3), (-6, -11), (7, -10), (13, -2), (9, 9), (-5, 11), (-12, 6)), c, t, k),
                  oval(round(x - 3, 1), round(y - 3, 1), 1.8, 1.8, "brick"), oval(round(x + 4, 1), round(y + 2, 1), 1.8, 1.8, "brick"))],
      leaf(36, 26, -20, -10, .34, "green"), leaf(64, 38, 14, 10, .36, "green"),
      shape("M18 52L26 59L34 52L42 59L50 52L58 59L66 52L74 59L82 52L75 97H25Z", "cream"),
      *[shape(f"M{a} 97L{b} {y}L{b + 7} {y}L{c} 97Z", "brick") for a, b, c, y in ((33, 30, 39.5, 62), (47, 46.5, 53, 62), (60.5, 63, 67, 62))])

NAMES["c_skylantern"] = "天燈"
WORDS["c_skylantern"] = ["天燈", "天灯", "Sky Lantern", "平溪", "Pingxi", "十分老街", "Shifen", "菁桐"]


def lamp(x, y, k):
    def p(dx, dy): return f"{n(x + dx * k)} {n(y + dy * k)}"
    return [shape(f"M{p(-15, 26)}Q{p(-26, -8)} {p(-17, -20)}Q{p(0, -30)} {p(17, -20)}Q{p(26, -8)} {p(15, 26)}Z", "orange"),
            shape(f"M{p(-7, 26)}Q{p(-11, -8)} {p(-7, -24)}Q{p(0, -27)} {p(7, -24)}Q{p(11, -8)} {p(7, 26)}Z", "yellow"),
            oval(x, round(y + 26 * k, 1), round(15 * k, 1), round(4 * k, 1), "brick"), oval(x, round(y + 25 * k, 1), round(6 * k, 1), round(4 * k, 1), "cream")]


scene("c_skylantern", "CTaiwan", "飄上夜空的天燈",
      bg("night"),
      *[oval(x, y, 1.6, 1.6, "cream") for x, y in ((10, 12), (30, 8), (92, 50), (6, 60), (68, 72))],
      *lamp(56, 42, 1.15), *lamp(18, 38, .5), *lamp(88, 20, .42),
      shape("M-2 84Q18 66 40 82Q64 70 80 78Q92 72 102 78V100H-2Z", "green"),
      shape("M44 100L49 84H53L58 100Z", "cream"))

NAMES["c_bambootower"] = "竹節高樓"
WORDS["c_bambootower"] = ["台北 101", "台北101", "臺北 101", "臺北101", "Taipei 101", "象山步道", "타이베이 101"]
scene("c_bambootower", "CTaiwan", "像竹子一節一節的高樓",
      bg("orange"),
      oval(22, 24, 9, 9, "yellow"),
      rect(2, 66, 16, 34, "brown"), rect(20, 74, 14, 26, "roof"), rect(68, 70, 14, 30, "roof"), rect(84, 60, 16, 40, "brown"),
      line("M50 18V3", 3, "cream"), rect(45, 14, 10, 8, "green"),
      *[p for i in range(6) for p in (
          shape(f"M36 {20 + i * 9}H64L60 {29.6 + i * 9}H40Z", "green"), shape(f"M50 {20 + i * 9}H64L60 {29.6 + i * 9}H50Z", "leaf"))],
      shape("M39 74H61L67 100H33Z", "green"), shape("M50 74H61L67 100H50Z", "leaf"),
      line("M35 20H65", 2.5, "cream"), *[rect(x, y, 5, 5, "yellow") for x, y in ((7, 73), (7, 84), (24, 81), (73, 78), (90, 67), (90, 79))])

NAMES["c_islet"] = "湖中小島與碼頭"
WORDS["c_islet"] = ["日月潭", "Sun Moon Lake", "拉魯島", "伊達邵", "水社碼頭", "千島湖", "洱海", "Erhai"]
scene("c_islet", "CTaiwan", "湖中間的小島和木碼頭",
      bg("yellow"),
      shape("M-2 50V34Q18 12 40 28Q62 6 82 24Q94 20 102 30V50Z", "green"),
      shape("M-2 52V46Q20 34 44 42Q74 32 102 44V52Z", "leaf"),
      rect(0, 48, 100, 52, "sky"),
      oval(68, 65, 25, 5, "cream"),
      *[shape(f"M{x - w} 64Q{x - w} {t} {x} {t}Q{x + w} {t} {x + w} 64Z", "green") for x, w, t in ((54, 8, 50), (67, 10, 40), (81, 9, 48))],
      line("M54 65V58M67 65V54M81 65V57", 2.5, "brown"),
      line("M8 60H24M78 80H94M64 90H82", 3, "cream"),
      shape("M4 100L24 68H40L48 100Z", "brown"), line("M24 75H39M20 83H41M14 92H43", 2.5, "orange"),
      line("M20 76V66M43 76V66M9 94V80M48 94V80", 4.5, "brown"))

NAMES["c_teafield"] = "茶園"
WORDS["c_teafield"] = ["茶園", "茶园", "Tea Plantation", "Tea Garden", "貓空", "Maokong", "坪林", "龍井村", "녹차밭", "茶畑"]
scene("c_teafield", "CTaiwan", "山坡上一排一排的茶樹",
      bg("sky"),
      oval(80, 18, 9, 9, "yellow"),
      shape("M-2 50Q30 18 62 36Q84 30 102 42V100H-2Z", "leaf"),
      line("M-4 60Q28 30 58 45M-4 74Q34 44 64 60M-4 88Q40 60 68 76M4 102Q46 78 72 92", 7.5, "green"),
      line("M104 50Q84 40 72 47M104 64Q88 54 78 62M104 78Q90 68 82 78M104 92Q94 84 86 93", 7.5, "green"),
      shape("M58 40H70Q76 70 84 100H70Q66 70 58 40Z", "cream"),
      rect(18, 24, 18, 14, "brick"), roof(13, 26, 28, 9, 8, "brown"))

NAMES["c_temple"] = "龍柱廟宇"
WORDS["c_temple"] = ["龍山寺", "龙山寺", "Longshan Temple", "媽祖廟", "天后宮", "天后宫", "Mazu Temple", "行天宮", "城隍廟", "關帝廟", "黃大仙", "Wong Tai Sin", "保安宮", "媽閣廟"]
scene("c_temple", "CTaiwan", "燕尾屋頂和龍柱的廟",
      bg("sky"),
      rect(12, 46, 76, 42, "brown"), rect(36, 56, 28, 32, "brick"), line("M50 57V88", 2.5, "yellow"),
      oval(43, 76, 2.4, 2.4, "yellow"), oval(57, 76, 2.4, 2.4, "yellow"),
      shape("M-2 14Q18 27 50 27Q82 27 102 14Q98 38 90 50H10Q2 38 -2 14Z", "orange"),
      line("M20 31L17 48M34 32L32 48M50 32V48M66 32L68 48M80 31L83 48", 2.5, "brick"),
      line("M-1 14Q18 27 50 27Q82 27 101 14", 5, "brick"),
      line("M24 20Q28 10 33 18T42 18M76 20Q72 10 67 18T58 18", 4, "green"), oval(50, 14, 5, 5, "yellow"),
      rect(8, 48, 84, 6, "green"),
      *[p for x in (20, 74) for p in (
          rect(x - 4, 54, 14, 34, "cream"), line(f"M{x - 2} 60Q{x + 14} 62 {x + 3} 68T{x + 1} 77T{x + 8} 85", 4, "green"), oval(x, 60, 4, 3.5, "green"))],
      oval(41.5, 61, 4.5, 5.5, "yellow"), oval(58.5, 61, 4.5, 5.5, "yellow"),
      rect(4, 88, 92, 6, "cream"), rect(0, 94, 100, 6, "roof"))

NAMES["c_hillstairs"] = "山城老街階梯"
WORDS["c_hillstairs"] = ["九份", "Jiufen", "金瓜石", "山城老街", "豎崎路", "阿妹茶", "지우펀"]
scene("c_hillstairs", "CTaiwan", "掛滿紅燈籠的山城階梯",
      bg("night"),
      shape("M34 34H66L88 100H12Z", "roof"),
      *[line(f"M{n(50 - h)} {y}H{n(50 + h)}", w, "cream") for y, h, w in ((38, 9, 2), (45, 11, 2.5), (54, 14, 3), (65, 18, 3.5), (78, 22, 4), (93, 27, 4.5))],
      rect(36, 22, 28, 13, "yellow"), roof(30, 24, 40, 9, 9, "green"),
      shape("M-2 8L32 22V46L14 100H-2Z", "brown"), shape("M102 8L68 22V46L86 100H102Z", "brown"),
      shape("M-2 6L36 21V28L-2 18Z", "green"), shape("M102 6L64 21V28L102 18Z", "green"),
      shape("M0 32L12 34V52L0 54ZM18 36L26 37V48L18 50Z", "yellow"), shape("M100 32L88 34V52L100 54ZM82 36L74 37V48L82 50Z", "yellow"),
      *[p for x, y, r in ((8, 70, 9), (22, 58, 6), (32, 49, 4)) for q in (x, 100 - x) for p in (
          oval(q, y, r, r * 1.1, "brick"), line(f"M{n(q - r * .4)} {n(y - r)}H{n(q + r * .4)}M{n(q - r * .4)} {n(y + r)}H{n(q + r * .4)}", round(r * .3, 1), "yellow"))])


# ---------- 預覽 ----------

GROUPS = {"CSight": "中國：古蹟", "CView": "中國：山水與城市", "CFood": "中國：吃的喝的穿的", "CHongKong": "香港、澳門", "CTaiwan": "台灣"}


def svg(pieces):
    return '<svg viewBox="0 0 100 100">' + "".join(svg_piece(*p) for p in pieces) + "</svg>"


def page(dark):
    body = ""
    for file, title in GROUPS.items():
        keys = [k for k in SCENES if FILES[k] == file]
        body += f"<h2>{title}　{len(keys)} 種</h2><div class='grid'>"
        for k in keys:
            art = svg(SCENES[k])
            body += (f'<div class="cell"><div class="card"><div class="art">{art}</div><b>{NAMES[k]}</b><i>{k}</i></div>'
                     f'<div class="side"><div class="t64">{art}</div><div class="t44">{art}</div></div></div>')
        body += "</div>"
    paper, card, ink, sub = ("#000", "#1C1C1E", "#F2F2F2", "#A0A0A6") if dark else ("#F7F4EE", "#fff", "#1D1D1F", "#66666D")
    return f"""<!doctype html><meta charset="utf-8"><style>
body{{margin:0;padding:20px;background:{paper};color:{ink};font-family:"Microsoft JhengHei",sans-serif;width:1160px}}
h2{{font-size:18px;line-height:24px;margin:20px 0 12px}}h2:first-child{{margin-top:0}}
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
    # 暫存檔放系統暫存資料夾，不跟別區的腳本互蓋
    with tempfile.TemporaryDirectory() as d:
        tmp = Path(d) / "c.html"
        tmp.write_text(html, "utf8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--force-device-scale-factor={scale}",
                        f"--window-size={w},{h}", f"--screenshot={png}", tmp.as_uri()], check=True, capture_output=True)


if __name__ == "__main__":
    assert set(SCENES) == set(NAMES) == set(WORDS), "有種類少了名字或比對字"
    assert all(ink in INK for v in SCENES.values() for _, _, ink in v)
    shoot(page(False), HERE / "預覽-c-淺色.png", 1200, 1950)
    shoot(page(True), HERE / "預覽-c-深色.png", 1200, 1950)
    print(len(SCENES), "種")
