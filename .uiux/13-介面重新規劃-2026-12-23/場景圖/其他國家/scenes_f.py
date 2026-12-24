# F 區：吃喝 40 種（各國通用的一般版）。格式、顏色、函式都沿用上一層的 scenes.py（那份不改）。
# 跑法：python scenes_f.py，重出 預覽-f-淺色.png、預覽-f-深色.png。還沒進 app。
# 路徑只用大寫 M L H V Q T C Z，之後可以直接交給 build.py 轉 Swift。
import subprocess
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from build import CHROME, svg_piece  # noqa: E402
from scenes import INK, bg, line, oval, rect, ring, shape  # noqa: E402

SCENES, LABELS, FILES = {}, {}, {}
NAMES = {}  # 種類的中文名
WORDS = {}  # 站名裡出現這些字就用這張圖（比對時不分大小寫）


def scene(key, file, label, *pieces):
    SCENES[key], LABELS[key], FILES[key] = list(pieces), label, file


def words(key, name, *w):
    NAMES[key], WORDS[key] = name, list(w)


# ---------- 西式主食 ----------

scene("f_pizza", "Eat", "一片牽著起司的披薩",
      bg("green"),
      shape("M10 30Q50 10 90 30L54 93Q50 98 46 93Z", "yellow"),
      line("M31 58V72M68 60V80", 8, "yellow"),
      line("M12 27Q50 7 88 27", 14, "orange"),
      oval(34, 42, 9, 9, "brick"), oval(64, 41, 9, 9, "brick"), oval(50, 66, 9, 9, "brick"),
      shape("M44 50Q48 38 58 52Q50 58 44 50Z", "green"))
words("f_pizza", "披薩", "披薩", "比薩店", "pizza", "pizzeria", "ピザ", "ピッツァ", "피자", "พิซซ่า")

scene("f_pasta", "Eat", "叉子捲起一球義大利麵",
      bg("brick"),
      oval(50, 88, 48, 17, "cream"), oval(50, 82, 36, 12, "yellow"),
      line("M50 -4V14", 8, "sky"), shape("M36 12Q50 8 64 12V48H36Z", "sky"), line("M45.5 24V48M54.5 24V48", 4, "brick"),
      shape("M28 50Q34 36 50 36Q66 36 72 50Q78 66 64 82H36Q22 66 28 50Z", "yellow"),
      line("M29 50Q50 62 71 47M26 61Q50 74 74 58M31 73Q50 84 70 70M20 84Q28 90 38 88M62 89Q74 90 80 83", 3.5, "orange"),
      oval(17, 80, 9, 8, "brown"), shape("M76 80Q80 67 93 71Q91 84 76 80Z", "green"))
words("f_pasta", "義大利麵", "義大利麵", "意大利麵", "pasta", "spaghetti", "trattoria", "osteria", "パスタ", "スパゲッティ", "파스타")

scene("f_burger", "Eat", "一個夾滿料的漢堡",
      bg("sky"),
      shape("M14 78H86V80Q86 93 72 93H28Q14 93 14 80Z", "orange"),
      line("M19 72H81", 13, "brown"),
      shape("M13 61H87L72 64L59 76L45 64H13Z", "yellow"),
      line("M19 57H81", 8, "brick"),
      line("M12 49Q19 56 26 49T40 49T54 49T68 49T82 49L88 50", 8, "green"),
      shape("M12 46Q12 11 50 11Q88 11 88 46Z", "orange"),
      line("M32 27L35 25M49 20H52M66 25L69 27M41 36H44M58 36H61", 4, "cream"))
words("f_burger", "漢堡", "漢堡店", "漢堡王", "美式漢堡", "手工漢堡", "burgers", "cheeseburger", "smash burger", "burger bar", "burger joint", "burger house", "burger king", "in-n-out burger", "ハンバーガー", "버거", "햄버거")

scene("f_steak", "Eat", "木板上的丁骨牛排",
      bg("yellow"),
      shape("M4 20Q4 10 14 10H86Q96 10 96 20V80Q96 90 86 90H14Q4 90 4 80Z", "brown"),
      shape("M12 42Q12 18 40 18Q58 18 70 30Q90 42 88 62Q84 84 62 80Q50 76 40 81Q16 84 12 60Z", "cream"),
      shape("M19 43Q20 26 40 25Q54 25 66 36Q82 46 81 61Q78 76 62 73Q50 69 38 74Q21 76 19 58Z", "brick"),
      line("M37 29L62 39M50 34L43 71", 6, "cream"),
      line("M25 44L37 49M24 56L35 61M62 50L75 55M58 61L71 66", 4, "brown"),
      line("M73 19L89 30M78 28L79 20M84 32L86 23", 3, "green"))
words("f_steak", "牛排", "牛排", "steak", "steakhouse", "chophouse", "ステーキ", "스테이크", "สเต๊ก")


def fry(x0, y0, x1, y1, ink, w=9):
    return shape(f"M{x0} {y0}H{x0 + w}L{x1 + w} {y1}H{x1}Z", ink)


scene("f_fries", "Eat", "一盒薯條",
      bg("night"),
      fry(14, 20, 27, 66, "orange"), fry(77, 18, 64, 66, "orange"), fry(33, 9, 38, 66, "orange"),
      fry(59, 7, 54, 66, "orange"), fry(23, 13, 32, 66, "yellow"), fry(46, 5, 46, 66, "yellow"),
      fry(69, 13, 60, 66, "yellow"),
      shape("M14 44Q22 60 50 60Q78 60 86 44L77 95H23Z", "brick"),
      shape("M19.3 74Q50 84 80.7 74L79 84Q50 94 21 84Z", "cream"))
words("f_fries", "薯條", "薯條", "french fries", "frites", "friterie", "frituur", "フライドポテト", "감자튀김")

scene("f_hotdog", "Eat", "擠了黃芥末的熱狗",
      bg("leaf"),
      shape("M17 5H83L88 95H12Z", "cream"), line("M24 14L20 86M76 14L80 86", 4, "sky"),
      line("M39 25V75M61 25V75", 25, "orange"),
      line("M50 15V85", 20, "brick"),
      line("M50 15Q36 21 50 27T50 39T50 51T50 63T50 75T50 85", 5, "yellow"))
words("f_hotdog", "熱狗", "熱狗", "hot dog", "hotdog", "bratwurst", "wurst", "ホットドッグ", "핫도그")

scene("f_taco", "Eat", "夾滿生菜番茄的塔可",
      bg("night"),
      shape("M12 74Q14 24 54 24Q86 24 93 80Q93 87 86 87H40Z", "orange"),
      *[oval(x, y, r, r, c) for x, y, r, c in (
          (15, 54, 9, "green"), (24, 38, 10, "leaf"), (38, 28, 10, "green"), (54, 25, 10, "leaf"), (69, 31, 10, "green"),
          (80, 43, 10, "leaf"), (86, 57, 9, "green"), (31, 31, 6, "brick"), (47, 25, 6, "brick"), (75, 36, 6, "brick"),
          (87, 51, 6, "brick"), (62, 26, 5, "cream"))],
      shape("M4 82Q6 36 46 36Q86 36 88 82Q88 87 82 87H10Q4 87 4 82Z", "yellow"),
      *[oval(x, y, 2.6, 2.6, "orange") for x, y in ((26, 60), (40, 50), (56, 56), (70, 68), (46, 72), (20, 76), (60, 78))])
words("f_taco", "塔可", "塔可", "墨西哥捲餅", "墨西哥夾餅", "tacos", "taqueria", "taquería", "burrito", "タコス", "타코")


def shrimp(x, y, f=1):
    """一隻蝦：彎身體加尾巴。f=-1 左右翻"""
    return (line(f"M{x - 7 * f} {y - 5}Q{x + 7 * f} {y - 9} {x + 7 * f} {y + 1}Q{x + 6 * f} {y + 8} {x - 3 * f} {y + 7}", 7, "brick"),
            shape(f"M{x - 2 * f} {y + 7}L{x - 12 * f} {y + 3}V{y + 13}Z", "brick"),
            line(f"M{x} {y - 9}L{x} {y - 4}M{x + 9 * f} {y}L{x + 4 * f} {y}", 1.8, "cream"))


scene("f_paella", "Eat", "平底鍋裡的西班牙海鮮飯",
      bg("orange"),
      ring(18, 18, 10, 10, 6, "brown"), ring(82, 82, 10, 10, 6, "brown"),
      oval(50, 50, 45, 45, "roof"), oval(50, 50, 38, 38, "yellow"),
      *shrimp(38, 34), *shrimp(66, 63, -1),
      *[p for x, y in ((67, 32), (33, 66)) for p in (
          shape(f"M{x} {y - 13}Q{x + 12} {y + 1} {x} {y + 11}Q{x - 12} {y + 1} {x} {y - 13}Z", "night"),
          shape(f"M{x} {y - 6}Q{x + 6} {y + 2} {x} {y + 7}Q{x - 6} {y + 2} {x} {y - 6}Z", "orange"))],
      *[oval(x, y, 2.8, 2.8, "green") for x, y in ((52, 21), (22, 48), (51, 50), (80, 49), (49, 78), (46, 60), (56, 40))])
words("f_paella", "西班牙海鮮飯", "西班牙海鮮飯", "海鮮燉飯", "西班牙燉飯", "paella", "arrocería", "arroceria", "パエリア", "빠에야")

# ---------- 麵包與甜的 ----------

scene("f_croissant", "Eat", "一個烤得金黃的可頌",
      bg("green"),
      line("M20 84Q8 80 11 66", 13, "orange"), line("M80 84Q92 80 89 66", 13, "orange"),
      line("M17 62Q18 56 22 52M83 62Q82 56 78 52", 25, "yellow"),
      line("M32 47L36 45M68 47L64 45", 34, "orange"),
      shape("M37 25Q50 19 63 25Q67 42 60 61Q50 57 40 61Q33 42 37 25Z", "yellow"),
      line("M44 30Q50 28 56 30M25 38L30 35M75 38L70 35M12 56L15 51M88 56L85 51", 4.5, "cream"))
words("f_croissant", "可頌", "可頌", "croissant", "クロワッサン", "크루아상", "viennoiserie")


def macaron(cx, y, ink, fill):
    """一顆馬卡龍，高 42：圓頂、裙邊、夾心、裙邊、底"""
    skirt = [cx - 30 + i * 7.5 for i in range(9)]
    return (shape(f"M{cx - 33} {y + 16}Q{cx - 34} {y} {cx} {y}Q{cx + 34} {y} {cx + 33} {y + 16}Z", ink),
            line(f"M{cx - 28} {y + 22}H{cx + 28}", 9, fill),
            *[oval(x, y + 16, 4.6, 3.6, ink) for x in skirt], *[oval(x, y + 28, 4.6, 3.6, ink) for x in skirt],
            shape(f"M{cx - 33} {y + 28}H{cx + 33}Q{cx + 32} {y + 41} {cx + 14} {y + 41}H{cx - 14}Q{cx - 32} {y + 41} {cx - 33} {y + 28}Z", ink),
            line(f"M{cx - 20} {y + 9}Q{cx - 14} {y + 5} {cx - 6} {y + 5}", 3, "cream"))


scene("f_macaron", "Eat", "疊起來的兩個馬卡龍",
      bg("night"),
      oval(50, 92, 45, 7, "cream"),
      *macaron(54, 49, "brick", "cream"), *macaron(46, 7, "sky", "cream"))
words("f_macaron", "馬卡龍", "馬卡龍", "macaron", "マカロン", "마카롱")

scene("f_waffle", "Eat", "淋了楓糖的格子鬆餅",
      bg("brick"),
      shape("M8 20Q8 8 20 8H80Q92 8 92 20V80Q92 92 80 92H20Q8 92 8 80Z", "yellow"),
      *[rect(x, y, 14, 14, "orange") for x in (14, 33, 53, 72) for y in (14, 33, 53, 72)],
      shape("M30 32Q44 22 62 30Q80 32 74 50Q78 64 72 76Q70 86 66 76Q64 68 56 70Q50 72 48 84Q44 90 41 82Q42 70 32 66Q22 60 27 48Q22 38 30 32Z", "brown"),
      shape("M39 40L58 36L63 53L44 57Z", "cream"), line("M45 44L54 42", 3, "yellow"))
words("f_waffle", "鬆餅", "鬆餅", "waffle", "pancake", "gaufre", "ワッフル", "パンケーキ", "와플", "팬케이크")

scene("f_icecream", "Eat", "兩球冰淇淋甜筒",
      bg("sky"),
      line("M66 20L82 4", 6, "brown"),
      shape("M28 52H72L52 97Q50 100 48 97Z", "orange"),
      line("M38 56L58 80M54 56L63 68M62 56L42 80M46 56L37 68", 2.5, "brown"),
      oval(50, 24, 20, 19, "brick"),
      oval(50, 46, 26, 16, "cream"), line("M30 50V56M42 54V64M56 54V59M69 50V58", 9, "cream"),
      line("M40 20Q42 13 49 12", 4, "cream"))
words("f_icecream", "冰淇淋", "冰淇淋", "霜淇淋", "雪糕", "ice cream", "gelato", "gelateria", "glacier artisan", "アイスクリーム", "ソフトクリーム", "아이스크림", "ไอศกรีม")

scene("f_cake", "Eat", "一塊草莓蛋糕",
      bg("leaf"),
      oval(50, 88, 47, 9, "sky"),
      rect(10, 46, 80, 40, "yellow"), rect(10, 60, 80, 6, "brick"), rect(10, 66, 80, 5, "cream"),
      shape("M10 48L58 26Q82 28 90 48V52H10Z", "cream"), line("M18 52V56M34 52V58M50 52V55M66 52V59M82 52V56", 9, "cream"),
      shape("M62 41Q48 30 52 18Q62 10 72 18Q76 30 62 41Z", "brick"), shape("M48 17Q54 15 55 9Q59 12 62 8Q65 12 69 9Q70 15 76 17Q62 23 48 17Z", "green"),
      line("M58 23V25M66 23V25M62 30V32", 2.5, "yellow"))
words("f_cake", "蛋糕", "蛋糕", "甜點店", "洋菓子", "cake shop", "cheesecake", "pâtisserie", "patisserie", "pasticceria", "konditorei", "ケーキ", "케이크")

scene("f_donut", "Eat", "灑了彩色糖粒的甜甜圈",
      bg("sky"),
      oval(50, 51, 44, 43, "orange"),
      shape("M50 12Q66 9 76 20Q90 26 88 42Q94 56 84 66Q82 82 66 84Q52 92 40 85Q24 86 18 72Q6 62 12 48Q8 32 22 24Q34 10 50 12Z", "brick"),
      oval(50, 50, 17, 16, "orange"), oval(50, 51, 12, 11, "sky"),
      *[line(d, 4, c) for d, c in (("M28 34L33 30M66 74L72 71M44 21L50 22", "yellow"), ("M24 52V58M72 32L77 36M48 77L54 78", "cream"),
                                   ("M36 70L31 66M77 52V58M60 22L64 25", "leaf"))])
words("f_donut", "甜甜圈", "甜甜圈", "多拿滋", "donut", "doughnut", "ドーナツ", "도넛", "โดนัท")

scene("f_chocolate", "Eat", "拆開包裝的一片巧克力",
      bg("orange"),
      shape("M20 6H58Q58 14 66 15Q67 24 80 24V70H20Z", "brown"),
      line("M40 8V60M60 16V60M22 25H78M22 43H78", 2.5, "orange"),
      shape("M14 58L23 50L32 58L41 50L50 58L59 50L68 58L77 50L86 58V70H14Z", "cream"),
      rect(16, 64, 68, 32, "night"), shape("M50 69L62 80L50 91L38 80Z", "yellow"))
words("f_chocolate", "巧克力", "巧克力店", "巧克力專賣", "巧克力工廠", "巧克力博物館", "chocolatier", "chocolaterie", "chocolate shop", "chocolate factory", "chocolate museum", "schokolade", "チョコレート", "쇼콜라", "초콜릿")

scene("f_bakery", "Eat", "一籃剛出爐的麵包",
      bg("green"),
      line("M32 60L20 14", 16, "orange"), line("M50 60V10", 16, "yellow"), line("M68 60L80 14", 16, "orange"),
      line("M18 24L27 20M22 38L31 34M46 20L55 15M46 34L55 29M73 20L82 24M69 34L78 38", 3.5, "brown"),
      oval(28, 56, 19, 14, "yellow"), oval(72, 56, 19, 14, "yellow"), oval(50, 56, 17, 14, "orange"),
      line("M21 52Q28 47 35 52M65 52Q72 47 79 52M44 51Q50 46 56 51", 3, "brown"),
      shape("M12 62H88L80 94H20Z", "brown"),
      line("M18 74H82M21 85H79", 4, "orange"), line("M8 62H92", 9, "orange"))
words("f_bakery", "麵包店", "麵包店", "烘焙坊", "麵包坊", "吐司專賣", "bakery", "boulangerie", "bäckerei", "panadería", "panificio", "パン屋", "ベーカリー", "빵집", "베이커리")

# ---------- 一整盤的 ----------

scene("f_brunch", "Eat", "放了太陽蛋的酪梨吐司",
      bg("brown"),
      shape("M12 36Q2 10 28 8H72Q98 10 88 36Q85 40 85 46V84Q85 94 75 94H25Q15 94 15 84V46Q15 40 12 36Z", "orange"),
      shape("M19 33Q12 16 30 15H70Q88 16 81 33Q78 38 78 45V82Q78 87 73 87H27Q22 87 22 82V45Q22 38 19 33Z", "leaf"),
      shape("M34 38Q42 24 56 31Q72 28 72 44Q82 58 68 66Q58 80 44 70Q26 70 28 54Q24 44 34 38Z", "cream"),
      oval(50, 50, 12, 12, "yellow"), line("M44 48Q45 44 49 43", 3, "cream"),
      oval(30, 79, 7, 6, "brick"), oval(72, 78, 7, 6, "brick"), oval(70, 23, 7, 6, "brick"))
words("f_brunch", "早午餐", "早午餐", "brunch", "all day breakfast", "ブランチ", "브런치")

scene("f_salad", "Eat", "木碗裡的生菜沙拉",
      bg("yellow"),
      line("M24 44L8 10M76 44L92 10", 5, "brown"), oval(8, 11, 6, 9, "brown"), oval(92, 11, 6, 9, "brown"),
      *[oval(x, y, rx, ry, c) for x, y, rx, ry, c in (
          (24, 44, 17, 14, "green"), (50, 32, 20, 17, "green"), (76, 44, 17, 14, "green"),
          (37, 41, 15, 14, "leaf"), (64, 40, 15, 14, "leaf"))],
      oval(50, 46, 11, 10, "brick"), oval(27, 47, 9, 8, "cream"), oval(27, 47, 4.5, 4, "orange"),
      ring(74, 48, 7, 6.5, 3, "green"), oval(74, 48, 5.5, 5, "cream"),
      line("M50 24V33M37 34V38M64 32V37", 2.5, "cream"),
      shape("M6 52H94Q92 92 62 92H38Q8 92 6 52Z", "brick"), line("M13 66Q50 78 87 66", 4, "orange"))
words("f_salad", "沙拉", "沙拉", "輕食", "salad", "poke bowl", "サラダ", "샐러드")

scene("f_fishchips", "Eat", "一份炸魚薯條",
      bg("sky"),
      *[fry(x0, y0, x1, 72, c, 8) for x0, y0, x1, c in (
          (8, 28, 20, "yellow"), (20, 16, 28, "orange"), (32, 22, 36, "yellow"), (44, 12, 46, "orange"), (56, 20, 54, "yellow"),
          (68, 14, 62, "orange"), (82, 26, 70, "yellow"))],
      shape("M4 58H96L84 94H16Z", "night"),
      shape("M4 60L16 52L28 60L40 52L52 60L64 52L76 60L88 52L96 60L93 68H7Z", "cream"),
      shape("M8 58Q18 34 48 36Q64 37 74 47L94 34Q88 50 94 68L74 58Q62 72 40 71Q16 71 8 58Z", "orange"),
      line("M26 48L32 54M40 45L46 51M54 46L60 52M32 60L38 65M48 58L54 63", 3.5, "brown"),
      shape("M62 90Q64 72 80 72Q94 74 94 90Z", "yellow"), line("M71 86L79 79L87 86", 2.5, "cream"))
words("f_fishchips", "炸魚薯條", "炸魚薯條", "炸魚店", "fish and chips", "fish & chips", "fish 'n' chips", "chippy", "フィッシュアンドチップス", "피쉬앤칩스")

scene("f_oyster", "Eat", "打開的生蠔和檸檬",
      bg("brick"),
      shape("M20 6Q34 2 46 10Q60 8 68 20Q82 24 84 38Q96 48 90 62Q92 78 78 82Q70 96 54 90Q38 94 32 80Q18 74 20 60Q8 48 14 36Q6 18 20 6Z", "roof"),
      shape("M25 16Q36 12 45 20Q56 19 62 29Q74 33 76 45Q84 54 79 64Q79 73 70 75Q62 84 53 79Q42 81 39 71Q28 66 30 55Q20 46 24 36Q17 24 25 16Z", "sky"),
      shape("M36 40Q42 30 54 36Q68 42 70 56Q70 70 58 70Q44 70 40 58Q32 50 36 40Z", "cream"),
      line("M58 44Q66 52 64 63", 4, "roof"),
      line("M30 22L34 27", 5, "cream"), line("M13 26L17 27M52 8.5L51 13M84 50L89 51M32 80L36 77", 2.5, "cream"),
      shape("M4 96Q4 70 24 70Q44 70 44 96Z", "yellow"), line("M24 92V78M14 92L18 81M34 92L30 81", 3, "cream"))
words("f_oyster", "生蠔", "生蠔", "牡蠣", "蚵仔", "oyster bar", "oyster house", "oysters", "huîtres", "かき小屋", "牡蠣小屋", "オイスター", "굴구이")

scene("f_lobster", "Eat", "一隻紅色的龍蝦",
      bg("cream"),
      line("M46 32Q40 14 48 2M54 32Q60 14 52 2", 2.5, "brick"),
      line("M38 40L20 48M36 48L18 60M38 55L24 70M62 40L80 48M64 48L82 60M62 55L76 70", 4, "brick"),
      line("M40 36Q24 40 20 28M60 36Q76 40 80 28", 7, "brick"),
      shape("M22 34Q2 26 8 8Q12 2 17 8Q18 14 22 18Q24 10 30 8Q38 20 30 30Q26 35 22 34Z", "brick"),
      shape("M78 34Q98 26 92 8Q88 2 83 8Q82 14 78 18Q76 10 70 8Q62 20 70 30Q74 35 78 34Z", "brick"),
      shape("M50 86L30 96Q24 86 38 80L50 78L62 80Q76 86 70 96Z", "orange"),
      shape("M50 24Q66 34 65 56H35Q34 34 50 24Z", "brick"),
      line("M40 59H60M41 67H59M43 75H57", 9, "brick"), line("M38 63.5H62M40 71.5H60M43 80H57M50 36V50", 2.5, "orange"),
      oval(45, 32, 2.2, 2.2, "brown"), oval(55, 32, 2.2, 2.2, "brown"))
words("f_lobster", "龍蝦", "龍蝦", "lobster", "homard", "ロブスター", "랍스터", "ล็อบสเตอร์")

scene("f_curry", "Eat", "銅鍋咖哩和一片烤餅",
      bg("night"),
      shape("M46 60Q42 30 64 16Q76 9 84 0Q102 22 98 48Q96 72 76 78Q52 80 46 60Z", "cream"),
      oval(83, 18, 5, 4, "orange"), oval(68, 30, 8, 5, "orange"), oval(87, 38, 6, 7, "orange"), oval(74, 46, 5, 4, "orange"), oval(85, 60, 6, 4, "orange"),
      line("M6 58H78", 9, "yellow"),
      shape("M8 56H76Q76 94 52 94H32Q8 94 8 56Z", "yellow"), line("M17 74Q42 84 67 74", 4, "orange"),
      oval(42, 56, 34, 13, "yellow"), oval(42, 56, 28, 9, "brick"),
      line("M24 56Q32 50 42 55T60 55", 3.5, "cream"),
      oval(36, 61, 5, 2.5, "orange"), shape("M50 50Q54 42 62 45Q60 53 50 50Z", "leaf"))
words("f_curry", "印度咖哩與烤餅", "印度咖哩", "印度料理", "印度餐廳", "印度烤餅", "indian restaurant", "indian curry", "tandoori", "masala", "biryani", "butter naan", "インドカレー", "インド料理", "인도 커리")

scene("f_kebab", "Eat", "旋轉烤肉柱",
      bg("yellow"),
      rect(78, 8, 22, 80, "roof"), line("M86 18V78M94 18V78", 4, "orange"),
      line("M44 2V94", 5, "roof"),
      shape("M12 20Q44 12 76 20L60 82Q44 88 28 82Z", "brick"),
      line("M15 32Q30 39 44 33T72 32M19 46Q32 53 44 47T68 46M23 60Q34 66 44 61T65 60M27 73Q36 79 44 74T61 73", 4, "orange"),
      line("M20 25L34 27M50 40L62 39M28 54L38 55M48 68L56 67", 3.5, "brown"),
      oval(44, 14, 13, 7, "green"), oval(44, 90, 34, 6, "roof"), rect(0, 94, 100, 6, "brown"))
words("f_kebab", "沙威瑪", "沙威瑪", "土耳其烤肉", "旋轉烤肉", "kebab", "döner", "doner", "shawarma", "gyros", "ケバブ", "케밥", "شاورما")

# ---------- 喝的 ----------

scene("f_wine", "Eat", "一杯紅酒和酒瓶",
      bg("leaf"),
      rect(0, 88, 100, 12, "brown"),
      shape("M68 6H82V32Q94 38 94 50V90H56V50Q56 38 68 32Z", "green"), rect(66, 4, 18, 13, "brick"), rect(56, 56, 38, 20, "cream"),
      line("M32 62V88M18 90H46", 5, "cream"),
      shape("M8 20H56Q62 64 32 66Q2 64 8 20Z", "cream"), shape("M8 38H56Q55 61 32 61Q9 61 8 38Z", "brick"),
      line("M16 44Q17 51 22 54", 3, "cream"))
words("f_wine", "紅酒", "紅酒", "葡萄酒", "酒莊", "wine bar", "winery", "wine cellar", "vinothek", "enoteca", "ワイン", "와인")

scene("f_cocktail", "Eat", "插著小傘的雞尾酒",
      bg("night"),
      line("M50 60V88M30 90H70", 6, "sky"),
      shape("M8 28H92L50 70Z", "sky"), shape("M17 35H83L50 66Z", "orange"),
      line("M54 56L72 14", 3, "cream"), shape("M50 20Q56 0 76 5Q96 12 94 34Z", "brick"), shape("M64.5 24.5Q64 10 76 5Q84 14 79.5 29.5Z", "yellow"),
      oval(20, 26, 13, 13, "green"), oval(20, 26, 10, 10, "cream"), line("M20 18V34M12 26H28M14.5 20.5L25.5 31.5M25.5 20.5L14.5 31.5", 2, "green"),
      oval(44, 46, 6, 6, "brick"))
words("f_cocktail", "雞尾酒", "雞尾酒", "調酒", "cocktail", "speakeasy", "mixology", "tiki bar", "カクテル", "칵테일")

scene("f_whisky", "Eat", "加了大冰塊的威士忌",
      bg("roof"),
      rect(0, 80, 100, 20, "brown"),
      shape("M12 20H88L81 90H19Z", "sky"), shape("M15.5 42H84.5L80 80H20Z", "orange"),
      shape("M28 36L52 28L60 52L36 60Z", "cream"), shape("M56 48L74 44L78 62L60 66Z", "cream"),
      line("M35 41L47 37", 3, "sky"), line("M30 68L32 76M42 68V76M55 70V76M69 70L68 76", 4, "yellow"))
words("f_whisky", "威士忌", "威士忌", "蒸餾所", "蒸餾廠", "whisky", "whiskey", "distillery", "ウイスキー", "蒸溜所", "위스키")

scene("f_juice", "Eat", "一杯柳橙汁和半顆柳橙",
      bg("leaf"),
      line("M64 40L74 4L88 4", 5, "brick"),
      shape("M40 20H92L85 94H47Z", "cream"), shape("M43 34H89L83.5 89H48.5Z", "orange"),
      line("M80 42L77 78", 4, "yellow"),
      oval(28, 70, 26, 26, "orange"), oval(28, 70, 21, 21, "cream"), oval(28, 70, 18, 18, "yellow"),
      line("M28 52V88M10 70H46M15.3 57.3L40.7 82.7M40.7 57.3L15.3 82.7", 2.8, "cream"))
words("f_juice", "果汁", "果汁", "鮮榨", "冰沙", "juice", "smoothie", "ジュース", "주스", "น้ำผลไม้")

scene("f_tea", "Eat", "陶茶壺和一個小茶杯",
      bg("yellow"),
      rect(0, 82, 100, 18, "brown"),
      line("M50 18Q44 13 50 8T50 -2", 4, "cream"),
      ring(20, 52, 13, 15, 6, "brick"),
      line("M70 64Q83 60 85 40", 10, "brick"), line("M82 36L93 34", 6, "brick"),
      oval(46, 56, 29, 27, "brick"), rect(28, 78, 36, 6, "brick"),
      shape("M28 35Q46 20 64 35Z", "brick"), oval(46, 24, 5, 5, "brick"), line("M28 37H64", 4, "orange"),
      line("M27 52Q28 46 32 43", 4, "orange"),
      shape("M66 72H98Q97 92 88 92H76Q67 92 66 72Z", "cream"), oval(82, 73, 16, 5, "cream"), oval(82, 73, 12, 3, "green"))
words("f_tea", "茶壺茶館", "茶館", "茶藝館", "茶坊", "茶舍", "tea house", "teahouse", "tea room", "tearoom", "afternoon tea", "salon de thé", "ティーハウス", "찻집", "티하우스")

# ---------- 米和麵、亞洲日常 ----------

scene("f_fruit", "Eat", "木箱裡的西瓜和鳳梨",
      bg("sky"),
      shape("M28 30Q12 26 8 12Q20 14 24 22Q20 8 28 0Q36 8 32 22Q36 14 48 12Q44 26 28 30Z", "green"),
      oval(28, 52, 17, 25, "yellow"), line("M16 38L42 62M13 50L34 72M40 38L14 62M43 50L24 72", 2.5, "orange"),
      shape("M38 74Q38 36 66 36Q94 36 94 74Z", "green"), shape("M43 74Q44 41 66 41Q88 41 89 74Z", "cream"),
      shape("M47 74Q48 45 66 45Q84 45 85 74Z", "brick"), line("M58 57V60M67 53V56M75 58V61", 3.5, "brown"),
      rect(4, 68, 92, 28, "brown"), rect(4, 68, 92, 8, "orange"), rect(4, 80, 92, 8, "orange"),
      rect(4, 66, 8, 32, "orange"), rect(88, 66, 8, 32, "orange"))
words("f_fruit", "水果攤", "水果攤", "水果店", "水果行", "水果市場", "青果市場", "fruit stand", "fruit market", "fruit shop", "フルーツパーラー", "果物", "과일가게", "ร้านผลไม้")

scene("f_congee", "Eat", "配油條的一碗粥",
      bg("brick"),
      line("M66 56L78 8M77 58L89 11", 11, "orange"), line("M70 38L80 41M74 24L84 27", 2.5, "brown"),
      line("M30 52L10 18", 8, "sky"),
      shape("M4 50H96Q94 84 66 88V95H34V88Q6 84 4 50Z", "night"), line("M14 68Q50 86 86 68", 4, "sky"),
      oval(50, 50, 46, 15, "night"), oval(50, 50, 40, 11, "cream"),
      shape("M18 50Q24 43 34 46L30 54Q22 54 18 50Z", "roof"), shape("M36 55Q40 48 50 50L47 57Q40 58 36 55Z", "roof"),
      line("M52 54H56M60 47H64M48 45H51M68 53H71", 3.5, "green"))
words("f_congee", "粥", "粥", "congee", "porridge", "お粥", "おかゆ", "죽집", "โจ๊ก", "cháo")

scene("f_dumpling", "Eat", "筷子夾起一顆水餃",
      bg("green"),
      line("M96 2L50 38", 5, "yellow"),
      oval(50, 91, 36, 8, "roof"), oval(50, 89, 29, 5, "brown"),
      *[oval(x, y, 9, 9, "cream") for x, y in ((14, 46), (24, 36), (37, 29), (50, 27), (63, 29), (76, 36), (86, 46))],
      shape("M5 56Q8 30 50 28Q92 30 95 56Q94 76 74 76H26Q6 76 5 56Z", "cream"),
      line("M14 56Q22 41 50 41Q78 41 86 56", 3.5, "orange"),
      line("M20 41L25 47M32 33L35 42M44 30L45 40M56 30L55 40M68 33L65 42M80 41L75 47", 3, "orange"),
      line("M99 18L60 56", 5, "yellow"))
words("f_dumpling", "水餃", "水餃", "餃子", "煎餃", "鍋貼", "dumpling", "gyoza", "pierogi", "ギョーザ", "만두", "เกี๊ยว")

scene("f_friedrice", "Eat", "大火翻炒的一鍋炒飯",
      bg("leaf"),
      line("M76 44L99 32", 9, "brown"),
      shape("M10 42Q16 18 42 20Q68 16 78 42Z", "yellow"),
      shape("M4 40H84Q82 74 44 74Q6 74 4 40Z", "roof"), line("M13 48Q15 56 22 61", 4, "cream"),
      shape("M14 101Q4 84 14 66Q18 78 24 77Q22 62 34 52Q34 68 42 71Q47 64 44 54Q60 63 58 77Q65 74 65 63Q82 82 72 101Z", "orange"),
      shape("M27 101Q22 91 30 82Q34 89 38 87Q38 79 45 74Q53 81 51 89Q56 88 57 82Q66 92 58 101Z", "yellow"),
      *[oval(x, y, rx, ry, c) for x, y, rx, ry, c in (
          (22, 13, 6, 3.5, "cream"), (38, 6, 6, 3.5, "yellow"), (56, 9, 6, 3.5, "cream"), (71, 15, 6, 3.5, "yellow"),
          (47, 13, 4, 4, "brick"), (27, 3, 4, 4, "green"), (71, 4, 4, 4, "brick"), (84, 24, 6, 3.5, "cream"), (9, 22, 4, 4, "green"),
          (27, 33, 4.5, 4.5, "green"), (44, 28, 6, 3.5, "cream"), (60, 33, 4.5, 4.5, "brick"), (43, 37, 4, 3, "green"))])
words("f_friedrice", "炒飯", "炒飯", "熱炒", "快炒", "fried rice", "nasi goreng", "チャーハン", "炒飯専門", "볶음밥", "ข้าวผัด", "cơm chiên")

scene("f_noodles", "Eat", "麵杓把麵倒進一碗湯裡",
      bg("sky"),
      line("M62 22L98 6", 8, "brown"),
      line("M20 34Q16 48 24 66M28 36Q24 50 33 66M36 38Q33 52 42 66M44 38Q42 52 51 66", 6, "yellow"),
      shape("M10 32Q22 44 40 42Q62 38 68 14Z", "roof"), line("M10 32L68 14", 7, "cream"),
      line("M30 34L34 38M41 30L45 36M52 26L56 30", 3, "cream"),
      oval(50, 65, 44, 12, "cream"), oval(50, 64, 38, 8, "orange"),
      line("M22 63Q30 58 36 63T50 63", 5, "yellow"),
      shape("M56 66Q58 46 72 44Q86 52 78 67Z", "green"), line("M67 64L72 52", 3.5, "leaf"),
      shape("M6 64Q28 74 50 74Q72 74 94 64Q92 88 68 92V97H32V92Q8 88 6 64Z", "cream"),
      line("M13 78Q50 94 87 78", 5, "brick"))
words("f_noodles", "湯麵", "湯麵", "麵館", "麵店", "麵攤", "noodle", "麺処", "국수", "칼국수", "ก๋วยเตี๋ยว", "bún bò", "bún chả")

scene("f_buffet", "Eat", "掀開蓋子的兩個保溫餐爐，菜盛得滿滿的",
      bg("brick"),
      rect(0, 72, 100, 28, "cream"), *[oval(x, 73, 10, 8, "yellow") for x in (0, 20, 40, 60, 80, 100)], rect(0, 66, 100, 7, "yellow"),
      *[p for x, a, b in ((3, "orange", "yellow"), (52, "green", "leaf")) for p in (
          shape(f"M{x + 1} 44Q{x + 1} 12 {x + 22.5} 12Q{x + 44} 12 {x + 44} 44Z", "sky"), line(f"M{x + 9} 34Q{x + 11} 22 {x + 20} 20", 3, "cream"),
          line(f"M{x + 17} 9H{x + 28}", 5, "roof"),
          *[oval(x + dx, y, 8, 7, c) for dx, y, c in ((10, 43, a), (23, 39, a), (35, 43, a), (16, 45, b), (29, 45, b))],
          rect(x, 45, 45, 13, "roof"), rect(x - 1, 44, 47, 4, "cream"),
          rect(x + 5, 58, 4, 9, "roof"), rect(x + 36, 58, 4, 9, "roof"))],
      line("M66 41L84 24", 4.5, "roof"),
      *[oval(26, y, 18, 4.5, c) for y, c in ((94, "roof"), (91, "sky"), (88, "roof"), (85, "sky"))])
words("f_buffet", "自助餐", "自助餐", "吃到飽", "buffet", "all you can eat", "食べ放題", "ビュッフェ", "バイキング", "뷔페", "บุฟเฟ่ต์")

scene("f_veggie", "Eat", "花椰菜、紅蘿蔔和茄子",
      bg("cream"),
      shape("M42 56H58L62 92Q50 98 38 92Z", "leaf"), line("M46 66L30 52M54 66L70 52", 8, "leaf"),
      *[oval(x, y, r, r, "green") for x, y, r in ((28, 42, 16), (42, 26, 17), (60, 26, 17), (73, 42, 16), (50, 44, 16))],
      line("M34 38L36 36M48 24L50 22M64 32L66 30M52 46L54 44", 3.5, "leaf"),
      line("M16 58Q8 52 6 44M19 57Q18 48 22 42", 4, "green"),
      shape("M8 62Q18 52 30 62Q34 80 26 97Q22 101 18 97Q6 80 8 62Z", "orange"), line("M10 70H18M24 78H31M13 85H20", 2.5, "brick"),
      shape("M74 64Q88 58 94 70Q100 98 82 98Q66 96 70 76Z", "night"), shape("M70 72Q72 58 84 58Q94 60 95 71Q88 66 83 72Q77 66 70 72Z", "green"),
      line("M83 60L86 52", 5, "green"))
words("f_veggie", "素食", "素食", "蔬食", "vegan", "vegetarian", "精進料理", "ヴィーガン", "ベジタリアン", "채식", "비건", "อาหารเจ", "quán chay")

scene("f_foodcourt", "Eat", "三個攤位和用餐桌的美食街",
      bg("night"),
      *[p for x, c in ((3, "brick"), (35, "yellow"), (67, "green")) for p in (
          rect(x, 6, 30, 27, c), rect(x, 37, 30, 20, "cream"), rect(x, 55, 30, 13, c))],
      shape("M9 19H27Q26 29 18 29Q10 29 9 19Z", "cream"), line("M15 16V11M21 16V11", 2.5, "cream"),
      shape("M41 18Q42 10 50 10Q58 10 59 18Z", "brick"), line("M42 21H58", 3.5, "green"), shape("M41 24H59Q58 29 54 29H46Q42 29 41 24Z", "brick"),
      shape("M75 15H89L87 29H77Z", "cream"), line("M82 14L85 9", 2.5, "cream"),
      rect(0, 68, 100, 32, "brown"),
      line("M28 82V98M74 82V98", 5, "roof"), oval(28, 80, 22, 7, "orange"), oval(74, 80, 22, 7, "orange"),
      oval(6, 94, 9, 5, "sky"), oval(51, 94, 9, 5, "sky"), oval(96, 94, 9, 5, "sky"))
words("f_foodcourt", "美食街", "美食街", "美食廣場", "小吃街", "food court", "food hall", "hawker centre", "hawker center", "フードコート", "푸드코트", "ศูนย์อาหาร")

scene("f_foodtruck", "Eat", "掀開窗板的餐車",
      bg("leaf"),
      rect(0, 82, 100, 18, "roof"), line("M6 92H24M42 92H60M78 92H94", 3, "yellow"),
      shape("M66 34H82Q86 34 88 40L95 56V80H66Z", "brick"), shape("M72 41H81L87 56H72Z", "sky"),
      rect(4, 20, 64, 60, "orange"), rect(4, 70, 91, 10, "brick"),
      rect(12, 36, 46, 22, "brown"), oval(26, 52, 7, 6, "yellow"), oval(44, 52, 7, 6, "yellow"), rect(9, 56, 52, 5, "cream"),
      *[shape(f"M{10 + i * 10} 26H{20 + i * 10}L{21.6 + i * 10.8} 42H{8 + i * 11.2}Z", c) for i, c in enumerate(("brick", "cream", "brick", "cream", "brick"))],
      oval(24, 82, 10, 10, "night"), oval(24, 82, 4, 4, "cream"), oval(78, 82, 10, 10, "night"), oval(78, 82, 4, 4, "cream"),
      rect(90, 62, 6, 6, "yellow"))
words("f_foodtruck", "餐車", "餐車", "行動餐車", "food truck", "foodtruck", "food cart", "キッチンカー", "푸드트럭")

scene("f_pudding", "Eat", "淋著焦糖的布丁",
      bg("sky"),
      oval(50, 84, 47, 12, "cream"), oval(50, 82, 40, 8, "brown"),
      shape("M28 26H72L85 76Q84 86 50 86Q16 86 15 76Z", "yellow"),
      shape("M28 26Q28 17 50 17Q72 17 72 26L75 38Q75 48 69 47Q64 46 64 38Q62 34 58 38V50Q57 58 51 57Q46 56 46 48V40Q43 35 39 40Q38 48 31 46Q25 44 26 34Z", "brown"),
      line("M36 24Q44 21 52 22", 3.5, "orange"), line("M24 66L26 58", 4.5, "cream"))
words("f_pudding", "布丁", "布丁", "焦糖布丁", "pudding", "crème caramel", "プリン", "푸딩")

scene("f_crepe", "Eat", "紙套包著的草莓可麗餅",
      bg("night"),
      oval(34, 26, 15, 14, "cream"), oval(56, 20, 16, 15, "cream"), oval(74, 30, 13, 12, "cream"),
      shape("M44 36Q32 26 36 14Q46 6 54 14Q58 26 44 36Z", "brick"), shape("M69 32Q59 25 62 14Q71 8 78 15Q81 26 69 32Z", "brick"),
      line("M42 18V19M48 22V23M68 18V19M72 23V24", 2.5, "yellow"),
      shape("M8 36Q24 22 34 34Q50 44 66 32Q80 22 92 36L56 95Q50 100 44 95Z", "yellow"),
      shape("M66 32Q80 22 92 36L56 95Q50 100 47 97Z", "orange"),
      line("M24 40Q28 36 32 40M40 52Q44 48 48 52", 3, "orange"),
      shape("M24 60L74 56L78 59L56 95Q50 100 44 95Z", "sky"), line("M36 62L50 92M49 60L57 82M62 59L64 72", 4, "cream"))
words("f_crepe", "可麗餅", "可麗餅", "crepe", "crêpe", "crêperie", "creperie", "galette", "クレープ", "크레페")


def eggroll(x, y):
    """蛋餅切段：黃的一捲，看得到裡面的螺旋"""
    return (line(f"M{x} {y}L{x + 7} {y - 7}", 21, "orange"), oval(x, y, 10.5, 10.5, "yellow"),
            line(f"M{x + 1} {y}Q{x - 5} {y + 1} {x - 4} {y - 3}Q{x - 1} {y - 8} {x + 5} {y - 4}Q{x + 8} {y + 3} {x + 1} {y + 6}", 2.6, "orange"))


scene("f_twbreakfast", "Eat", "切段的蛋餅和一杯豆漿",
      bg("green"),
      line("M82 16L86 0", 5, "brick"),
      shape("M66 12H98L94 56H70Z", "sky"), shape("M69 24H95L92 52H72Z", "cream"), rect(64, 9, 36, 6, "cream"),
      oval(48, 82, 47, 15, "cream"), oval(48, 80, 40, 10, "brown"),
      *[p for x, y in ((6, 62), (49, 62), (27, 42)) for p in (
          line(f"M{x + 9} {y + 9}H{x + 31}", 20, "cream"), line(f"M{x + 9} {y + 9}H{x + 31}", 14, "yellow"),
          line(f"M{x + 32} {y + 9}H{x + 10}", 3, "cream"),
          line(f"M{x + 9} {y - 1}H{x + 13}M{x + 20} {y - 1}H{x + 27}", 2.6, "orange"),
          line(f"M{x + 12} {y + 5}H{x + 14}M{x + 25} {y + 5}H{x + 27}M{x + 18} {y + 13}H{x + 20}", 2.8, "green"))])
words("f_twbreakfast", "早餐店蛋餅豆漿", "蛋餅", "豆漿", "早餐店", "燒餅油條", "中式早餐", "soy milk")


# ---------- 預覽 ----------

def svg(pieces):
    return '<svg viewBox="0 0 100 100">' + "".join(svg_piece(*p) for p in pieces) + "</svg>"


def page(dark):
    cells = ""
    for k in SCENES:
        art = svg(SCENES[k])
        cells += (f'<div class="cell"><div class="card"><div class="art">{art}</div><b>{NAMES[k]}</b><i>{k}</i></div>'
                  f'<div class="side"><div class="t64">{art}</div><div class="t44">{art}</div></div></div>')
    paper, card, ink, sub = ("#000", "#1C1C1E", "#F2F2F2", "#A0A0A6") if dark else ("#F7F4EE", "#fff", "#1D1D1F", "#66666D")
    return f"""<!doctype html><meta charset="utf-8"><style>
body{{margin:0;padding:20px;background:{paper};color:{ink};font-family:"Microsoft JhengHei",sans-serif;width:1160px}}
h2{{font-size:18px;line-height:24px;margin:0 0 12px}}
.grid{{display:grid;grid-template-columns:repeat(6,1fr);gap:18px 12px}}
.cell{{display:grid;grid-template-columns:112px 64px;gap:6px;align-content:start}}
.card{{width:104px;padding:4px;border-radius:14px;background:{card}}}
.art{{width:104px;height:104px;border-radius:10px;overflow:hidden}}
svg{{display:block;width:100%;height:100%}}
b{{display:block;font-size:13px;line-height:17px;padding:5px 6px 0}}
i{{display:block;font-size:11px;padding:0 6px 4px;color:{sub};font-style:normal}}
.t64{{width:64px;height:64px;border-radius:10px;overflow:hidden}}
.t44{{width:44px;height:44px;border-radius:8px;overflow:hidden;margin-top:8px}}
</style><h2>F 吃喝　{len(SCENES)} 種</h2><div class="grid">{cells}</div>"""


def shoot(html, png, w, h, scale=2):
    # 暫存檔放系統暫存資料夾、每次不同名，別區同時跑也不會互蓋
    with tempfile.TemporaryDirectory(prefix="scenes_f_") as d:
        tmp = Path(d) / "page.html"
        tmp.write_text(html, "utf8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--force-device-scale-factor={scale}",
                        f"--window-size={w},{h}", f"--screenshot={png}", tmp.as_uri()], check=True, capture_output=True)


def check():
    assert len(SCENES) == 40 and set(SCENES) == set(NAMES) == set(WORDS)
    for k, pieces in SCENES.items():
        assert k.startswith("f_") and WORDS[k], k
        for kind, a, ink in pieces:
            assert ink in INK, (k, ink)
            if kind in ("shape", "line"):
                assert set(c for c in a[0] if c.isalpha()) <= set("MLHVQTCZ"), (k, a[0])
    # 不同種類的比對字不能一樣。長的包著短的可以（炸魚薯條／薯條），比對時要先看長的
    flat = [w.lower() for ws in WORDS.values() for w in ws]
    assert len(flat) == len(set(flat)), sorted(w for w in set(flat) if flat.count(w) > 1)


if __name__ == "__main__":
    check()
    shoot(page(False), HERE / "預覽-f-淺色.png", 1200, 1310)
    shoot(page(True), HERE / "預覽-f-深色.png", 1200, 1310)
    print(len(SCENES), "種")
