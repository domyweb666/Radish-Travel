# L16 批：種類圖 12 張（i_ 開頭），沒有地標。格式、顏色、函式都沿用上一層的 scenes.py（那份不改）。
# 跑法：python scenes_l16.py，重出 預覽-l16-淺色.png、預覽-l16-深色.png。還沒進 app。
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
ALIAS = {}    # 兩筆共用一張圖時才用，這一批沒有


def scene(key, file, label, *pieces):
    SCENES[key] = list(pieces)
    LABELS[key] = label
    FILES[key] = file


def about(key, name, *words):
    NAMES[key] = name
    WORDS[key] = list(words)


def n(v): return f"{round(v, 1):g}"


def gothic(x, w, top, bottom, ink):
    """尖拱的門窗"""
    r = w / 2
    return shape(f"M{n(x)} {n(bottom)}V{n(top + w * .8)}Q{n(x)} {n(top + w * .3)} {n(x + r)} {n(top)}Q{n(x + w)} {n(top + w * .3)} {n(x + w)} {n(top + w * .8)}V{n(bottom)}Z", ink)


def spike(cx, w, top, bottom, ink):
    """尖塔頂"""
    return shape(f"M{n(cx - w / 2)} {n(bottom)}L{n(cx)} {n(top)}L{n(cx + w / 2)} {n(bottom)}Z", ink)


def turn(cx, cy, deg):
    """把以 (0,0) 為中心的點轉 deg 度再搬到 (cx,cy)"""
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    return lambda x, y: f"{n(cx + x * c - y * s)} {n(cy + x * s + y * c)}"


def tilt(cx, cy, a, b, deg, ink):
    """斜的橢圓"""
    p, k = turn(cx, cy, deg), .552
    return shape(f"M{p(a, 0)}C{p(a, b * k)} {p(a * k, b)} {p(0, b)}C{p(-a * k, b)} {p(-a, b * k)} {p(-a, 0)}"
                 f"C{p(-a, -b * k)} {p(-a * k, -b)} {p(0, -b)}C{p(a * k, -b)} {p(a, -b * k)} {p(a, 0)}Z", ink)


def block(cx, cy, w, h, deg, ink):
    """斜的方塊"""
    p = turn(cx, cy, deg)
    return shape(f"M{p(-w / 2, -h / 2)}L{p(w / 2, -h / 2)}L{p(w / 2, h / 2)}L{p(-w / 2, h / 2)}Z", ink)


# ---------- 建築 ----------

scene("i_church", "L16", "一座尖塔的灰白石造教堂",
      bg("sky"),
      oval(90, 60, 15, 24, "green"), shape("M-2 86Q50 74 102 84V102H-2Z", "leaf"),
      # 後面的長屋
      rect(38, 54, 52, 34, "cream"), shape("M36 56V34H84L95 56Z", "roof"),
      *[gothic(x, 8, 61, 80, "night") for x in (47, 61, 75)],
      *[rect(x, 58, 3, 30, "purple") for x in (56.5, 70.5, 86)],
      # 前面的塔
      rect(12, 36, 30, 52, "cream"), rect(36, 36, 6, 52, "purple"),
      spike(27, 34, 9, 37, "roof"), line("M27 11V2M23.5 5H30.5", 2.2, "brown"),
      rect(10, 35, 34, 4, "roof"), gothic(20, 11, 42, 56, "night"), line("M22 50H29", 1.6, "cream"),
      oval(25.5, 63, 4, 4, "night"), gothic(18, 15, 69, 89, "brown"), line("M25.5 74V88", 1.4, "orange"),
      line("M15 44H18M15 52H17M14.5 60H18.5M31.5 58H34M14 67H16M33 48H34.5M31 65H34M14 80H16M45 58H49M62 58H66M77 58H81M44 84H52M61 84H67M75 84H82", 1.7, "purple"),
      shape("M18 88H33L42 102H8Z", "cream"))
about("i_church", "教堂", "教堂", "大教堂", "主教座堂", "天主堂", "禮拜堂", "礼拜堂", "教會", "church", "cathedral", "basilica", "cathédrale", "catedral", "cattedrale", "kathedrale",
      "église", "iglesia", "igreja", "chiesa", "kirche", "教会", "大聖堂", "礼拝堂", "カテドラル", "성당", "교회", "nhà thờ")

# ---------- 台灣小吃 ----------

scene("i_lurou", "L16", "白飯上淋著滷肉丁，旁邊半顆滷蛋和黃蘿蔔",
      bg("leaf"),
      shape("M9 55Q6 38 20 33Q28 20 48 20Q70 18 80 32Q95 38 91 55Z", "cream"), line("M14 46L17 44M22 38L25 36M13 51L16 52", 1.8, "yellow"),
      # 肉燥，流下來的滷汁
      shape("M28 40Q20 30 32 25Q38 12 52 14Q70 13 72 27Q76 36 68 41Q66 52 60 44Q55 42 53 50Q48 57 44 47Q40 42 37 47Q31 50 28 40Z", "brown"),
      *[p for x, y, d in ((34, 32, 20), (44, 22, -15), (57, 21, 25), (47, 36, 10), (64, 31, -20), (58, 39, 15)) for p in (block(x, y, 9.5, 9.5, d, "brick"), block(x, y - 1.8, 9.5, 3.8, d, "pink"))],
      # 滷蛋、黃蘿蔔
      tilt(77, 44, 13, 11, 15, "orange"), tilt(77, 44, 10.4, 8.6, 15, "cream"), oval(77.5, 44.5, 5.4, 5, "yellow"),
      shape("M14 55Q12 42 25 42Q36 43 35 55Z", "yellow"), line("M18 51Q19 46 25 46", 1.8, "orange"),
      # 碗
      shape("M6 53H94Q92 80 67 89H33Q8 80 6 53Z", "brick"), rect(35, 87, 30, 7, "brick"), rect(35, 91, 30, 3, "brown"),
      line("M11 63Q50 73 89 63", 3, "cream"), *[oval(x, y, 3, 3, "yellow") for x, y in ((30, 77), (50, 80), (70, 77))])
about("i_lurou", "滷肉飯", "滷肉飯", "魯肉飯", "卤肉饭", "鲁肉饭", "肉燥飯", "肉燥饭", "鬍鬚張", "胡须张", "Formosa Chang", "矮仔財", "ルーローハン", "ルーロー飯", "루러우판",
      "braised pork rice", "lu rou fan", "lurou fan", "luroufan", "minced pork rice")

scene("i_oyster_omelet", "L16", "一盤蚵仔煎，蛋皮上有蚵仔、青菜和紅醬",
      bg("green"),
      oval(50, 54, 48, 42, "night"), oval(50, 52, 48, 42, "sky"), oval(50, 52, 42, 36, "cream"),
      # 不規則的蛋皮，邊緣煎焦，幾塊透明的粉漿
      shape("M12 58Q4 46 17 40Q16 26 32 29Q42 16 56 25Q72 17 79 31Q94 34 87 48Q95 60 81 66Q78 80 62 75Q50 86 39 77Q22 82 21 69Q10 68 12 58Z", "orange"),
      shape("M15 55Q9 46 21 42Q20 29 34 32Q43 20 56 28Q71 21 76 34Q90 36 84 47Q91 58 78 63Q75 76 61 71Q50 82 40 73Q25 78 24 66Q14 65 15 55Z", "yellow"),
      shape("M20 52Q24 44 33 49Q42 52 38 60Q30 68 23 61Q18 58 20 52Z", "cream"), shape("M58 33Q68 27 72 36Q78 44 68 46Q58 46 55 41Q54 36 58 33Z", "cream"), shape("M56 64Q64 58 72 62Q72 71 62 69Q56 70 56 64Z", "cream"),
      # 青菜
      *[p for x, y, d in ((36, 34, -30), (79, 52, 70), (40, 68, 15)) for p in (tilt(x, y, 11, 5.4, d, "green"), tilt(x, y, 8, .9, d, "leaf"))],
      # 肥肥的蚵仔，一邊是黑色的裙邊
      *[p for x, y, d in ((28, 53, -30), (59, 31, 15), (51, 50, 20), (66, 64, -15)) for p in (tilt(x, y, 10, 7.4, d, "roof"), tilt(x - 1.4, y - 1.8, 7.8, 5, d, "sky"), tilt(x - 2.6, y - 2.8, 3, 1.5, d, "cream"))],
      # 來回淋的醬
      line("M22 66Q26 44 34 42T42 58T52 62T60 44T70 40T72 54T84 58", 4.6, "brick"), oval(22, 66, 3.6, 3.6, "brick"), oval(84, 58, 3.6, 3.6, "brick"))
about("i_oyster_omelet", "蚵仔煎", "蚵仔煎", "蚵阿煎", "海蠣煎", "海蛎煎", "蠔仔煎", "蠔煎", "蠔烙", "蚝烙", "賴雞蛋", "牡蠣オムレツ", "カキオムレツ", "굴전", "oyster omelet", "oyster omelette", "oyster pancake")


def tofu(x, y, s):
    """炸得金黃的臭豆腐，x y 是頂面中心，中間戳洞灌醬"""
    h, t = s * .95, s * .56
    return [shape(f"M{n(x - s)} {n(y)}L{n(x)} {n(y + t)}V{n(y + t + h)}L{n(x - s)} {n(y + h)}Z", "orange"), shape(f"M{n(x + s)} {n(y)}L{n(x)} {n(y + t)}V{n(y + t + h)}L{n(x + s)} {n(y + h)}Z", "brick"),
            shape(f"M{n(x - s)} {n(y)}L{n(x)} {n(y - t)}L{n(x + s)} {n(y)}L{n(x)} {n(y + t)}Z", "yellow"),
            oval(x, y, s * .5, s * .28, "orange"), oval(x, y + .4, s * .4, s * .21, "brick"), oval(x - 2, y, 1.8, 1.3, "leaf"), oval(x + 2.4, y + .8, 1.6, 1.1, "cream"),
            line(f"M{n(x - s * .8)} {n(y + s * .45)}L{n(x - s * .5)} {n(y + s * .62)}M{n(x - s * .55)} {n(y + s * .95)}L{n(x - s * .2)} {n(y + s * 1.14)}", 1.7, "yellow"),
            line(f"M{n(x + s * .3)} {n(y + s * .8)}L{n(x + s * .6)} {n(y + s * .63)}M{n(x + s * .45)} {n(y + s * 1.1)}L{n(x + s * .75)} {n(y + s * .93)}", 1.7, "orange")]


scene("i_stinkytofu", "L16", "一盤炸得金黃的臭豆腐，冒著臭味，旁邊是泡菜",
      bg("purple"),
      line("M20 34Q12 28 20 21T20 7M50 26Q42 20 50 14T50 3M80 34Q72 28 80 21T80 7", 4.6, "leaf"),
      oval(50, 73, 47, 23, "night"), oval(50, 70, 47, 23, "cream"), ring(50, 70, 40, 18, 1.5, "sky"),
      *tofu(49, 38, 16), *tofu(28, 53, 17),
      # 泡菜
      shape("M62 72Q58 58 70 54Q82 46 88 58Q98 66 88 76Q74 86 62 72Z", "leaf"), line("M66 70Q72 58 82 58M72 76Q76 66 90 68M66 62Q76 66 82 76", 3.4, "cream"), line("M70 62L78 68M82 62L88 72M72 71L79 75", 2.8, "orange"),
      *tofu(53, 60, 17))
about("i_stinkytofu", "臭豆腐", "臭豆腐", "臭干子", "獨臭之家", "シュウドウフ", "취두부", "stinky tofu", "chou tofu", "chou doufu")

scene("i_douhua", "L16", "一碗糖水裡的嫩白豆花，上面有花生和粉圓",
      bg("pink"),
      line("M82 42L95 12", 6, "roof"),
      shape("M4 46Q7 80 34 89H66Q93 80 96 46Z", "night"), rect(34, 87, 32, 7, "night"), line("M12 64Q50 85 88 64", 3, "sky"),
      oval(50, 45, 46, 25, "sky"), oval(50, 46, 42, 21.5, "orange"),
      # 用平勺舀的薄片，一片疊一片
      *[p for x, y, a, b, d in ((33, 38, 21, 9.5, -14), (66, 37, 20, 9.5, 12), (30, 50, 19, 8.5, 8), (68, 51, 20, 8.5, -10), (49, 44, 23, 9.5, -6)) for p in (tilt(x, y + 1.8, a + 1, b + .8, d, "brick"), tilt(x, y, a, b, d, "cream"))],
      line("M34 44.5Q44 38.6 56 38.8M18 38Q24 33 33 31.5M18 49Q24 45 31 45", 1.8, "yellow"),
      # 花生、粉圓
      *[p for x, y, d in ((44, 44, -20), (58, 45, 30), (72, 34, 10)) for p in (tilt(x - 2.8, y, 4.2, 3.6, d, "orange"), tilt(x + 2.8, y + .4, 4.2, 3.6, d, "orange"), tilt(x - 3.2, y - .9, 2.2, 1.2, d, "yellow"))],
      *[oval(x, y, 3.6, 3.3, "brown") for x, y in ((24, 37), (31, 34), (23, 52), (30, 54), (48, 60), (55, 61), (74, 52), (80, 49), (52, 50))])
about("i_douhua", "豆花", "豆花", "豆腐花", "トウファ", "豆花專賣", "또우화", "douhua", "dou hua", "tofu pudding", "soy pudding", "tofu fa", "tau fu fah", "tau huay")

scene("i_misua", "L16", "湯匙撈起一把細細的蚵仔麵線",
      bg("green"),
      # 湯匙和垂下來的麵線
      line("M70 20L97 6", 6, "sky"),
      *[line(f"M{x} 22Q{x + d} 38 {x} 56", 3, c) for x, d, c in ((37, -2, "brick"), (41, 2, "orange"), (45, -2, "brick"), (49, 2, "orange"), (53, -2, "brick"), (57, 2, "orange"), (61, -1, "brick"))],
      shape("M26 16H76Q74 32 51 32Q28 32 26 16Z", "sky"), shape("M28 17Q32 6 46 9Q56 4 66 10Q74 11 74 18Q50 24 28 17Z", "orange"), line("M34 16Q42 9 50 15T66 14", 2, "brick"),
      tilt(46, 11, 7, 4.8, -10, "roof"), tilt(45.4, 10.2, 4, 2.4, -10, "sky"),
      # 紙碗
      shape("M6 56H94L82 95H18Z", "cream"), shape("M9 65.8H91L88.6 73.5H11.4Z", "brick"), shape("M13.5 80.5H86.5L84.6 86.5H15.4Z", "brick"),
      oval(50, 56, 45, 15, "cream"), oval(50, 56.5, 40, 12, "orange"),
      line("M14 57Q22 50 30 56T46 56T62 56T78 55T87 56M20 62Q28 56 36 61T52 62T68 61T80 60M24 51Q32 47 38 50M62 50Q70 47 77 51", 1.9, "brick"),
      *[p for x, y, d in ((27, 57, 15), (73, 58, -15)) for p in (tilt(x, y, 8, 4.8, d, "roof"), tilt(x - .5, y - .8, 4.8, 2.4, d, "sky"))],
      ring(50, 62, 5.4, 3, 2.4, "pink"),
      *[oval(x, y, 2.8, 2.2, "green") for x, y in ((39, 60), (43, 57.5), (62, 53), (66, 51), (63, 49.6), (86, 55))])
about("i_misua", "蚵仔麵線", "蚵仔麵線", "蚵仔面线", "大腸麵線", "大肠面线", "腸蚵麵線", "阿宗麵線", "阿宗面线", "Ay-Chung", "Ay Chung", "紅麵線", "麵線羹", "麵線糊", "面线糊", "オアミスア", "牡蠣麺線", "oyster vermicelli",
      "oyster misua", "oyster mee sua")

scene("i_guabao", "L16", "白胖的刈包夾著一大塊滷五花肉和花生粉",
      bg("orange"),
      shape("M10 60Q4 18 50 14Q96 18 90 60Q50 74 10 60Z", "cream"), line("M20 46Q22 25 50 22Q78 25 80 46", 2.2, "yellow"),
      # 酸菜
      *[oval(x, y, 9, 7, c) for x, y, c in ((16, 53, "green"), (28, 49, "leaf"), (84, 53, "green"), (72, 48, "leaf"), (50, 44, "green"))],
      # 五花肉：皮、肥、瘦、肥、瘦
      *[p for x, y, d in ((35, 47, -10), (65, 46, 9)) for p in (block(x, y, 36, 32, d, "brown"), *[block(x + math.sin(math.radians(d)) * -o, y + math.cos(math.radians(d)) * o, 36, 5.4, d, c) for o, c in ((-9.2, "pink"), (-3.6, "brick"), (2, "pink"), (8, "brick"))])],
      # 花生粉和香菜
      *[oval(x, y, 2.4, 2, "yellow") for x, y in ((26, 30), (34, 28), (43, 28), (57, 27), (66, 27), (75, 30), (50, 32), (38, 33), (62, 33))],
      line("M50 38V27M50 33L45 29M50 33L55 29", 2, "green"), *[oval(x, y, 3.6, 3.2, "green") for x, y in ((44, 27), (50, 24), (56, 27))],
      # 前面那片
      shape("M4 60Q8 50 24 55Q50 63 76 55Q92 50 96 60Q96 92 50 93Q4 92 4 60Z", "cream"), line("M13 74Q22 85 44 86.5", 2.6, "yellow"))
about("i_guabao", "刈包", "刈包", "割包", "掛包", "虎咬豬", "虎咬猪", "グアバオ", "角煮まん", "角煮まんじゅう", "岩崎本舗", "岩崎本舖", "구아바오", "gua bao", "guabao", "pork belly bun")

scene("i_pineapplecake", "L16", "切開的鳳梨酥露出內餡，後面立著一顆鳳梨",
      bg("sky"),
      # 鳳梨
      *[shape(d, c) for d, c in (("M30 32Q12 24 8 8Q24 12 32 28Z", "green"), ("M34 32Q52 24 58 8Q42 12 32 28Z", "green"), ("M24 32Q18 12 24 0Q32 12 33 30Z", "leaf"), ("M41 32Q48 12 42 0Q34 12 32 30Z", "leaf"), ("M27 33Q28 12 33 -3Q38 12 39 33Z", "green"))],
      oval(33, 56, 23, 28, "orange"), line("M14 44L42 80M22 33L54 70M36 28L56 52M52 44L24 80M44 33L12 70M30 28L10 52", 2.4, "brick"),
      rect(0, 74, 100, 26, "brown"),
      # 整塊
      shape("M4 68L14 58H50L42 68Z", "yellow"), rect(4, 67.5, 38, 22, "orange"), shape("M42 67.5L50 58V80L42 89.5Z", "brick"), line("M10 79H36M10 73.5H36M10 84.5H36", 1.5, "yellow"),
      # 切開的
      shape("M46 60L56 49H96L88 60Z", "yellow"), shape("M88 60L96 49V80L88 92Z", "orange"), rect(46, 59.5, 42, 32.5, "cream"),
      shape("M53 67Q67 64 81 67Q83 76 81 85Q67 88 53 85Q51 76 53 67Z", "orange"), line("M58 72L63 71M70 73L76 71M57 79L62 81M67 79L72 81M76 78L77 82", 2.4, "brick"), line("M46 60H88", 1.6, "orange"))
about("i_pineapplecake", "鳳梨酥", "鳳梨酥", "凤梨酥", "鳳凰酥", "凤凰酥", "微熱山丘", "微热山丘", "SunnyHills", "Sunny Hills", "佳德糕餅", "佳德鳳梨酥", "Chia Te", "ChiaTe", "小潘蛋糕坊", "パイナップルケーキ", "펑리수", "pineapple cake", "pineapple cakes")

# ---------- 日本料理 ----------

scene("i_teishoku", "L16", "托盤上的烤魚定食，有飯、味噌湯和小菜",
      bg("yellow"),
      rect(3, 9, 94, 82, "brown"), rect(7, 13, 86, 74, "brick"),
      # 烤魚
      rect(11, 17, 52, 28, "sky"), rect(14, 20, 46, 22, "cream"),
      shape("M17 32Q26 21 42 24Q50 26 53 30L60 24V40L53 34Q46 41 34 40Q22 39 17 32Z", "roof"), shape("M18 33Q30 36 53 33Q46 41 34 40Q22 39 18 33Z", "orange"), line("M28 26L32 31M36 25L40 31M44 26.5L47 31", 2, "brown"),
      oval(21.5, 28, 1.3, 1.3, "cream"),
      # 小菜
      oval(78, 30, 12, 12, "cream"), oval(78, 30, 8.6, 8.6, "night"), oval(75.5, 31, 5, 4.4, "leaf"), oval(81, 28, 4.6, 4, "green"), oval(80, 33, 2.2, 2, "orange"),
      # 飯和湯
      oval(29, 63, 18, 17, "night"), oval(29, 62, 14.6, 13.6, "cream"), line("M22 60L25 58M31 55L34 56M27 66L30 67M36 63L38 61", 1.8, "sky"),
      oval(71, 63, 18, 17, "brown"), oval(71, 62, 14.6, 13.6, "orange"), *[block(x, y, 6.5, 6.5, d, "cream") for x, y, d in ((66, 58, 15), (76, 62, -20), (67, 68, 30))],
      *[ring(x, y, 2, 1.8, 1.5, "green") for x, y in ((74, 54), (72, 69), (61, 64))],
      # 筷子
      line("M22 82.5H80", 2.4, "yellow"), line("M22 86H80", 2.4, "yellow"))
about("i_teishoku", "日式定食", "定食", "日式定食", "定食屋", "日式套餐", "teishoku", "大戶屋", "大戸屋", "Ootoya", "彌生軒", "弥生軒", "やよい軒", "Yayoiken", "宮本むなし", "しんぱち食堂", "일본 가정식", "테이쇼쿠")

scene("i_hamburg", "L16", "鐵板上冒煙的漢堡排，上面蓋著荷包蛋",
      bg("green"),
      line("M22 28Q15 22 22 15T22 3M46 20Q40 15 46 9T46 1M70 28Q63 22 70 15T70 3", 4.6, "cream"),
      # 木座和鐵板
      oval(50, 78, 48, 19, "brown"), oval(50, 74, 48, 19, "orange"), oval(50, 71, 43, 16, "roof"), oval(50, 69.5, 38.5, 13, "night"),
      # 配菜
      *[oval(x, y, 7, 6.5, "leaf") for x, y in ((78, 53), (86, 58), (77, 60))], line("M81 62V70", 5, "leaf"),
      # 漢堡排：扁扁的厚肉餅，側面有烙痕
      shape("M7 58Q7 45 40 44Q73 45 73 58V65Q72 79 40 80Q8 79 7 65Z", "brown"), shape("M7 56Q7 43 40 42Q73 43 73 56V60Q72 74 40 75Q8 74 7 60Z", "brick"),
      line("M14 63L19 70M24 67L29 73.5M35 69L39 74.5M47 69L50 74M58 67L60 72M67 63L68 68", 2.6, "brown"),
      shape("M9 55Q10 45 40 44Q70 45 71 55Q68 64 62 61Q57 62 55 67Q51 69 49 64Q36 62 31 65Q27 70 24 62Q12 62 9 55Z", "brown"),
      # 荷包蛋
      shape("M17 52Q14 43 28 42Q36 35 48 40Q64 39 64 49Q66 57 54 56Q46 62 37 57Q20 60 17 52Z", "cream"), oval(41, 47, 10.5, 7.5, "yellow"), line("M35 45.5Q37 42.6 41 42.4", 2, "cream"),
      # 紅蘿蔔、玉米
      tilt(82, 74, 9, 4.4, -18, "orange"), tilt(71, 79, 8, 4, -8, "orange"), *[oval(x, y, 2.4, 2.2, "yellow") for x, y in ((88, 67), (91, 71), (84, 68), (58, 82), (63, 83))])
about("i_hamburg", "漢堡排", "漢堡排", "汉堡排", "漢堡肉", "汉堡肉", "ハンバーグ", "びっくりドンキー", "Bikkuri Donkey", "挽肉と米", "挽肉與米", "Hikiniku to Come", "極味や", "極味屋", "Kiwamiya", "炭焼きレストランさわやか", "静岡さわやか",
      "함박스테이크", "함바그", "hamburg steak", "hamburger steak", "Salisbury steak")


def tongue(x, y, d):
    """一片厚切牛舌：焦邊、粉紅肉、格子刀痕"""
    p = turn(x, y, d)
    cuts = "".join(f"M{p(t, -7.5)}L{p(t + 5, 7.5)}M{p(t + 5, -7.5)}L{p(t, 7.5)}" for t in (-11, -2.5, 6))
    return [tilt(x, y, 20.5, 13, d, "brown"), tilt(x, y - .6, 18, 10.8, d, "pink"), line(cuts, 2, "brick")]


scene("i_gyutan", "L16", "盤子上疊著幾片劃了刀痕的烤牛舌",
      bg("yellow"),
      oval(50, 53, 47, 43, "night"), ring(50, 53, 41, 37, 1.6, "sky"),
      # 醃菜和辣椒
      oval(74, 75, 11, 8, "leaf"), oval(66, 79, 7, 5, "cream"), line("M68 75Q74 70 80 76M72 80L79 80", 2, "green"), line("M82 66Q86 62 85 57", 3.6, "green"),
      *tongue(66, 30, -28), *tongue(56, 43, -28), *tongue(45, 56, -28), *tongue(35, 69, -28))
about("i_gyutan", "牛舌", "牛舌", "牛たん", "牛タン", "ぎゅうたん", "牛舌利久", "味太助", "旨味太助", "たんや善治郎", "gyutan", "gyu-tan", "beef tongue", "ox tongue")

# ---------- 買東西 ----------

scene("i_electronics", "L16", "貨架上擺著電視、相機和耳機",
      bg("orange"),
      # 電視
      rect(10, 5, 80, 45, "roof"), rect(14, 9, 72, 37, "sky"), oval(68, 20, 6, 6, "yellow"), shape("M14 46V36L32 20L48 38L58 29L86 46Z", "purple"), shape("M25.5 26L32 20L38 27L34 30L30 27Z", "cream"),
      rect(45, 50, 10, 4, "roof"), rect(32, 52, 36, 3, "roof"),
      rect(0, 55, 100, 6, "cream"), rect(0, 61, 100, 32, "brown"), rect(0, 93, 100, 7, "cream"),
      # 相機
      shape("M17 71L20 65H32L35 71Z", "sky"), rect(6, 70, 42, 23, "sky"), rect(6, 76, 42, 10, "night"), oval(27, 81, 11, 11, "cream"), oval(27, 81, 8, 8, "roof"), oval(27, 81, 4.4, 4.4, "sky"), rect(9, 67.5, 6, 3, "brick"), oval(42.5, 73, 1.8, 1.8, "yellow"),
      # 耳機
      line("M59 83V80Q59 66 74 66Q89 66 89 80V83", 4.4, "yellow"), tilt(61, 85, 5, 7.4, 8, "brick"), tilt(87, 85, 5, 7.4, -8, "brick"), rect(63.5, 79, 3, 12, "cream"), rect(81.5, 79, 3, 12, "cream"),
      # 價牌（不寫字）
      *[rect(x, 56.5, 12, 3.4, c) for x, c in ((8, "yellow"), (44, "brick"), (80, "yellow"))], *[rect(x, 94.8, 12, 3.4, c) for x, c in ((21, "brick"), (68, "yellow"))])
about("i_electronics", "電器行", "電器行", "電器店", "電器商場", "電器百貨", "家電量販", "家電行", "3C 賣場", "3C賣場", "Bic Camera", "BicCamera", "ビックカメラ", "Yodobashi", "ヨドバシ", "友都八喜", "山田電機", "ヤマダ電機", "ヤマダデンキ", "Yamada Denki",
      "愛電王", "爱电王", "エディオン", "EDION", "ケーズデンキ", "K's Denki", "上新電機", "ジョーシン", "ソフマップ", "Sofmap", "燦坤", "灿坤", "Tsann Kuen", "全國電子", "順發3C", "光華商場", "光華數位新天地", "三創生活", "豐澤電器", "百老匯電器",
      "蘇寧易購", "國美電器", "電気屋", "家電量販店", "하이마트", "Hi-Mart", "일렉트로마트", "Electromart", "전자랜드", "Best Buy", "MediaMarkt", "electronics store", "electronics shop", "electronics market")

# ---------- 預覽 ----------


def svg(pieces):
    from build import svg_piece
    return '<svg viewBox="0 0 100 100">' + "".join(svg_piece(*p) for p in pieces) + "</svg>"


def page(dark):
    body = "<div class='grid'>"
    for k in SCENES:
        art = svg(SCENES[k])
        body += (f'<div class="cell"><div class="card"><div class="art">{art}</div><b>{NAMES[k]}</b><i>{k}</i></div>'
                 f'<div class="side"><div class="t64">{art}</div><div class="t44">{art}</div></div><p>{LABELS[k]}</p></div>')
    body += "</div>"
    paper, card, ink, sub = ("#000", "#1C1C1E", "#F2F2F2", "#A0A0A6") if dark else ("#F7F4EE", "#fff", "#1D1D1F", "#66666D")
    return f"""<!doctype html><meta charset="utf-8"><style>
body{{margin:0;padding:20px;background:{paper};color:{ink};font-family:"Microsoft JhengHei",sans-serif;width:1160px}}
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
    box_root = HERE.parents[3] / ".claude/tmp/l16"  # C 槽空間少，暫存放專案這邊
    box_root.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=box_root, ignore_cleanup_errors=True) as box:
        tmp = Path(box) / "l16.html"
        tmp.write_text(html, "utf8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--user-data-dir={Path(box) / 'chrome'}",
                        f"--force-device-scale-factor={scale}", f"--window-size={w},{h}", f"--screenshot={png}", tmp.as_uri()],
                       check=True, capture_output=True)


def check():
    from scenes import SCENES as seoul
    assert not set(SCENES) & set(seoul), "代號跟首爾的撞名"
    assert all(re.fullmatch(r"i_[a-z_]+", k) for k in SCENES), "代號格式不對"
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
    shoot(page(False), HERE / "預覽-l16-淺色.png", 1200, 460)
    shoot(page(True), HERE / "預覽-l16-深色.png", 1200, 460)
    print(len(SCENES), "張")
