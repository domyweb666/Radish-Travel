# 地標場景圖 L3：上海、澳門、濟州、名古屋、新加坡、清邁、胡志明市，38 張。
# 座標格式、顏色、函式沿用上一層的 scenes.py（那份不改）。還沒進 app。
# 跑法：python scenes_l3.py，重出「預覽-l3-淺色.png」「預覽-l3-深色.png」；加 --blind 出沒有名字的 64 尺寸表（放 .claude/tmp/l3）。
# 路徑只用 M L H V Q T C Z（大寫），之後可以直接交給 build.py 轉 Swift。
import math
import subprocess
import sys
import time
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from build import CHROME, svg_piece  # noqa: E402
from scenes import INK, bg, line, oval, rect, ring, roof, shape  # noqa: E402

TMP = HERE.parents[3] / ".claude/tmp/l3"
SCENES, LABELS, FILES, NAMES, WORDS, ALIAS = {}, {}, {}, {}, {}, {}


def scene(key, file, label, *pieces):
    SCENES[key], LABELS[key], FILES[key] = list(pieces), label, file


def words(key, name, *found):
    NAMES[key], WORDS[key] = name, list(found)


def n(v):
    v = round(v, 1)
    return str(int(v)) if v == int(v) else str(v)


def arch(x, y, w, h, ink):
    """上面是圓拱的門窗，x y 是左上角"""
    r = w / 2
    return shape(f"M{n(x)} {n(y + h)}V{n(y + r)}Q{n(x)} {n(y)} {n(x + r)} {n(y)}Q{n(x + w)} {n(y)} {n(x + w)} {n(y + r)}V{n(y + h)}Z", ink)


def eave(cx, y, half, rise, top, ink, tip=4):
    """往上翹的屋簷：y 是簷口，half 是簷口半寬，top 是屋脊半寬，tip 是翹起多少"""
    a, b, mid = cx - half, cx + half, top + (half - top) * 0.35
    return shape(f"M{n(cx - top)} {n(y - rise)}H{n(cx + top)}Q{n(cx + mid)} {n(y - 4)} {n(b)} {n(y - tip)}L{n(b - 3)} {n(y)}"
                 f"H{n(a + 3)}L{n(a)} {n(y - tip)}Q{n(cx - mid)} {n(y - 4)} {n(cx - top)} {n(y - rise)}Z", ink)


def tree(x, y, r, ink="green"):
    return [rect(x - 1.5, y, 3, r + 6, "brown"), oval(x, y, r, r * 1.1, ink)]


# ---------- 上海 ----------

words("l11_01", "外灘", "外灘", "外滩", "The Bund", "上海海關大樓", "和平飯店", "和平饭店")
scene("l11_01", "Shanghai", "江邊一排亮著燈的石造老大樓，有鐘塔和綠色尖頂",
      bg("night"),
      rect(-2, 50, 32, 34, "cream"), shape("M4 50V46Q4 32 14 32Q24 32 24 46V50Z", "orange"), line("M14 32V26", 2.5, "orange"),
      line("M4 58V76M11 58V76M18 58V76M25 58V76", 3, "orange"),
      rect(31, 44, 34, 40, "yellow"), rect(39, 20, 18, 28, "yellow"), roof(37, 21, 22, 6, 6, "orange"), rect(44, 8, 8, 8, "yellow"),
      line("M48 8V3", 2.5, "yellow"), oval(48, 31, 6.5, 6.5, "cream"), line("M48 27V31H51", 2, "brown"),
      line("M37 52V76M44.5 52V76M52 52V76M59.5 52V76", 3, "brown"),
      rect(66, 42, 36, 42, "cream"), shape("M71 42L83 12L95 42Z", "green"), line("M83 14V8", 2.5, "green"),
      line("M72 50V76M80 50V76M88 50V76M96 50V76", 3, "brick"),
      rect(0, 82, 100, 6, "roof"),
      line("M8 94H26M40 93H56M74 95H92", 3, "yellow"))

words("l11_03", "陸家嘴三大高樓", "陸家嘴", "陆家嘴", "Lujiazui", "上海中心大廈", "上海中心大厦", "Shanghai Tower", "環球金融中心", "环球金融中心",
      "Shanghai World Financial Center", "金茂大廈", "金茂大厦", "Jin Mao")
scene("l11_03", "Shanghai", "三棟並排的高樓：一節節的、頂端開口的、扭轉往上的",
      bg("orange"),
      line("M18 26V13", 2.5, "cream"),
      rect(5, 66, 26, 34, "cream"), rect(7, 50, 22, 18, "cream"), rect(9.5, 38, 17, 14, "cream"), rect(12, 29, 12, 10, "cream"), rect(15, 23, 6, 8, "cream"),
      line("M4 66H32M6 50H30M8.5 38H27.5M11 29H25", 3, "brick"),
      line("M14 72V96M22 72V96", 2.5, "brick"),
      shape("M36 100V56L42 20H60L65 56V100Z", "night"), shape("M44.5 25H57.5L56 36H46Z", "orange"),
      shape("M68 100Q71 44 75 12Q84 0 92 9Q96 50 99 100Z", "sky"),
      shape("M75 12Q79 6 84 4.5Q80 28 90 50Q98 72 95 100H88Q92 74 84 56Q74 34 75 12Z", "cream"),
      rect(0, 94, 100, 6, "green"))

words("l11_05", "武康大樓", "武康大樓", "武康大楼", "Wukang Mansion", "諾曼底公寓", "诺曼底公寓", "Normandie Apartments")
scene("l11_05", "Shanghai", "路口一棟像船頭的紅磚老公寓",
      bg("leaf"),
      oval(6, 74, 16, 18, "green"), oval(98, 74, 12, 16, "green"),
      rect(0, 84, 100, 16, "roof"),
      shape("M14 38L30 16Q38 10 46 16L96 42V86L46 93Q38 95 30 93L14 88Z", "brick"),
      shape("M30 16Q38 10 46 16V93Q38 95 30 93Z", "orange"),
      shape("M12 38L29 13Q38 6 47 13L98 40V47L47 25Q38 20 29 25L12 46Z", "cream"),
      shape("M14 70L30 74Q38 76 46 74L96 69V86L46 93Q38 95 30 93L14 88Z", "cream"),
      line("M31 36Q38 33 45 36M31 48Q38 46 45 48M31 60Q38 59 45 60", 4, "cream"),
      *[line(f"M{x} {n(a)}V{n(a + h)}M{x} {n(b)}V{n(b + h)}M{x} {n(c)}V{n(c + h)}", 3.5, "cream") for x, a, b, c, h in (
          (54, 36, 47, 58, 5), (63, 40, 50, 59.5, 4.5), (72, 44, 52.5, 61, 4), (81, 48, 55, 62, 3), (89, 51, 57, 63, 2))],
      arch(34, 78, 8, 15, "brown"), arch(51, 78, 8, 14, "brown"), arch(63, 77, 7.5, 13, "brown"), arch(75, 76, 7, 12, "brown"), arch(86, 75, 6, 12, "brown"),
      arch(18, 76, 6, 13, "brown"))

words("l11_06", "石庫門（新天地、田子坊）", "石庫門", "石库门", "Shikumen", "上海新天地", "新天地石庫門", "Xintiandi", "田子坊", "Tianzifang")
scene("l11_06", "Shanghai", "弄堂裡石頭門框、兩扇黑木門的老屋",
      bg("brick"),
      *[line(f"M{a} {y}H{a + 9}M{b} {y}H{b + 9}", 2.5, "orange") for y, a, b in (
          (20, 2, 88), (32, 8, 82), (44, 2, 88), (56, 8, 82), (68, 2, 88), (80, 8, 82))],
      rect(0, 0, 100, 7, "roof"), *[oval(x, 8, 5, 5, "roof") for x in range(5, 100, 15)],
      rect(24, 34, 52, 58, "cream"), shape("M20 36Q22 14 50 14Q78 14 80 36Z", "cream"),
      shape("M29 33Q32 21 50 21Q68 21 71 33Z", "orange"), oval(50, 28, 5, 4.5, "brick"),
      rect(33, 42, 34, 50, "brown"), rect(35, 44, 14.2, 48, "roof"), rect(50.8, 44, 14.2, 48, "roof"),
      ring(44.5, 66, 3.2, 3.8, 2.2, "yellow"), ring(55.5, 66, 3.2, 3.8, 2.2, "yellow"),
      rect(0, 91, 100, 9, "roof"), rect(26, 89, 48, 5, "cream"),
      rect(82, 82, 12, 11, "orange"), oval(88, 74, 9, 10, "green"))

words("l11_07", "上海迪士尼樂園", "上海迪士尼", "Shanghai Disneyland", "Shanghai Disney Resort", "上海迪士尼度假區", "上海迪士尼度假区")
_t = lambda x, w, top, y, h: [rect(x - w / 2, y, w, h, "cream"), shape(f"M{n(x)} {top}L{n(x + w / 2 + 2)} {y}H{n(x - w / 2 - 2)}Z", "night")]  # noqa: E731
scene("l11_07", "Shanghai", "塔很多、很寬的童話城堡",
      bg("yellow"),
      *_t(37, 9, 16, 36, 40), *_t(63, 9, 16, 36, 40), *_t(50, 12, 3, 28, 50),
      *_t(24, 9, 28, 46, 34), *_t(76, 9, 28, 46, 34), *_t(10, 11, 38, 56, 30), *_t(90, 11, 38, 56, 30),
      rect(5, 66, 90, 22, "brick"), *[rect(x, 61, 6, 7, "brick") for x in (17, 27, 67, 77)],
      rect(32, 54, 36, 34, "cream"), shape("M30 55L50 40L70 55Z", "night"),
      arch(42, 64, 16, 24, "brown"), rect(47.5, 32, 5, 9, "orange"),
      rect(34.8, 41, 4.4, 7, "orange"), rect(60.8, 41, 4.4, 7, "orange"), rect(7.5, 62, 5, 8, "orange"), rect(87.5, 62, 5, 8, "orange"),
      rect(0, 87, 100, 13, "green"), shape("M44 87H56L64 100H36Z", "cream"))

words("l11_08", "朱家角古鎮", "朱家角", "Zhujiajiao", "放生橋", "放生桥", "Fangsheng Bridge")
scene("l11_08", "Shanghai", "河道上五個拱的石橋，兩岸白牆黑瓦",
      bg("sky"),
      rect(-2, 28, 24, 50, "cream"), roof(-8, 30, 34, 11, 7), rect(4, 38, 7, 9, "brown"),
      rect(80, 22, 24, 56, "cream"), roof(74, 24, 34, 11, 7), rect(88, 32, 7, 9, "brown"),
      rect(0, 72, 100, 28, "green"),
      shape("M-4 62L42 36Q50 32 58 36L104 62V74H-4Z", "cream"),
      line("M-4 60L42 34Q50 30 58 34L104 60", 4, "roof"),
      *[p for x, r in ((50, 13), (25.5, 9), (74.5, 9), (6.5, 7), (93.5, 7)) for p in (
          oval(x, 74, r, r * 1.3, "night"), shape(f"M{x - r} 74H{x + r}V100H{x - r}Z", "green"),
          shape(f"M{x - r} 76H{x + r}Q{x + r - 1} {76 + r} {x} {76 + r}Q{x - r + 1} {76 + r} {x - r} 76Z", "leaf"))],
      line("M10 92H26M72 94H90", 3, "leaf"))

# ---------- 澳門 ----------

words("l12_03", "澳門旅遊塔", "澳門旅遊塔", "澳门旅游塔", "Macau Tower", "Torre de Macau", "澳門塔", "澳门塔")
scene("l12_03", "Macau", "海邊細長的高塔，上段一個圓盤，頂端長天線",
      bg("night"),
      oval(18, 18, 7, 7, "yellow"),
      line("M58 14V3", 2, "brick"), line("M58 24V12", 4, "cream"),
      shape("M55.5 40H60.5L64 90H52Z", "cream"),
      shape("M47 34H69L61 47H55Z", "cream"), line("M51 37L56 46M65 37L60 46", 2, "roof"),
      rect(51, 19, 14, 6, "cream"), rect(44, 26, 28, 9, "roof"), line("M47 30.5H69", 3.5, "yellow"), rect(46, 23, 24, 3.5, "cream"),
      line("M-4 82Q14 54 34 82", 2.5, "orange"), line("M6 82V69M15 82V64M24 82V70", 2, "orange"), line("M-4 82H40", 4, "orange"),
      shape("M36 84H104V100H36Z", "green"), rect(0, 86, 40, 14, "sky"), line("M6 92H20M22 96H32", 2.5, "cream"),
      rect(47, 82, 22, 6, "roof"), rect(78, 74, 10, 12, "brown"), rect(88, 66, 12, 20, "roof"), rect(91, 72, 5, 4, "yellow"))

words("l12_04", "新葡京酒店", "新葡京", "Grand Lisboa")
scene("l12_04", "Macau", "金色蓮花一樣張開的高樓，底下一顆大圓球",
      bg("sky"),
      rect(0, 72, 16, 22, "roof"), rect(86, 68, 14, 26, "roof"), rect(4, 78, 5, 5, "yellow"), rect(90, 76, 5, 5, "yellow"),
      shape("M39 76Q42 52 30 42Q20 32 21 17Q30 19 35 27L50 40L65 27Q70 19 79 17Q80 32 70 42Q58 52 61 76Z", "orange"),
      shape("M42 76Q45 50 37 38Q29 24 35 8Q43 12 47 22L50 3L53 22Q57 12 65 8Q71 24 63 38Q55 50 58 76Z", "yellow"),
      line("M37 20H42M58 20H63M36.5 28H46M54 28H63.5M39 36H61M42 44H58M44 52H56M44.5 60H55.5", 2.4, "orange"),
      line("M25 26L31 36M75 26L69 36", 2.4, "yellow"),
      oval(50, 82, 26, 18, "yellow"),
      line("M30 71L62 97M44 65L74 89M70 71L38 97M56 65L26 89", 2, "orange"),
      shape("M14 94Q24 90 26 80Q34 88 36 94Z", "orange"), shape("M86 94Q76 90 74 80Q66 88 64 94Z", "orange"),
      rect(0, 93, 100, 7, "brown"))

words("l12_05", "媽閣廟", "媽閣廟", "妈阁庙", "A-Ma Temple", "Templo de A-Má", "媽祖閣", "妈祖阁")
scene("l12_05", "Macau", "大石頭旁的小廟，石門樓和紅牆圓洞門",
      bg("leaf"),
      oval(92, 26, 20, 20, "green"), oval(70, 20, 12, 12, "green"), oval(4, 22, 14, 16, "green"),
      shape("M-4 90V44Q4 20 24 17Q46 18 54 40V90Z", "roof"), line("M4 40Q10 28 20 25", 3, "cream"),
      shape("M70 60Q74 36 90 36Q104 40 104 58V88H70Z", "roof"),
      rect(52, 55, 48, 35, "brick"), line("M52 54H102", 6, "green"),
      oval(78, 73, 14, 14, "cream"), oval(78, 73, 10, 10, "brown"), shape("M70 79Q78 70 86 79Q83 83 78 83Q73 83 70 79Z", "roof"),
      rect(14, 46, 40, 44, "cream"), eave(34, 48, 29, 12, 16, "green", 9), line("M19 32Q34 39 49 32", 4, "orange"),
      rect(22, 54, 24, 6, "brick"), rect(26, 64, 16, 26, "brown"),
      rect(0, 88, 100, 12, "cream"), rect(18, 88, 32, 5, "roof"))

words("l12_06", "路環聖方濟各聖堂", "聖方濟各聖堂", "圣方济各圣堂", "聖方濟各教堂", "Chapel of St. Francis Xavier", "St. Francis Xavier Church",
      "Capela de São Francisco Xavier", "路環聖堂", "路環教堂")
scene("l12_06", "Macau", "黃牆白邊、藍色門窗的小教堂，前面是波浪地磚",
      bg("green"),
      oval(4, 40, 16, 24, "leaf"), oval(98, 42, 16, 24, "leaf"),
      line("M50 10V3M47 6H53", 2.5, "cream"),
      rect(4, 56, 92, 24, "yellow"), rect(4, 53, 92, 5, "cream"),
      rect(24, 38, 52, 42, "yellow"),
      shape("M24 38V34H32Q38 32 38 22V18H62V22Q62 32 68 34H76V38Z", "yellow"),
      line("M24 36H31Q39 34 39 22V18L50 11L61 18V22Q61 34 69 36H76", 4, "cream"),
      shape("M40 19L50 12L60 19Z", "yellow"),
      line("M24 40V80M76 40V80M24 50H76", 4, "cream"),
      arch(44.5, 21, 11, 16, "cream"), arch(46.5, 23, 7, 14, "night"), oval(50, 33, 3, 3, "orange"),
      arch(30, 54, 8, 11, "night"), arch(62, 54, 8, 11, "night"),
      arch(41, 55, 18, 25, "cream"), rect(43.5, 62, 13, 18, "night"),
      rect(10, 62, 8, 18, "night"), rect(82, 62, 8, 18, "night"),
      rect(0, 80, 100, 20, "cream"),
      line("M-4 86Q8 80 20 86T44 86T68 86T92 86T116 86M-4 95Q10 88 24 95T52 95T80 95T108 95", 4, "roof"))

words("l12_07", "澳門威尼斯人", "澳門威尼斯人", "澳门威尼斯人", "威尼斯人度假村", "Venetian Macao", "Venetian Macau")
scene("l12_07", "Macau", "畫著藍天白雲的室內天花板，下面是運河、拱橋和小船",
      bg("sky"),
      *[oval(x, y, a, b, "cream") for x, y, a, b in ((38, 15, 13, 5), (47, 11, 8, 6), (62, 27, 12, 4), (56, 24, 7, 5))],
      shape("M0 14L28 30V72H0Z", "orange"), shape("M100 14L72 30V72H100Z", "yellow"),
      line("M0 12L29 29M100 12L71 29", 5, "cream"), line("M0 44L28 50M100 44L72 50", 3, "cream"),
      *[arch(*a, "brown") for a in ((3, 25, 8, 15), (16, 31, 7, 13), (3, 54, 8, 20), (16, 56, 7, 16))],
      *[arch(*a, "brown") for a in ((89, 25, 8, 15), (77, 31, 7, 13), (89, 54, 8, 20), (77, 56, 7, 16))],
      rect(0, 68, 100, 32, "night"),
      shape("M20 70Q50 38 80 70H70Q50 52 30 70Z", "cream"), line("M22 63Q50 36 78 63", 3, "brick"),
      rect(0, 70, 22, 8, "cream"), rect(78, 70, 22, 8, "cream"),
      shape("M20 74Q26 86 40 87H64Q78 86 82 70Q88 74 84 84Q78 95 64 95H38Q22 94 20 74Z", "brown"),
      line("M83 74V68H87", 3, "yellow"), rect(42, 79, 18, 9, "brick"),
      line("M4 86H14M90 92H98M6 95H20", 2.5, "sky"))

# ---------- 濟州 ----------

words("l13_03", "漢拏山白鹿潭", "漢拏山", "漢拿山", "汉拿山", "汉拏山", "白鹿潭", "한라산", "백록담", "Hallasan", "Baengnokdam")
scene("l13_03", "Jeju", "山頂的大火山口，底下一小池水",
      bg("sky"),
      oval(16, 20, 22, 6, "cream"), oval(88, 26, 22, 6, "cream"),
      shape("M-4 100V38L6 34L16 26L28 28L38 18L50 22L58 28L70 26L82 34L92 34L104 44V100Z", "roof"),
      line("M10 38V48M22 34V46M34 28V42M46 28V40M60 34V44M74 34V46M88 42V52", 3, "brown"),
      shape("M-4 54Q14 46 30 48Q48 40 66 48Q84 46 104 58V100H-4Z", "leaf"),
      line("M8 60L16 72M30 54L34 61M52 52L50 58M72 54L64 62M92 60L80 72", 3, "yellow"),
      shape("M14 76Q12 66 26 67Q34 60 46 65Q58 62 62 69Q74 72 66 79Q54 82 44 80Q22 86 14 76Z", "night"), line("M24 73H38M44 71H54", 2.5, "sky"),
      shape("M-4 72Q10 76 26 88Q50 94 70 88Q88 78 104 72V104H-4Z", "green"),
      *[oval(x, y, r, r * 0.8, c) for x, y, r, c in ((6, 86, 5, "brick"), (17, 93, 4, "brick"), (94, 84, 5, "brick"), (83, 92, 4, "brick"), (50, 98, 10, "roof"), (63, 98, 7, "roof"))])

words("l13_04", "正房瀑布", "正房瀑布", "정방폭포", "Jeongbang")
scene("l13_04", "Jeju", "從黑色岩壁直接落到海裡的瀑布",
      bg("yellow"),
      oval(84, 28, 8, 8, "orange"),
      rect(0, 56, 100, 44, "night"), line("M78 64H92M84 72H98", 2.5, "sky"),
      shape("M-2 20H58L66 30L70 48L78 60L74 78H-2Z", "roof"),
      line("M8 32V60M20 34V52M58 34V62M66 48V68", 4, "brown"),
      oval(6, 16, 14, 12, "green"), oval(24, 12, 14, 11, "green"), oval(46, 15, 15, 11, "green"), oval(61, 23, 8, 7, "green"),
      shape("M28 20H48L51 80H25Z", "cream"),
      line("M34 28V56M41 34V70M36 64V76M45 26V44", 2.5, "sky"),
      oval(24, 82, 11, 6, "cream"), oval(38, 84, 14, 7, "cream"), oval(53, 82, 11, 6, "cream"),
      oval(4, 90, 14, 9, "brown"), oval(20, 97, 11, 7, "roof"), oval(76, 80, 9, 5, "roof"),
      line("M40 95H58M68 91H90", 3, "sky"))

words("l13_05", "柱狀節理帶", "柱狀節理", "柱状节理", "주상절리", "Jusangjeolli")


def hexcol(x, y, r=9):
    """一根六角石柱：頂面、左邊亮面、右邊暗面"""
    a, b = r * 0.55, r * 0.45
    return [shape(f"M{n(x - r)} {n(y)}L{n(x - a)} {n(y + b)}H{n(x + a)}L{n(x + r)} {n(y)}V100H{n(x - r)}Z", "roof"),
            shape(f"M{n(x + a)} {n(y + b)}L{n(x + r)} {n(y)}V100H{n(x + a)}Z", "brown"),
            line(f"M{n(x - a)} {n(y + b)}V98", 1.6, "brown"),
            shape(f"M{n(x - r)} {n(y)}L{n(x - a)} {n(y - b)}H{n(x + a)}L{n(x + r)} {n(y)}L{n(x + a)} {n(y + b)}H{n(x - a)}Z", "cream")]


scene("l13_05", "Jeju", "海邊一根根高低不同的六角黑石柱，浪打在下面",
      bg("orange"),
      rect(0, 50, 100, 50, "night"), line("M70 58H84M84 66H98", 2.5, "sky"),
      *[p for x, y in ((8, 20), (24, 25), (40, 34), (56, 46),
                       (0, 32), (16, 38), (32, 46), (48, 56), (64, 66),
                       (8, 52), (24, 60), (40, 70), (56, 78)) for p in hexcol(x, y)],
      oval(76, 86, 10, 7, "cream"), oval(64, 92, 13, 8, "cream"), oval(44, 95, 14, 8, "cream"), oval(22, 95, 14, 8, "cream"), oval(2, 92, 12, 8, "cream"),
      oval(87, 92, 9, 5, "cream"), rect(0, 95, 100, 5, "sky"))

words("l13_06", "萬丈窟", "萬丈窟", "万丈窟", "만장굴", "Manjanggul", "Manjang Cave")
scene("l13_06", "Jeju", "很寬的熔岩隧道，圓拱洞壁有橫紋，盡頭一根熔岩石柱",
      bg("brown"),
      shape("M-4 86V46Q8 6 50 6Q92 6 104 46V86Z", "roof"),
      line("M-2 52Q12 16 50 15Q88 16 102 52M-2 66Q14 27 50 26Q86 27 102 66M2 76Q20 38 50 37Q80 38 98 76", 3, "brown"),
      shape("M18 80Q18 44 50 44Q82 44 82 80Z", "orange"),
      shape("M27 80Q27 50 50 50Q73 50 73 80Z", "yellow"),
      shape("M38 48H62L56 54V68L62 74L66 81H34L38 74L44 68V54Z", "brown"), line("M46 59H54M46 66H54M42 74H58", 2, "orange"),
      shape("M-4 86Q10 76 26 80Q50 76 74 80Q90 76 104 86V104H-4Z", "brown"),
      line("M10 91Q24 87 38 91M52 89Q66 86 80 90M30 97Q46 94 62 97", 3, "roof"),
      *[oval(x, y, r, r, "yellow") for x, y, r in ((8, 80, 3.5), (20, 76, 2.8), (92, 80, 3.5), (80, 76, 2.8))])

words("l13_07", "涉地可支", "涉地可支", "涉地岬", "섭지코지", "Seopjikoji")
scene("l13_07", "Jeju", "海岬紅土丘上的白色燈塔，坡上開滿油菜花",
      bg("sky"),
      rect(0, 50, 100, 50, "night"), line("M66 58H76M90 68H98M82 78H92", 2.5, "sky"),
      shape("M80 58L83 38Q86 30 90 38L95 58Z", "roof"), oval(87, 59, 12, 3.5, "cream"),
      shape("M0 64Q18 40 32 38H46Q58 42 70 66Z", "brick"),
      rect(32, 18, 14, 24, "cream"), rect(29, 37, 20, 4, "cream"), rect(30, 15, 18, 4, "roof"), rect(34, 8, 10, 8, "yellow"), roof(32, 9, 14, 5, 5, "roof"),
      rect(36.5, 25, 5, 8, "sky"),
      shape("M-2 62Q30 50 62 63Q76 72 80 100H-2Z", "leaf"),
      shape("M-2 74Q34 64 66 78Q74 88 75 100H-2Z", "green"),
      *[oval(x, y, 4.2, 3.6, "yellow") for x, y in ((3, 77), (14, 75), (26, 74), (38, 75), (50, 77), (61, 81), (8, 85), (20, 84), (32, 83), (44, 85), (56, 88), (68, 91),
                                                     (2, 94), (14, 94), (26, 93), (38, 94), (50, 96), (62, 98))])

# ---------- 名古屋 ----------

words("l14_01", "名古屋城", "名古屋城", "Nagoya Castle", "Nagoya-jo", "金鯱")
scene("l14_01", "Nagoya", "綠銅瓦大天守的屋頂，屋脊兩端各一隻金鯱",
      bg("sky"),
      rect(12, 74, 76, 26, "cream"), rect(24, 46, 52, 16, "cream"),
      eave(50, 47, 40, 17, 23, "green", 6), line("M29 30H71", 5, "green"),
      eave(50, 76, 54, 16, 28, "green", 6),
      shape("M33 74L50 54L67 74Z", "cream"), line("M31 75L50 53L69 75", 4, "green"), oval(50, 68, 3.5, 3.5, "yellow"),
      *[rect(x, 50, 5, 7, "brown") for x in (31, 41, 54, 64)], *[rect(x, 81, 6, 9, "brown") for x in (20, 32, 62, 74)],
      eave(50, 104, 64, 12, 44, "green", 6),
      *[p for s in (-1, 1) for p in (
          shape(f"M{50 + s * 13} 28Q{50 + s * 14} 18 {50 + s * 21} 19Q{50 + s * 27} 18 {50 + s * 25} 9L{50 + s * 35} 8Q{50 + s * 37} 28 {50 + s * 26} 30H{50 + s * 14}Z", "yellow"),
          shape(f"M{50 + s * 27} 11L{50 + s * 20} 3L{50 + s * 29} 5L{50 + s * 35} 0L{50 + s * 37} 11Z", "yellow"),
          line(f"M{50 + s * 23} 24L{50 + s * 27} 27M{50 + s * 28} 19L{50 + s * 32} 21", 2, "orange"), oval(50 + s * 17.5, 23.5, 1.6, 1.6, "brown"))])

words("l14_02", "名古屋電視塔", "名古屋電視塔", "名古屋电视塔", "名古屋テレビ塔", "MIRAI TOWER", "Nagoya TV Tower", "未來塔")
scene("l14_02", "Nagoya", "銀灰色鐵架塔，中段一個方形展望台，沒有紅白色",
      bg("yellow"),
      line("M50 14V3", 2.5, "roof"), line("M50 24V12", 5, "roof"),
      line("M45 42V24H55V42M45 24L55 33L45 42M55 24L45 33L55 42", 2.6, "roof"),
      line("M43 56L30 92M57 56L70 92", 5, "roof"),
      line("M42 58L62 70M58 58L38 70M50 56V72", 2.6, "roof"),
      rect(33, 41, 34, 15, "roof"), rect(31, 40, 38, 4, "cream"), rect(36, 46, 28, 5, "sky"), rect(33, 54, 34, 3, "cream"),
      rect(24, 71, 52, 11, "roof"), rect(22, 69, 56, 3.5, "cream"), rect(28, 75, 44, 4, "sky"),
      oval(8, 84, 14, 15, "green"), oval(92, 84, 14, 15, "green"), rect(0, 91, 100, 9, "leaf"))

words("l14_03", "綠洲 21", "綠洲 21", "綠洲21", "绿洲21", "オアシス21", "Oasis 21", "Oasis21", "水的宇宙船", "水の宇宙船")
scene("l14_03", "Nagoya", "架在半空的橢圓玻璃大屋頂，像一艘飛碟",
      bg("night"),
      line("M80 30V5M73 34L80 12L87 34M76 24H84", 2.2, "yellow"), rect(76, 17, 8, 4, "yellow"),
      line("M24 56L33 88M41 60L40 88M59 60L60 88M76 56L67 88", 4.5, "cream"),
      oval(50, 48, 50, 18, "roof"), oval(50, 44, 50, 17, "cream"), oval(50, 43, 44, 13, "sky"),
      line("M18 41H34M42 36H64M26 48H48M60 47H80", 2.5, "cream"),
      line("M10 56Q50 74 90 56", 3, "yellow"),
      shape("M-2 100V84Q50 68 102 84V100Z", "green"), oval(50, 92, 30, 6, "orange"),
      oval(10, 82, 8, 8, "leaf"), oval(90, 82, 8, 8, "leaf"))

words("l14_04", "熱田神宮", "熱田神宮", "热田神宫", "Atsuta Shrine", "Atsuta Jingu", "熱田神宫")
scene("l14_04", "Nagoya", "大樹林入口的原木色鳥居",
      bg("green"),
      oval(50, 50, 32, 46, "leaf"),
      rect(-3, 0, 9, 90, "brown"), rect(94, 0, 9, 90, "brown"), oval(4, 4, 20, 15, "green"), oval(96, 4, 20, 15, "green"),
      shape("M38 70H62L88 100H12Z", "cream"),
      shape("M25 32H34L33 90H23Z", "orange"), shape("M66 32H75L77 90H67Z", "orange"),
      rect(20, 42, 60, 7, "orange"), rect(12, 23, 76, 9, "orange"), rect(12, 23, 76, 3, "brown"),
      line("M29.5 54L28.5 84M70.5 54L71.5 84M30 45.5H70", 2, "brown"))

words("l14_05", "大須觀音", "大須觀音", "大须观音", "大須観音", "Osu Kannon", "Ōsu Kannon")
scene("l14_05", "Nagoya", "高台上的紅色佛堂，寬階梯，屋簷下一顆大紅燈籠",
      bg("yellow"),
      rect(24, 24, 52, 14, "brick"), eave(50, 27, 38, 15, 18, "roof", 5), line("M31 12H69", 4, "roof"),
      rect(12, 46, 76, 30, "brick"), rect(18, 50, 64, 26, "cream"), *[rect(x, 48, 5, 28, "brick") for x in (12, 29, 66, 83)],
      eave(50, 48, 52, 15, 30, "roof", 6),
      rect(34, 48, 32, 28, "brown"),
      oval(50, 60, 11, 12, "brick"), rect(44, 46, 12, 4, "yellow"), rect(44, 70, 12, 4, "yellow"), line("M41 57H59M41 63H59", 2, "orange"),
      rect(4, 74, 92, 26, "brick"), line("M4 75H96", 4, "orange"),
      shape("M28 76H72L82 100H18Z", "cream"), line("M27 82H73M24 88H76M21 94H79", 2.5, "roof"))

words("l14_06", "犬山城", "犬山城", "Inuyama Castle", "Inuyama-jo", "白帝城（犬山）")
scene("l14_06", "Nagoya", "河邊小山上的小天守，白牆加深色木板，頂層有外廊",
      bg("orange"),
      oval(82, 20, 8, 8, "yellow"),
      shape("M-2 88V72Q14 60 26 58H66Q86 62 102 78V88Z", "green"),
      rect(24, 48, 44, 14, "roof"), line("M28 53H64M28 58H60", 2, "cream"),
      rect(26, 38, 40, 12, "brown"), rect(26, 34, 40, 7, "cream"),
      eave(46, 36, 28, 9, 15, "roof", 4), shape("M36 35L46 24L56 35Z", "cream"), line("M34 36L46 23L58 36", 3, "roof"),
      rect(36, 14, 20, 12, "cream"), rect(42, 16, 8, 8, "brown"), line("M32 25H60", 3, "brick"), line("M34 21H58", 2, "brick"),
      eave(46, 15, 18, 9, 7, "roof", 4),
      oval(14, 74, 13, 10, "leaf"), oval(80, 76, 14, 9, "leaf"),
      rect(0, 84, 100, 16, "night"), line("M8 90H26M44 94H64M76 89H92", 3, "sky"))

words("l14_07", "伊勢神宮宇治橋（三重）", "伊勢神宮", "伊势神宫", "伊勢內宮", "皇大神宮", "Ise Grand Shrine", "Ise Shrine", "Ise Jingu", "五十鈴川")
scene("l14_07", "Nagoya", "通往鳥居的原木長橋",
      bg("sky"),
      shape("M-2 60V34Q20 16 46 34Q74 14 102 32V60Z", "green"),
      rect(0, 58, 100, 42, "night"), line("M2 70H12M88 70H98M0 80H6M94 82H100", 2.5, "sky"),
      shape("M40 56H60L92 100H8Z", "cream"),
      line("M37 62H63M33 68H67M28 75H72M22 83H78M15 92H85", 2.5, "orange"),
      line("M37 57L2 92M63 57L98 92", 4, "brown"), line("M38 51L2 76M62 51L98 76", 4, "brown"),
      *[p for x, y, h in ((30, 55, 12), (17, 63, 18), (2, 72, 28)) for s in (0, 1) for p in (
          rect((x if not s else 100 - x) - 2.5, y, 5, h, "brown"), oval(x if not s else 100 - x, y - 1, 3.4, 3.6, "yellow"))],
      rect(36, 26, 5, 32, "brown"), rect(59, 26, 5, 32, "brown"), rect(28, 20, 44, 5, "brown"), rect(32, 30, 36, 4, "brown"))

# ---------- 新加坡 ----------

words("l15_04", "星耀樟宜雨漩渦", "星耀樟宜", "雨漩渦", "雨漩涡", "Jewel Changi", "Rain Vortex")
scene("l15_04", "Singapore", "玻璃圓頂中央落下的大瀑布，周圍一圈圈都是樹",
      bg("sky"),
      line("M-2 8Q24 12 38 28M18 -2Q34 10 43 28M102 8Q76 12 62 28M82 -2Q66 10 57 28M50 -2V28", 2.5, "cream"),
      line("M-2 24Q18 10 34 -2M102 24Q82 10 66 -2M8 34Q38 20 62 -2M92 34Q62 20 38 -2", 2.5, "cream"),
      shape("M-2 42Q22 34 36 46V100H-2Z", "green"), shape("M102 42Q78 34 64 46V100H102Z", "green"), rect(30, 88, 40, 12, "green"),
      line("M-2 58Q18 52 36 62M102 58Q82 52 64 62M-2 76Q18 70 34 80M102 76Q82 70 66 80", 4, "cream"),
      *[oval(x, y, 7, 6, "leaf") for x, y in ((6, 50), (20, 48), (94, 50), (80, 48), (10, 68), (26, 70), (90, 68), (74, 70), (4, 88), (96, 88))],
      shape("M30 28Q50 36 70 28Q60 42 59 88H41Q40 42 30 28Z", "cream"), oval(50, 28, 20, 5, "night"),
      line("M46 42V80M50 48V84M54 42V78", 2.2, "sky"),
      oval(50, 89, 28, 8, "night"), oval(50, 88, 16, 4.5, "cream"))

words("l15_05", "佛牙寺（牛車水）", "佛牙寺", "Buddha Tooth Relic", "新加坡佛牙寺龍華院", "佛牙寺龍華院", "佛牙寺龙华院")
scene("l15_05", "Singapore", "紅白相間、飛簷一層層往上疊的大寺",
      bg("leaf"),
      oval(4, 84, 14, 14, "green"), oval(96, 84, 14, 14, "green"),
      line("M50 8V3", 3, "yellow"),
      rect(40, 14, 20, 12, "brick"), eave(50, 17, 18, 9, 6, "brown", 5),
      rect(16, 26, 14, 10, "brick"), eave(23, 28, 13, 8, 4, "brown", 5), rect(70, 26, 14, 10, "brick"), eave(77, 28, 13, 8, 4, "brown", 5),
      rect(14, 36, 72, 14, "cream"), eave(50, 39, 44, 10, 28, "brown", 6),
      rect(12, 54, 76, 14, "cream"), eave(50, 57, 48, 9, 36, "brown", 6),
      rect(8, 72, 84, 20, "cream"), eave(50, 75, 52, 9, 40, "brown", 6),
      *[rect(x, 40, 4, 9, "brick") for x in (18, 29, 40, 56, 67, 78)],
      *[rect(x, 58, 4, 9, "brick") for x in (16, 27.5, 39, 57, 68.5, 80)],
      *[rect(x, 76, 5, 16, "brick") for x in (12, 25, 70, 83)],
      rect(35, 74, 30, 18, "brick"), rect(43, 77, 14, 15, "yellow"), line("M50 78V91", 2.5, "brown"),
      rect(0, 91, 100, 9, "roof"))

words("l15_06", "濱海藝術中心", "濱海藝術中心", "滨海艺术中心", "Esplanade – Theatres on the Bay", "Theatres on the Bay", "榴槤藝術中心", "榴槤壳", "榴槤殼")


def durian(cx, base, rx, ry, ink="yellow", spike="orange"):
    """滿是三角尖刺的半圓屋頂"""
    out = []
    for i in range(1, 14):
        t = math.pi * i / 14
        x, y, dx, dy = cx - rx * math.cos(t), base - ry * math.sin(t), -math.cos(t), -math.sin(t)
        out.append(shape(f"M{n(x - dy * 3.5)} {n(y + dx * 3.5)}L{n(x + dx * 5)} {n(y + dy * 5)}L{n(x + dy * 3.5)} {n(y - dx * 3.5)}Z", ink))
    out.append(shape(f"M{n(cx - rx)} {base}Q{n(cx - rx)} {n(base - ry)} {cx} {n(base - ry)}Q{n(cx + rx)} {n(base - ry)} {n(cx + rx)} {base}Z", ink))
    for row, (f, k) in enumerate(((0.12, 5), (0.4, 4), (0.68, 3))):
        half = rx * math.sqrt(1 - f * f) * 0.86
        for j in range(k):
            x = cx - half + 2 * half * (j + 0.5) / k
            y = base - ry * f
            out.append(shape(f"M{n(x - 4)} {n(y)}L{n(x)} {n(y - 8)}L{n(x + 4)} {n(y)}Z", spike))
    return out


scene("l15_06", "Singapore", "海灣邊兩個滿是尖刺的圓屋頂，像剖開的榴槤",
      bg("night"),
      *[rect(x, y, w, 70 - y, "roof") for x, y, w in ((4, 22, 10), (16, 12, 10), (72, 12, 11), (86, 20, 12))],
      *[rect(x, y, 3, 3, "sky") for x, y in ((7, 28), (20, 18), (20, 26), (76, 18), (76, 26), (91, 26))],
      *durian(75, 70, 21, 27), *durian(29, 72, 25, 35),
      rect(0, 70, 100, 9, "cream"), line("M6 75H52M60 75H94", 3, "brown"),
      rect(0, 79, 100, 21, "sky"), line("M10 86H46M60 86H90M20 93H40M64 93H80", 3, "orange"))

words("l15_07", "蘇丹回教堂", "蘇丹回教堂", "蘇丹清真寺", "苏丹回教堂", "苏丹清真寺", "Masjid Sultan", "Sultan Mosque", "甘榜格南", "Kampong Glam")


def palm(x, top, base, r=1):
    return [line(f"M{x} {base}V{top}", 3, "brown"),
            line(f"M{x} {top}Q{n(x - 7 * r)} {n(top - 7)} {n(x - 11 * r)} {top + 3}M{x} {top}Q{n(x + 7 * r)} {n(top - 7)} {n(x + 11 * r)} {top + 3}"
                 f"M{x} {top}Q{n(x - 4 * r)} {n(top - 11)} {n(x - 9 * r)} {top - 7}M{x} {top}Q{n(x + 4 * r)} {n(top - 11)} {n(x + 9 * r)} {top - 7}", 3.5, "green")]


scene("l15_07", "Singapore", "街底的金色大圓頂清真寺，兩旁是棕櫚樹",
      bg("sky"),
      line("M50 10V3", 2.5, "yellow"),
      shape("M50 7Q54 14 64 20Q74 28 68 42H32Q26 28 36 20Q46 14 50 7Z", "yellow"), line("M42 24Q38 30 40 37", 3, "cream"),
      rect(32, 41, 36, 6, "brown"),
      *[p for x in (24, 76) for p in (rect(x - 3, 40, 6, 40, "cream"), oval(x, 39, 4.5, 5, "yellow"), line(f"M{x} 34V30", 2, "yellow"))],
      rect(18, 54, 64, 28, "cream"), rect(32, 47, 36, 35, "cream"),
      *[shape(f"M{x} 66V59L{x + 3} 55L{x + 6} 59V66Z", "orange") for x in (34.5, 47, 59.5)],
      shape("M42 84V75L50 67L58 75V84Z", "brown"), rect(22, 60, 5, 9, "orange"), rect(73, 60, 5, 9, "orange"),
      shape("M0 62L18 70V90H0Z", "brick"), shape("M100 62L82 70V90H100Z", "green"),
      shape("M0 60L20 69V73L0 66Z", "orange"), shape("M100 60L80 69V73L100 66Z", "orange"),
      rect(0, 82, 100, 18, "cream"), shape("M42 82H58L78 100H22Z", "roof"),
      *palm(10, 38, 92), *palm(90, 38, 92))

# ---------- 清邁 ----------

words("l16_01", "素帖山雙龍寺", "雙龍寺", "双龙寺", "素帖寺", "素帖山", "Doi Suthep", "ดอยสุเทพ", "วัดพระธาตุดอยสุเทพ")


def parasol(x, y, base, s=1):
    return [line(f"M{x} {base}V{y - 6}", 2.5, "orange"), shape(f"M{n(x - 10 * s)} {y + 5}Q{n(x - 9 * s)} {y - 5} {x} {y - 6}Q{n(x + 9 * s)} {y - 5} {n(x + 10 * s)} {y + 5}Z", "yellow"),
            line(f"M{n(x - 9 * s)} {y + 5}H{n(x + 9 * s)}", 2.5, "orange")]


scene("l16_01", "ChiangMai", "山上的金色大佛塔，四角各一把金色傘",
      bg("night"),
      shape("M-2 86V62Q24 44 50 54Q78 42 102 60V86Z", "green"),
      *parasol(27, 40, 78, 0.8), *parasol(73, 40, 78, 0.8),
      line("M50 24V3", 3, "yellow"),
      shape("M47 14H53Q55 30 62 40H38Q45 30 47 14Z", "yellow"),
      shape("M38 40H62Q63 50 70 56H30Q37 50 38 40Z", "yellow"), rect(28, 56, 44, 7, "yellow"), rect(24, 63, 52, 7, "yellow"), rect(20, 70, 60, 14, "yellow"),
      line("M45 26H55M41 34H59M38 41H62M34 49H66M28 57H72M24 64H76M20 71H80", 2.5, "orange"),
      *parasol(11, 48, 86), *parasol(89, 48, 86),
      rect(0, 84, 100, 16, "cream"), line("M4 84H96", 4, "brick"),
      *[line(f"M{x} 76V84", 2.5, "brick") for x in (3, 19, 30, 70, 81, 97)])

words("l16_03", "柴迪隆寺", "柴迪隆寺", "契迪龍寺", "柴迪龙寺", "契迪龙寺", "Wat Chedi Luang", "Chedi Luang", "วัดเจดีย์หลวง")
scene("l16_03", "ChiangMai", "頂部缺了一塊的大磚塔，有階梯和大象石雕",
      bg("sky"),
      shape("M32 34L35 18L42 21L46 9L53 13L57 7L61 22L68 26V34Z", "brick"),
      rect(26, 32, 48, 28, "brick"), rect(22, 30, 56, 5, "orange"), rect(20, 56, 60, 5, "orange"),
      line("M38 26H48M54 27H62M29 46H33M67 44H71M30 52H34M66 52H70", 2.5, "orange"),
      arch(40, 36, 20, 21, "cream"), arch(43.5, 40, 13, 17, "brown"),
      shape("M18 61H82L90 82H10Z", "orange"), shape("M10 80H90L96 93H4Z", "brick"),
      *[p for s in (-1, 1) for x in (50 + s * 21, 50 + s * 35) for p in (
          oval(x, 72, 5.5, 5.5, "roof"), rect(x - 5, 72, 4, 9, "roof"), rect(x + 1, 72, 4, 9, "roof"),
          line(f"M{x + s * 4} 70Q{x + s * 8} 72 {x + s * 7} 79", 3, "roof"))],
      shape("M42 58H58L64 93H36Z", "cream"), line("M41 66H59M40 73H60M38 80H62M37 87H63", 2.5, "roof"),
      rect(0, 91, 100, 9, "leaf"))

words("l16_04", "塔佩門", "塔佩門", "塔佩门", "塔佩城門", "Tha Phae Gate", "Thapae Gate", "ประตูท่าแพ")


def pigeon(x, y, s=1):
    """圓身、小頭的鴿子，s 是 1 或 -1（朝右、朝左）"""
    return [shape(f"M{x - s * 6} {y - 3}L{x - s * 15} {y + 1}L{x - s * 13} {y + 5}L{x - s * 2} {y + 5}Z", "roof"), oval(x, y, 8, 6, "roof"),
            shape(f"M{x + s * 1} {y - 4}L{x + s * 4} {y - 10}H{x + s * 9}L{x + s * 8} {y + 1}Z", "green"), oval(x + s * 7, y - 9, 3.8, 3.8, "roof"),
            line(f"M{x + s * 11} {y - 8.5}H{x + s * 12.5}", 2, "brown"), line(f"M{x - s * 8} {y + 1}Q{x - s * 2} {y + 3} {x + s * 2} {y - 2}", 2.5, "cream"),
            line(f"M{x - 2} {y + 6}V{y + 9}M{x + 2} {y + 6}V{y + 9}", 1.8, "brick")]


scene("l16_04", "ChiangMai", "中間開一道門的紅磚矮城牆，廣場上有鴿子",
      bg("sky"),
      oval(50, 32, 18, 22, "green"), rect(38, 32, 24, 38, "green"), shape("M44 70L48 54H52L56 70Z", "cream"),
      rect(-2, 38, 36, 32, "brick"), rect(66, 38, 36, 32, "brick"),
      *[arch(x, 30, 8, 12, "brick") for x in (-3, 7, 17, 73, 83, 93)],
      rect(27, 24, 11, 46, "brick"), arch(27, 18, 11, 12, "brick"), rect(62, 24, 11, 46, "brick"), arch(62, 18, 11, 12, "brick"),
      line("M4 48H12M18 48H24M0 56H8M14 56H22M4 63H12M76 48H82M88 48H96M78 56H86M92 56H100M88 63H96", 2.5, "orange"),
      shape("M38 32L45 37V68L38 70Z", "brown"), shape("M62 32L55 37V68L62 70Z", "brown"),
      rect(0, 69, 100, 31, "yellow"), line("M41 71L24 100M59 71L76 100", 2.5, "orange"),
      *pigeon(20, 84, 1), *pigeon(80, 82, -1), *pigeon(49, 89, 1))

words("l16_05", "茵他儂雙塔", "茵他儂", "因他暖", "茵他侬", "Doi Inthanon", "ดอยอินทนนท์", "Naphamethinidon", "Naphaphonphumisiri", "นภเมทนีดล", "นภพลภูมิสิริ")


def pagoda2(x, base, s, ink, band):
    """一圈圈往上收的胖佛塔"""
    p = lambda v: n(x + v * s)  # noqa: E731
    q = lambda v: n(base - v * s)  # noqa: E731
    return [line(f"M{p(0)} {q(62)}V{q(76)}", 2.5 * s + 0.5, "yellow"),
            shape(f"M{p(-5)} {q(48)}Q{p(-3)} {q(60)} {p(0)} {q(66)}Q{p(3)} {q(60)} {p(5)} {q(48)}Z", "yellow"),
            shape(f"M{p(-9)} {q(28)}Q{p(-9)} {q(46)} {p(-4)} {q(50)}H{p(4)}Q{p(9)} {q(46)} {p(9)} {q(28)}Z", ink),
            shape(f"M{p(-10)} {q(30)}H{p(10)}L{p(14)} {q(20)}H{p(-14)}Z", ink), shape(f"M{p(-13)} {q(20)}H{p(13)}L{p(18)} {q(10)}H{p(-18)}Z", ink),
            shape(f"M{p(-17)} {q(10)}H{p(17)}L{p(22)} {q(0)}H{p(-22)}Z", ink),
            line(f"M{p(-9)} {q(38)}H{p(9)}M{p(-12)} {q(28)}H{p(12)}M{p(-16)} {q(18)}H{p(16)}M{p(-20)} {q(7)}H{p(20)}", 2.6 * s, band)]


scene("l16_05", "ChiangMai", "山頂花園裡一褐一紫兩座佛塔，周圍是雲",
      bg("orange"),
      oval(50, 60, 60, 9, "cream"), oval(10, 52, 18, 7, "cream"), oval(54, 50, 14, 6, "cream"),
      shape("M-2 100V80Q30 66 52 76Q76 66 102 78V100Z", "green"),
      *pagoda2(29, 82, 1, "brown", "yellow"), *pagoda2(74, 80, 0.86, "night", "sky"),
      *[oval(x, y, 4, 4, c) for x, y, c in ((8, 92, "brick"), (20, 94, "yellow"), (32, 91, "brick"), (44, 94, "cream"), (56, 91, "brick"), (68, 94, "yellow"),
                                            (80, 91, "brick"), (92, 94, "cream"))])

words("l16_06", "松德寺", "松德寺", "Wat Suan Dok", "วัดสวนดอก", "花園寺（清邁）")


def chedi(x, base, h, ink="cream", band="sky", w=0.42):
    """鐘形塔身加長尖頂，h 是全高"""
    a = h * w
    return [line(f"M{x} {n(base - h * 0.6)}V{n(base - h + 1)}", max(2, h * 0.04), ink),
            shape(f"M{n(x - a * .2)} {n(base - h * .55)}L{x} {n(base - h * .88)}L{n(x + a * .2)} {n(base - h * .55)}Z", ink),
            shape(f"M{n(x - a * .62)} {n(base - h * .28)}Q{n(x - a * .5)} {n(base - h * .6)} {x} {n(base - h * .62)}Q{n(x + a * .5)} {n(base - h * .6)} {n(x + a * .62)} {n(base - h * .28)}Z", ink),
            rect(round(x - a * .8, 1), round(base - h * .28, 1), round(a * 1.6, 1), round(h * .15, 1), ink), rect(round(x - a, 1), round(base - h * .15, 1), round(a * 2, 1), round(h * .15, 1), ink),
            line(f"M{n(x - a * .6)} {n(base - h * .29)}H{n(x + a * .6)}M{n(x - a * .8)} {n(base - h * .14)}H{n(x + a * .8)}", max(1.8, h * 0.035), band)]


scene("l16_06", "ChiangMai", "一整片大小不一的白色佛塔，後面一座金色大塔",
      bg("sky"),
      shape("M-2 80V42Q18 26 40 38Q70 20 102 40V80Z", "green"),
      *chedi(50, 78, 76, "yellow", "orange", 0.3),
      rect(0, 74, 100, 26, "leaf"),
      *chedi(20, 78, 48, "cream", "roof", 0.27), *chedi(80, 78, 52, "cream", "roof", 0.27),
      *chedi(5, 90, 38, "cream", "roof", 0.27), *chedi(36, 92, 36, "cream", "roof", 0.29), *chedi(64, 92, 38, "cream", "roof", 0.29), *chedi(95, 90, 36, "cream", "roof", 0.27))

# ---------- 胡志明市 ----------

words("l17_03", "市政廳", "胡志明市政廳", "胡志明市政厅", "胡志明市人民委員會", "Ho Chi Minh City Hall", "Trụ sở UBND Thành phố Hồ Chí Minh", "UBND Thành phố Hồ Chí Minh",
      "Saigon City Hall", "人民委員會大樓")
scene("l17_03", "HCMC", "亮著燈的奶黃色法式長樓，中央鐘樓、兩側小塔樓",
      bg("night"),
      line("M50 12V5", 2.5, "cream"),
      shape("M44 20Q44 11 50 11Q56 11 56 20Z", "brick"), rect(43, 19, 14, 24, "yellow"), oval(50, 27, 4.5, 4.5, "cream"), line("M50 24.5V27H52", 1.6, "brown"),
      line("M41 19H59M41 36H59", 3, "cream"),
      rect(0, 56, 100, 28, "yellow"), roof(-6, 57, 112, 7, 6, "brick"), line("M0 57H100M0 70H100", 3, "cream"),
      *[p for x in (17, 65) for p in (rect(x, 40, 18, 44, "yellow"), roof(x - 2, 41, 22, 13, 6, "brick"), line(f"M{x - 1} 42H{x + 19}", 3, "cream"),
                                      arch(x + 5.5, 46, 7, 9, "brown"))],
      rect(37, 42, 26, 42, "yellow"), shape("M35 47L50 36L65 47Z", "cream"),
      *[arch(x, 60, 6, 8, "brown") for x in (4, 23, 40, 54, 71, 90)], *[arch(x, 73, 6, 11, "brown") for x in (4, 23, 71, 90)], arch(44, 71, 12, 13, "brown"),
      line("M39 52H61", 3, "orange"),
      rect(0, 83, 100, 17, "green"), *[oval(x, 84, 6, 5, "leaf") for x in (6, 20, 34, 66, 80, 94)], shape("M44 84H56L62 100H38Z", "cream"))

words("l17_04", "濱城市場", "濱城市場", "滨城市场", "檳城市場（胡志明）", "Chợ Bến Thành", "Ben Thanh Market", "Ben Thanh")
scene("l17_04", "HCMC", "淺黃色鐘樓正面的老市場，方塔上有大時鐘",
      bg("orange"),
      roof(-4, 62, 40, 10, 10, "brick"), roof(64, 62, 40, 10, 10, "brick"),
      rect(0, 61, 100, 27, "cream"),
      *[rect(x, 68, 9, 20, "brown") for x in (3, 15, 76, 88)], *[rect(x, 65, 13, 5, c) for x, c in ((1, "green"), (13.5, "brick"), (74, "brick"), (86.5, "green"))],
      shape("M26 88V54Q28 46 36 46H64Q72 46 74 54V88Z", "yellow"), line("M27 54Q28 47 36 47H64Q72 47 73 54", 3, "cream"),
      rect(35, 16, 30, 40, "yellow"), roof(28, 17, 44, 9, 10, "brick"), line("M30 18H70", 3, "cream"),
      line("M37 22V50M63 22V50", 3, "cream"),
      oval(50, 34, 11, 11, "cream"), ring(50, 34, 10.5, 10.5, 2.5, "brown"), line("M50 28V34H55", 2.6, "brown"),
      arch(37, 58, 26, 30, "cream"), arch(40, 61, 20, 27, "brown"),
      rect(0, 87, 100, 13, "roof"), line("M10 94H26M42 94H58M74 94H90", 2.5, "cream"))

words("l17_05", "獨立宮", "獨立宮", "独立宫", "統一宮", "统一宫", "Dinh Độc Lập", "Independence Palace", "Reunification Palace", "Dinh Thống Nhất")
scene("l17_05", "HCMC", "白色現代長樓，一排竹節一樣的直條遮陽，前面草坪和噴水池",
      bg("sky"),
      oval(6, 44, 18, 22, "green"), oval(94, 44, 18, 22, "green"), oval(28, 34, 16, 14, "green"), oval(72, 34, 16, 14, "green"),
      rect(38, 16, 24, 14, "cream"), rect(42, 20, 16, 10, "brown"), rect(34, 14, 32, 4, "cream"),
      rect(8, 28, 84, 38, "cream"), rect(4, 26, 92, 5, "cream"),
      rect(12, 34, 76, 15, "roof"), rect(12, 53, 76, 13, "brown"),
      *[p for x in range(16, 88, 8) for p in (line(f"M{x} 35V48", 3.4, "cream"), line(f"M{x - 1.6} 38.5H{x + 1.6}M{x - 1.6} 44.5H{x + 1.6}", 2.6, "cream"))],
      *[rect(x, 53, 3, 13, "cream") for x in (24, 36, 61, 73)],
      rect(38, 48, 24, 18, "cream"), rect(42, 53, 16, 13, "brown"),
      rect(0, 65, 100, 35, "leaf"), oval(50, 84, 46, 14, "green"),
      oval(50, 86, 20, 5.5, "cream"), oval(50, 85.5, 16, 3.5, "sky"),
      line("M50 84V66M50 70Q42 68 40 84M50 70Q58 68 60 84", 3, "cream"))

words("l17_06", "粉紅教堂", "粉紅教堂", "粉红教堂", "耶穌聖心堂（胡志明）", "Nhà thờ Tân Định", "Tan Dinh Church", "新定教堂")
# 色票沒有粉紅：磚紅底疊很密的奶油細橫線，縮小看會混成粉紅
_rows = [(40, 60, y / 10) for y in range(290, 890, 13)] + [(a, b, y / 10) for a, b in ((22, 38), (62, 78)) for y in range(590, 890, 13)]
_rows += [(a, b, y / 10) for a, b in ((8, 20), (80, 92)) for y in range(710, 890, 13)]
_rows += [(50 - (y / 10 - 6) * 0.42, 50 + (y / 10 - 6) * 0.42, y / 10) for y in range(108, 280, 13)]  # 尖塔
_rows += [(x - (y / 10 - 40) * 0.28, x + (y / 10 - 40) * 0.28, y / 10) for x in (23, 77) for y in range(446, 556, 13)]  # 兩支小尖塔
_rows += [r for y in range(478, 576, 13) for d in ((58 - y / 10) * 18 / 14,) for r in ((22 + d, 38, y / 10), (62, 78 - d, y / 10))]  # 斜屋頂
_pink = "".join(f"M{n(a)} {n(y)}H{n(b)}" for a, b, y in _rows)
scene("l17_06", "HCMC", "整座粉紅色的教堂，正中一座高尖塔，白色邊線",
      bg("sky"),
      line("M50 8V2M47.5 4H52.5", 2, "brown"),
      shape("M50 6L60 28H40Z", "brick"),
      rect(39, 27, 22, 63, "brick"), rect(21, 57, 18, 33, "brick"), rect(61, 57, 18, 33, "brick"), rect(7, 69, 14, 21, "brick"), rect(79, 69, 14, 21, "brick"),
      shape("M21 58L39 44V58Z", "brick"), shape("M79 58L61 44V58Z", "brick"),
      *[p for x in (23, 77) for p in (shape(f"M{x} 40L{x + 5} 56H{x - 5}Z", "brick"), line(f"M{x - 4} 57H{x + 4}", 3, "cream"))],
      line(_pink, 0.7, "cream"),
      line("M39 28V90M61 28V90M39 28H61M39 46H61M39 66H61", 3, "cream"), line("M21 58V90M79 58V90M22 58L39 45M78 58L61 45M7 69H21M79 69H93", 3, "cream"),
      arch(43, 32, 5.5, 12, "brown"), arch(51.5, 32, 5.5, 12, "brown"),
      oval(50, 56, 7.5, 7.5, "cream"), oval(50, 56, 4.5, 4.5, "night"),
      arch(43, 71, 14, 19, "cream"), arch(45.5, 74, 9, 16, "brown"), arch(27, 68, 7, 13, "cream"), arch(66, 68, 7, 13, "cream"),
      rect(0, 89, 100, 11, "green"))

words("l17_07", "金融塔", "金融塔", "Bitexco", "Saigon Skydeck", "西貢觀景台", "西贡观景台", "Tháp Tài chính")
scene("l17_07", "HCMC", "蓮花花苞形狀的玻璃高樓，側邊伸出圓形停機坪",
      bg("yellow"),
      oval(34, 31, 18, 5.5, "roof"), oval(34, 29, 18, 5, "cream"), oval(32, 29, 9, 2.4, "brick"),
      shape("M36 92Q30 50 44 20Q50 7 58 4Q70 26 70 54Q70 76 66 92Z", "night"),
      shape("M58 4Q70 26 70 54Q70 76 66 92H56Q62 50 58 4Z", "sky"),
      shape("M26 34L39 46L42 32Z", "roof"),
      line("M45 24L55 21M42 36L57 33M39 47L57 44M38 58L57 56M38 69L56 68M39 80L55 80", 2.5, "sky"),
      rect(0, 70, 16, 30, "orange"), rect(14, 80, 18, 20, "brick"), rect(74, 74, 14, 26, "brick"), rect(86, 62, 14, 38, "orange"),
      *[rect(x, y, 4, 4, "cream") for x, y in ((4, 76), (4, 84), (20, 86), (79, 80), (91, 68), (91, 77))],
      rect(28, 88, 46, 12, "cream"), rect(0, 95, 100, 5, "roof"))

words("l17_08", "地標塔 81", "地標塔 81", "地標塔81", "地标塔81", "Landmark 81", "Landmark81")
scene("l17_08", "HCMC", "河邊一束高低不同的方管靠在一起，越往上越少",
      bg("brick"),
      oval(80, 24, 9, 9, "orange"),
      line("M51 14V3", 2.5, "cream"),
      rect(47.5, 12, 7, 76, "cream"), rect(40, 24, 8, 64, "yellow"), rect(54, 20, 8, 68, "sky"),
      rect(33, 42, 8, 46, "cream"), rect(61, 36, 8, 52, "yellow"), rect(26, 58, 8, 30, "sky"), rect(68, 54, 8, 34, "cream"),
      line("M40.5 26V88M47.8 14V88M54.5 22V88M61.5 38V88M33.5 44V88M68.5 56V88", 1.8, "night"),
      line("M51 22V80M44 32V80M58 30V80M37 50V80M65 46V80M30 64V80M72 62V80", 1.6, "orange"),
      rect(0, 68, 11, 20, "brown"), rect(12, 74, 11, 14, "brown"), rect(80, 72, 9, 16, "brown"), rect(90, 64, 10, 24, "brown"),
      *[rect(x, y, 3, 3, "yellow") for x, y in ((3, 73), (3, 80), (16, 79), (83, 77), (94, 70), (94, 78))],
      rect(0, 86, 100, 14, "night"), line("M38 91H64M10 94H26M76 95H92", 2.8, "yellow"))


# ---------- 預覽 ----------

GROUPS = (("Shanghai", "上海"), ("Macau", "澳門"), ("Jeju", "濟州"), ("Nagoya", "名古屋（含犬山、伊勢）"),
          ("Singapore", "新加坡"), ("ChiangMai", "清邁"), ("HCMC", "胡志明市"))


def svg(key):
    return '<svg viewBox="0 0 100 100">' + "".join(svg_piece(*p) for p in SCENES[key]) + "</svg>"


def page(dark):
    body = ""
    for file, title in GROUPS:
        keys = [k for k in SCENES if FILES[k] == file]
        body += f"<h2>{title}　{len(keys)} 張</h2><div class='grid'>"
        for k in keys:
            art = svg(k)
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


def blind(size, cols):
    cells = "".join(f'<div style="width:{size}px;height:{size}px;border-radius:10px;overflow:hidden">{svg(k)}</div>' for k in SCENES)
    return (f'<!doctype html><meta charset="utf-8"><style>body{{margin:0;padding:12px;background:#F7F4EE}}svg{{display:block}}'
            f'.g{{display:grid;grid-template-columns:repeat({cols},{size}px);gap:12px}}</style><div class="g">{cells}</div>')


def shoot(html, png, w, h, scale=2):
    TMP.mkdir(parents=True, exist_ok=True)
    tmp = TMP / "page.html"
    tmp.write_text(html, "utf8")
    png = Path(png)
    png.unlink(missing_ok=True)
    # Chrome 有時截完圖不會自己結束：圖寫好就關掉這一支（只關自己開的）
    p = subprocess.Popen([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--user-data-dir={TMP / ('chrome-' + str(time.time_ns()))}",
                          f"--force-device-scale-factor={scale}", f"--window-size={w},{h}", f"--screenshot={png}", tmp.as_uri()],
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    for _ in range(120):
        if p.poll() is not None:
            break
        if png.exists() and png.stat().st_size and time.time() - png.stat().st_mtime > 2:
            subprocess.run(["taskkill", "/T", "/F", "/PID", str(p.pid)], capture_output=True)
            break
        time.sleep(0.5)
    else:
        subprocess.run(["taskkill", "/T", "/F", "/PID", str(p.pid)], capture_output=True)
    assert png.exists(), f"沒截到 {png.name}"


if __name__ == "__main__":
    assert set(SCENES) == set(NAMES) == set(WORDS) and all(WORDS.values())
    assert all(ink in INK for v in SCENES.values() for _, _, ink in v)
    flat = [w.lower() for v in WORDS.values() for w in v]
    assert len(flat) == len(set(flat)), sorted({w for w in flat if flat.count(w) > 1})
    if "--blind" in sys.argv:
        shoot(blind(64, 8), TMP / "blind64.png", 8 * 76 + 12, 5 * 76 + 12, 2)
        shoot(blind(240, 5), TMP / "big.png", 5 * 252 + 12, 8 * 252 + 12, 1)
    else:
        shoot(page(False), HERE / "預覽-l3-淺色.png", 1200, 1720)
        shoot(page(True), HERE / "預覽-l3-深色.png", 1200, 1720)
    print(len(SCENES), "張，共用", len(ALIAS))
