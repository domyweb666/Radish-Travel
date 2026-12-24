# 泰國、越南、中國港澳、通用的場景圖座標。格式、顏色、函式都沿用上一層的 scenes.py（那份不改）。
# 跑法：python scenes_sea.py，重出兩張「預覽-泰越中與通用」。還沒進 app。
# 路徑只用 M L H V Q T C Z（大寫），之後可以直接交給 build.py 轉 Swift。
import math
import re
import subprocess
import sys
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from build import CHROME, svg_piece  # noqa: E402
from scenes import bg, line, oval, rect, ring, roof, shape  # noqa: E402

SCENES, LABELS, FILES, NAMES, EXAMPLES = {}, {}, {}, {}, {}


def scene(key, file, name, label, examples, *pieces):
    SCENES[key], LABELS[key], FILES[key] = list(pieces), label, file
    NAMES[key], EXAMPLES[key] = name, examples


def tilt(piece, deg):
    """繞著中心轉一個角度。路徑只能有 M L Q C T Z 這幾種成對座標（H 先寫成 L）；圓只轉圓心"""
    kind, a, ink = piece
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))

    def turn(x, y):
        return round(50 + (x - 50) * c - (y - 50) * s, 1), round(50 + (x - 50) * s + (y - 50) * c, 1)
    if kind == "oval":
        return kind, (*turn(a[0], a[1]), max(a[2:]), max(a[2:])), ink
    assert not re.search("[HVA]", a[0]), a[0]
    d = re.sub(r"(-?[\d.]+) (-?[\d.]+)", lambda m: "{} {}".format(*turn(float(m[1]), float(m[2]))), a[0])
    return kind, (d, *a[1:]), ink


def wall(q, width, n):
    """一段彎曲的城牆，上緣有垛口。q 是二次曲線的三個點，n 是垛口數"""
    (x0, y0), (x1, y1), (x2, y2) = q
    out = [line(f"M{x0} {y0}Q{x1} {y1} {x2} {y2}", width, "cream")]
    for i in range(n):
        t = (i + 0.5) / n
        x, y = ((1 - t) ** 2 * a + 2 * t * (1 - t) * b + t * t * c for a, b, c in ((x0, x1, x2), (y0, y1, y2)))
        out.append(rect(round(x - 1.5, 1), round(y - width / 2 - 2.5, 1), 3, 4, "cream"))
    return out


# ---------- 泰國 ----------

scene("wat", "Thai", "泰式寺廟", "三層尖屋頂的金色寺廟", "玉佛寺、臥佛寺、清邁帕辛寺",
      bg("sky"),
      line("M50 12Q49 7 53 3", 3, "yellow"),
      shape("M50 9L74 46H26Z", "brick"),
      shape("M50 19Q58 40 80 56H20Q42 40 50 19Z", "orange"),
      shape("M20 54H80L94 68H6Z", "brick"),
      shape("M50 30Q56 48 71 60H29Q44 48 50 30Z", "yellow"),
      line("M26 46L20 42M74 46L80 42M20 56L13 51M80 56L87 51M8 67L2 61M92 67L98 61", 3, "yellow"),
      rect(14, 66, 72, 24, "cream"),
      *[rect(x, 66, 6, 24, "yellow") for x in (14, 28, 66, 80)],
      shape("M42 90V74L50 65L58 74V90Z", "brown"),
      rect(6, 88, 88, 12, "green"))

scene("prang", "Thai", "高塔佛塔", "河邊一座高高的佛塔", "鄭王廟、大城柴瓦塔那蘭寺",
      bg("yellow"),
      line("M50 14V5", 3, "brown"),
      shape("M44 44Q42 22 50 12Q58 22 56 44Z", "cream"),
      shape("M41 44H59L62 56H38Z", "cream"), shape("M35 56H65L69 69H31Z", "cream"), shape("M27 69H73L79 84H21Z", "cream"),
      line("M43 44H57M37 56H63M30 69H70", 4, "brick"),
      *[p for x in (12, 88) for p in (
          shape(f"M{x - 5} 66Q{x - 5} 52 {x} 44Q{x + 5} 52 {x + 5} 66L{x + 9} 84H{x - 9}Z", "cream"),
          line(f"M{x - 5} 68H{x + 5}", 3, "brick"))],
      shape("M45 84V77Q45 73 50 73Q55 73 55 77V84Z", "brown"),
      rect(0, 84, 100, 16, "night"), line("M14 92H34M58 92H84", 3, "sky"))

scene("floatmarket", "Thai", "水上市場", "兩艘載滿水果的小船", "丹嫩莎朵水上市場、安帕瓦水上市場",
      bg("leaf"),
      rect(0, 34, 100, 66, "green"),
      *[oval(x, y, 7, 7, c) for x, y, c in ((40, 32, "yellow"), (54, 30, "yellow"), (68, 32, "yellow"), (82, 33, "brick"))],
      shape("M20 32Q28 38 60 38Q92 38 102 30V44Q92 50 62 50Q30 50 20 32Z", "brown"),
      *[oval(x, y, 9, 9, c) for x, y, c in ((26, 60, "brick"), (43, 56, "brick"), (34, 52, "brick"),
                                            (58, 60, "orange"), (73, 60, "orange"), (65, 52, "orange"))],
      shape("M0 54Q10 66 48 66Q86 66 98 52Q94 84 72 84H26Q6 84 0 54Z", "brown"),
      line("M12 70Q48 76 86 69", 3, "orange"),
      line("M10 92H32M56 94H84", 3, "leaf"))

scene("tuktuk", "Thai", "嘟嘟車", "一台三輪嘟嘟車", "曼谷嘟嘟車、考山路、清邁古城",
      bg("leaf"),
      rect(0, 86, 100, 14, "roof"),
      shape("M4 30Q4 16 18 14Q44 10 66 16Q74 18 76 30Z", "yellow"), rect(4, 28, 72, 5, "brick"),
      line("M9 33V58M44 33V62", 4, "brown"), line("M72 33L82 60", 4, "brown"),
      shape("M14 58V46Q14 40 20 40Q26 40 26 46V54H38V60H14Z", "brick"),
      shape("M4 56H42V72H60V60Q72 60 80 54Q90 56 92 70H80L72 80H4Z", "night"),
      rect(4, 61, 38, 5, "yellow"), oval(87, 59, 5, 5, "yellow"),
      line("M66 48L76 52", 4, "roof"),
      oval(22, 82, 10, 10, "brown"), oval(22, 82, 4, 4, "cream"),
      oval(84, 83, 9, 9, "brown"), oval(84, 83, 3.5, 3.5, "cream"))

scene("longtail", "Thai", "海島長尾船", "石灰岩小島前的長尾船", "皮皮島、甲米四島、攀牙灣",
      bg("sky"),
      shape("M20 58L22 40Q26 30 34 36L40 58Z", "roof"), shape("M21 46Q22 32 29 33Q36 34 37 46Q30 40 21 46Z", "green"),
      shape("M46 58L50 46L46 34L52 14Q60 6 66 16L70 24L74 10Q82 0 90 10L96 30L92 44L97 58Z", "roof"),
      shape("M49 24L52 14Q60 6 66 16L68 22Q62 18 58 26Q54 20 49 24Z", "green"), shape("M72 18L74 10Q82 0 90 10L94 24Q88 18 84 26Q78 16 72 18Z", "green"),
      line("M60 36V48M72 34V44M83 38V50", 3, "cream"),
      rect(0, 56, 100, 44, "leaf"),
      line("M46 78V66M78 78V66", 3, "brown"), shape("M38 68Q40 60 48 60H78Q86 60 88 68Z", "orange"),
      shape("M4 34Q14 70 36 74H98Q94 90 80 90H36Q6 86 4 34Z", "brown"),
      line("M6 50L14 48", 5, "yellow"), line("M7 57L18 54", 5, "brick"), line("M10 64L22 61", 5, "yellow"),
      line("M20 96H44M62 96H86", 3, "cream"))

scene("massage", "Thai", "泰式按摩", "草藥球、毛巾和一朵雞蛋花", "Let's Relax、臥佛寺按摩學校、Health Land",
      bg("leaf"),
      rect(0, 80, 100, 20, "brown"),
      line("M66 77H88", 13, "sky"), line("M67 64H87", 13, "cream"),
      line("M31 36V20", 13, "yellow"), line("M25 18H37M25 26H37", 3, "orange"),
      oval(31, 64, 25, 23, "yellow"), shape("M18 34L31 40L44 34L40 48H22Z", "yellow"),
      line("M31 48V60M24 48Q21 54 18 58M38 48Q41 54 44 58", 3, "orange"), line("M23 42H39", 6, "brick"),
      *[oval(x, y, 8, 8, "cream") for x, y in ((77, 25), (88, 33), (84, 46), (70, 46), (66, 33))],
      oval(77, 37, 6.5, 6.5, "orange"))

scene("padthai", "Thai", "炒河粉", "一盤蝦仁炒河粉", "Thip Samai、水門市場小吃",
      bg("green"),
      oval(48, 52, 43, 43, "cream"),
      oval(48, 52, 33, 31, "orange"),
      line("M54 30Q66 30 72 42M20 58Q30 52 38 60M24 68Q34 62 42 70M50 46Q62 38 74 52M36 78Q48 72 60 78", 4, "yellow"),
      line("M26 48Q26 32 38 32Q48 33 47 45", 9, "brick"), shape("M44 44H51L55 54L47 51L40 53Z", "brick"),
      line("M33 30L35 37M43 33L40 39", 2.5, "cream"),
      line("M49 70Q49 55 60 55Q70 56 69 67", 9, "brick"), shape("M66 66H73L77 75L69 72L62 74Z", "brick"),
      line("M55 53L57 60M65 56L62 62", 2.5, "cream"),
      shape("M10 62Q12 82 34 86Z", "green"), shape("M13 66Q17 80 30 83Z", "leaf"),
      line("M80 4L97 74M90 2L101 50", 4, "brown"))

scene("elephant", "Thai", "大象", "樹林邊的一頭大象", "清邁大象保護園區、考艾國家公園",
      bg("sky"),
      oval(12, 26, 24, 22, "green"), oval(84, 24, 28, 22, "green"),
      rect(0, 80, 100, 20, "leaf"),
      line("M89 46Q97 56 93 68", 4, "roof"),
      oval(63, 48, 29, 24, "roof"),
      rect(42, 54, 14, 36, "roof"), rect(73, 54, 14, 36, "roof"),
      oval(30, 40, 19, 19, "roof"),
      line("M19 46Q10 60 14 76Q17 85 26 81", 9, "roof"),
      line("M28 57Q27 66 20 67", 4, "cream"),
      shape("M36 26Q56 18 61 34Q62 50 50 60Q40 56 38 44Z", "brown"), oval(24, 37, 2.5, 2.5, "cream"),
      line("M45 88H53M76 88H84", 3, "cream"))

# ---------- 越南 ----------

scene("karst", "Viet", "海灣石林", "石林海灣裡的帆船", "下龍灣、蘭哈灣",
      bg("orange"),
      oval(50, 24, 10, 10, "yellow"),
      shape("M22 66V44Q24 30 32 32Q40 34 40 50V66Z", "leaf"), shape("M58 66V42Q60 30 67 32Q74 34 76 50V66Z", "leaf"),
      shape("M-2 66V18Q4 6 13 10Q22 14 22 34L28 66Z", "green"),
      shape("M72 66L76 28Q76 8 88 8Q98 8 102 20V66Z", "green"),
      rect(0, 64, 100, 36, "night"),
      line("M40 80V40M62 80V32", 3, "brown"),
      shape("M40 38Q24 48 24 74H40Z", "brick"), shape("M62 30Q42 44 43 74H62Z", "brick"), shape("M65 42Q78 54 78 74H65Z", "brick"),
      line("M28 60H38M46 58H60M67 60H75", 2.5, "yellow"),
      shape("M14 76H88L78 90H26Z", "brown"),
      line("M6 92H16M84 95H96", 3, "sky"))

scene("lantern", "Viet", "燈籠老街", "老街上掛著彩色燈籠", "會安古鎮、河內三十六行街",
      bg("night"),
      rect(0, 78, 100, 22, "yellow"), roof(-10, 80, 120, 10, 6, "brown"),
      rect(14, 86, 16, 14, "brown"), rect(70, 86, 16, 14, "brown"),
      line("M-4 6Q50 18 104 6", 2.5, "roof"),
      line("M20 10V54M50 12V68M80 10V54", 3, "yellow"),
      oval(20, 31, 14, 13, "brick"), ring(20, 31, 6, 12, 2.5, "yellow"),
      shape("M44 20H56Q72 30 68 40Q64 50 54 58H46Q36 50 32 40Q28 30 44 20Z", "orange"), ring(50, 39, 7, 18, 2.5, "yellow"),
      oval(80, 31, 11, 15, "sky"), ring(80, 31, 5, 14, 2.5, "cream"),
      *[rect(x - 6, y, 12, 4, "brown") for x, y in ((20, 16), (20, 42), (50, 18), (50, 56), (80, 14), (80, 44))])

scene("pho", "Viet", "河粉", "筷子夾起一碗牛肉河粉", "Phở Thìn、Phở Hòa Pasteur",
      bg("leaf"),
      line("M43 12V54M50 11V54M57 10V54", 4.5, "cream"),
      line("M28 16L94 5M29 23L96 14", 4, "brown"),
      shape("M8 54H92Q88 84 66 88V94H34V88Q12 84 8 54Z", "sky"),
      oval(50, 54, 42, 13, "sky"), oval(50, 54, 36, 9.5, "orange"),
      oval(50, 55, 15, 6, "cream"), rect(40.8, 44, 18.4, 10, "cream"), line("M46.5 40V54M53.5 40V54", 2, "orange"),
      oval(27, 53, 8, 4.5, "brick"), oval(74, 55, 8, 4.5, "brick"), oval(66, 49, 5, 2.5, "green"), oval(35, 59, 5, 2.5, "green"),
      line("M18 74Q50 84 82 74", 4, "cream"))

scene("banhmi", "Viet", "法國麵包三明治", "夾滿料的法國麵包", "Bánh mì Phượng、Bánh Mì Huỳnh Hoa",
      bg("sky"),
      *[tilt(p, -24) for p in (
          shape("M-2 58L102 58Q96 78 72 78L28 78Q4 78 -2 58Z", "orange"),
          line("M4 58Q12 66 20 58T36 58T52 58T68 58T84 58T98 57", 7, "leaf"),
          *[oval(x, 54, 9, 8, "brick") for x in (16, 34, 52, 70, 86)],
          *[oval(x, 55, 6, 6, "green") for x in (25, 43, 61, 78)],
          line("M8 49L92 49", 4, "cream"),
          shape("M-4 49Q4 24 32 22L68 22Q96 24 104 49Z", "orange"),
          line("M22 40L32 28M42 40L52 28M62 40L72 28", 5, "yellow"))])

scene("handbridge", "Viet", "山上長橋", "山上一座金色長橋", "巴拿山佛手橋、沙壩天空步道",
      bg("sky"),
      shape("M-4 100V66Q20 48 50 66Q76 46 104 62V100Z", "green"),
      line("M18 74V46M27 74V38M36 76V46", 7, "roof"), shape("M14.5 64H39.5V84L36 100H18L14.5 84Z", "roof"),
      line("M71 72V44M80 70V36M89 70V42", 7, "roof"), shape("M67.5 64H92.5V84L89 100H71L67.5 84Z", "roof"),
      line("M-6 52Q50 80 106 48", 9, "yellow"),
      line("M-6 39Q50 67 106 35", 2.5, "yellow"),
      line("M4 45V54M45 54V64M58 54V64M98 40V49", 2.5, "yellow"),
      oval(8, 97, 26, 10, "cream"), oval(52, 99, 30, 11, "cream"), oval(94, 96, 22, 10, "cream"))

scene("cathedral", "Viet", "雙塔教堂", "兩座尖塔的磚紅教堂", "胡志明市紅教堂、河內聖若瑟教堂",
      bg("yellow"),
      line("M24 12V4M20 7H28M76 12V4M72 7H80", 2.5, "brown"),
      shape("M24 10L36 38H12Z", "roof"), shape("M76 10L88 38H64Z", "roof"),
      shape("M50 30L68 50V62H32V50Z", "roof"),
      rect(14, 38, 20, 52, "brick"), rect(66, 38, 20, 52, "brick"),
      shape("M34 56L50 39L66 56V90H34Z", "brick"),
      oval(50, 60, 7, 7, "cream"),
      *[shape(f"M{x} 58V49Q{x} 44 {x + 4} 44Q{x + 8} 44 {x + 8} 49V58Z", "cream") for x in (20, 72)],
      shape("M42 90V80Q42 72 50 72Q58 72 58 80V90Z", "brown"),
      line("M14 66H34M66 66H86", 3, "cream"),
      rect(0, 90, 100, 10, "cream"))

# ---------- 中國、港澳 ----------

scene("greatwall", "China", "長城", "沿著山脊蜿蜒的長城", "慕田峪長城、八達嶺長城",
      bg("yellow"),
      shape("M-2 62Q20 30 44 42Q66 14 102 34V100H-2Z", "leaf"),
      shape("M-2 74Q26 46 56 60Q80 48 102 58V100H-2Z", "green"),
      *wall(((76, 28), (50, 38), (74, 48)), 8, 5), *wall(((74, 48), (94, 58), (66, 66)), 9, 5),
      *wall(((66, 66), (48, 70), (34, 60)), 10, 4), *wall(((22, 60), (4, 72), (-6, 92)), 12, 4),
      rect(66, 12, 20, 20, "cream"), *[rect(x, 7, 4.5, 6, "cream") for x in (66, 73.8, 81.5)],
      shape("M73 32V24Q73 20 76 20Q79 20 79 24V32Z", "brown"),
      rect(16, 40, 28, 34, "cream"), *[rect(x, 33, 6, 8, "cream") for x in (16, 27, 38)],
      rect(21, 48, 6, 8, "brown"), rect(33, 48, 6, 8, "brown"),
      line("M16 62H44", 2.5, "orange"))

scene("pavilion", "China", "園林亭子", "水池邊飛簷翹角的亭子", "蘇州拙政園、上海豫園、頤和園",
      bg("leaf"),
      rect(0, 72, 100, 28, "sky"),
      oval(8, 60, 22, 18, "green"), oval(94, 62, 18, 16, "green"),
      oval(50, 12, 4, 4, "yellow"),
      shape("M50 12Q54 32 90 34Q94 32 95 27Q95 44 84 46H16Q5 44 5 27Q6 32 10 34Q46 32 50 12Z", "roof"),
      rect(22, 46, 56, 5, "yellow"),
      rect(24, 50, 6, 26, "brick"), rect(42, 50, 5, 26, "brick"), rect(53, 50, 5, 26, "brick"), rect(70, 50, 6, 26, "brick"),
      line("M28 66H72", 3, "brick"),
      rect(14, 74, 72, 7, "cream"),
      oval(24, 94, 15, 4, "green"), oval(78, 91, 12, 4, "green"),
      shape("M24 94Q12 92 11 83Q17 84 20 87Q20 81 24 78Q28 81 28 87Q31 84 37 83Q36 92 24 94Z", "orange"))

scene("skyline", "China", "江邊高塔夜景", "江邊有圓球的高塔", "上海外灘、東方明珠塔、重慶兩江夜景",
      bg("night"),
      shape("M66 80V34Q74 16 84 18Q82 40 86 80Z", "sky"),
      rect(88, 46, 14, 34, "roof"), rect(54, 58, 12, 22, "roof"), rect(-2, 52, 14, 28, "roof"),
      line("M34 14V4", 2.5, "cream"), line("M34 16V60", 6, "cream"),
      line("M32 58L20 80M36 58L48 80", 5, "cream"),
      oval(34, 18, 5, 5, "brick"), oval(34, 33, 9, 9, "brick"), oval(34, 60, 13, 13, "brick"),
      line("M23 60H45", 3, "yellow"), line("M27 33H41", 3, "yellow"),
      *[rect(x, y, 5, 5, "yellow") for x, y in ((2, 60), (57, 65), (92, 54), (92, 66))],
      rect(0, 80, 100, 20, "brown"), line("M26 87H42M30 94H38", 3, "brick"), line("M68 87H84M4 92H14M56 94H66", 3, "yellow"))

scene("panda", "China", "貓熊與竹子", "抱著竹子的貓熊", "成都大熊貓繁育研究基地、動物園的貓熊館",
      bg("leaf"),
      line("M8 -4V104M92 -4V104", 8, "green"), line("M4 30H12M4 70H12M88 22H96M88 60H96", 3, "leaf"),
      oval(24, 22, 11, 11, "brown"), oval(76, 22, 11, 11, "brown"),
      oval(50, 98, 38, 30, "brown"), oval(50, 104, 24, 24, "cream"),
      oval(50, 44, 36, 32, "cream"),
      shape("M44 40Q42 56 30 56Q22 54 26 44Q34 30 44 40Z", "brown"), shape("M56 40Q58 56 70 56Q78 54 74 44Q66 30 56 40Z", "brown"),
      oval(36, 45, 3, 3, "cream"), oval(64, 45, 3, 3, "cream"),
      oval(50, 56, 6, 4, "brown"), line("M50 59V63M43 65Q50 68 57 65", 2.5, "brown"),
      line("M22 92L80 76", 6, "green"), shape("M78 76Q82 60 96 60Q94 76 78 76Z", "green"),
      oval(30, 90, 10, 8, "brown"), oval(68, 80, 10, 8, "brown"))

scene("hotpot", "China", "鴛鴦火鍋", "一半紅湯一半白湯的火鍋", "海底撈、重慶火鍋、成都小龍坎",
      bg("yellow"),
      line("M4 52H96", 10, "roof"),
      oval(50, 52, 42, 42, "roof"), oval(50, 52, 35, 35, "cream"),
      shape("M50 17C27 17 15 34 15 52C15 70 27 87 50 87C64 80 64 62 50 52C36 42 36 24 50 17Z", "brick"),
      line("M50 17C36 24 36 42 50 52C64 62 64 80 50 87", 4, "roof"),
      *[oval(x, y, 4, 4, "orange") for x, y in ((27, 44), (34, 58), (26, 66), (44, 72))], oval(33, 32, 4, 4, "orange"),
      oval(64, 32, 8, 6, "leaf"), oval(74, 50, 6, 6, "orange"), oval(70, 68, 5, 5, "yellow"))

scene("dimsum", "China", "蒸籠點心", "蒸籠裡熱騰騰的點心", "點都德、添好運、鼎泰豐",
      bg("brick"),
      line("M34 22Q28 17 34 12T34 4M50 20Q44 15 50 11T50 3M66 22Q60 17 66 12T66 4", 4, "cream"),
      rect(10, 72, 80, 16, "yellow"), oval(50, 88, 40, 8, "yellow"),
      rect(10, 50, 80, 20, "yellow"), oval(50, 70, 40, 8, "yellow"),
      line("M11 71Q50 87 89 71", 4, "brown"),
      oval(50, 50, 40, 14, "orange"), oval(50, 50, 34, 10, "brown"),
      *[p for x, y in ((50, 40), (29, 46), (71, 46)) for p in (
          oval(x, y, 13, 11, "cream"), line(f"M{x} {y - 8}V{y - 2}M{x - 5} {y - 6}L{x - 7} {y}M{x + 5} {y - 6}L{x + 7} {y}", 2.5, "orange"))])

scene("harbour", "China", "港口渡輪", "港口的渡輪和高樓", "維多利亞港、天星小輪、廈門鼓浪嶼渡輪",
      bg("sky"),
      shape("M-2 60V42Q24 16 50 34Q76 16 102 38V60Z", "green"),
      *[rect(x, y, w, 62 - y, c) for x, y, w, c in ((6, 30, 13, "cream"), (22, 16, 12, "roof"),
                                                    (74, 28, 13, "cream"), (90, 38, 12, "roof"))],
      shape("M54 62V20L62 6L70 20V62Z", "roof"),
      line("M62 24V48", 3, "yellow"), line("M28 24V44", 3, "yellow"),
      rect(0, 58, 100, 42, "night"),
      rect(40, 42, 10, 14, "brick"), rect(24, 55, 52, 5, "green"), rect(28, 60, 44, 8, "cream"),
      rect(14, 66, 72, 12, "cream"), *[rect(x, 69, 7, 6, "brown") for x in (20, 33, 46.5, 60, 73)],
      shape("M4 76H96Q93 91 82 91H18Q7 91 4 76Z", "green"),
      line("M10 97H30M60 97H88", 3, "sky"))

scene("ruins", "China", "石造牌坊", "只剩一面牆的石造牌坊", "澳門大三巴牌坊",
      bg("sky"),
      oval(4, 78, 16, 16, "green"), oval(96, 78, 16, 16, "green"),
      line("M50 10V3M46.5 5.5H53.5", 2.5, "brown"),
      shape("M50 7L69 20H31Z", "cream"), rect(34, 20, 32, 14, "cream"),
      shape("M15 48Q30 46 34 32H66Q70 46 85 48Z", "cream"), rect(15, 48, 70, 32, "cream"),
      *[rect(x, y, 4, 13, "yellow") for y in (50, 66) for x in (18, 37, 59, 78)],
      line("M33 20H67M33 34H67M14 48H86M14 64H86", 3, "orange"),
      oval(50, 27, 4, 4, "brown"), shape("M45 47V41Q45 37 50 37Q55 37 55 41V47Z", "sky"),
      *[rect(x, 52, 8, 9, "sky") for x in (25, 46, 67)],
      rect(24, 68, 10, 12, "sky"), rect(44, 68, 12, 12, "sky"), rect(66, 68, 10, 12, "sky"),
      shape("M12 80H88L104 100H-4Z", "roof"), line("M10 86H90M5 93H95", 2.5, "cream"))

# ---------- 通用 ----------

scene("beach", "World", "海灘", "沙灘上的條紋陽傘", "芭達雅、峴港美溪沙灘、三亞、墾丁",
      bg("sky"),
      oval(16, 16, 9, 9, "yellow"),
      rect(0, 46, 100, 54, "night"),
      shape("M0 66Q30 56 60 64T100 62V100H0Z", "yellow"), line("M-4 66Q30 56 60 64T104 62", 5, "cream"),
      line("M58 32L48 90", 4, "brown"),
      shape("M20 40Q30 8 64 12L56 45Z", "brick"), shape("M36 42.5Q44 14 64 12Q56 26 55 45Z", "cream"),
      shape("M55 45Q56 26 64 12Q76 26 75.5 48.5Z", "brick"), shape("M75 48.5Q76 26 64 12Q96 18 96 52Z", "cream"),
      line("M60 86H88", 9, "orange"), oval(24, 84, 9, 9, "brick"), shape("M22 75Q28 84 24 93Q18 84 22 75Z", "cream"))

scene("waterfall", "World", "瀑布", "山壁上落下的瀑布", "黃果樹瀑布、愛侶灣瀑布、達坦拉瀑布",
      bg("leaf"),
      shape("M-2 24Q20 12 34 20H66Q82 12 102 24V84H-2Z", "roof"),
      oval(10, 18, 18, 12, "green"), oval(90, 18, 20, 13, "green"), oval(32, 16, 9, 8, "green"), oval(70, 15, 9, 8, "green"),
      shape("M36 20H64Q66 50 72 86H28Q34 50 36 20Z", "cream"),
      line("M43 28V52M50 40V74M57 26V48M40 62V76M60 60V76", 4, "sky"),
      rect(0, 84, 100, 16, "night"),
      *[oval(x, y, 9, 7, "cream") for x, y in ((28, 84), (42, 87), (50, 85), (58, 87), (72, 84))],
      oval(8, 86, 14, 9, "green"), oval(94, 88, 14, 9, "green"))

scene("aquarium", "World", "水族館", "大水槽裡的魚", "暹羅海洋世界、香港海洋公園、珠海長隆",
      bg("night"),
      line("M16 90Q8 76 16 66T14 48", 6, "green"), line("M88 90Q96 74 86 64T88 44", 6, "green"), line("M28 90Q22 82 27 74", 5, "leaf"),
      shape("M66 40L88 24Q84 40 88 56Z", "orange"), oval(48, 40, 28, 18, "orange"),
      shape("M40 23.5Q46 40 40 56.5Q46 58.5 53 58Q59 40 53 22Q46 21.5 40 23.5Z", "cream"),
      oval(30, 36, 4, 4, "brown"),
      shape("M50 72L38 64V80Z", "yellow"), oval(60, 72, 13, 8, "yellow"), oval(66, 70, 2, 2, "brown"),
      ring(20, 18, 4, 4, 2.5, "sky"), ring(12, 30, 2.5, 2.5, 2, "sky"), ring(28, 8, 2.5, 2.5, 2, "sky"),
      rect(0, 88, 100, 12, "yellow"))

scene("zoo", "World", "動物園", "柵欄後面的長頸鹿", "綠山動物園、珍珠野生動物園、廣州長隆",
      bg("sky"),
      oval(90, 40, 24, 26, "green"), rect(0, 74, 100, 26, "leaf"),
      line("M52 14V5M62 14V5", 3, "brown"),
      oval(52, 5, 3, 3, "brown"), oval(62, 5, 3, 3, "brown"),
      shape("M48 24H66L74 100H36Z", "yellow"),
      shape("M66 18L80 12Q80 22 68 25Z", "yellow"),
      shape("M46 14H64Q70 18 68 30Q62 36 50 36L30 38Q22 38 22 32Q24 26 32 25Z", "yellow"),
      oval(47, 23, 2.5, 2.5, "brown"), oval(28, 32, 1.8, 1.8, "brown"),
      *[oval(x, y, 5, 5, "orange") for x, y in ((62, 44), (52, 52), (62, 62), (48, 67))],
      line("M-4 78H104M-4 91H104", 5, "brown"), line("M12 70V104M37 70V104M63 70V104M88 70V104", 6, "brown"))

scene("cable", "World", "纜車", "山谷上的纜車", "昂坪 360、巴拿山纜車、華山索道",
      bg("sky"),
      shape("M-2 100V74L22 50L44 74L74 40L102 70V100Z", "green"),
      line("M-4 26L104 6", 3, "roof"),
      line("M46 17V38", 4, "roof"), rect(40, 13, 12, 6, "roof"),
      shape("M28 36H64Q74 36 74 46V70Q74 80 64 80H28Q18 80 18 70V46Q18 36 28 36Z", "brick"),
      rect(24, 44, 20, 18, "cream"), rect(48, 44, 20, 18, "cream"), rect(18, 67, 56, 4, "yellow"),
      line("M88 9V18", 2.5, "roof"), rect(81, 18, 14, 14, "orange"), rect(84, 21, 8, 5, "cream"))

scene("mountain", "World", "登山步道", "通往山頂的步道", "黃山、番西邦峰、香港龍脊",
      bg("orange"),
      oval(20, 22, 10, 10, "yellow"),
      shape("M-8 100L22 46L52 90Z", "green"),
      shape("M4 100L56 10L108 100Z", "roof"),
      shape("M56 10L71 36L63 32L56 41L49 32L41 36Z", "cream"),
      shape("M-2 82Q50 66 102 82V100H-2Z", "leaf"),
      line("M56 48L66 56L46 64L62 74Q36 82 30 104", 5, "yellow"),
      line("M80 98V72", 5, "brown"), shape("M66 62H86L95 69L86 76H66Z", "brown"), line("M71 69H84", 3, "cream"))

scene("flower", "World", "花田", "一整片花田", "大叻繡球花田、伊犁薰衣草、東芭樂園",
      bg("sky"),
      oval(18, 16, 9, 9, "yellow"),
      oval(50, 46, 72, 16, "leaf"), rect(0, 46, 100, 54, "leaf"),
      line("M-4 46Q50 30 104 46", 6, "brick"), line("M-4 58Q50 42 104 58", 6, "yellow"), line("M-4 70Q50 54 104 70", 6, "orange"),
      line("M22 104V70M52 104V56M81 104V74", 4, "green"), line("M22 96Q28 86 36 86M52 98Q44 88 38 90M81 98Q74 88 68 88", 5, "green"),
      *[p for x, y, r, c in ((22, 64, 18, "cream"), (52, 46, 20, "brick"), (81, 67, 17, "orange")) for p in (
          *[oval(round(x + r * .62 * math.sin(i * math.tau / 6), 1), round(y - r * .62 * math.cos(i * math.tau / 6), 1), round(r * .44, 1), round(r * .44, 1), c) for i in range(6)],
          oval(x, y, round(r * .36, 1), round(r * .36, 1), "brown" if c == "orange" else "yellow"))])

scene("nightmarket", "World", "夜市", "亮著燈的帳篷攤位和入口招牌", "喬德夜市、峴港山茶夜市、廟街夜市",
      bg("night"),
      rect(8, 20, 5, 80, "roof"), rect(87, 20, 5, 80, "roof"),
      rect(4, 6, 92, 26, "brick"),
      *[oval(x, y, 2.8, 2.8, "yellow") for y in (11, 27) for x in (11, 21, 31, 69, 79, 89)],
      shape("M37 18H63Q62 28 55 28H45Q38 28 37 18Z", "cream"), line("M53 17L62 9M47 17L56 9", 2.5, "yellow"),
      *[p for x, y, w, c in ((14, 60, 34, "orange"), (52, 60, 34, "leaf"), (-14, 82, 40, "leaf"), (30, 82, 40, "sky"), (74, 82, 40, "orange"))
        for p in (rect(x + 3, y, w - 6, 20, "yellow"),
                  shape(f"M{x} {y}Q{x + w / 2 - 3} {y - 7} {x + w / 2} {y - 21}Q{x + w / 2 + 3} {y - 7} {x + w} {y}V{y + 4}H{x}Z", c),
                  rect(x + 3, y + 12, w - 6, 8, "brown"))])

scene("dessert", "World", "冰品甜點", "淋了芒果的一碗剉冰", "Mango Tango、許留山、越南三色冰",
      bg("orange"),
      shape("M18 56Q18 26 50 16Q82 26 82 56Z", "cream"),
      shape("M28 34Q38 20 50 16Q62 20 72 34Q70 48 64 40Q58 34 54 46Q50 52 46 42Q40 34 36 46Q30 48 28 34Z", "yellow"),
      oval(50, 13, 6, 6, "brick"),
      shape("M12 54H88Q86 78 60 82V88H72V94H28V88H40V82Q14 78 12 54Z", "sky"),
      line("M24 62Q28 72 40 75", 4, "cream"))

scene("seafood", "World", "海鮮", "一隻大螃蟹和檸檬", "建興酒家、芽莊海鮮、西貢海鮮街",
      bg("night"),
      oval(50, 54, 46, 42, "cream"),
      line("M28 54L14 48M27 62L12 62M30 70L17 77M72 54L86 48M73 62L88 62M70 70L83 77", 5, "brick"),
      line("M32 48Q20 42 24 30M68 48Q80 42 76 30", 6, "brick"),
      shape("M24 34Q12 26 20 12Q24 18 26 22Q30 14 36 14Q38 30 24 34Z", "brick"), shape("M76 34Q88 26 80 12Q76 18 74 22Q70 14 64 14Q62 30 76 34Z", "brick"),
      shape("M50 40Q78 40 76 56Q70 76 50 76Q30 76 24 56Q22 40 50 40Z", "brick"),
      line("M43 42V36M57 42V36", 3, "brick"), oval(43, 35, 3, 3, "brown"), oval(57, 35, 3, 3, "brown"),
      line("M34 53Q50 46 66 53M44 64H56", 3, "orange"),
      oval(78, 86, 11, 11, "yellow"), oval(78, 86, 8, 8, "cream"), line("M78 81V91M73.5 83.5L82.5 88.5M73.5 88.5L82.5 83.5", 2.5, "yellow"))

scene("ski", "World", "滑雪場", "雪坡上的滑雪板和雪杖", "哈爾濱亞布力、崇禮、北海道雪場",
      bg("sky"),
      shape("M-2 44L30 20L52 40L78 14L102 36V100H-2Z", "roof"),
      shape("M30 20L42 31L34 30L28 36L20 28ZM78 14L92 27L82 26L76 34L66 25Z", "cream"),
      shape("M-2 60Q40 48 102 68V100H-2Z", "cream"),
      *[p for x, y in ((10, 38), (90, 42)) for p in (rect(x - 2, y + 22, 4, 8, "brown"), shape(f"M{x} {y}L{x + 10} {y + 24}H{x - 10}Z", "green"))],
      line("M27 86L34 38M73 86L66 38", 3, "brown"), line("M23 79H33M67 79H77", 3, "brown"),
      line("M33 38L34 32M67 38L66 32", 5, "orange"),
      shape("M39 88V34Q39 22 43.5 20Q48 22 48 34V88Z", "brick"), shape("M52 88V34Q52 22 56.5 20Q61 22 61 34V88Z", "brick"),
      rect(39, 52, 9, 12, "yellow"), rect(52, 52, 9, 12, "yellow"),
      line("M10 92H28M44 95H62M76 91H92", 3, "sky"))

scene("deck", "World", "高樓觀景台", "觀景台的望遠鏡和窗外城市", "王權摩天大樓、胡志明金融塔、上海環球金融中心",
      bg("orange"),
      oval(80, 20, 10, 10, "yellow"),
      *[rect(x, y, w, 80 - y, "night") for x, y, w in ((0, 56, 13), (14, 44, 10), (26, 62, 14), (60, 60, 14), (75, 46, 9), (86, 58, 16))],
      line("M17 0V78M84 0V78", 3, "cream"),
      rect(0, 80, 100, 20, "brown"), rect(0, 75, 100, 5, "cream"),
      line("M50 60V94", 8, "roof"), line("M36 95H64", 7, "roof"),
      rect(40, 48, 20, 14, "roof"),
      line("M70 38H80", 8, "brown"), shape("M34 26H64Q74 28 74 39Q74 50 64 52H34Z", "roof"),
      shape("M22 22Q30 22 38 27V51Q30 56 22 56Z", "roof"), oval(22, 39, 7, 17, "sky"),
      rect(50, 34, 12, 4, "yellow"))

scene("mall", "World", "百貨商場", "大片玻璃的百貨商場", "暹羅百麗宮、ICONSIAM、海港城",
      bg("leaf"),
      rect(6, 32, 88, 60, "cream"), rect(32, 10, 36, 82, "brick"),
      shape("M40 18H60L63 44H37Z", "cream"), line("M45 24Q45 32 50 32Q55 32 55 24", 3, "brick"),
      *[rect(x, y, 18, 11, "sky") for x in (10, 72) for y in (38, 54)],
      rect(10, 76, 18, 16, "yellow"), rect(72, 76, 18, 16, "yellow"), rect(7, 70, 24, 7, "orange"), rect(69, 70, 24, 7, "orange"),
      rect(38, 50, 24, 14, "sky"),
      rect(38, 70, 24, 22, "brown"), rect(41, 74, 8, 18, "yellow"), rect(51, 74, 8, 18, "yellow"),
      rect(0, 92, 100, 8, "roof"))

scene("mosque", "World", "清真寺", "圓頂和兩座宣禮塔", "布城粉紅清真寺、新加坡蘇丹清真寺",
      bg("orange"),
      line("M50 18V10", 2.5, "brown"),
      shape("M28 52Q24 34 40 28Q48 24 50 16Q52 24 60 28Q76 34 72 52Z", "green"),
      rect(26, 50, 48, 8, "yellow"),
      *[p for x in (12, 88) for p in (rect(x - 5, 32, 10, 58, "cream"), rect(x - 8, 44, 16, 5, "yellow"),
                                      shape(f"M{x - 6} 32Q{x - 6} 22 {x} 14Q{x + 6} 22 {x + 6} 32Z", "green"))],
      rect(20, 58, 60, 32, "cream"),
      *[shape(f"M{x - w} 90V{y + 10}Q{x - w} {y + 4} {x} {y}Q{x + w} {y + 4} {x + w} {y + 10}V90Z", "brown") for x, y, w in ((50, 62, 8), (31, 68, 5), (69, 68, 5))],
      rect(0, 90, 100, 10, "leaf"))


# ---------- 預覽 ----------

GROUPS = {"Thai": "泰國", "Viet": "越南", "China": "中國、港澳", "World": "通用（哪個國家都會用到）"}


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
                     f'<div class="side"><div class="t64">{art}</div><div class="t44">{art}</div></div>'
                     f'<p>可用在：{EXAMPLES[k]}</p></div>')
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
p{{grid-column:1/3;margin:0;font-size:10px;line-height:14px;color:{sub}}}
</style>{body}"""


def shoot(html, png, w, h, scale=2):
    # 不用 build.py 的 shoot：它的暫存檔固定同一個名字，兩邊同時跑會互蓋
    tmp = HERE / "_tmp_sea.html"
    tmp.write_text(html, "utf8")
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--force-device-scale-factor={scale}",
                    f"--window-size={w},{h}", f"--screenshot={png}", tmp.as_uri()], check=True, capture_output=True)
    tmp.unlink()


# ---------- 比對字 ----------

# 站名裡有這些字就用這張圖。接的時候地標自己的圖（scenes_l*.py）要先比，同時比中好幾個就用字最長的。
WORDS = {
    "wat": ["帕辛寺", "泰國寺廟", "泰式寺廟", "清曼寺", "盼道寺", "Wat Phra Singh", "Wat Chiang Man", "Wat Phan Tao", "วัดพระสิงห์", "วัดเชียงมั่น"],
    "prang": ["鄭王廟", "郑王庙", "黎明寺", "拍蘭寺", "瑪哈泰寺", "帕席桑碧寺", "Wat Arun", "Temple of Dawn", "Wat Phra Ram", "Wat Mahathat", "วัดอรุณ"],
    "floatmarket": ["水上市場", "水上市场", "丹嫩莎朵", "安帕瓦", "Floating Market", "Damnoen Saduak", "Amphawa", "ตลาดน้ำ", "Chợ nổi", "Cái Răng"],
    "tuktuk": ["嘟嘟車", "嘟嘟车", "突突車", "考山路", "Khao San", "Tuk Tuk", "Tuk-Tuk", "Tuktuk", "ตุ๊กตุ๊ก"],
    "longtail": ["長尾船", "长尾船", "皮皮島", "攀牙灣", "甲米四島", "四島跳島", "奧南海灘", "萊莉海灘", "Long-tail Boat", "Longtail", "Phi Phi", "Krabi Four Islands", "Ao Nang", "Railay", "เรือหางยาว", "เกาะพีพี"],
    "massage": ["按摩", "泰式按摩", "草藥球", "SPA館", "足體養生", "Thai Massage", "Massage", "Let's Relax", "Health Land", "นวดแผนไทย", "นวด", "マッサージ", "마사지"],
    "padthai": ["泰式炒河粉", "炒河粉", "炒粿條", "鬼門炒粉", "Pad Thai", "Phad Thai", "Thip Samai", "Thipsamai", "ผัดไทย", "ทิพย์สมัย"],
    "elephant": ["大象保育", "大象保護", "大象營", "大象園", "考艾國家公園", "Khao Yai", "大象自然公園", "Elephant Nature Park", "Elephant Sanctuary", "Elephant Camp", "Elephant Park", "ศูนย์อนุรักษ์ช้าง", "ปางช้าง"],
    "karst": ["下龍灣", "下龙湾", "蘭夏灣", "蘭哈灣", "吉婆島", "Ha Long Bay", "Halong Bay", "Lan Ha Bay", "Cat Ba Island", "Vịnh Hạ Long", "Vịnh Lan Hạ", "Cát Bà"],
    "lantern": ["會安古鎮", "會安老街", "会安古镇", "會安夜市", "三十六行街", "36 行街", "燈籠街", "Hoi An Ancient Town", "Hoi An Old Town", "Hanoi Old Quarter", "Phố cổ Hội An", "Phố cổ Hà Nội"],
    "pho": ["越南河粉", "牛肉河粉", "雞肉河粉", "越式河粉", "Phở", "Pho Bo", "Pho Thin", "Pho Hoa", "Beef Pho", "쌀국수", "フォー専門"],
    "banhmi": ["越式法國麵包", "越南法國麵包", "越式三明治", "越南麵包", "法棍三明治", "Bánh mì", "Banh Mi", "반미", "バインミー"],
    "handbridge": ["佛手橋", "佛手桥", "黃金佛手", "巴拿山", "Ba Na Hills", "Bà Nà", "Golden Bridge Da Nang", "Cầu Vàng"],
    "cathedral": ["紅教堂", "红教堂", "西貢聖母", "聖母聖殿主教座堂", "Saigon Notre-Dame", "Notre-Dame Cathedral Basilica of Saigon", "Nhà thờ Đức Bà"],
    "greatwall": ["長城", "长城", "慕田峪", "八達嶺", "八达岭", "居庸關", "司馬台", "金山嶺", "Great Wall", "Mutianyu", "Badaling", "Simatai", "Jinshanling", "만리장성"],
    "pavilion": ["豫園", "豫园", "拙政園", "拙政园", "留園", "獅子林", "網師園", "蘇州園林", "Yu Garden", "Yuyuan", "Humble Administrator", "Lingering Garden", "Lion Grove"],
    "skyline": ["東方明珠", "东方明珠", "珠江夜遊", "兩江夜遊", "黃浦江遊船", "Oriental Pearl", "Huangpu River Cruise", "Pearl River Cruise"],
    "panda": ["貓熊", "熊貓基地", "大熊貓", "大熊猫", "熊猫基地", "都江堰熊貓谷", "Giant Panda", "Panda Base", "Panda Breeding", "판다", "パンダ"],
    "hotpot": ["火鍋", "火锅", "鴛鴦鍋", "麻辣鍋", "海底撈", "海底捞", "小龍坎", "Hot Pot", "Hotpot", "Haidilao", "훠궈", "หม้อไฟ"],
    "dimsum": ["點心", "点心", "飲茶", "饮茶", "早茶", "點都德", "点都德", "添好運", "添好运", "鼎泰豐", "鼎泰丰", "Dim Sum", "Dimsum", "Tim Ho Wan", "Din Tai Fung", "딤섬"],
    "harbour": ["維多利亞港", "维多利亚港", "維港", "天星小輪", "天星小轮", "Victoria Harbour", "Star Ferry", "鼓浪嶼渡輪", "Harbour Cruise"],
    "ruins": ["大三巴", "聖保祿教堂遺址", "Ruins of St. Paul", "Ruins of Saint Paul", "Ruínas de São Paulo"],
    "beach": ["海灘", "海滩", "沙灘", "沙滩", "海水浴場", "格蘭島", "墾丁", "Beach", "Ko Lan", "Koh Larn", "หาด", "เกาะล้าน", "Bãi biển", "ビーチ", "해수욕장"],
    "waterfall": ["瀑布", "達坦拉", "黃果樹", "Waterfall", "Datanla", "น้ำตก", "Thác", "滝めぐり", "폭포"],
    "aquarium": ["水族館", "水族馆", "海洋館", "海洋世界", "海洋公園", "海洋王國", "珠海長隆", "Aquarium", "Ocean Park", "Sea Life", "水族園", "수족관", "아쿠아리움", "อควาเรียม"],
    "zoo": ["動物園", "动物园", "野生動物世界", "夜間動物", "廣州長隆", "Zoo", "Safari Park", "Safari World", "Night Safari", "동물원", "สวนสัตว์", "Thảo Cầm Viên"],
    "cable": ["纜車", "缆车", "空中纜車", "索道", "巴拿山纜車", "昂坪", "Cable Car", "Ropeway", "Gondola Lift", "Ngong Ping", "ロープウェイ", "ロープウェー", "케이블카", "กระเช้า", "Cáp treo"],
    "mountain": ["登山步道", "登山口", "健行步道", "攻頂", "番西邦", "龍脊", "獅子山郊野", "Hiking", "Hiking Trail", "Mountain Trail", "Fansipan", "Dragon's Back", "登山道", "ハイキング", "등산로"],
    "flower": ["花田", "花海", "向日葵", "繡球花", "芝櫻", "油菜花", "Flower Field", "Flower Garden", "Flower Farm", "Hydrangea", "花畑", "お花畑", "꽃밭", "ทุ่งดอกไม้"],
    "nightmarket": ["夜市", "喬德", "Night Market", "Night Bazaar", "Jodd Fairs", "ตลาดนัดกลางคืน", "จ๊อดแฟร์", "Chợ đêm", "ナイトマーケット", "야시장"],
    "dessert": ["剉冰", "雪花冰", "芒果冰", "三色冰", "甜品", "糖水", "冰品", "許留山", "Mango Tango", "Dessert", "Bingsu", "빙수", "デザート", "Chè Thái", "Chè ba màu"],
    "seafood": ["海鮮餐廳", "海鮮街", "海鮮樓", "海產", "活海鮮", "海鮮大排檔", "建興酒家", "Seafood", "Somboon", "อาหารทะเล", "Hải sản", "海鮮料理", "해산물"],
    "ski": ["滑雪", "滑雪場", "滑雪场", "雪場", "雪樂園", "崇禮", "亞布力", "二世谷", "Ski Resort", "Skiing", "Snowboard", "Ski Area", "Niseko", "スキー場", "スノーボード", "스키장"],
    "deck": ["觀景台", "觀景臺", "观景台", "展望台", "展望臺", "瞭望台", "高空觀景", "環球金融中心", "SkyWalk", "Observation Deck", "Skydeck", "Sky Deck", "展望デッキ", "전망대", "จุดชมวิว"],
    "mall": ["百貨", "百货", "購物中心", "购物中心", "商場", "暢貨中心", "暹羅百麗宮", "海港城", "Shopping Mall", "Shopping Center", "Shopping Centre", "Department Store", "Siam Paragon", "ICONSIAM", "CentralWorld", "Harbour City", "Outlet", "ショッピングモール", "デパート", "백화점", "ห้างสรรพสินค้า"],
    "mosque": ["清真寺", "回教堂", "粉紅清真寺", "布城清真寺", "Mosque", "Masjid", "Putra Mosque", "มัสยิด", "모스크", "モスク"],
}


if __name__ == "__main__":
    shoot(page(False), HERE / "預覽-泰越中與通用-淺色.png", 1200, 1810)
    shoot(page(True), HERE / "預覽-泰越中與通用-深色.png", 1200, 1810)
    print(len(SCENES), "種")
