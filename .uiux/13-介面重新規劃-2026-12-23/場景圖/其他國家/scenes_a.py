# A 區：日本再多一點，38 種場景圖的色塊座標。格式、顏色、函式都沿用上一層的 scenes.py（那份不改）。
# 跑法：python scenes_a.py，重出 預覽-a-淺色.png、預覽-a-深色.png。還沒進 app。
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
NAMES = {}    # 種類的中文名
WORDS = {}    # 站名裡有這些字就用這張圖


def scene(key, file, label, *pieces):
    SCENES[key] = list(pieces)
    LABELS[key] = label
    FILES[key] = file


def about(key, name, *words):
    NAMES[key] = name
    WORDS[key] = list(words)


def n(v): return f"{round(v, 1):g}"


def n5(v): return round(v, 1)


def put(d, x, y, deg=0, s=1.0):
    """把以 (0,0) 為中心寫的路徑轉個角度、縮放、搬到 (x,y)。路徑裡不能有 H、V"""
    a = math.radians(deg)
    c, k = math.cos(a) * s, math.sin(a) * s
    return re.sub(r"(-?[\d.]+) (-?[\d.]+)",
                  lambda m: f"{n(x + float(m[1]) * c - float(m[2]) * k)} {n(y + float(m[1]) * k + float(m[2]) * c)}", d)


# ---------- 麵、飯、鍋 ----------

scene("a_udon", "Japan2", "粗白麵條和油豆皮的一碗烏龍麵",
      bg("leaf"),
      oval(50, 52, 46, 44, "night"), oval(50, 50, 38, 36, "orange"),
      line("M20 42Q30 34 40 42T60 42", 8, "cream"), line("M17 56Q28 48 40 56T64 56T82 54", 8, "cream"),
      line("M24 70Q36 62 48 70T74 68", 8, "cream"),
      shape("M46 20L84 36L56 56Z", "brick"), line("M46 20L84 36L56 56Z", 7, "brick"),
      shape("M48 23L80 36L57 52Z", "yellow"), line("M48 23L80 36L57 52Z", 3, "yellow"),
      oval(34, 70, 11, 10, "cream"), ring(34, 70, 10, 9, 2.6, "brick"), oval(34, 70, 3.5, 3, "brick"),
      *[oval(x, y, 3.2, 3.2, "green") for x, y in ((30, 28), (37, 23), (58, 78), (66, 74), (74, 62))])
about("a_udon", "烏龍麵", "烏龍麵", "烏冬", "讚岐", "丸龜製麵", "udon", "うどん")

scene("a_soba", "Japan2", "竹簍上的蕎麥冷麵和一杯沾醬",
      bg("cream"),
      rect(0, 80, 100, 20, "brick"),
      line("M31 36Q37 32 43 36T55 36M25 44Q31 40 37 44T49 44T61 44M18 52Q24 48 30 52T42 52T54 52T66 52M12 60Q18 56 24 60T36 60T48 60T60 60T72 60", 5.6, "roof"),
      line("M34 30L46 24M40 33L52 32M44 24L48 36M36 24L42 35", 3.6, "green"),
      shape("M2 64H84Q80 84 60 84H26Q6 84 2 64Z", "yellow"), line("M3 65H83", 6, "orange"),
      line("M18 70L26 81M30 70L36 82M44 70V82M58 70L52 82M70 70L62 81", 2.6, "orange"),
      shape("M64 66H98Q97 92 90 94H72Q65 92 64 66Z", "night"), oval(81, 66, 17, 6.5, "night"), oval(81, 66, 12.5, 4, "sky"))
about("a_soba", "蕎麥冷麵", "蕎麥麵", "蕎麥冷麵", "蕎麥屋", "soba", "そば", "蕎麦")


scene("a_tempura", "Japan2", "炸蝦和蓮藕天婦羅",
      bg("night"),
      shape("M4 62L64 40L98 78L34 100Z", "cream"),
      oval(73, 68, 20, 18, "yellow"), oval(73, 68, 16, 14, "cream"),
      *[oval(n5(73 + 9 * math.cos(math.radians(a))), n5(68 + 8 * math.sin(math.radians(a))), 3, 2.8, "brown") for a in range(0, 360, 60)],
      oval(73, 68, 2.4, 2.2, "brown"),
      shape("M66 26Q62 12 72 3Q79 10 77 20Q86 14 95 20Q90 32 74 32Z", "brick"),
      shape("M62 20Q70 18 74 24Q82 28 78 36Q80 44 72 47Q72 56 64 58Q63 67 54 69Q52 78 43 79Q36 88 27 85Q16 88 13 78Q6 70 14 63Q14 54 23 52Q26 44 34 43Q36 34 45 34Q50 25 62 20Z", "orange"),
      shape("M60 28Q66 26 69 31Q68 40 58 46Q50 58 40 64Q32 74 24 74Q18 70 24 63Q34 56 40 48Q48 36 60 28Z", "yellow"),
      line("M56 36L62 40M44 48L50 53M32 60L38 66", 3.4, "orange"))
about("a_tempura", "天婦羅", "天婦羅", "天麩羅", "tempura", "天ぷら", "天丼")

scene("a_tonkatsu", "Japan2", "切好的炸豬排配高麗菜絲",
      bg("brick"),
      oval(50, 54, 47, 40, "cream"),
      oval(46, 31, 31, 14, "leaf"), line("M22 32Q30 22 40 28M34 24Q46 18 54 28M50 24Q62 22 70 32M30 36Q42 28 52 34", 2.5, "green"),
      shape("M78 26L92 40Q82 48 74 40Z", "yellow"),
      shape("M10 60Q8 42 30 42H68Q90 42 90 60Q90 80 66 80H32Q12 80 10 60Z", "orange"),
      *[oval(x, y, 1.8, 1.8, "yellow") for x, y in ((18, 54), (20, 68), (34, 49), (36, 74), (51, 48), (53, 74), (67, 49), (69, 74), (82, 56), (80, 70))],
      line("M12 62Q22 54 31 62T50 62T69 62T87 60", 7, "brown"),
      line("M30 41L26 81M48 41L44 81M66 41L62 81M81 44L78 78", 3.5, "cream"))
about("a_tonkatsu", "炸豬排", "炸豬排", "豬排", "勝博殿", "矢場", "tonkatsu", "とんかつ", "トンカツ", "豚カツ")

scene("a_unagi", "Japan2", "方盒裡的鰻魚飯",
      bg("yellow"),
      shape("M10 10H90Q96 10 96 16V84Q96 90 90 90H10Q4 90 4 84V16Q4 10 10 10Z", "roof"),
      rect(11, 17, 78, 66, "cream"),
      *[p for y in (20, 51.5) for p in (
          shape(f"M20 {y}H78Q86 {y} 86 {y + 7}V{y + 21}Q86 {y + 28} 78 {y + 28}H20Q14 {y + 24} 14 {y + 14}Q14 {y + 4} 20 {y}Z", "brown"),
          shape(f"M20 {y + 4}H78Q82 {y + 4} 82 {y + 8}V{y + 20}Q82 {y + 24} 78 {y + 24}H20Q18 {y + 20} 18 {y + 14}Q18 {y + 8} 20 {y + 4}Z", "brick"),
          line(f"M20 {y + 14}H81", 2.6, "brown"),
          line(f"M27 {y + 8.5}H42M56 {y + 8.5}H64M34 {y + 19.5}H40M52 {y + 19.5}H70", 3.4, "orange"))],
      shape("M50 38Q38 39 34 53Q48 58 50 46Q54 58 67 51Q62 38 50 38Z", "leaf"))
about("a_unagi", "鰻魚飯", "鰻魚", "蒲燒鰻", "unagi", "うなぎ", "鰻重", "ひつまぶし", "hitsumabushi")

scene("a_kaisendon", "Japan2", "鋪滿生魚片的海鮮丼",
      bg("sky"),
      oval(50, 52, 38, 14, "cream"),
      shape("M6 50Q2 24 24 14Q38 28 34 52Z", "green"), line("M22 24L20 48", 2.5, "leaf"),
      shape("M66 54L74 24L96 32L88 54Z", "orange"), line("M71 41L91 47M74 31L93 37", 3, "cream"),
      shape("M52 54L58 18L80 24L74 54Z", "orange"), line("M56 40L76 44M58 29L78 33", 3, "cream"),
      shape("M40 54L42 14L64 16L62 54Z", "brick"), line("M44 40L61 26M46 52L60 40", 2.6, "cream"),
      shape("M24 54L22 18L43 16L46 54Z", "brick"), line("M25 40L42 26M27 52L44 40", 2.6, "cream"),
      shape("M4 54H96Q94 80 68 88H32Q6 80 4 54Z", "night"), rect(34, 86, 32, 7, "night"),
      *[oval(x, y, 4.6, 4.6, "yellow") for x, y in ((36, 53), (45, 55), (54, 53), (40, 47), (49, 47), (63, 55), (58, 47))],
      line("M10 66Q18 58 26 66T42 66T58 66T74 66T90 66", 3.5, "sky"))
about("a_kaisendon", "海鮮丼", "海鮮丼", "生魚片丼", "鮪魚丼", "散壽司", "kaisendon", "海鮮どんぶり", "二條市場", "のっけ丼")

# ---------- 小吃 ----------

scene("a_takoyaki", "Japan2", "一盒淋了醬的章魚燒",
      bg("green"),
      *[p for x, y in ((28, 40), (72, 40), (50, 37), (17, 57), (50, 57), (83, 57))
        for p in (oval(x, y, 16, 16, "orange"),
                  shape(f"M{x - 15} {y - 4}Q{x - 11} {y - 17} {x} {y - 17}Q{x + 11} {y - 17} {x + 15} {y - 4}Q{x + 10} {y + 3} {x + 5} {y - 2}Q{x} {y - 6} {x - 5} {y + 1}Q{x - 11} {y + 4} {x - 15} {y - 4}Z", "brown"),
                  line(f"M{x - 9} {y - 6}L{x - 4} {y - 12}L{x + 1} {y - 7}L{x + 6} {y - 12}L{x + 10} {y - 6}", 2.8, "cream"))],
      line("M50 40L64 6", 3, "cream"),
      shape("M0 62H100L86 90H14Z", "cream"), shape("M0 62H100L97 68H3Z", "yellow"))
about("a_takoyaki", "章魚燒", "章魚燒", "章魚小丸子", "takoyaki", "たこ焼き", "たこ焼")

scene("a_yakitori", "Japan2", "盤子上的三串烤雞串",
      bg("brown"),
      shape("M10 22H90Q96 22 96 28V72Q96 78 90 78H10Q4 78 4 72V28Q4 22 10 22Z", "sky"),
      *[p for x in (22, 50, 78) for p in (
          line(f"M{x} 8V94", 3.5, "yellow"),
          line(f"M{x - 5} 24H{x + 5}M{x - 5} 48H{x + 5}M{x - 5} 72H{x + 5}", 14, "brick"),
          line(f"M{x - 6} 36H{x + 6}M{x - 6} 60H{x + 6}", 8, "green"),
          line(f"M{x - 5} 22H{x + 1}M{x - 5} 46H{x + 1}M{x - 5} 70H{x + 1}", 3, "orange"))])
about("a_yakitori", "烤雞串", "烤雞串", "雞肉串", "串燒", "串炸", "yakitori", "kushikatsu", "焼き鳥", "焼鳥", "串カツ")

scene("a_gyudon", "Japan2", "放了生蛋黃的牛丼",
      bg("orange"),
      oval(50, 50, 40, 14, "cream"),
      shape("M10 54Q8 36 26 34Q34 20 50 22Q66 20 74 34Q92 36 90 54Z", "brown"),
      line("M18 46Q26 36 34 44M28 34Q38 26 44 34M66 34Q74 32 80 44M62 46Q70 40 76 50", 4, "brick"),
      line("M20 52Q28 46 34 52M70 40Q76 40 80 48", 3, "cream"),
      oval(50, 38, 18, 11, "cream"), oval(50, 35, 10, 8.5, "yellow"),
      shape("M6 54H94Q92 80 68 88H32Q8 80 6 54Z", "cream"), rect(35, 87, 30, 7, "cream"),
      line("M16 58L22 76M28 58L32 82M40 58L42 84M60 58L58 84M72 58L68 82M84 58L78 76M50 58V84", 3.5, "night"),
      line("M7 56H93", 4, "night"))
about("a_gyudon", "牛丼", "牛丼", "牛肉丼", "吉野家", "すき家", "gyudon", "sukiya", "yoshinoya")

scene("a_curry", "Japan2", "一半白飯一半咖哩的日式咖哩飯",
      bg("sky"),
      oval(50, 53, 47, 40, "night"), oval(50, 51, 40, 33, "cream"),
      shape("M46 18Q90 16 90 51Q90 84 50 84Q38 84 32 80Q46 72 44 60Q42 50 50 42Q56 32 46 18Z", "brown"),
      shape("M60 30L74 28L76 40L63 42Z", "orange"), shape("M56 62L68 58L72 70L60 73Z", "orange"),
      shape("M72 48L84 46L83 58L73 58Z", "yellow"), shape("M50 48L60 46L61 55L52 57Z", "yellow"),
      *[oval(x, y, 2.8, 2.8, "leaf") for x, y in ((68, 50), (76, 66), (49, 71), (55, 36), (80, 38))],
      *[oval(x, y, 4, 3, "brick") for x, y in ((22, 44), (28, 38), (28, 47))])
about("a_curry", "日式咖哩飯", "日式咖哩", "咖哩飯", "湯咖哩", "curry rice", "soup curry", "カレー", "スープカレー")

scene("a_omurice", "Japan2", "淋上番茄醬的蛋包飯",
      bg("leaf"),
      rect(0, 80, 100, 20, "brown"),
      oval(50, 74, 48, 17, "cream"),
      oval(83, 58, 9, 9, "brick"), oval(16, 60, 8, 8, "green"), oval(24, 54, 8, 8, "green"),
      shape("M10 66Q18 28 50 26Q82 28 90 66Q74 80 50 80Q26 80 10 66Z", "orange"),
      shape("M10 65Q18 28 50 26Q82 28 90 65Q72 73 50 73Q28 73 10 65Z", "yellow"),
      line("M28 58Q32 38 40 48T52 50T64 50T72 58", 7.5, "brick"))
about("a_omurice", "蛋包飯", "蛋包飯", "omurice", "オムライス")

scene("a_sukiyaki", "Japan2", "鐵鍋壽喜燒和一碗生蛋",
      bg("yellow"),
      line("M8 44Q44 -20 80 44", 4.5, "roof"),
      oval(44, 54, 42, 38, "roof"), oval(44, 53, 35, 31, "brown"),
      line("M44 30Q50 24 56 31T68 34M46 41Q54 35 60 42T72 45", 9, "brick"), line("M46 29Q51 27 56 33M49 41Q55 38 60 44", 2.2, "cream"),
      shape("M16 48L28 42L34 53L22 59Z", "cream"), shape("M27 62L39 56L45 67L33 73Z", "cream"),
      line("M20 51L28 47M31 65L39 61", 2.5, "orange"),
      line("M26 34L34 30M32 40L40 36", 6.5, "leaf"),
      oval(56, 60, 10, 10, "orange"), line("M50 60H62M56 54V66", 3, "cream"),
      oval(80, 78, 18, 17, "night"), oval(80, 77, 13.5, 12.5, "cream"), oval(80, 77, 7, 7, "orange"))
about("a_sukiyaki", "壽喜燒", "壽喜燒", "壽喜鍋", "sukiyaki", "すき焼き", "すきやき", "今半")

scene("a_shabu", "Japan2", "銅鍋涮涮鍋和夾起的肉片",
      bg("leaf"),
      line("M20 34Q14 27 20 20T20 8M34 34Q28 27 34 20T34 8", 4, "cream"),
      oval(50, 50, 42, 11, "yellow"), oval(50, 50, 36, 7.5, "cream"),
      shape("M43 52L47 18H57L61 52Z", "orange"), oval(52, 18, 6.5, 3, "brown"),
      line("M74 24Q68 32 74 39T74 53", 12, "brick"), line("M72 26Q67 33 73 40T73 52", 3, "cream"),
      line("M68 24L98 6M70 29L99 14", 3.2, "brown"),
      shape("M8 50Q30 61 50 61Q70 61 92 50Q90 74 66 80H34Q10 74 8 50Z", "orange"),
      line("M16 63Q34 70 50 70Q66 70 84 63", 3, "yellow"),
      shape("M36 79H64L72 94H28Z", "brick"), rect(43, 85, 14, 9, "brown"))
about("a_shabu", "涮涮鍋", "涮涮鍋", "shabu", "しゃぶしゃぶ", "しゃぶ葉", "溫野菜")

scene("a_kaiseki", "Japan2", "漆盤上一道道的懷石料理",
      bg("cream"),
      shape("M10 8H90Q94 8 94 12V88Q94 92 90 92H10Q6 92 6 88V12Q6 8 10 8Z", "night"),
      shape("M14 16H50V44H14Z", "sky"), line("M22 36L30 24M32 37L40 25", 8, "orange"), oval(44, 38, 4, 4, "green"),
      oval(72, 32, 17, 17, "brick"), ring(72, 32, 11, 11, 2.5, "yellow"), oval(72, 32, 4, 4, "yellow"),
      shape("M12 66Q26 46 52 58Q46 84 18 84Q10 78 12 66Z", "green"), line("M18 78Q30 68 46 62", 2.5, "leaf"),
      rect(22, 62, 10, 10, "yellow"), rect(33, 66, 10, 10, "yellow"),
      shape("M58 58H88L84 82H62Z", "cream"), oval(73, 67, 8, 6, "brick"), oval(66, 73, 4, 4, "leaf"), oval(80, 74, 4, 4, "orange"))
about("a_kaiseki", "懷石料理", "懷石", "會席料理", "割烹", "料亭", "kaiseki", "kappo", "会席")

scene("a_bento", "Japan2", "分格的便當",
      bg("orange"),
      shape("M10 12H90Q96 12 96 18V74Q96 80 90 80H10Q4 80 4 74V18Q4 12 10 12Z", "brown"),
      rect(10, 18, 38, 56, "cream"), oval(29, 46, 9, 9, "brick"),
      *[oval(x, y, 1.6, 1.6, "brown") for x, y in ((17, 26), (28, 28), (40, 25), (16, 40), (42, 42), (17, 62), (30, 66), (41, 60))],
      rect(53, 18, 37, 26, "leaf"), rect(57, 24, 13, 15, "yellow"), rect(73, 24, 13, 15, "yellow"), line("M60 31H67M76 31H83", 2.5, "orange"),
      rect(53, 49, 37, 25, "sky"), line("M60 56L74 66", 11, "orange"), line("M60 60L65 53M68 66L73 59", 2.5, "cream"),
      oval(80, 57, 6, 6, "green"), oval(85, 64, 5, 5, "green"), oval(77, 65, 4, 4, "green"),
      line("M8 88H92M8 94H92", 3.2, "brick"))
about("a_bento", "便當", "便當", "駅弁", "鐵路便當", "bento", "ekiben", "弁当")

TRI = "M0 -26L28 22L-28 22Z"
scene("a_onigiri", "Japan2", "包海苔的飯糰和烤飯糰",
      bg("green"),
      rect(0, 80, 100, 20, "brown"), oval(50, 82, 48, 10, "sky"),
      shape(put(TRI, 67, 44, 8), "orange"), line(put(TRI, 67, 44, 8), 14, "orange"),
      line(put("M-6 -18L10 -10M2 -2L20 6M12 12L28 20", 67, 44, 8), 4, "brown"),
      shape(put(TRI, 36, 54), "cream"), line(put(TRI, 36, 54), 14, "cream"),
      shape("M23 54H49V83H23Z", "roof"),
      oval(80, 80, 9, 5, "yellow"), oval(88, 74, 8, 5, "yellow"))
about("a_onigiri", "飯糰", "飯糰", "御飯糰", "onigiri", "おにぎり", "おむすび")

scene("a_dango", "Japan2", "兩串三色糰子",
      bg("night"),
      oval(50, 82, 46, 14, "sky"), oval(50, 80, 36, 9, "cream"),
      *[p for dx, dy in ((0, 0), (33, 5)) for p in (
          line(f"M{13 + dx} {90 + dy}L{56 + dx} {8 + dy}", 3.5, "yellow"),
          oval(27 + dx, 63 + dy, 14, 14, "leaf"), oval(39 + dx, 40 + dy, 14, 14, "cream"), oval(50 + dx, 18 + dy, 14, 14, "brick"),
          line(f"M{44 + dx} {15 + dy}Q{46 + dx} {10 + dy} {50 + dx} {9 + dy}", 3, "orange"))])
about("a_dango", "三色糰子", "三色糰子", "糰子", "丸子串", "dango", "だんご", "団子")

FISH = "M5 52Q12 24 42 24Q64 25 75 42L95 24Q88 52 95 80L75 62Q64 79 42 80Q12 80 5 52Z"
scene("a_taiyaki", "Japan2", "鯛魚燒",
      bg("sky"),
      rect(0, 84, 100, 16, "cream"),
      line(FISH, 7, "brick"), shape(FISH, "orange"),
      line("M30 32Q40 52 30 72", 4, "brown"),
      line("M44 36Q51 42 44 49M44 54Q51 60 44 67M56 40Q63 46 56 53M56 55Q62 60 56 66M68 46Q74 52 68 58", 3.2, "brown"),
      line("M82 42L89 36M84 52H89M82 62L89 68", 3, "brown"),
      oval(19, 45, 5, 5, "cream"), oval(19, 45, 2.6, 2.6, "brown"), line("M8 58Q13 61 17 59", 3, "brown"))
about("a_taiyaki", "鯛魚燒", "鯛魚燒", "taiyaki", "たい焼き", "鯛焼き")

scene("a_kakigori", "Japan2", "藍色糖漿的刨冰",
      bg("brick"),
      line("M70 40L88 12", 6, "yellow"),
      shape("M10 60Q6 48 18 44Q16 32 28 30Q32 16 42 13Q50 2 58 13Q68 16 72 30Q84 32 82 44Q94 48 90 60Z", "cream"),
      shape("M25 32Q30 28 32 24Q35 15 42 13Q50 2 58 13Q65 15 68 24Q70 28 75 32Q78 46 69 43Q63 36 61 50Q56 58 51 47Q46 36 42 48Q37 58 33 44Q24 46 25 32Z", "sky"),
      shape("M14 60H86L72 94H28Z", "cream"), line("M12 60H88", 6, "night"),
      line("M23 74Q30 68 37 74T51 74T65 74T77 74M28 84Q34 78 40 84T52 84T64 84", 3.5, "night"))
about("a_kakigori", "刨冰", "刨冰", "kakigori", "かき氷", "shaved ice")

scene("a_sake", "Japan2", "一瓶清酒和小酒杯",
      bg("yellow"),
      rect(0, 80, 100, 20, "brown"),
      shape("M28 12H54Q50 28 60 40Q72 56 66 88H16Q10 56 22 40Q32 28 28 12Z", "cream"), oval(41, 12, 13, 4.5, "roof"),
      line("M33 28H49", 4, "night"), shape("M13.4 56H68.6Q69.5 65 68.6 74H13.4Q12.5 65 13.4 56Z", "night"),
      line("M20 67Q26 60 32 67T44 67T56 67", 3, "sky"),
      shape("M66 70H96Q95 88 88 92H74Q67 88 66 70Z", "cream"), oval(81, 70, 15, 5.5, "cream"), oval(81, 70, 11.5, 3.6, "sky"),
      line("M70 80Q81 85 92 80", 3, "night"))
about("a_sake", "清酒", "清酒", "日本酒", "酒藏", "酒造", "sake brewery", "酒蔵")

# ---------- 街上 ----------

scene("a_conbini", "Japan2", "晚上亮著燈的便利商店",
      bg("night"),
      oval(84, 14, 7, 7, "yellow"),
      rect(4, 28, 92, 60, "cream"),
      rect(4, 34, 92, 6, "sky"), rect(4, 40, 92, 5, "orange"),
      rect(9, 50, 82, 34, "yellow"),
      rect(12, 62, 22, 4, "brown"), rect(12, 75, 22, 4, "brown"), rect(66, 62, 22, 4, "brown"), rect(66, 75, 22, 4, "brown"),
      *[rect(x, y, 5, 7, c) for x, y, c in ((13, 55, "brick"), (20, 55, "green"), (27, 55, "sky"), (13, 68, "sky"), (20, 68, "brick"), (27, 68, "green"),
                                            (67, 55, "green"), (74, 55, "brick"), (81, 55, "sky"), (67, 68, "brick"), (74, 68, "sky"), (81, 68, "green"))],
      rect(38, 50, 24, 38, "roof"), rect(40.5, 53, 8, 35, "sky"), rect(51.5, 53, 8, 35, "sky"),
      rect(0, 88, 100, 12, "roof"), line("M20 100L26 91M50 100V91M80 100L74 91", 3, "cream"))
about("a_conbini", "便利商店", "便利商店", "超商", "convenience store", "コンビニ", "FamilyMart", "7-Eleven", "LAWSON")

scene("a_yatai", "Japan2", "掛布簾、擺板凳的路邊屋台",
      bg("orange"),
      rect(0, 88, 100, 12, "roof"),
      rect(12, 26, 76, 40, "yellow"), rect(10, 24, 5, 66, "brown"), rect(85, 24, 5, 66, "brown"),
      shape("M46 64V52H68V64Z", "roof"), line("M52 48Q49 45 52 42M61 48Q58 45 61 42", 2.5, "cream"), rect(74, 48, 6, 16, "green"),
      *[rect(x, 24, 15.5, 17, "night") for x in (15, 33, 51, 69)], rect(15, 24, 70, 5, "night"),
      shape("M2 26L14 8H86L98 26Z", "brown"),
      rect(4, 62, 92, 7, "brown"), rect(12, 69, 76, 17, "brick"),
      *[p for x in (26, 50, 74) for p in (line(f"M{x - 6} 80L{x - 8} 95M{x + 6} 80L{x + 8} 95", 3, "cream"), rect(x - 10, 75, 20, 6, "cream"))],
      oval(24, 50, 9, 11, "brick"), rect(20, 38, 8, 3, "brown"), rect(20, 60, 8, 3, "brown"), line("M17 47H31M17 53H31", 2, "yellow"))
about("a_yatai", "屋台", "屋台", "yatai")

scene("a_shinkansen", "Japan2", "長鼻子的新幹線",
      bg("sky"),
      oval(78, 60, 60, 26, "leaf"), oval(10, 66, 40, 18, "green"),
      rect(0, 80, 100, 20, "roof"), rect(0, 86, 100, 4, "cream"),
      shape("M104 32H66Q46 33 30 50Q10 60 2 74Q0 82 10 82H104Z", "cream"),
      shape("M64 38H52Q44 43 38 51H60Q64 51 64 46Z", "night"),
      rect(72, 42, 9, 9, "night"), rect(86, 42, 9, 9, "night"),
      shape("M4 71Q30 60 104 60V67Q34 67 2 76Z", "night"), oval(20, 66, 5, 2.6, "yellow"),
      line("M10 82H100", 4, "brown"))
about("a_shinkansen", "新幹線", "新幹線", "shinkansen", "bullet train")

scene("a_ryokan", "Japan2", "榻榻米和室",
      bg("cream"),
      rect(0, 0, 100, 8, "brown"),
      rect(6, 8, 88, 46, "brown"),
      rect(9, 11, 25, 40, "cream"), rect(66, 11, 25, 40, "cream"), rect(36, 11, 28, 40, "sky"),
      oval(52, 32, 13, 11, "green"), rect(50, 38, 4, 13, "brown"), shape("M36 51V45Q50 38 64 46V51Z", "leaf"), rect(36, 51, 28, 3, "brown"),
      line("M21.5 11V51M9 24H34M9 37H34M78.5 11V51M66 24H91M66 37H91", 2.2, "brown"),
      rect(0, 54, 100, 46, "leaf"), line("M30 54L12 100M70 54L88 100M0 74H100", 3, "green"),
      oval(14, 84, 13, 7, "night"), oval(86, 84, 13, 7, "night"),
      rect(30, 76, 5, 16, "brown"), rect(65, 76, 5, 16, "brown"), rect(22, 70, 56, 8, "brick"),
      oval(46, 64, 8, 6.5, "roof"), line("M53 63L58 60", 3, "roof"), rect(62, 63, 7, 7, "cream"))
about("a_ryokan", "榻榻米和室旅館", "和室", "日式旅館", "溫泉旅館", "榻榻米", "ryokan", "tatami")

# ---------- 風景與老地方 ----------

scene("a_zen", "Japan2", "耙出水紋的枯山水庭園",
      bg("cream"),
      rect(0, 0, 100, 20, "leaf"), oval(16, 8, 20, 12, "green"), oval(54, 6, 18, 12, "green"), oval(90, 9, 18, 12, "green"),
      rect(0, 20, 100, 11, "orange"), rect(0, 16, 100, 6, "roof"),
      line("M0 38H100M0 46H100M0 54H100M0 62H100M0 70H100M0 78H100M0 86H100M0 94H100", 2, "sky"),
      oval(34, 62, 35, 24, "cream"), ring(34, 62, 34, 23, 2.4, "sky"), ring(34, 62, 27.5, 17.5, 2.4, "sky"),
      oval(82, 82, 24, 17, "cream"), ring(82, 82, 23, 16, 2.4, "sky"), ring(82, 82, 17, 11, 2.4, "sky"),
      oval(34, 67, 21, 8, "green"), shape("M18 66Q18 40 30 34Q40 38 42 52Q50 50 52 66Z", "roof"),
      oval(82, 85, 11, 5, "green"), shape("M73 84Q74 70 82 70Q91 72 91 84Z", "roof"))
about("a_zen", "枯山水庭園", "枯山水", "龍安寺", "石庭", "zen garden", "日本庭園")

scene("a_kinkaku", "Japan2", "池塘邊的金色樓閣",
      bg("sky"),
      oval(18, 58, 34, 26, "green"), oval(86, 60, 30, 24, "green"),
      rect(0, 72, 100, 28, "night"),
      rect(24, 58, 52, 14, "cream"), line("M27 58V72M42 58V72M58 58V72M73 58V72", 3, "brown"),
      rect(24, 42, 52, 14, "yellow"), rect(32, 46, 10, 10, "brown"), rect(58, 46, 10, 10, "brown"), rect(45, 46, 10, 10, "brown"),
      rect(19, 55, 62, 4, "orange"),
      shape("M10 43Q26 40 34 31H66Q74 40 90 43Z", "roof"),
      rect(36, 20, 28, 12, "yellow"), rect(46, 23, 8, 9, "brown"), rect(32, 30, 36, 3, "orange"),
      shape("M24 21Q40 18 50 8Q60 18 76 21Z", "roof"),
      shape("M50 10L48 4L42 2L50 0L56 3L52 5Z", "yellow"),
      rect(18, 71, 64, 4, "roof"),
      line("M30 81H70M38 88H62M44 95H56", 4, "yellow"), line("M8 84H18M82 90H92", 3, "sky"))
about("a_kinkaku", "金閣型樓閣與池", "金閣", "銀閣", "鹿苑寺", "慈照寺", "kinkaku", "ginkaku", "golden pavilion")

scene("a_slope", "Japan2", "兩旁木造老屋的石板坡道",
      bg("yellow"),
      line("M50 18V6", 2.5, "brown"),
      *[p for i, y in enumerate((22, 32, 42)) for p in (rect(43 - i, y, 14 + i * 2, 9, "brick"), roof(34 - i * 2, y + 1, 32 + i * 4, 6, 9, "roof"))],
      shape("M36 52H64L104 100H-4Z", "cream"),
      line("M33 57H67M28 64H72M21 72H79M12 82H88M2 93H98", 2, "roof"),
      shape("M0 26L36 44V54L0 96Z", "brown"), shape("M100 26L64 44V54L100 96Z", "brown"),
      shape("M4 50L16 53V68L4 78Z", "orange"), shape("M96 50L84 53V68L96 78Z", "orange"),
      line("M10 51V73M90 51V73", 2.2, "brown"),
      shape("M-2 14L42 40L38 48L-2 34Z", "roof"), shape("M102 14L58 40L62 48L102 34Z", "roof"),
      oval(26, 56, 4.5, 6, "brick"), oval(74, 56, 4.5, 6, "brick"))
about("a_slope", "石板坡老街", "二年坂", "三年坂", "二寧坂", "產寧坂", "石板坡", "神樂坂", "ninenzaka", "sannenzaka", "産寧坂")

scene("a_crossing", "Japan2", "夜裡霓虹燈下的大路口",
      bg("night"),
      rect(0, 12, 24, 36, "brown"), rect(27, 2, 22, 46, "brick"), rect(52, 14, 20, 32, "brown"), rect(75, 5, 25, 42, "sky"),
      rect(4, 17, 16, 9, "orange"), rect(4, 30, 16, 4, "sky"), rect(31, 7, 14, 16, "yellow"), rect(31, 27, 14, 6, "cream"),
      rect(56, 19, 12, 8, "leaf"), rect(56, 30, 12, 4, "yellow"), rect(80, 10, 15, 14, "night"), rect(80, 28, 15, 6, "orange"),
      rect(0, 38, 100, 62, "roof"),
      *[rect(x - 11, 43 + i * 7.6, 22, 4.8, "cream") for i in range(5) for x in (15 + i * 17.5, 85 - i * 17.5)],
      *[shape(f"M{x} 84H{x + 9}L{x + 9 + d} 100H{x + d}Z", "cream") for x, d in ((4, -4), (21, -2.5), (38, -1), (54, 1), (71, 2.5), (88, 4))])
about("a_crossing", "大路口夜景", "澀谷十字路口", "涉谷十字路口", "十字路口", "全向交叉", "shibuya crossing", "shibuya scramble", "スクランブル交差点")


def capsule(x, y, r, ink, deg=0):
    top = put("M-1 0Q-1 -0.55 -0.707 -0.707Q-0.4 -1 0 -1Q0.4 -1 0.707 -0.707Q1 -0.55 1 0Z", x, y, deg, r)
    return [oval(x, y, r, r, "cream"), shape(top, ink)]


scene("a_gacha", "Japan2", "裝滿扭蛋的扭蛋機",
      bg("yellow"),
      shape("M18 4H82Q86 4 86 8V94H14V8Q14 4 18 4Z", "brick"),
      rect(20, 10, 60, 38, "night"),
      *[p for x, y, c, d in ((29, 39, "orange", 20), (46, 39, "sky", -30), (63, 39, "green", 10), (72, 31, "brick", 40),
                             (37, 25, "leaf", -15), (55, 24, "yellow", 30)) for p in capsule(x, y, 8.6, c, d)],
      rect(20, 53, 60, 35, "cream"),
      oval(38, 70, 13, 13, "roof"), line(put("M-8 0L8 0", 38, 70, -35), 6, "yellow"),
      shape("M58 88V68Q58 62 66 62Q74 62 74 68V88Z", "brown"),
      *capsule(66, 87, 9, "sky", 15))
about("a_gacha", "扭蛋機", "扭蛋", "gacha", "gashapon", "ガチャ")

scene("a_claw", "Japan2", "裝滿玩偶的夾娃娃機",
      bg("leaf"),
      rect(12, 4, 76, 92, "brick"), rect(18, 18, 64, 46, "night"),
      *[oval(x, 11, 3, 3, "yellow") for x in (22, 36, 50, 64, 78)],
      line("M44 18V29", 4, "cream"), oval(44, 30, 6, 4, "cream"), line("M40 32Q32 38 38 46M48 32Q56 38 50 46M44 32V42", 3.5, "cream"),
      oval(28, 58, 10, 10, "yellow"), oval(21, 48, 4, 4, "yellow"), oval(35, 48, 4, 4, "yellow"),
      oval(50, 59, 11, 9, "sky"), line("M46 50V43M54 50V43", 5, "sky"),
      oval(70, 57, 11, 11, "orange"), oval(62, 47, 4, 4, "orange"), oval(78, 47, 4, 4, "orange"), oval(70, 60, 5, 5, "cream"),
      rect(12, 64, 76, 6, "yellow"), rect(18, 75, 24, 16, "brown"),
      line("M58 84V76", 4, "cream"), oval(58, 74, 5, 5, "sky"), rect(50, 84, 32, 4, "cream"), oval(74, 80, 5, 4, "yellow"))
about("a_claw", "夾娃娃機", "夾娃娃", "娃娃機", "crane game", "claw machine", "クレーンゲーム", "UFOキャッチャー", "ufo catcher")


def flower(x, y, r, ink, core):
    return [oval(n5(x + r * .62 * math.cos(math.radians(a))), n5(y + r * .62 * math.sin(math.radians(a))), n5(r * .46), n5(r * .46), ink)
            for a in (-90, -18, 54, 126, 198)] + [oval(x, y, n5(r * .28), n5(r * .28), core)]


scene("a_kimono", "Japan2", "展開掛著的一件和服",
      bg("cream"),
      line("M4 13H96", 5, "brown"),
      shape("M34 12H66L96 16V60H73V96H27V60H4V16Z", "night"),
      line("M27 34V60M73 34V60", 2.5, "cream"),
      shape("M40 10H60L50 48Z", "cream"), line("M39 11L52 46M61 11L48 46", 6, "brick"),
      rect(27, 46, 46, 16, "orange"), rect(27, 52, 46, 4, "yellow"),
      *flower(15, 46, 10, "cream", "yellow"), *flower(86, 30, 9, "brick", "yellow"), *flower(86, 50, 8, "cream", "yellow"),
      *flower(40, 80, 11, "brick", "yellow"), *flower(61, 84, 9, "cream", "yellow"), *flower(14, 27, 7, "brick", "yellow"))
about("a_kimono", "和服", "和服", "浴衣", "kimono", "yukata", "着物")


def carp(x, y, s, ink):
    return [shape(put("M0 0Q24 -5 48 1Q60 3 76 -6L67 9L76 24Q60 15 48 18Q24 23 0 18Z", x, y, 0, s), ink),
            line(put("M22 1Q28 9 22 17M33 1Q39 9 33 18M44 2Q50 9 44 17M66 3L58 7M66 15L58 11", x, y, 0, s), 2.6, "cream"),
            oval(n5(x + 11 * s), n5(y + 8 * s), n5(5 * s), n5(5 * s), "cream"), oval(n5(x + 11 * s), n5(y + 8 * s), n5(2.6 * s), n5(2.6 * s), "brown")]


scene("a_koinobori", "Japan2", "風裡的三條鯉魚旗",
      bg("sky"),
      oval(60, 104, 80, 20, "green"),
      line("M12 10V100", 4, "brown"), oval(12, 8, 5, 5, "yellow"),
      line("M12 18H20M12 44H20M12 67H20", 2, "brown"),
      *carp(18, 12, 1.02, "night"), *carp(18, 38, .9, "brick"), *carp(18, 61, .76, "orange"))
about("a_koinobori", "鯉魚旗", "鯉魚旗", "koinobori", "こいのぼり", "鯉のぼり")


def burst(x, y, r, ink, tip, count=12):
    rays = "".join(put(f"M0 {n(-r * .38)}L0 {n(-r * .78)}", x, y, i * 360 / count) for i in range(count))
    dots = [oval(n5(x + r * math.sin(math.radians(i * 360 / count))), n5(y - r * math.cos(math.radians(i * 360 / count))), n5(r * .08 + .6), n5(r * .08 + .6), tip)
            for i in range(count)]
    return [line(rays, round(r * .06 + 1.6, 1), ink), *dots, oval(x, y, n5(r * .14), n5(r * .14), tip)]


scene("a_hanabi", "Japan2", "河邊的大煙火",
      bg("night"),
      *burst(35, 35, 29, "yellow", "orange", 14), *burst(82, 20, 14, "brick", "cream", 10), *burst(82, 57, 13, "sky", "cream", 10),
      line("M35 82V70", 2, "orange"),
      rect(0, 80, 100, 20, "roof"), shape("M0 80V74L10 70L22 76L34 78H60L74 74L88 77L100 72V80Z", "brown"),
      line("M26 87H50M32 94H44M72 88H86", 3, "yellow"))
about("a_hanabi", "花火大會", "花火大會", "煙火", "花火大会", "hanabi", "fireworks")


def lavender(x, y, h, deg=0):
    out = [line(put(f"M0 0L0 {n(-h)}", x, y, deg), 2.6, "green")]
    for i in range(6):
        px, py = map(float, put(f"0 {n(-h - 2 + i * 6)}", x, y, deg).split())
        out.append(oval(px, py, (3.5, 5, 6, 6.5, 6.5, 5.5)[i], 3.6, "night"))
    return out


scene("a_lavender", "Japan2", "一壟一壟的薰衣草田",
      bg("yellow"),
      oval(24, 46, 40, 12, "green"), oval(82, 46, 34, 9, "green"),
      rect(24, 30, 14, 12, "brick"), roof(21, 31, 20, 8, 6, "brown"),
      rect(0, 44, 100, 56, "leaf"),
      *[shape(f"M{a} 45H{b}L{d} 100H{c}Z", "night") for a, b, c, d in ((46, 50, 40, 62), (34, 38, 0, 24), (22, 26, -46, -14), (58, 62, 78, 100), (70, 74, 118, 142), (10, 14, -90, -55), (82, 86, 156, 180))],
      shape("M56 100Q56 70 62 44H100V100Z", "leaf"),
      *lavender(76, 100, 88, 0), *lavender(68, 100, 74, -9), *lavender(86, 100, 78, 7))
about("a_lavender", "薰衣草田", "薰衣草", "富良野", "富田農場", "lavender", "ラベンダー")

scene("a_shisa", "Japan2", "紅瓦屋頂上的風獅爺",
      bg("sky"),
      line("M70 78Q94 78 88 58Q82 48 77 58", 9, "orange"),
      rect(0, 82, 100, 18, "brick"), line("M8 88V100M25 88V100M42 88V100M59 88V100M76 88V100M93 88V100", 6, "cream"), rect(0, 80, 100, 6, "brown"),
      shape("M27 82Q26 54 50 54Q74 54 73 82Z", "brick"),
      line("M35 66V78M65 66V78", 13, "brick"), line("M29 80H41M59 80H71", 7, "orange"),
      *[p for a in range(20, 360, 40) if a != 180 for x, y in ((n5(50 + 28 * math.sin(math.radians(a))), n5(36 - 26 * math.cos(math.radians(a)))),)
        for p in (oval(x, y, 10.5, 10.5, "orange"), ring(x, y, 4.5, 4.5, 2.4, "brown"))],
      shape("M24 34Q24 12 50 12Q76 12 76 34L80 46Q78 64 50 64Q22 64 20 46Z", "brick"),
      line("M30 24L45 29M70 24L55 29", 6, "yellow"),
      oval(38, 34, 6.5, 6.5, "cream"), oval(62, 34, 6.5, 6.5, "cream"), oval(39, 35, 3, 3, "brown"), oval(61, 35, 3, 3, "brown"),
      oval(45, 42, 5, 4, "yellow"), oval(55, 42, 5, 4, "yellow"),
      shape("M26 47Q50 51 74 47Q73 61 50 61Q27 61 26 47Z", "brown"),
      rect(38, 49.5, 24, 4, "cream"), shape("M30 48L37 49L34 57Z", "cream"), shape("M70 48L63 49L66 57Z", "cream"))
about("a_shisa", "風獅爺", "風獅爺", "shisa", "シーサー")

scene("a_daruma", "Japan2", "紅色的達摩不倒翁",
      bg("leaf"),
      rect(0, 84, 100, 16, "brown"),
      shape("M50 6C82 6 94 32 92 58C91 82 74 94 50 94C26 94 9 82 8 58C6 32 18 6 50 6Z", "brick"),
      shape("M50 24C58 18 76 22 78 40C79 56 66 64 50 64C34 64 21 56 22 40C24 22 42 18 50 24Z", "cream"),
      line("M29 36Q34 27 45 33M71 36Q66 27 55 33", 6, "brown"),
      oval(37, 46, 7, 7, "roof"), oval(37, 46, 4.6, 4.6, "cream"), oval(63, 46, 7, 7, "roof"),
      line("M44 56H56", 3.5, "brown"),
      line("M20 68Q30 84 42 76M80 68Q70 84 58 76M50 72V86M44 86H56", 4, "yellow"))
about("a_daruma", "達摩", "達摩", "不倒翁", "勝尾寺", "daruma", "だるま", "ダルマ")


def maple(x, y, r, deg, ink, vein):
    lobes = ((-126, .5), (-80, .82), (-40, .94), (0, 1), (40, .94), (80, .82), (126, .5))

    def at(a, k): return f"{n(r * k * math.sin(math.radians(a)))} {n(-r * k * math.cos(math.radians(a)))}"
    d = "M" + at(180, .16)
    for i, (a, k) in enumerate(lobes):
        w = 13 if k > .6 else 20
        d += f"L{at(a - w, k * .7)}L{at(a, k)}L{at(a + w, k * .7)}"
        if i < 6:
            d += f"L{at((a + lobes[i + 1][0]) / 2, .46)}"
    veins = "".join(f"M0 0L{at(a, k * .68)}" for a, k in lobes)
    return [line(put(f"M0 0L{n(-r * .08)} {n(r * .8)}", x, y, deg), round(r * .07 + 1, 1), "brown"),
            shape(put(d + "Z", x, y, deg), ink), line(put(veins, x, y, deg), round(r * .025 + 1, 1), vein)]


scene("a_momiji", "Japan2", "三片轉紅的楓葉",
      bg("sky"),
      *maple(79, 23, 20, 30, "yellow", "orange"), *maple(78, 72, 31, -35, "orange", "cream"), *maple(38, 46, 44, -12, "brick", "orange"))
about("a_momiji", "紅葉", "紅葉", "賞楓", "momiji", "autumn leaves", "もみじ")

scene("a_soda", "Japan2", "放了冰淇淋和櫻桃的奶油蘇打",
      bg("orange"),
      rect(0, 86, 100, 14, "brown"),
      line("M38 40L28 8", 6, "brick"),
      oval(53, 30, 20, 17, "cream"),
      oval(60, 13, 7, 7, "brick"), line("M60 8Q62 2 70 3", 2.5, "brown"),
      shape("M26 34H76L68 84Q68 90 62 90H40Q34 90 34 84Z", "cream"),
      shape("M31 42H71L64.5 82Q64 86 60 86H42Q38 86 37.5 82Z", "green"),
      shape("M31 42H71L70 48H32Z", "leaf"), rect(40, 54, 10, 10, "leaf"), rect(52, 62, 9, 9, "leaf"),
      *[oval(x, y, 2, 2, "cream") for x, y in ((43, 74), (55, 78), (58, 54), (47, 80))])
about("a_soda", "喫茶店奶油蘇打", "喫茶店", "純喫茶", "奶油蘇打", "哈密瓜蘇打", "kissaten", "cream soda", "喫茶", "クリームソーダ")


# ---------- 預覽 ----------

def svg(pieces):
    from build import svg_piece
    return '<svg viewBox="0 0 100 100">' + "".join(svg_piece(*p) for p in pieces) + "</svg>"


def page(dark):
    cells = ""
    for k in SCENES:
        art = svg(SCENES[k])
        cells += (f'<div class="cell"><div class="card"><div class="art">{art}</div><b>{NAMES[k]}</b><i>{k}</i></div>'
                  f'<div class="side"><div class="t64">{art}</div><div class="t44">{art}</div></div><p>{LABELS[k]}</p></div>')
    paper, card, ink, sub = ("#000", "#1C1C1E", "#F2F2F2", "#A0A0A6") if dark else ("#F7F4EE", "#fff", "#1D1D1F", "#66666D")
    return f"""<!doctype html><meta charset="utf-8"><style>
body{{margin:0;padding:20px;background:{paper};color:{ink};font-family:"Microsoft JhengHei",sans-serif;width:1160px}}
h2{{font-size:16px;margin:0 0 10px}}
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
</style><h2>A 日本再多一點 {len(SCENES)} 種</h2><div class="grid">{cells}</div>"""


def shoot(html, png, w, h, scale=2):
    import tempfile
    from build import CHROME
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as box:  # 自己的暫存檔和 Chrome 設定檔，才不會跟別區互蓋
        tmp = Path(box) / "a.html"
        tmp.write_text(html, "utf8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--user-data-dir={Path(box) / 'chrome'}",
                        f"--force-device-scale-factor={scale}", f"--window-size={w},{h}", f"--screenshot={png}", tmp.as_uri()],
                       check=True, capture_output=True)


def check():
    from scenes import SCENES as seoul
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
    shoot(page(False), HERE / "預覽-a-淺色.png", 1200, 1480)
    shoot(page(True), HERE / "預覽-a-深色.png", 1200, 1480)
    print(len(SCENES), "種")
