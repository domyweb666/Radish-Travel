# L1 地標的場景圖座標：東京、沖繩本島、大阪、釜山，35 張。格式、顏色、函式沿用上一層的 scenes.py（那份不改）。
# 跑法：python scenes_l1.py，重出「預覽-l1-淺色.png」「預覽-l1-深色.png」。還沒進 app。
# 代號 l<城市號>_<地標號> 對應 地標分批.json 的 id。路徑只用 M L H V Q T C Z（大寫），可以直接交給 build.py 轉 Swift。
import subprocess
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from build import CHROME, svg_piece  # noqa: E402
from scenes import INK, bg, line, oval, rect, ring, roof, shape  # noqa: E402

SCENES, LABELS, FILES, NAMES, WORDS, ALIAS = {}, {}, {}, {}, {}, {}
CITIES = {"01": "東京（含千葉）", "02": "沖繩本島", "03": "大阪", "04": "釜山"}


def scene(key, file, label, *pieces):
    SCENES[key], LABELS[key], FILES[key] = list(pieces), label, file


def words(key, name, *found):
    """name 是預覽用的中文名稱，found 是站名比對字"""
    NAMES[key], WORDS[key] = name, list(found)


def n(v):
    v = round(v, 1)
    return str(int(v)) if v == int(v) else str(v)


def n2(v):
    return round(v, 1)


def palm(x, y, foot, s=1.0, ink="green"):
    """椰子樹：樹冠中心 (x, y)，樹幹到 foot"""
    d = ""
    for dx1, dy1, dx, dy in ((-6, -8, -15, -1), (6, -8, 15, -1), (-8, -1, -11, 9), (8, -1, 11, 9), (-3, -9, -9, -11), (3, -9, 9, -11)):
        d += f"M{n(x)} {n(y)}Q{n(x + dx1 * s)} {n(y + dy1 * s)} {n(x + dx * s)} {n(y + dy * s)}"
    return [line(f"M{n(x)} {n(y)}L{n(x)} {foot}", max(2.5, 4 * s), "brown"), line(d, max(2.5, 4.5 * s), ink)]


def shisa(x, y, k, open_mouth):
    """坐著的石獅子，(x, y) 是臉的中心，k 是縮放"""
    def o(dx, dy, r, q, ink): return oval(round(x + dx * k, 1), round(y + dy * k, 1), round(r * k, 1), round(q * k, 1), ink)
    def p(d): return "".join(c if not isinstance(c, tuple) else f"{n(x + c[0] * k)} {n(y + c[1] * k)}" for c in d)
    return [
        line(p(("M", (13, 34), "Q", (24, 26), " ", (17, 14))), 5 * k, "brick"),
        shape(p(("M", (-13, 38), "Q", (-16, 14), " ", (0, 10), "Q", (16, 14), " ", (13, 38), "Z")), "orange"),
        *[o(dx, dy, 6.5, 6.5, "brick") for dx, dy in ((-14, 0), (14, 0), (-12, -10), (12, -10), (0, -15), (-10, 11), (10, 11), (0, 14))],
        o(0, 0, 14, 13, "orange"),
        o(-6, -3, 4.2, 4.2, "cream"), o(6, -3, 4.2, 4.2, "cream"), o(-5, -3, 2, 2, "brown"), o(5, -3, 2, 2, "brown"),
        line(p(("M", (-12, -10), "L", (-3, -6), "M", (12, -10), "L", (3, -6))), 3 * k, "brown"),
        o(0, 2, 4.5, 2.6, "brick"),
        shape(p(("M", (-9, 5), "H" + n(x + 9 * k) + "Q", (8, 13), " ", (0, 13), "Q", (-8, 13), " ", (-9, 5), "Z")), "brown" if open_mouth else "cream"),
        *([shape(p(("M", (a, 5), "L", (a + 4, 5), "L", (a + 2, 10), "Z")), "cream") for a in (-7, 3)] if open_mouth
          else [line(p(("M", (-9, 8.5), "L", (9, 8.5))), 1.8 * k, "brown")]),
        line(p(("M", (0, 24), "L", (0, 37))), 2.4 * k, "brick"), o(-7, 37, 6, 4, "brick"), o(7, 37, 6, 4, "brick"),
    ]


# ---------- 東京（含千葉） ----------

words("l01_02", "晴空塔", "晴空塔", "天空樹", "天空树", "スカイツリー", "Skytree", "Sky Tree")
scene("l01_02", "Landmark", "夜裡亮著淡藍光的細鋼網高塔",
      bg("night"),
      shape("M39 90L46.5 38H53.5L61 90Z", "sky"),
      line("M41 84L57 72L43.5 61L55 51L46.5 43M59 84L43 72L56.5 61L45 51L53.5 43", 1.8, "cream"),
      line("M50 26V13", 4.5, "sky"), line("M50 13V4", 2.2, "cream"),
      rect(46.5, 24, 7, 16, "sky"),
      shape("M39 35H61L56.5 46H43.5Z", "cream"), rect(41, 38, 18, 3, "orange"),
      shape("M42.5 21H57.5L54.5 29H45.5Z", "cream"), rect(44, 23.5, 12, 2.5, "orange"),
      rect(0, 72, 15, 28, "roof"), rect(15, 80, 15, 20, "brown"), rect(70, 78, 14, 22, "brown"), rect(84, 68, 16, 32, "roof"),
      *[rect(x, y, 5, 4, "yellow") for x, y in ((3, 77), (20, 84), (75, 82), (90, 73), (90, 81))],
      rect(32, 85, 36, 6, "cream"), rect(0, 90, 100, 10, "brown"), line("M12 95H28M44 95H60M78 95H90", 2.5, "sky"))

words("l01_03", "雷門（淺草寺）", "雷門", "雷门", "淺草寺", "浅草寺", "Kaminarimon", "Senso-ji", "Sensoji", "Asakusa Temple")
scene("l01_03", "Old", "掛著大紅燈籠的山門",
      bg("sky"),
      rect(8, 42, 84, 50, "brown"), rect(30, 46, 40, 46, "cream"),
      rect(14, 50, 12, 20, "green"), rect(74, 50, 12, 20, "green"),
      *[rect(x, 40, 7, 52, "brick") for x in (6, 24, 69, 87)],
      rect(4, 38, 92, 9, "brick"), line("M10 42.5H90", 2.5, "yellow"),
      shape("M-2 38Q9 32 16 12H84Q91 32 102 38V41H-2Z", "roof"), rect(13, 8, 74, 6, "brown"),
      line("M30 18L25 34M43 18L41 34M57 18L59 34M70 18L75 34", 2, "brown"),
      oval(50, 67, 18, 21, "brick"),
      line("M35 58Q50 63 65 58M33 67Q50 73 67 67M35 76Q50 82 65 76", 1.8, "orange"),
      rect(39, 44, 22, 6, "brown"),
      shape("M38 83H62L59 91H41Z", "brown"), line("M39 84H61", 2.5, "yellow"),
      rect(0, 92, 100, 8, "roof"))

words("l01_05", "明治神宮", "明治神宮", "明治神宫", "Meiji Shrine", "Meiji Jingu")
scene("l01_05", "Old", "大樹林裡的原木大鳥居",
      bg("leaf"),
      oval(50, 60, 26, 34, "cream"),
      shape("M36 100L45 66H55L64 100Z", "yellow"),
      *[oval(x, y, r, q, "green") for x, y, r, q in ((0, 60, 20, 44), (100, 60, 20, 44), (6, 20, 24, 24), (94, 20, 24, 24), (30, 2, 22, 14), (70, 2, 22, 14), (50, -4, 20, 12), (8, 94, 24, 10), (92, 94, 24, 10))],
      shape("M22 96L26 32H35L33 96Z", "brown"), shape("M78 96L74 32H65L67 96Z", "brown"),
      rect(13, 47, 74, 7, "brown"), rect(46, 34, 8, 14, "brown"),
      shape("M4 18Q50 28 96 18L93 27Q50 36 7 27Z", "brown"), shape("M10 28Q50 37 90 28L88 34Q50 43 12 34Z", "orange"),
      *[oval(x, y, 2.6, 2.6, "yellow") for x, y in ((30, 34), (50, 36.5), (70, 34))])

words("l01_06", "東京車站", "東京車站", "东京车站", "東京站", "东京站", "東京駅", "Tokyo Station", "丸之內站舍", "丸の内駅舎")
scene("l01_06", "Old", "兩個灰圓頂的長條紅磚車站",
      bg("yellow"),
      rect(-2, 50, 104, 40, "brick"), roof(-4, 52, 108, 7, 4),
      *[p for x in (4, 68) for p in (
          rect(x, 42, 28, 48, "brick"),
          shape(f"M{x - 2} 43Q{x + 1} 22 {x + 10} 18H{x + 18}Q{x + 27} 22 {x + 30} 43Z", "roof"),
          rect(x + 10, 11, 8, 8, "cream"), shape(f"M{x + 8} 12L{x + 14} 4L{x + 20} 12Z", "roof"),
          oval(x + 14, 32, 4, 4.5, "cream"), oval(x + 14, 32, 2, 2.5, "brown"))],
      shape("M37 52L50 37L63 52Z", "roof"), rect(40, 50, 20, 40, "brick"),
      rect(0, 53, 100, 3, "cream"), rect(0, 65, 100, 3, "cream"), rect(0, 77, 100, 3, "cream"),
      *[rect(x, y, 4, 6, "brown") for y in (58, 70) for x in (7, 16, 25, 34, 45, 51, 62, 71, 80, 89)],
      *[rect(x, 82, 4, 8, "brown") for x in (7, 16, 25, 34, 62, 71, 80, 89)],
      shape("M43 90V84Q43 78 50 78Q57 78 57 84V90Z", "brown"),
      rect(0, 90, 100, 10, "cream"))

words("l01_07", "皇居二重橋", "二重橋", "二重桥", "皇居", "Nijubashi", "Imperial Palace Tokyo", "Tokyo Imperial Palace")
scene("l01_07", "Old", "護城河上的兩拱石橋和小城樓",
      bg("sky"),
      oval(10, 46, 30, 24, "green"), oval(92, 48, 28, 26, "green"), rect(0, 50, 100, 20, "green"),
      shape("M24 66L31 38H69L76 66Z", "roof"), line("M36 46H44M52 45H62M33 54H40M48 53H58M64 55H69", 2.5, "cream"),
      rect(36, 27, 28, 12, "cream"), roof(31, 29, 38, 7, 7), rect(41, 13, 18, 10, "cream"), roof(35, 15, 30, 9, 8),
      rect(42, 32, 4, 4, "brown"), rect(54, 32, 4, 4, "brown"), rect(48, 17, 4, 4, "brown"),
      rect(0, 82, 100, 18, "night"),
      shape("M-2 64Q50 54 102 64V88H-2Z", "cream"),
      shape("M9 88Q9 69 27 69Q45 69 45 88Z", "night"), shape("M55 88Q55 69 73 69Q91 69 91 88Z", "night"),
      line("M-2 62Q50 52 102 62", 3, "roof"),
      *[p for x, y in ((8, 60), (92, 60)) for p in (line(f"M{x} {y}V{y - 10}", 2.5, "brown"), oval(x, y - 12, 3.5, 3.5, "yellow"))],
      line("M12 90Q27 101 42 90M58 90Q73 101 88 90", 2.5, "sky"))

words("l01_08", "東京迪士尼樂園", "東京迪士尼", "东京迪士尼", "東京ディズニー", "ディズニーランド", "Tokyo Disneyland", "Tokyo Disney Resort", "DisneySea")
scene("l01_08", "Fun", "小丘上高高低低的藍尖頂城堡",
      bg("orange"),
      oval(20, 22, 11, 11, "yellow"), rect(34, 60, 54, 32, "cream"),
      *[p for x, w, y in ((26, 11, 52), (38, 9, 36), (68, 9, 42), (83, 11, 56)) for p in (
          rect(x, y, w, 90 - y, "cream"),
          shape(f"M{x + w / 2} {y - w * 2}L{x + w + 3} {y + 1}H{x - 3}Z", "night"),
          rect(x + w / 2 - 1.5, y + 6, 3, 6, "orange"))],
      rect(50, 32, 15, 50, "cream"), shape("M57.5 4L69 33H46Z", "night"),
      line("M57.5 5V-2", 1.5, "brown"),
      rect(54.5, 40, 6, 10, "orange"), roof(47, 62, 21, 6, 5, "night"),
      *[rect(x, 56, 5, 6, "cream") for x in (36, 43, 70, 77)],
      shape("M50 92V76Q50 68 57.5 68Q65 68 65 76V92Z", "brick"),
      shape("M-2 84Q24 78 50 88H65Q84 80 102 84V102H-2Z", "green"),
      shape("M50 88H65Q60 96 40 102H12Q46 97 50 88Z", "yellow"))

words("l01_09", "東京都廳", "東京都廳", "东京都厅", "都廳展望室", "都庁", "Tokyo Metropolitan Government", "Tocho")
scene("l01_09", "Landmark", "上半部分成兩座方塔的灰色大樓",
      bg("cream"),
      oval(50, 26, 40, 20, "sky"),
      rect(16, 44, 68, 56, "roof"),
      *[p for x in (16, 60) for p in (
          rect(x, 16, 24, 32, "roof"), rect(x + 3, 9, 7, 9, "roof"), rect(x + 14, 9, 7, 9, "roof"),
          rect(x + 10, 12, 4, 6, "brown"), rect(x + 9.5, 18, 5, 78, "brown"),
          *[rect(x + dx, y, 4.5, 3, "cream") for dx in (3, 16.5) for y in range(21, 90, 6)])],
      rect(42, 38, 16, 8, "roof"),
      *[rect(43, y, 14, 2.5, "sky") for y in range(48, 88, 6)],
      rect(40, 86, 20, 14, "brown"), rect(43, 89, 14, 11, "yellow"),
      oval(4, 98, 16, 12, "green"), oval(96, 98, 16, 12, "green"))

words("l01_10", "彩虹大橋（台場）", "彩虹大橋", "彩虹大桥", "台場", "台场", "お台場", "レインボーブリッジ", "Rainbow Bridge", "Odaiba")
scene("l01_10", "Outdoor", "黃昏海灣上的白色雙層吊橋和屋形船",
      bg("orange"),
      *[rect(x, y, w, 66 - y, c) for x, y, w, c in ((0, 44, 10, "roof"), (10, 50, 9, "brown"), (32, 40, 9, "brown"), (41, 32, 10, "roof"),
                                                    (51, 44, 9, "brown"), (60, 38, 8, "roof"), (82, 48, 8, "brown"), (90, 40, 12, "roof"))],
      rect(0, 64, 100, 36, "night"),
      line("M-6 46Q14 46 24 18Q50 62 76 18Q86 46 106 46", 3, "cream"),
      line("M36 36V52M44 43V52M56 43V52M64 36V52M12 42V52M88 42V52", 1.8, "cream"),
      rect(0, 51, 100, 5, "cream"), rect(0, 60, 100, 3, "cream"),
      line("M0 60L7 55L14 60L21 55L28 60L35 55L42 60L49 55L56 60L63 55L70 60L77 55L84 60L91 55L98 60", 1.6, "cream"),
      *[p for x in (20, 72) for p in (rect(x, 14, 3.5, 58, "cream"), rect(x + 5.5, 14, 3.5, 58, "cream"), rect(x, 24, 9, 3, "cream"),
                                      rect(x - 4, 68, 17, 7, "roof"))],
      shape("M26 88H78L71 97H32Z", "brown"), rect(33, 81, 38, 8, "yellow"), roof(28, 82, 48, 6, 6, "brick"),
      line("M42 81V88M52 81V88M62 81V88", 2, "brown"),
      line("M4 84H18M84 80H96M6 94H16M86 92H96", 2.5, "sky"))

# ---------- 沖繩本島 ----------

words("l02_01", "首里城", "首里城", "Shuri Castle", "Shurijo", "Shuri-jo")
scene("l02_01", "Old", "整棟紅色的兩層琉球宮殿",
      bg("sky"),
      rect(24, 25, 52, 16, "orange"), *[rect(x, 28, 6, 8, "brown") for x in (28, 38, 56, 66)],
      shape("M10 26Q21 23 27 11H73Q79 23 90 26V29H10Z", "brick"), line("M11 28H89", 2.5, "yellow"), line("M27 11H73", 3, "orange"),
      *[shape(f"M{x} 12Q{x - k} 2 {x + 5 * k} 1L{x + 9 * k} 5L{x + 4 * k} 7L{x + 5 * k} 12Z", "yellow") for x, k in ((29, -1), (71, 1))],
      shape("M44 11L45 2L50 5L55 2L56 11Z", "yellow"),
      rect(9, 50, 82, 25, "orange"), *[rect(x, 58, 8, 11, "brown") for x in (13, 25, 67, 79)],
      shape("M-2 50Q12 47 20 35H80Q88 47 102 50V55H-2Z", "brick"), line("M0 54H100", 2.5, "yellow"),
      shape("M25 57Q37 54 41 46Q50 33 59 46Q63 54 75 57V61H25Z", "yellow"),
      shape("M36 58Q43 55 45 49Q50 41 55 49Q57 55 64 58Z", "brick"), oval(50, 52, 3.5, 3.5, "green"),
      rect(37, 61, 26, 14, "brown"), *[rect(x, 60, 4, 15, "brick") for x in (33, 44, 52, 63)],
      rect(4, 74, 92, 8, "cream"), shape("M38 74H62L66 82H34Z", "roof"), line("M37 78H63", 1.8, "cream"),
      rect(0, 81, 100, 19, "brick"), rect(0, 84, 100, 3, "cream"), rect(0, 90, 100, 3, "cream"), rect(0, 96, 100, 4, "cream"),
      shape("M38 81H62L72 100H28Z", "brick"))

words("l02_02", "美麗海水族館", "美麗海水族館", "美丽海水族馆", "美ら海", "Churaumi")
scene("l02_02", "Landmark", "大水槽裡的鯨鯊和鬼蝠魟",
      bg("sky"),
      shape("M80 40L99 20Q96 36 90 42Q96 52 96 66L79 50Z", "night"),
      shape("M54 28L70 14L71 32Z", "night"),
      shape("M4 42Q6 27 34 25Q66 24 84 40Q88 44 82 49Q62 62 32 60Q6 58 4 46Z", "night"),
      shape("M4 46Q30 56 76 50Q56 61 32 60Q6 58 4 46Z", "cream"),
      shape("M32 53L42 74L52 53Z", "night"),
      line("M6 45Q12 47 18 46", 2.5, "cream"), oval(14, 39, 2, 2, "cream"),
      *[oval(x, y, 1.9, 1.9, "cream") for x, y in ((24, 32), (32, 30), (40, 30), (48, 31), (56, 32), (64, 35), (28, 38), (36, 37), (44, 37), (52, 38),
                                                   (60, 40), (68, 42), (24, 44), (33, 44), (41, 45), (49, 45), (57, 46), (74, 43))],
      line("M75 82Q84 88 92 84", 1.8, "roof"), line("M53 75L48 74M54 80L49 82", 2.6, "roof"),
      shape("M54 73Q62 72 64 60Q74 64 76 74L78 78L76 82Q74 92 64 95Q62 84 54 82Q50 78 54 73Z", "roof"),
      line("M60 74Q64 72 65 67M60 81Q64 83 65 88", 2.4, "cream"),
      line("M29 84Q36 88 42 85", 1.6, "roof"), shape("M12 77Q18 76 20 67Q28 70 29 78L31 81L29 84Q28 91 20 94Q18 85 12 84Q9 80 12 77Z", "roof"),
      line("M11 78L7 77M11 83L7 85", 2.2, "roof"),
      *[shape(f"M{x} {y}Q{x + 5} {y - 4} {x + 9} {y}L{x + 13} {y - 3}V{y + 3}L{x + 9} {y}Q{x + 5} {y + 4} {x} {y}Z", "yellow") for x, y in ((14, 14), (30, 11), (42, 17), (82, 74))],
      rect(0, 0, 100, 6, "brown"), rect(0, 95, 100, 5, "brown"))

words("l02_03", "萬座毛", "萬座毛", "万座毛", "Manzamo")
scene("l02_03", "Outdoor", "像大象鼻子伸進海裡的岩崖",
      bg("yellow"),
      oval(90, 18, 8, 8, "orange"),
      rect(0, 62, 100, 38, "night"),
      shape("M-2 26Q40 20 68 26Q84 30 85 46Q86 60 82 82H70Q74 62 68 54Q61 45 53 53Q47 60 50 86H-2Z", "roof"),
      shape("M-2 14Q38 10 66 19Q84 24 86 38Q66 26 44 30Q20 28 -2 34Z", "green"),
      line("M8 44Q26 40 40 44M4 58Q22 54 38 58M10 72Q24 68 40 72M76 46Q78 58 76 70", 2.8, "cream"),
      oval(57, 38, 2.5, 2.5, "brown"),
      line("M-2 87Q8 80 18 87T38 87T58 86M64 83Q74 77 88 84", 4, "cream"),
      line("M66 94H84M22 95H40M90 72H98", 2.5, "sky"))

words("l02_04", "古宇利大橋", "古宇利", "Kouri Bridge", "Kouri Island", "Kourijima")
scene("l02_04", "Outdoor", "越過淺藍海面通往圓圓小島的長橋",
      bg("cream"),
      rect(0, 34, 100, 66, "sky"), rect(0, 34, 100, 10, "night"),
      oval(82, 66, 26, 7, "leaf"), oval(12, 62, 22, 5, "leaf"), oval(86, 90, 20, 6, "leaf"),
      shape("M36 38Q42 20 64 18Q88 20 96 38Z", "green"), rect(34, 36, 64, 4, "yellow"),
      line("M40 92V101M46 76V84M51 64V70M55 54V58M59 46V49", 4, "roof"),
      shape("M-8 100L56 38H62L34 100Z", "cream"), shape("M4 100L58 39H60L24 100Z", "roof"),
      line("M15 98L22 88M29 78L35 69M41 61L46 54", 2, "yellow"),
      line("M66 54H78M76 78H92M4 78H14M58 92H70", 2.5, "cream"),
      oval(18, 16, 11, 5, "sky"), oval(27, 12, 9, 6, "sky"))

words("l02_05", "美國村", "美國村", "美国村", "アメリカンビレッジ", "American Village", "Depot Island", "デポアイランド")
scene("l02_05", "Fun", "雙尖塔與圓頂的彩色海邊商店區",
      bg("sky"),
      rect(44, 48, 30, 52, "orange"), rect(44, 45, 30, 4, "cream"), *[rect(x, y, 5, 7, "brown") for x in (49, 58, 67) for y in (54, 66, 78)],
      rect(70, 58, 30, 42, "brick"), rect(74, 48, 20, 14, "yellow"), *[rect(x, 52, 4, 7, "brown") for x in (77, 82.5, 88)],
      shape("M72 49Q72 30 84 30Q96 30 96 49Z", "night"), line("M84 32V47M77 47Q78 38 82 33M91 47Q90 38 86 33", 2, "cream"), line("M84 30V24", 2, "brown"),
      *[rect(x, 67, 5, 7, "cream") for x in (75, 84, 93)],
      rect(4, 32, 40, 68, "brick"), rect(16, 32, 16, 68, "orange"), rect(2, 31, 44, 4, "cream"),
      *[p for x in (10, 38) for p in (shape(f"M{x} 4L{x + 9} 32H{x - 9}Z", "green"), line(f"M{x - 3} 17H{x + 3}M{x - 5} 24H{x + 5}", 2, "leaf"))],
      *[rect(x, y, 5, 6, "cream") for x in (7.5, 35.5) for y in (40, 51, 62, 73)],
      *[rect(18, y, 12, 5, "brown") for y in (40, 51, 62, 73)], line("M16 48H32M16 59H32M16 70H32M16 81H32", 1.8, "cream"),
      rect(0, 92, 100, 8, "cream"),
      *palm(56, 74, 96, .95), *palm(88, 78, 96, .8), *palm(8, 82, 96, .7))

words("l02_06", "國際通", "國際通", "国际通", "国際通り", "Kokusai-dori", "Kokusai Dori", "Kokusai Street")
scene("l02_06", "Fun", "街口一對風獅爺、兩旁椰子樹的商店街",
      bg("yellow"),
      shape("M-2 8L36 36V74L-2 90Z", "sky"), shape("M102 8L64 36V74L102 90Z", "green"),
      shape("M-2 16L14 27V40L-2 34Z", "brick"), shape("M18 30L33 40V50L18 45Z", "orange"), shape("M102 16L86 27V40L102 34Z", "orange"), shape("M82 30L67 40V50L82 45Z", "cream"),
      shape("M44 60H56L88 102H12Z", "roof"), line("M50 64V69M50 76V84M50 91V99", 2.8, "cream"),
      *palm(38, 26, 70, .8, "green"), *palm(62, 26, 70, .8, "green"),
      rect(4, 90, 32, 12, "cream"), rect(64, 90, 32, 12, "cream"),
      *shisa(20, 62, .8, True), *shisa(80, 62, .8, False))

words("l02_07", "殘波岬燈塔", "殘波岬", "残波岬", "Zanpa")
scene("l02_07", "Outdoor", "灰黑礁岩上的純白燈塔",
      bg("orange"),
      oval(20, 46, 11, 11, "yellow"),
      rect(0, 62, 100, 38, "night"), line("M6 70H22M10 77H18", 2.5, "yellow"),
      shape("M46 74L49 27H63L66 74Z", "cream"), shape("M58 27H63L66 74H59Z", "sky"),
      rect(45, 23, 22, 5, "cream"), rect(50, 12, 12, 11, "yellow"), line("M56 12V23", 2, "brown"), shape("M48 13Q56 0 64 13Z", "cream"), line("M56 6V1", 2, "cream"),
      rect(53, 40, 4, 6, "brown"), rect(53, 54, 4, 6, "brown"),
      shape("M20 100L24 82L32 85L36 73L45 76L52 69L61 74L70 67L78 73L88 64L94 70L102 62V100Z", "roof"),
      shape("M40 100L46 86L56 90L66 80L74 88L86 78L102 86V100Z", "brown"),
      line("M-2 92Q6 84 13 91T28 90", 5, "cream"))

words("l02_08", "波上宮", "波上宮", "波上宫", "Naminoue", "波之上海灘", "波の上ビーチ")
scene("l02_08", "Old", "海邊懸崖頂上的紅瓦神社",
      bg("sky"),
      rect(0, 66, 100, 34, "night"), line("M4 74H14M6 81H12M86 74H98", 2.5, "sky"),
      shape("M16 86Q14 60 20 48Q34 38 60 40Q82 38 86 50Q92 66 84 88Z", "roof"),
      line("M24 62V76M37 58V70M46 66V80M60 58V72M74 64V78", 3, "brown"),
      oval(20, 48, 11, 8, "green"), oval(82, 48, 12, 9, "green"), oval(50, 47, 28, 7, "green"), oval(30, 56, 8, 5, "green"), oval(70, 57, 9, 5, "green"),
      rect(32, 28, 36, 15, "cream"), *[rect(x, 28, 4, 15, "brick") for x in (32, 42.5, 53.5, 64)], rect(28, 41, 44, 4, "brick"),
      shape("M20 31Q31 28 36 13H64Q69 28 80 31V34H20Z", "brick"), line("M35 13H65", 4, "orange"),
      line("M43 18L40 29M50 18V29M57 18L60 29", 2, "orange"),
      shape("M31 14L30 6L37 11V14ZM69 14L70 6L63 11V14Z", "orange"),
      shape("M-2 92Q30 80 60 84Q86 86 102 80V102H-2Z", "yellow"), line("M-2 92Q30 80 60 84Q86 86 102 80", 4, "cream"),
      oval(24, 95, 2, 1.5, "orange"), oval(70, 93, 2, 1.5, "orange"))

words("l02_09", "玉泉洞", "玉泉洞", "Gyokusendo", "沖繩世界", "冲绳世界", "おきなわワールド", "Okinawa World")
scene("l02_09", "Outdoor", "洞頂垂下密密的細長鐘乳石",
      bg("brown"),
      *[shape(f"M{n(i * 4.6 - 3)} 0H{n(i * 4.6 + 1.6)}L{n(i * 4.6)} {y}H{n(i * 4.6 - 1.4)}Z", c) for i, (y, c) in enumerate(zip(
          (70, 46, 60, 30, 52, 38, 58, 26, 44, 32, 20, 36, 24, 40, 28, 48, 34, 60, 42, 54, 36, 66, 72),
          ("orange", "cream", "yellow", "cream", "orange", "yellow", "cream") * 4))],
      shape("M-2 -2H102V8Q86 16 70 9Q50 4 32 10Q14 16 -2 9Z", "roof"),
      shape("M-2 74Q30 68 60 72T102 70V102H-2Z", "sky"),
      shape("M6 76L10 60L15 76ZM88 74L92 58L97 74Z", "cream"),
      line("M10 82H26M70 80H86M8 92H20", 2.5, "cream"),
      shape("M46 72H56L82 102H26Z", "roof"), line("M46 72L26 102M56 72L82 102", 2.5, "yellow"),
      line("M45 62L20 88M57 62L88 88", 2.8, "yellow"), line("M45 62V73M37 70V84M28 79V97M57 62V73M66 70V84M76 79V95", 2.5, "yellow"))

words("l02_10", "齋場御嶽", "齋場御嶽", "斋场御岳", "斎場御嶽", "Sefa-utaki", "Sefa Utaki", "Seifa Utaki")
scene("l02_10", "Outdoor", "兩塊大岩石靠出三角形通道",
      bg("leaf"),
      oval(12, 20, 28, 26, "green"), oval(90, 16, 26, 24, "green"),
      # 直角三角形的縫：外面是天、海和遠遠的小島，地上是石頭和草
      shape("M60 6L30 96H66Z", "sky"), shape("M46 54H66V76H36Z", "night"), oval(57, 54, 6, 2.6, "green"), shape("M36 74H66V96H28Z", "leaf"),
      # 左邊斜斜靠過去的大石板，右下是背光面
      shape("M-2 100V40L6 28L18 25L30 14L46 6L60 3L64 12L34 100Z", "roof"),
      shape("M60 3L64 12L34 100H18L40 52L46 26Z", "brown"),
      shape("M4 50Q14 40 24 42Q20 54 8 60ZM10 78Q18 68 25 70Q22 82 12 88Z", "cream"),
      # 右邊直立的岩塊
      shape("M64 100V12L72 3L86 7L94 18L102 22V100Z", "roof"), shape("M64 100V12L72 3L73 30L78 58L72 100Z", "brown"),
      shape("M84 34Q92 30 97 38Q96 50 88 50Q82 44 84 34ZM82 70Q90 64 95 72Q92 84 84 82Z", "cream"),
      # 石頭頂上的草和垂下來的藤
      oval(18, 22, 18, 7, "green"), oval(42, 6, 12, 5, "green"), oval(86, 7, 18, 7, "green"),
      line("M10 24V36M18 26V44M26 24V34M80 10V22M92 12V28", 3.4, "green"),
      # 地上的踏腳石和蕨類
      rect(0, 93, 100, 7, "green"), oval(47, 95, 9, 3.4, "cream"), oval(51, 86, 6.5, 2.6, "cream"), oval(54, 79.5, 4.5, 1.9, "cream"),
      oval(8, 95, 16, 8, "leaf"), oval(92, 95, 16, 8, "leaf"))

# ---------- 大阪 ----------

words("l03_01", "大阪城", "大阪城", "Osaka Castle")
scene("l03_01", "Old", "金飾黑頂層、綠瓦白牆的五層天守",
      bg("orange"),
      shape("M2 90Q12 82 15 68H85Q88 82 98 90Z", "roof"), line("M22 74H32M42 74H54M64 74H76M14 82H26M36 82H50M60 82H70M80 82H86", 3, "cream"),
      rect(0, 88, 100, 12, "night"), line("M8 94H24M44 95H62M78 94H92", 2.5, "sky"),
      rect(21, 59, 58, 10, "cream"), roof(11, 62, 78, 9, 11, "green"),
      rect(27, 47, 46, 7, "cream"), roof(18, 50, 64, 8, 10, "green"),
      rect(32, 36, 36, 7, "cream"), roof(24, 39, 52, 7, 9, "green"),
      rect(36, 26, 28, 6, "cream"), roof(29, 29, 42, 6, 7, "green"),
      shape("M34 62L50 45L66 62Z", "yellow"), shape("M41 61L50 51L59 61Z", "cream"),
      *[shape(f"M{x} 39L{x + 7} 31L{x + 14} 39Z", "yellow") for x in (31, 55)],
      rect(38, 13, 24, 11, "brown"), line("M42 19H47M53 19H58", 3, "yellow"), rect(36, 22, 28, 2.5, "yellow"),
      roof(30, 15, 40, 9, 11, "green"), shape("M43 15L50 8L57 15Z", "yellow"),
      shape("M45 7Q38 8 36 1L40 3L42 0Q42 5 46 5ZM55 7Q62 8 64 1L60 3L58 0Q58 5 54 5Z", "yellow"),
      *[rect(x, y, 4, 4, "brown") for x, y in ((26, 63), (36, 63), (60, 63), (70, 63), (31, 50.5), (65, 50.5))])

words("l03_02", "道頓堀", "道頓堀", "道顿堀", "Dotonbori", "Dotombori", "戎橋")
scene("l03_02", "Fun", "運河兩岸掛滿亮招牌、中間一座橋",
      bg("night"),
      rect(34, 34, 32, 26, "roof"), *[rect(x, y, 4, 4, "yellow") for x, y in ((39, 39), (48, 39), (57, 39), (43, 46), (53, 46))],
      shape("M-2 4L36 26V66L-2 84Z", "brown"), shape("M102 4L64 26V66L102 84Z", "brown"),
      *[shape(f"M{a} {b}L{c} {d}V{e}L{a} {f}Z", k) for a, b, c, d, e, f, k in (
          (0, 14, 13, 21, 40, 36, "brick"), (16, 23, 32, 31, 44, 42, "yellow"), (0, 42, 13, 45, 60, 62, "sky"), (16, 48, 32, 49, 59, 62, "orange"),
          (100, 14, 88, 20, 30, 27, "orange"), (100, 33, 88, 35, 60, 63, "cream"), (68, 50, 84, 48, 61, 58, "brick"))],
      shape("M84 23L68 30V46L84 44Z", "yellow"),
      shape("M36 62H64L102 88V102H-2V88Z", "night"),
      line("M-2 86L36 63M102 86L64 63", 4, "cream"),
      line("M34 74H42M20 86H34M56 93H70", 3.5, "brick"), line("M46 71H54M38 81H50M8 94H22", 3.5, "yellow"), line("M60 74H67M60 86H72M80 95H92", 3.5, "orange"), line("M56 80H64M30 95H46M78 87H86", 3.5, "sky"),
      shape("M28 60Q50 48 72 60V67Q50 56 28 67Z", "cream"), line("M29 56Q50 44 71 56", 2.5, "orange"),
      line("M36 54V60M43 51V57M50 50V56M57 51V57M64 54V60", 2, "orange"))

words("l03_03", "通天閣", "通天閣", "通天阁", "Tsutenkaku", "新世界本通", "Shinsekai")
scene("l03_03", "Landmark", "四隻腳跨在街上的鐵骨塔",
      bg("yellow"),
      shape("M-2 40L22 58V100H-2Z", "brick"), shape("M102 40L78 58V100H102Z", "green"),
      shape("M0 52L14 60V72L0 68Z", "cream"), shape("M100 52L86 60V72L100 68Z", "orange"), shape("M0 76L16 78V88H0Z", "sky"), shape("M100 76L84 78V88H100Z", "cream"),
      shape("M46 100L49 78H51L54 100Z", "cream"),
      shape("M24 100L30 70H70L76 100H65Q63 82 50 82Q37 82 35 100Z", "roof"),
      rect(26, 60, 48, 13, "roof"), rect(29, 63, 42, 4, "sky"), line("M27 72H73", 2.5, "cream"),
      shape("M37 60L44 28H56L63 60Z", "roof"),
      line("M40 57L56 46L45 38L54 31M60 57L44 46L55 38L46 31", 2, "cream"),
      shape("M37 17H63L66 22L60 31H40L34 22Z", "roof"), rect(37, 20, 26, 5, "orange"),
      rect(41, 10, 18, 7, "roof"), rect(42, 12, 16, 3, "sky"), rect(45, 5, 10, 5, "roof"), line("M50 5V0", 2.2, "roof"))

words("l03_04", "環球影城", "大阪環球影城", "日本環球影城", "日本环球影城", "大阪环球影城", "ユニバーサル・スタジオ", "ユニバーサルスタジオ", "Universal Studios Japan", "USJ")
scene("l03_04", "Fun", "水霧裡的藍色大地球",
      bg("sky"),
      *palm(10, 40, 82, .85), *palm(90, 40, 82, .85),
      rect(0, 80, 100, 20, "cream"),
      oval(50, 45, 35, 35, "night"),
      shape("M28 22Q38 11 52 12Q60 16 54 22Q60 28 50 30Q46 36 40 34Q36 40 30 34Q22 32 28 22Z", "orange"),
      shape("M40 42Q50 38 58 46Q64 52 58 60Q54 72 48 76Q42 66 43 58Q36 50 40 42Z", "orange"),
      shape("M66 18Q80 28 84 42Q78 46 74 40Q66 38 68 30Q62 24 66 18Z", "orange"),
      shape("M72 54Q80 52 82 56Q78 66 70 70Q68 60 72 54Z", "orange"),
      line("M20 48Q20 32 30 22", 3, "sky"),
      oval(50, 88, 44, 9, "roof"), oval(50, 86, 38, 6, "sky"),
      *[oval(x, y, r, r * .8, "cream") for x, y, r in ((22, 79, 9), (35, 76, 9), (50, 79, 11), (66, 76, 9), (79, 80, 9))],
      *[oval(x, 97, 5, 5, "roof") for x in (8, 29, 50, 71, 92)])

words("l03_05", "梅田藍天大廈", "梅田藍天", "梅田蓝天", "梅田スカイビル", "Umeda Sky", "空中庭園展望台", "空中庭园展望台")
scene("l03_05", "Landmark", "頂端相連、中間開圓洞的雙塔大樓",
      bg("night"),
      oval(50, 100, 60, 13, "green"),
      rect(9, 22, 28, 72, "sky"), rect(63, 22, 28, 72, "sky"),
      line("M18.5 36V92M27.5 36V92M72.5 36V92M81.5 36V92M9 46H37M9 58H37M9 70H37M9 82H37M63 46H91M63 58H91M63 70H91M63 82H91", 1.8, "night"),
      line("M37 66L62 36M63 66L38 36", 3.4, "yellow"), line("M37 80H63", 3, "cream"),
      shape("M5 7H95V24L84 34H16L5 24Z", "cream"), line("M14 7V3M22 7V3M78 7V3M86 7V3", 2.5, "cream"),
      line("M5 24H95", 2, "roof"), line("M11 15H26M74 15H89", 3, "sky"),
      oval(50, 21, 18, 12, "roof"), oval(50, 21, 15, 9.5, "night"))

words("l03_06", "海遊館", "海遊館", "海游馆", "Kaiyukan", "天保山大觀覽車", "天保山大観覧車")
scene("l03_06", "Landmark", "港邊紅藍色塊水族館和大摩天輪",
      bg("cream"),
      line("M80 32L70 80M80 32L90 80", 3, "roof"),
      line("M80 8V56M56 32H104M63 15L97 49M97 15L63 49", 1.8, "roof"), ring(80, 32, 24, 24, 4, "green"),
      *[oval(x, y, 4, 4, c) for x, y, c in ((80, 8, "orange"), (63, 15, "brick"), (56, 32, "yellow"), (63, 49, "orange"), (97, 15, "yellow"), (97, 49, "brick"), (80, 56, "yellow"))],
      rect(0, 80, 100, 20, "sky"),
      rect(27, 24, 14, 30, "roof"), rect(30, 28, 8, 4, "cream"), rect(30, 36, 8, 4, "cream"),
      shape("M2 30L30 42V58H8Z", "sky"), shape("M66 30L38 42V58H60Z", "sky"),
      line("M12 36L14 56M21 40L22 56M56 36L54 56M47 40L46 56", 2, "cream"), line("M2 30L30 42M66 30L38 42", 3, "roof"),
      shape("M5 46L34 58L63 46L61 66H7Z", "brick"),
      shape("M7 62H61V84H7Z", "night"),
      shape("M22 73Q30 64 40 71L46 67V79L40 75Q30 82 22 73Z", "sky"), oval(28, 72, 1.6, 1.6, "night"),
      rect(0, 82, 70, 5, "roof"), line("M10 93H26M44 93H62M78 90H94", 2.5, "cream"))

words("l03_07", "四天王寺", "四天王寺", "Shitenno-ji", "Shitennoji")
scene("l03_07", "Old", "紅柱白牆的五重塔，前有門後有金堂",
      bg("leaf"),
      rect(0, 84, 100, 16, "cream"),
      *[p for y, w in ((74, 46), (60, 42), (46, 38), (32, 34), (18, 30)) for p in (
          rect(n2(50 - w * .29), y - 2, n2(w * .58), 14, "cream"),
          rect(n2(50 - w * .29), y + 1, n2(w * .58), 3, "brick"),
          *[rect(n2(50 + w * k - 1.3), y - 2, 2.6, 14, "brick") for k in (-.27, .27)],
          rect(47, y + 4, 6, 8, "brick"), *[rect(n2(50 + w * k - 1.5), y + 5, 3, 3.5, "green") for k in (-.16, .16)],
          shape(f"M{n(50 - w / 2 - 5)} {y}Q{n(50 - w * .36)} {y - 1} {n(50 - w * .3)} {y - 6}H{n(50 + w * .3)}Q{n(50 + w * .36)} {y - 1} {n(50 + w / 2 + 5)} {y}V{y + 2}H{n(50 - w / 2 - 5)}Z", "roof"))],
      line("M50 12V1", 2.5, "brown"), line("M47 4H53M47 8H53", 1.8, "brown"),
      *[p for x in (-8, 76) for p in (
          rect(x + 4, 70, 24, 16, "cream"), *[rect(x + 4 + d, 70, 2.8, 16, "brick") for d in (0, 10.6, 21.2)],
          shape(f"M{x - 3} 70Q{x + 5} 68 {x + 8} 58H{x + 24}Q{x + 27} 68 {x + 35} 70V73H{x - 3}Z", "roof"))],
      rect(30, 84, 40, 4, "roof"), shape("M42 88H58L64 100H36Z", "yellow"))

words("l03_09", "黑門市場", "黑門市場", "黑门市场", "黒門市場", "Kuromon")
scene("l03_09", "Food", "透明屋頂長廊兩邊的海鮮攤",
      bg("cream"),
      shape("M-2 46V-2H102V46L62 54V48Q50 38 38 48V54Z", "sky"),
      line("M-2 34Q50 -22 102 34M16 41Q50 4 84 41M29 47Q50 24 71 47", 3.5, "green"), line("M50 5V41M22 -2L42 42M78 -2L58 42", 2, "cream"),
      shape("M-2 34L38 48V70H-2Z", "brown"), shape("M102 34L62 48V70H102Z", "brown"),
      shape("M-2 36L16 42V54L-2 52Z", "orange"), shape("M20 44L36 49V56L20 54Z", "brick"), shape("M102 36L84 42V54L102 52Z", "yellow"), shape("M80 44L64 49V56L80 54Z", "orange"),
      shape("M37 60H63L80 102H20Z", "roof"),
      shape("M-2 66L40 60L30 84L-2 102Z", "sky"), shape("M102 66L60 60L70 84L102 102Z", "sky"),
      shape("M-2 102L31 82V90L16 102ZM102 102L69 82V90L84 102Z", "green"),
      # 左攤：鮪魚塊、蝦；右攤：螃蟹、魚
      shape("M0 70L16 67L18 76L0 80Z", "brick"), line("M4 73L14 71", 2, "cream"),
      line("M30 66Q20 66 21 74Q23 79 28 77", 4.5, "orange"), line("M4 90Q14 82 20 84", 4.5, "orange"),
      oval(85, 72, 8, 5.5, "brick"), line("M78 69L73 65M92 69L97 65M78 75L73 78M92 75L97 78", 2.5, "brick"),
      shape("M74 83Q82 78 90 85L97 82L96 92L89 89Q80 91 74 83Z", "night"))

words("l03_10", "住吉大社反橋", "住吉大社", "反橋", "住吉反桥", "Sumiyoshi Taisha", "Sumiyoshi-taisha", "Sorihashi")
scene("l03_10", "Old", "倒影連成一個圓的紅色拱橋",
      bg("leaf"),
      oval(6, 34, 26, 26, "green"), oval(94, 34, 26, 26, "green"), oval(50, 16, 34, 18, "green"),
      rect(0, 42, 100, 14, "green"), oval(50, 52, 34, 16, "leaf"),
      rect(0, 55, 100, 45, "night"),
      line("M36 30V55M64 30V55M34 42H66", 3.2, "roof"),
      line("M10 60C18 96 82 96 90 60", 7, "orange"), line("M4 66H26M36 78H64M74 66H96M30 92H44M58 94H70", 2.8, "sky"),
      line("M8 55C16 16 84 16 92 55", 8, "brick"),
      line("M4 44C16 4 84 4 96 44", 3, "brick"), line("M10 48V34M23 34V20M36 26V13M50 24V11M64 26V13M77 34V20M90 48V34", 3, "brick"),
      *[oval(x, y, 2.6, 2.6, "yellow") for x, y in ((10, 32), (23, 20), (36, 13), (50, 11), (64, 13), (77, 20), (90, 32))],
      oval(4, 58, 12, 5, "roof"), oval(96, 58, 12, 5, "roof"))

# ---------- 釜山 ----------

words("l04_03", "廣安大橋", "廣安大橋", "广安大桥", "광안대교", "廣安里", "广安里", "광안리", "Gwangan Bridge", "Gwangandaegyo", "Gwangalli")
scene("l04_03", "Outdoor", "夜裡亮著彩色燈的雙層海上吊橋",
      bg("night"),
      line("M-4 47Q12 47 26 15Q50 66 74 15Q88 47 104 47", 2.2, "cream"),
      *[oval(x, y, 3, 3, c) for x, y, c in ((5, 45, "brick"), (13, 38, "orange"), (20, 27, "yellow"), (32, 26, "leaf"), (38, 34, "sky"), (44, 39, "cream"), (50, 40.5, "brick"),
                                            (56, 39, "orange"), (62, 34, "yellow"), (68, 26, "leaf"), (80, 27, "sky"), (87, 38, "orange"), (95, 45, "brick"))],
      rect(0, 50, 100, 4, "yellow"), rect(0, 60, 100, 4, "sky"),
      line("M2 59L9 55L16 59L23 55L30 59L37 55L44 59L51 55L58 59L65 55L72 59L79 55L86 59L93 55L100 59", 1.8, "cream"),
      *[p for x in (22.5, 70.5) for p in (rect(x, 10, 7, 62, "cream"), rect(x - 4, 69, 15, 6, "roof"))],
      line("M10 72V80M90 72V80", 4, "brick"), line("M40 70V82", 4, "yellow"), line("M50 70V78", 4, "leaf"), line("M60 70V82", 4, "orange"),
      shape("M-2 90Q30 78 62 86T102 84V102H-2Z", "orange"), line("M-2 90Q30 78 62 86T102 84", 4, "cream"))

words("l04_04", "海東龍宮寺", "海東龍宮寺", "海东龙宫寺", "해동용궁사", "Yonggungsa")
scene("l04_04", "Old", "海邊岩石上的寺和石橋",
      bg("yellow"),
      oval(86, 18, 10, 10, "orange"), shape("M-2 36Q22 14 56 34L70 60H-2Z", "green"),
      rect(0, 62, 100, 38, "night"),
      shape("M-2 56L6 53H70L77 62L72 74L82 88L68 97L54 90L38 97L20 89L-2 95Z", "roof"),
      shape("M12 70L22 64L30 71L24 79ZM44 76L54 69L62 77L55 83Z", "brown"),
      rect(24, 32, 44, 22, "brick"), rect(22, 31, 48, 7, "green"), line("M26 34.5H66", 2.2, "orange"),
      *[rect(x, 41, 7, 13, "cream") for x in (28, 38, 47, 57)],
      shape("M8 29Q22 27 28 11H64Q70 27 84 29V34Q46 28 8 34Z", "roof"), line("M27 11H65", 3.5, "brown"),
      rect(4, 50, 16, 5, "cream"), rect(7, 42, 10, 9, "cream"), rect(4, 39, 16, 3.5, "cream"), rect(8, 32, 8, 8, "cream"), rect(5, 29, 14, 3.5, "cream"), line("M12 28V21", 2.5, "cream"),
      line("M7 44.5H17M8 34.5H16", 1.8, "roof"),
      shape("M62 56Q82 48 102 58V78H97Q96 65 84 65Q73 65 72 78H62Z", "cream"), line("M64 51Q83 43 102 53M71 50V55M84 47V53M96 51V56", 2.4, "cream"),
      line("M-2 94Q8 84 18 92T38 95T58 90T78 97T102 90", 5, "cream"), line("M80 82H94", 2.5, "sky"))

words("l04_05", "海雲臺藍線公園膠囊列車", "膠囊列車", "胶囊列车", "藍線公園", "蓝线公园", "블루라인파크", "스카이캡슐", "해변열차", "Blueline Park", "Blue Line Park", "Sky Capsule")
scene("l04_05", "Fun", "海邊高架軌道上的彩色小車廂",
      bg("sky"),
      shape("M44 42Q62 30 80 36L102 32V46H40Z", "green"), rect(0, 42, 100, 58, "night"),
      line("M10 52H22M8 88H18M52 90H64M84 84H96", 2.5, "sky"),
      *[line(f"M{x} {y}V102", w, "roof") for x, y, w in ((26, 78, 8), (66, 68, 7), (94, 62, 5))],
      line("M-4 80Q50 72 104 54", 8, "cream"), line("M-4 86Q50 78 104 59", 2.5, "roof"),
      *[p for x, y, k, c in ((4, 27, 1, "brick"), (43, 27, .84, "yellow"), (74, 26, .68, "leaf")) for p in (
          rect(x + 4 * k, y - 5 * k, 26 * k, 8 * k, "cream"), rect(x + 1 * k, y, 32 * k, 5 * k, "cream"),
          rect(x + 2 * k, y + 4 * k, 30 * k, 43 * k, c),
          rect(x + 5 * k, y + 9 * k, 11 * k, 17 * k, "brown"), rect(x + 18 * k, y + 9 * k, 11 * k, 17 * k, "brown"),
          line(f"M{n(x + 7.5 * k)} {n(y + 20 * k)}L{n(x + 13 * k)} {n(y + 12 * k)}M{n(x + 20.5 * k)} {n(y + 20 * k)}L{n(x + 26 * k)} {n(y + 12 * k)}", 2 * k, "sky"),
          rect(x + 2 * k, y + 32 * k, 30 * k, 4 * k, "cream"), oval(x + 17 * k, y + 41 * k, 3 * k, 3 * k, "cream"))])

words("l04_06", "釜山塔", "釜山塔", "부산타워", "Busan Tower", "龍頭山公園", "龙头山公园", "용두산공원", "Yongdusan")
scene("l04_06", "Landmark", "山丘上頂著寶塔蓋子的白色細塔",
      bg("orange"),
      *[rect(x, y, w, 100 - y, c) for x, y, w, c in ((0, 66, 12, "brown"), (12, 72, 12, "roof"), (76, 70, 12, "brown"), (88, 62, 14, "roof"))],
      *[rect(x, y, 4, 4, "yellow") for x, y in ((4, 71), (16, 77), (80, 75), (93, 67))],
      shape("M44.5 88L46 34H54L55.5 88Z", "cream"), shape("M51 34H54L55.5 88H51Z", "sky"),
      shape("M43 36L39 28H61L57 36Z", "cream"), rect(39, 22, 22, 7, "night"), line("M44 22V28M50 22V28M56 22V28", 1.6, "cream"),
      shape("M34 24Q40 22 43 16H57Q60 22 66 24Z", "cream"), rect(45, 12, 10, 5, "night"), shape("M40 13Q45 11 47 7H53Q55 11 60 13Z", "cream"), line("M50 7V1", 2.5, "cream"),
      oval(50, 98, 48, 20, "green"), oval(24, 90, 13, 10, "green"), oval(76, 90, 13, 10, "green"),
      rect(28, 82, 16, 8, "brick"), shape("M23 83Q29 81 31 75H41Q43 81 49 83Z", "roof"))

words("l04_07", "松島海上纜車", "松島海上纜車", "松岛海上缆车", "松島纜車", "송도해상케이블카", "송도 해상케이블카", "Songdo Marine Cable", "Songdo Cable Car", "Busan Air Cruise")
scene("l04_07", "Outdoor", "跨過海灣和沙灘的海上纜車",
      bg("orange"),
      oval(16, 20, 9, 9, "yellow"),
      shape("M54 48Q70 26 102 30V56H54Z", "green"), rect(88, 14, 3, 22, "roof"), rect(84, 13, 11, 3, "roof"),
      rect(0, 48, 100, 52, "sky"), rect(0, 48, 100, 7, "night"),
      shape("M60 48H102V58Q86 62 74 57Q66 56 60 48Z", "roof"),
      shape("M-2 100V80Q22 84 40 92Q50 96 54 102H-2Z", "yellow"), line("M-2 80Q22 84 40 92Q50 96 54 102", 4.5, "cream"),
      line("M66 74H82M70 90H88M8 66H16M88 80H96", 2.5, "cream"),
      line("M-4 24L90 14L104 18", 2.5, "brown"), line("M-4 30L90 17", 1.5, "brown"),
      line("M40 20V34", 4, "roof"), rect(34, 17, 12, 5, "roof"),
      shape("M24 34H56Q63 36 64 48Q64 64 56 69H24Q16 64 16 48Q17 36 24 34Z", "cream"),
      shape("M25 39H55Q59 42 59 51H21Q21 42 25 39Z", "night"), line("M40 39V51", 3, "cream"), line("M26 48L31 42M45 48L50 42", 2.2, "sky"),
      rect(17.5, 56, 45, 6, "brick"),
      line("M74 16V24", 2.5, "roof"), shape("M69 24H79Q82 25 82 30Q82 35 79 36H69Q66 35 66 30Q66 25 69 24Z", "cream"), rect(68, 26, 12, 5, "night"))

words("l04_08", "札嘎其市場", "札嘎其", "扎嘎其", "자갈치", "Jagalchi")
scene("l04_08", "Food", "港邊屋頂像白海鷗展翅的魚市場",
      bg("sky"),
      rect(0, 30, 10, 40, "leaf"), rect(90, 26, 10, 44, "leaf"),
      rect(8, 46, 84, 26, "green"), line("M8 54H92M8 62H92", 2, "leaf"), line("M22 46V72M36 46V72M50 46V72M64 46V72M78 46V72", 2, "leaf"),
      shape("M-2 44Q14 20 32 34Q44 40 52 52Q36 40 24 40Q10 40 -2 44Z", "cream"),
      shape("M102 44Q86 20 68 34Q56 40 48 52Q64 40 76 40Q90 40 102 44Z", "cream"),
      shape("M14 34Q32 6 50 24Q68 6 86 34Q68 22 50 40Q32 22 14 34Z", "cream"),
      line("M20 30Q34 14 50 29Q66 14 80 30", 1.8, "roof"),
      rect(0, 70, 100, 6, "roof"), rect(0, 75, 100, 25, "night"),
      shape("M14 82H62L55 95H22Z", "cream"), shape("M17 88H59L55 95H22Z", "brick"), rect(24, 73, 16, 10, "cream"), rect(27, 76, 10, 4, "night"), line("M50 82V68M50 70L60 82", 2, "brown"),
      shape("M70 88Q78 81 87 87L95 82V95L87 90Q78 96 70 88Z", "orange"), oval(76, 87, 1.6, 1.6, "brown"),
      line("M4 80H10M66 98H78M4 96H12", 2.5, "sky"))

words("l04_09", "白淺灘文化村", "白淺灘文化村", "白浅滩文化村", "白險灘", "白色海灘文化村", "흰여울", "Huinnyeoul", "Hinnyeoul", "Huinyeoul")
scene("l04_09", "Outdoor", "海崖頂上一排白色小屋和崖下步道",
      bg("sky"),
      rect(0, 44, 100, 58, "night"), shape("M-2 50V30Q22 4 58 16Q76 22 84 50Z", "green"),
      *[p for x, y, w, h, c in ((-4, 30, 18, 24, "night"), (14, 24, 15, 30, "brick"), (29, 31, 16, 24, "night"), (45, 27, 14, 28, "orange"), (59, 36, 15, 20, "night")) for p in (
          rect(x, y, w, h, "cream"), rect(x - 1, y - 2, w + 1, 4, c), rect(x + 3, y + 7, 4, 5, "night"), rect(x + 9, y + 7, 4, 5, "night"))],
      shape("M-2 50H76Q80 60 78 72L86 88H-2Z", "roof"),
      rect(-2, 48, 78, 6, "cream"), line("M8 64H18M48 62H60M54 72H66M4 74H14", 2.5, "brown"),
      oval(8, 60, 8, 4, "green"), oval(66, 64, 8, 4, "green"),
      *[rect(28 + i * 2.6, 54 + i * 5, 12, 5.2, c) for i, c in enumerate(("brick", "orange", "yellow", "leaf", "sky", "night"))],
      line("M-2 87H84", 6, "yellow"), line("M4 87V81M16 87V81M54 87V81M66 87V81M78 87V81M-2 81H22M52 81H80", 1.8, "cream"),
      line("M-2 95Q8 89 18 94T38 94T58 94T78 94T98 92", 4, "cream"), line("M88 72H96M90 82H100", 2.5, "sky"),
      shape("M84 56H98L95 61H87Z", "brick"), rect(89, 52, 5, 4, "cream"))

words("l04_10", "電影殿堂", "電影殿堂", "电影殿堂", "영화의전당", "영화의 전당", "Busan Cinema Center", "Cinema Center")
scene("l04_10", "Landmark", "一根柱子撐著、底面發亮的波浪大屋頂",
      bg("night"),
      rect(0, 84, 100, 16, "roof"),
      # 露天大銀幕和一排排座位
      rect(4, 52, 40, 25, "cream"), rect(7, 55, 34, 19, "sky"), shape("M20 58L31 64.5L20 71Z", "cream"), line("M11 77V85M37 77V85", 2.8, "cream"),
      *[shape(f"M{x} 100V93Q{x} 89 {x + 4} 89Q{x + 8} 89 {x + 8} 93V100Z", "brick") for x in (2, 12, 22, 32, 42)],
      # 只有一根的沙漏形網狀柱
      shape("M54 38H88L76 61L87 86H55L66 61Z", "cream"), line("M60 40L77 61L83 84M82 40L65 61L59 84M66 61H76M71 40V84", 2, "roof"),
      # 往左伸出很遠的大屋頂，底面亮著彩色燈
      shape("M2 24H98L94 38Q80 47 62 43T20 36Z", "purple"),
      shape("M2 24H98L95.5 33Q80 41 62 37T14 31.5Z", "pink"), shape("M2 24H98L97 28.5Q80 35 62 31T8 27.5Z", "yellow"),
      shape("M-2 14L100 8V25H2Z", "cream"), line("M4 20H96", 2, "sky"),
      line("M62 93H72M80 93H92", 2.4, "yellow"))

# ---------- 預覽 ----------

def svg(pieces):
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">' + "".join(svg_piece(*p) for p in pieces) + "</svg>"


def page(dark):
    body = ""
    for no, city in CITIES.items():
        keys = [k for k in SCENES if k[1:3] == no]
        body += f"<h2>{city}　{len(keys)} 張</h2><div class='grid'>"
        for k in keys:
            art = svg(SCENES[k])
            body += (f'<div class="cell"><div class="card"><div class="art">{art}</div><b>{NAMES[k]}</b><i>{k}</i></div>'
                     f'<div class="side"><div class="t64">{art}</div><div class="t44">{art}</div></div><p>{LABELS[k]}</p></div>')
        body += "</div>"
    paper, card, ink, sub = ("#000", "#1C1C1E", "#F2F2F2", "#A0A0A6") if dark else ("#F7F4EE", "#fff", "#1D1D1F", "#66666D")
    return f"""<!doctype html><meta charset="utf-8"><style>
body{{margin:0;padding:20px;background:{paper};color:{ink};font-family:"Microsoft JhengHei",sans-serif;width:1160px}}
h2{{font-size:16px;line-height:22px;margin:0 0 10px}}
.grid{{display:grid;grid-template-columns:repeat(6,1fr);gap:14px 12px;margin-bottom:22px}}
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
    with tempfile.TemporaryDirectory() as d:
        tmp = Path(d) / "l1.html"
        tmp.write_text(html, "utf8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--force-device-scale-factor={scale}",
                        f"--window-size={w},{h}", f"--screenshot={png}", tmp.as_uri()], check=True, capture_output=True)


def check():
    import json
    import re
    want = {f"l{r['id'].replace('-', '_')}" for r in json.loads((HERE / "地標分批.json").read_text("utf8"))["L1"]}
    assert set(SCENES) | set(ALIAS) == want, (set(SCENES) | set(ALIAS)) ^ want
    assert set(SCENES) == set(NAMES) == set(WORDS)
    assert all(p[-1] in INK for v in SCENES.values() for p in v)
    for k, v in SCENES.items():
        for kind, a, _ in v:
            if kind in ("shape", "line"):
                assert re.fullmatch(r"[MLHVQTCZ0-9. \-]+", a[0]), (k, a[0])
    seen = {}
    for k, v in WORDS.items():
        for w in v:
            assert w not in seen, (w, k, seen[w])
            seen[w] = k


if __name__ == "__main__":
    check()
    for dark, name in ((False, "淺色"), (True, "深色")):
        shoot(page(dark), HERE / f"預覽-l1-{name}.png", 1200, 1740)
    print(len(SCENES), "張")
