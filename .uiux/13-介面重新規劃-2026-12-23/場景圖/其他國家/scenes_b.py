# B 區（東南亞）的場景圖座標，39 種。格式、顏色、函式都沿用上一層的 scenes.py（那份不改）。
# 跑法：python scenes_b.py，重出「預覽-b-淺色.png」「預覽-b-深色.png」。還沒進 app。
# 路徑只用 M L H V Q T C Z（大寫），之後可以直接交給 build.py 轉 Swift。
# WORDS：站名裡出現這些字就用這張圖，比對時英文不分大小寫。
import subprocess
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from build import CHROME, svg_piece  # noqa: E402
from scenes import bg, line, oval, rect, ring, roof, shape  # noqa: E402

SCENES, LABELS, FILES, NAMES, WORDS = {}, {}, {}, {}, {}


def scene(key, file, label, *pieces):
    SCENES[key], LABELS[key], FILES[key] = list(pieces), label, file


def n(v):
    return f"{v:.1f}".rstrip("0").rstrip(".")


def spike(x, tip, w, base, ink):
    """鐘乳石、石筍：根部寬、往尖端收細"""
    y = n(base + (tip - base) * 0.3)
    return shape(f"M{n(x - w)} {base}Q{n(x - w * 0.3)} {y} {x} {tip}Q{n(x + w * 0.3)} {y} {n(x + w)} {base}Z", ink)


def bud(x, top, w, base, ink):
    """蓮苞形的石塔：四層，一層比一層窄"""
    h, d = (base - top) / 5, f"M{n(x - w)} {base}"
    left = [(n(x - w * k), n(base - h * i)) for i, k in enumerate((1, 0.96, 0.8, 0.55), 1)]
    right = [(n(x + w * k), n(base - h * i)) for i, k in enumerate((1, 0.96, 0.8, 0.55), 1)]
    d += "".join(f"L{a} {b}L{n(float(a) + w * 0.16)} {b}" for a, b in left) + f"L{x} {top}"
    d += "".join(f"L{n(float(a) - w * 0.16)} {b}L{a} {b}" for a, b in right[::-1])
    return shape(d + f"L{n(x + w)} {base}Z", ink)


def dome(x, top, w, base, ink):
    """圓丘"""
    return shape(f"M{n(x - w)} {base}Q{n(x - w * 0.62)} {top} {x} {top}Q{n(x + w * 0.62)} {top} {n(x + w)} {base}Z", ink)


def arch(x, top, w, base, ink):
    """圓拱窗、圓拱門，x 是中線、w 是半寬"""
    return shape(f"M{n(x - w)} {base}V{n(top + w)}Q{n(x - w)} {top} {x} {top}Q{n(x + w)} {top} {n(x + w)} {n(top + w)}V{base}Z", ink)


def diamond(x, y, w, h, ink):
    return shape(f"M{n(x)} {n(y - h)}L{n(x + w)} {n(y)}L{n(x)} {n(y + h)}L{n(x - w)} {n(y)}Z", ink)


# ---------- 泰國 ----------

scene("b_tomyum", "Thai", "中間有煙囪的酸辣蝦湯鍋",
      bg("green"),
      rect(0, 86, 100, 14, "brown"),
      shape("M50 0Q62 12 56 22H44Q38 12 50 0Z", "orange"),
      ring(9, 56, 6, 8, 4, "yellow"), ring(91, 56, 6, 8, 4, "yellow"),
      shape("M10 48H90Q88 72 64 78L70 92H30L36 78Q12 72 10 48Z", "yellow"),
      oval(50, 48, 40, 15, "yellow"), oval(50, 48, 35, 11.5, "brick"),
      shape("M41 50L45 18H55L59 50Q50 54 41 50Z", "yellow"), rect(42, 17, 16, 5, "cream"),
      line("M22 58Q8 34 32 34", 9, "orange"), line("M20 40L15 36M15 49L10 49", 2, "cream"), shape("M20 54L14 68L22 64L30 66Z", "orange"),
      oval(70, 45, 7, 4.5, "cream"), oval(78, 52, 5, 3, "leaf"), oval(66, 55, 5, 3, "cream"),
      line("M36 71Q50 74 64 71", 3.5, "orange"))

scene("b_somtam", "Thai", "木臼裡的青木瓜絲和番茄",
      bg("cream"),
      rect(0, 84, 100, 16, "leaf"),
      oval(46, 40, 36, 10, "brown"),
      line("M60 44L84 7", 12, "brown"),
      line("M18 42Q22 20 38 30T60 24M26 40Q40 14 54 32T76 38", 6, "leaf"),
      line("M22 36Q36 26 46 36T70 32", 5, "green"),
      oval(32, 28, 8, 8, "brick"), oval(52, 32, 7, 7, "brick"),
      shape("M10 39Q14 49 46 49Q78 49 82 39Q82 68 64 78L70 92H22L28 78Q10 68 10 40Z", "orange"),
      line("M16 58Q28 66 46 66Q64 66 76 58", 4, "brick"),
      line("M76 92Q92 92 92 74", 7, "brick"), line("M92 72V66", 4, "green"))

scene("b_mangorice", "Thai", "香蕉葉上的芒果和糯米飯",
      bg("brick"),
      shape("M0 64Q14 34 58 38Q94 38 100 58Q90 90 44 92Q10 92 0 64Z", "green"),
      line("M10 78Q50 88 90 66", 3, "leaf"),
      shape("M8 66Q6 30 30 30Q54 30 52 66Q30 76 8 66Z", "cream"),
      shape("M46 74Q44 40 72 30Q96 32 94 56Q88 76 46 74Z", "yellow"),
      line("M56 72L70 34M67 72L80 35M78 70L89 42", 3.5, "orange"),
      line("M22 42L25 40M34 40L37 43M27 52L30 50M40 54L43 52M18 58L21 59", 2.5, "brown"))

scene("b_thaitea", "Thai", "一杯橘色的泰式奶茶",
      bg("sky"),
      rect(0, 84, 100, 16, "brown"),
      line("M54 40L68 5", 6, "brick"),
      shape("M24 22H76L68 92H32Z", "orange"),
      shape("M24 22H76L73.5 44Q64 34 56 48Q48 62 42 48Q36 38 27 46Z", "cream"),
      shape("M36 60L47 56L51 67L40 71Z", "yellow"), shape("M54 66L64 63L66 74L56 77Z", "yellow"),
      line("M21 22H79", 5, "cream"))

scene("b_chickenrice", "Thai", "切片的白斬雞配飯和沾醬",
      bg("brown"),
      oval(48, 62, 46, 31, "leaf"), oval(48, 60, 39, 24, "green"),
      shape("M12 62Q10 32 30 32Q50 32 48 62Q30 72 12 62Z", "cream"),
      *[p for x, y in ((50, 5), (62, 3), (74, 0)) for p in (
          shape(f"M{x - 4} {72 + y}Q{x - 6} {54 + y} {x + 2} {40 + y}H{x + 13}Q{x + 5} {54 + y} {x + 6} {72 + y}Z", "cream"),
          line(f"M{x - 3} {71 + y}Q{x - 5} {54 + y} {x + 3} {41 + y}", 4, "orange"))],
      *[p for x, y in ((24, 76), (38, 80)) for p in (oval(x, y, 7, 5, "leaf"), oval(x, y, 3.5, 2.5, "cream"))],
      oval(78, 20, 15, 12, "cream"), oval(78, 20, 10.5, 8, "brick"), oval(75, 18, 2, 1.5, "yellow"), oval(81, 22, 2, 1.5, "yellow"))

scene("b_muaythai", "Thai", "擂台繩圈上掛著一副拳套",
      bg("yellow"),
      shape("M16 62H84L104 82H-4Z", "cream"),
      rect(0, 82, 100, 18, "night"), line("M6 91H94", 4, "brick"),
      rect(5, 16, 9, 68, "brick"), rect(86, 16, 9, 68, "night"),
      line("M10 28H90M10 46H90M10 64H90", 3.5, "brown"),
      line("M50 28L36 40M50 28L64 40", 2.5, "cream"),
      *[p for s in (-1, 1) for p in (
          oval(50 + s * 5, 60, 5, 8, "brick"), oval(50 + s * 17, 65, 13, 14, "brick"),
          rect(50 + s * 16 - 9, 38, 18, 15, "brick"), rect(50 + s * 16 - 10, 38, 20, 7, "cream"))])

scene("b_whitetemple", "Thai", "水池邊全白的寺廟",
      bg("sky"),
      oval(50, 70, 76, 48, "green"),
      line("M50 16V4", 3, "cream"),
      shape("M50 10Q47 32 30 44H70Q53 32 50 10Z", "cream"),
      shape("M50 21Q45 44 18 58H82Q55 44 50 21Z", "sky"), shape("M50 25Q45 47 18 60H82Q55 47 50 25Z", "cream"),
      shape("M50 37Q44 58 8 72H92Q56 58 50 37Z", "sky"), shape("M50 41Q44 61 8 74H92Q56 61 50 41Z", "cream"),
      line("M30 44Q26 43 26 36M70 44Q74 43 74 36M18 59Q13 58 13 50M82 59Q87 58 87 50M8 73Q3 71 3 63M92 73Q97 71 97 63", 3, "cream"),
      rect(18, 73, 64, 13, "cream"),
      shape("M42 86V70Q46 66 50 56Q54 66 58 70V86Z", "roof"),
      rect(24, 76, 6, 10, "sky"), rect(33, 76, 5, 10, "sky"), rect(62, 76, 5, 10, "sky"), rect(70, 76, 6, 10, "sky"),
      rect(0, 86, 100, 14, "night"), shape("M43 86H57L64 100H36Z", "cream"))

scene("b_railmarket", "Thai", "火車從兩排攤子中間開過來",
      bg("sky"),
      shape("M30 56H70L94 100H6Z", "roof"), line("M27 78H73M20 91H80", 4, "brown"), line("M42 66L30 102M58 66L70 102", 4, "cream"),
      shape("M33 24Q33 13 44 13H56Q67 13 67 24V70H33Z", "brick"),
      rect(37, 23, 11.5, 15, "night"), rect(51.5, 23, 11.5, 15, "night"), rect(33, 45, 34, 6, "yellow"), oval(40, 59, 4, 4, "yellow"), oval(60, 59, 4, 4, "yellow"),
      line("M4 26V80M96 26V80", 4, "brown"),
      shape("M-2 10L31 24V36L-2 30Z", "orange"), shape("M102 10L69 24V36L102 30Z", "green"),
      shape("M6 13.4L14 16.8V32.9L6 31.4ZM22 20.2L31 24V36L22 34.4Z", "cream"), shape("M94 13.4L86 16.8V32.9L94 31.4ZM78 20.2L69 24V36L78 34.4Z", "cream"),
      *[oval(x, y, 6.5, 6.5, c) for x, y, c in ((3, 58, "yellow"), (14, 57, "yellow"), (25, 58, "yellow"), (75, 58, "brick"), (86, 57, "brick"), (97, 58, "brick"))],
      shape("M-2 61H31L24 78H-2Z", "brown"), shape("M102 61H69L76 78H102Z", "brown"),
      *[oval(x, y, 6.5, 6, c) for x, y, c in ((2, 82, "green"), (13, 82, "green"), (87, 82, "orange"), (98, 82, "orange"))],
      shape("M-2 84H20L10 100H-2Z", "brown"), shape("M102 84H80L90 100H102Z", "brown"))

scene("b_seapool", "Thai", "看得到海的泳池和躺椅",
      bg("yellow"),
      oval(66, 32, 13, 13, "orange"),
      rect(0, 40, 100, 20, "night"), line("M58 47H74M62 53H70", 2.5, "orange"),
      rect(0, 58, 100, 42, "sky"), line("M0 59H100", 4, "cream"),
      line("M30 70H46M40 80H52M22 90H34", 3, "cream"),
      shape("M50 100L66 74H102V100Z", "cream"),
      line("M68 90H82L95 70", 8, "brick"), line("M71 92V98M84 92V98", 3.5, "brown"),
      line("M10 102Q18 62 14 28", 6, "brown"),
      *[shape(d, "green") for d in ("M14 28Q26 8 46 22Q30 22 14 28Z", "M14 28Q32 24 38 46Q26 34 14 28Z",
                                    "M14 28Q4 6 -8 14Q4 18 14 28Z", "M14 28Q-2 26 -6 48Q4 36 14 28Z", "M14 28Q14 8 30 4Q22 14 14 28Z")])

# ---------- 越南 ----------

scene("b_springroll", "Viet", "包著蝦的生春捲和沾醬",
      bg("leaf"),
      oval(48, 50, 48, 44, "roof"),
      *[p for dx, dy in ((0, 0), (16, 23)) for p in (
          line(f"M{22 + dx} {50 + dy}L{62 + dx} {22 + dy}", 21, "cream"),
          line(f"M{27 + dx} {51 + dy}L{64 + dx} {25 + dy}", 5, "leaf"),
          *[line(f"M{34 + dx + i * 11} {35 + dy - i * 7.7:.1f}Q{41 + dx + i * 11} {35 + dy - i * 7.7:.1f} {42 + dx + i * 11} {42 + dy - i * 7.7:.1f}", 5, "brick") for i in range(3)],
          oval(20 + dx, 51 + dy, 10, 10.5, "cream"), oval(20 + dx, 51 + dy, 7, 7.5, "green"), oval(21 + dx, 50 + dy, 3.5, 4, "brick"))],
      oval(82, 82, 16, 13, "cream"), oval(82, 82, 11.5, 9, "orange"), oval(79, 80, 2, 2, "brick"), oval(86, 84, 2, 2, "brick"))

scene("b_phin", "Viet", "鐵濾杯架在玻璃杯上滴咖啡",
      bg("brick"),
      rect(0, 88, 100, 12, "brown"),
      shape("M26 50H74L69 94H31Z", "cream"),
      shape("M29.5 64H70.5L68.8 80H31.2Z", "brown"),
      line("M50 54V60", 5, "brown"),
      line("M66 26Q82 24 80 34T66 40", 4, "roof"),
      shape("M32 18H68L65 46H35Z", "roof"), line("M18 48H82", 7, "roof"),
      line("M29 18H71", 6, "roof"), oval(50, 11, 5, 5, "roof"),
      line("M41 26V38", 4, "sky"))

scene("b_coconut", "Viet", "插著吸管的青椰子",
      bg("orange"),
      rect(0, 80, 100, 20, "yellow"),
      line("M54 34L70 5H82", 6, "brick"),
      shape("M10 54Q10 30 46 30Q82 30 82 54Q80 94 46 94Q12 94 10 54Z", "green"),
      oval(46, 37, 27, 10, "cream"), oval(46, 38, 19, 6, "sky"),
      line("M54 38L57 28", 6, "brick"),
      line("M22 58Q24 74 34 82", 5, "leaf"),
      shape("M62 78Q72 62 94 70Q104 80 92 94Q76 100 66 92Q60 86 62 78Z", "brown"),
      oval(79, 80, 15, 9.5, "cream"), oval(79, 80, 9, 5, "sky"))

scene("b_aodai", "Viet", "掛起來的一件長衫",
      bg("brick"),
      line("M50 16V11Q50 4 56 6", 3, "yellow"),
      shape("M36 48H64L78 97H22Z", "cream"),
      shape("M44 16H56L74 25L94 64L84 70L64 42L66 92Q50 97 34 92L36 42L16 70L6 64L26 25Z", "sky"),
      rect(43, 13, 14, 8, "night"), line("M52 21L62 33V44", 3, "night"),
      *[p for x, y in ((44, 80), (57, 66), (46, 58)) for p in (
          *[oval(x + a, y + b, 3, 3, "yellow") for a, b in ((-4, 0), (4, 0), (0, -4), (0, 4))], oval(x, y, 2.2, 2.2, "brick"))])

scene("b_nonla", "Viet", "一頂尖尖的斗笠",
      bg("green"),
      rect(0, 78, 100, 22, "leaf"),
      line("M24 66Q26 94 50 94Q74 94 76 66", 5, "brick"),
      shape("M50 10L98 64Q50 88 2 64Z", "cream"),
      shape("M50 10L98 64Q82 72 66 74.5Z", "yellow"),
      line("M38 25Q50 30 62 25M26 38Q50 48 74 38M14 52Q50 68 86 52", 2.8, "orange"))

scene("b_cyclo", "Viet", "客人坐前面的人力三輪車",
      bg("cream"),
      rect(0, 86, 100, 14, "leaf"),
      line("M46 62L78 72L70 46L50 60M50 40H60", 4.5, "brown"),
      ring(78, 74, 14, 14, 4.5, "roof"), ring(26, 74, 14, 14, 4.5, "roof"),
      line("M78 74L70 48M64 74H78M26 62V86M14 74H38M78 62V86M66 74H90", 2, "roof"),
      line("M14 26V48M50 22V44", 3.5, "brown"),
      shape("M4 28Q14 6 38 8Q54 10 56 28Q46 22 38 27Q30 21 20 28Q12 23 4 28Z", "brick"),
      shape("M10 44H18Q20 54 28 54H40V36Q40 32 46 32Q52 32 52 38V66H16Q10 60 10 44Z", "green"),
      rect(16, 50, 26, 6, "yellow"),
      line("M62 45H78", 7, "brown"), oval(78, 74, 3.5, 3.5, "brick"), oval(26, 74, 3.5, 3.5, "brick"))

scene("b_dune", "Viet", "沙丘和一塊滑沙板",
      bg("sky"),
      oval(18, 18, 10, 10, "cream"),
      shape("M-2 60Q20 44 44 60V100H-2Z", "orange"),
      shape("M102 34Q88 28 74 8Q58 40 34 66Q16 82 -2 88V100H102Z", "yellow"), shape("M102 34Q88 28 74 8Q70 34 82 56Q92 78 84 100H102Z", "brick"),
      line("M70 26L52 52M76 40L64 60", 3.5, "orange"),
      shape("M42 48L72 66L50 90Q40 98 30 91L20 85Q12 79 19 71Z", "night"), shape("M44 56L64 68L47 86Q40 91 33 87L28 84Q22 80 27 75Z", "sky"),
      line("M39 69L55 78", 5, "night"),
      line("M18 78Q0 72 10 58", 3, "brown"),
      oval(10, 95, 9, 6, "cream"), oval(24, 98, 8, 5, "cream"))

scene("b_terrace", "Viet", "一階一階的梯田和小木屋",
      bg("orange"),
      oval(20, 18, 10, 10, "yellow"),
      *[p for x, y, rx, ry, c in ((40, 98, 78, 20, "leaf"), (48, 84, 62, 17, "yellow"), (54, 71, 48, 14, "leaf"),
                                  (60, 59, 35, 11, "sky"), (65, 48, 23, 8, "leaf")) for p in (
          shape(f"M{x - rx} {y}V{y + 9}Q{x - rx} {y + 9 + ry} {x} {y + 9 + ry}Q{x + rx} {y + 9 + ry} {x + rx} {y + 9}V{y}Z", "green"),
          oval(x, y, rx, ry, c))],
      rect(56, 32, 20, 15, "brown"), rect(63, 37, 6, 10, "yellow"), roof(50, 34, 32, 16, 12, "brick"))

scene("b_postoffice", "Viet", "黃色的法式郵局",
      bg("sky"),
      rect(2, 42, 96, 48, "yellow"),
      shape("M30 90V30Q30 8 50 8Q70 8 70 30V90Z", "yellow"),
      line("M2 42H30M70 42H98M2 66H30M70 66H98M30 34H70", 4, "cream"),
      oval(50, 23, 9, 9, "cream"), line("M50 17V23H54", 2.2, "brown"),
      *[arch(x, 47, 4.5, 62, "green") for x in (10, 22, 78, 90)],
      *[arch(x, 71, 4.5, 90, "green") for x in (10, 22, 78, 90)],
      arch(50, 40, 16, 90, "cream"), arch(50, 45, 12, 90, "brown"),
      line("M50 47V90M39 64H61", 2.5, "yellow"),
      rect(0, 90, 100, 10, "roof"))

scene("b_waterpuppet", "Viet", "戲台前噴著水的木偶龍",
      bg("night"),
      rect(6, 14, 88, 50, "cream"), line("M28 20V62M38 20V62M48 20V62M58 20V62M68 20V62", 3.4, "leaf"),
      shape("M0 16H26Q26 46 8 64H0Z", "brick"), shape("M100 16H78Q78 46 94 64H100Z", "brick"), line("M3 46H19M97 46H84", 4, "yellow"),
      rect(0, 0, 100, 14, "brick"), *[oval(x, 14, 8.4, 7, "brick") for x in (8, 25, 42, 58, 75, 92)], line("M0 5H100", 4, "yellow"),
      rect(0, 64, 100, 36, "sky"),
      line("M5 84Q15 52 25 84M31 84Q41 50 51 84", 9, "orange"), line("M59 88Q55 58 68 50", 12, "orange"),
      line("M11 64L8 57M20 65L24 59M37 62L34 55M46 63L50 57M56 66L49 63", 4, "brick"),
      shape("M59 38Q71 31 79 40L93 43Q96 52 87 54L71 58Q57 54 59 38Z", "orange"), line("M63 38L54 29M71 35L68 26", 4.4, "brick"), oval(73, 43, 2.8, 2.8, "brown"),
      line("M91 49Q100 49 100 62", 4, "sky"),
      rect(0, 80, 100, 20, "night"), line("M8 88H34M46 86H70M24 95H52M66 94H92", 3, "sky"))

scene("b_cave", "Viet", "垂滿鐘乳石的山洞和小船",
      bg("night"),
      rect(0, 74, 100, 26, "green"),
      *[spike(x, t, w, 8, "roof") for x, t, w in ((22, 44, 8), (50, 32, 8), (66, 48, 8))],
      *[spike(x, t, w, 10, "orange") for x, t, w in ((10, 58, 9), (36, 54, 8), (57, 24, 5))],
      shape("M72 8Q82 24 81 42Q81 62 70 80H102V8Z", "orange"),
      line("M89 22V46M95 40V66M86 58V72", 3.5, "yellow"), line("M10 16V32M36 16V30", 3, "yellow"),
      shape("M-2 -2H102V14Q88 20 74 13Q60 8 48 13Q34 18 22 13Q10 9 -2 15Z", "roof"),
      spike(12, 64, 9, 84, "orange"), oval(8, 86, 22, 7, "roof"), oval(92, 82, 26, 7, "roof"),
      shape("M28 78H66Q62 90 54 90H40Q32 90 28 78Z", "cream"), line("M58 78V62", 3, "cream"), oval(58, 60, 5, 5, "yellow"),
      line("M30 96H50M62 94H78", 3, "leaf"))

# ---------- 新加坡、馬來西亞 ----------

scene("b_bakkutteh", "Malay", "一大塊排骨的藥燉湯",
      bg("yellow"),
      rect(0, 80, 100, 20, "cream"),
      oval(46, 50, 43, 14, "leaf"), oval(46, 50, 38, 11, "brown"),
      line("M24 40V12M38 38V8M52 38V8M66 40V12", 7, "cream"),
      shape("M14 54V32Q24 20 31 27Q38 18 45 27Q52 18 59 27Q68 20 76 32V54Q46 64 14 54Z", "brick"),
      line("M31 34V52M45 34V53M59 34V52", 3.5, "orange"),
      shape("M3 50Q14 64 46 64Q78 64 89 50Q87 79 62 85V91H30V85Q5 79 3 50Z", "green"),
      line("M13 70Q28 78 46 78Q64 78 79 70", 4, "leaf"),
      shape("M83 66Q81 74 74 79Q69 93 83 93Q97 93 92 79Q85 74 85 66Z", "orange"), line("M83 80V89M77 83Q76 87 78 90M89 83Q90 87 88 90", 2, "cream"))

scene("b_laksa", "Malay", "從上面看的一碗叻沙",
      bg("night"),
      oval(46, 48, 43, 43, "leaf"), oval(46, 48, 36, 36, "orange"),
      line("M17 50Q26 42 36 50T56 50M17 61Q28 52 40 61T64 60M23 72Q34 63 46 72T62 72", 5, "cream"),
      oval(31, 31, 13, 11, "cream"), oval(31, 31, 6.5, 6, "yellow"),
      line("M50 24Q75 17 73 44", 12, "brick"), line("M58 17L59 28M69 21L62 31M79 32L67 35", 2.6, "cream"), shape("M73 42L62 56L75 52L82 58Z", "brick"),
      shape("M44 40Q50 32 58 38Q54 46 44 40Z", "green"), line("M20 44L24 41M44 82L48 79M34 79L31 76", 3.5, "green"),
      line("M66 70L92 94", 8, "sky"), oval(62, 67, 11, 9, "sky"), oval(62, 67, 7.5, 5.5, "brick"))

scene("b_satay", "Malay", "三串沙嗲和花生醬",
      bg("cream"),
      shape("M0 40Q40 -8 100 12Q104 64 62 92Q22 106 0 40Z", "green"),
      line("M4 78Q50 60 94 18", 2.5, "leaf"),
      *[p for i in range(3) for p in (
          line(f"M{6 + i * 17} {66 + i * 13}L{62 + i * 13} {10 + i * 17}", 3, "yellow"),
          *[line(f"M{a} {b}L{a + 5} {b - 5}", 13, c) for a, b, c in (
              (24 + i * 16, 48 + i * 14, "brick"), (37 + i * 15, 35 + i * 15, "orange"), (50 + i * 14, 22 + i * 16, "brick"))])],
      oval(20, 20, 17, 14, "sky"), oval(20, 20, 12, 9, "brown"), oval(17, 18, 2.5, 2, "orange"), oval(24, 22, 2.5, 2, "orange"))

scene("b_chillicrab", "Malay", "一鍋紅醬螃蟹和小饅頭",
      bg("sky"),
      rect(0, 82, 100, 18, "cream"),
      line("M5 54H95", 9, "roof"),
      oval(50, 52, 42, 14, "roof"), oval(50, 52, 37, 11, "brick"),
      line("M32 50Q16 44 20 28M68 50Q84 44 80 28", 8, "orange"),
      shape("M20 34Q6 24 14 6Q20 12 22 18Q28 8 36 8Q40 28 20 34Z", "orange"), shape("M80 34Q94 24 86 6Q80 12 78 18Q72 8 64 8Q60 28 80 34Z", "orange"),
      shape("M26 52Q28 26 50 26Q72 26 74 52Q50 62 26 52Z", "orange"),
      shape("M38 30Q44 26 50 26Q60 26 66 32Q64 44 58 36Q52 34 50 42Q46 48 43 38Q40 36 38 30Z", "brick"),
      shape("M8 52Q18 65 50 65Q82 65 92 52Q88 88 50 88Q12 88 8 54Z", "roof"),
      *[p for x in (20, 80) for p in (oval(x, 88, 13, 9, "yellow"), oval(x, 84, 9, 4, "orange"))])

scene("b_merlion", "Malay", "噴水的獅頭魚身雕像",
      bg("night"),
      rect(0, 84, 100, 16, "sky"),
      shape("M70 86Q88 82 86 66Q80 60 82 50Q88 58 98 54Q100 80 82 90Z", "cream"),
      shape("M46 50Q38 68 44 88H78Q82 66 72 46Z", "cream"),
      line("M47 66Q52 72 57 66Q62 72 67 66Q72 72 76 66M46 77Q51 83 56 77Q61 83 66 77Q71 83 76 77", 3, "orange"),
      shape("M35 20L38 6L49 10L57 1L65 9L77 5L79 17L91 20L86 30L97 38L86 44L91 55L80 56L76 67L66 61L56 69L49 58Z", "yellow"),
      line("M68 14L74 20M76 28L84 33M75 42L82 47M66 50L70 58", 3, "orange"),
      shape("M36 20Q48 14 58 23Q66 36 57 50Q52 58 40 56L35 50L47 45L31 42Q24 40 26 31L34 28Z", "cream"),
      oval(61, 22, 6, 6, "cream"), oval(61, 22, 3, 3, "orange"),
      shape("M49 41L31 42L36 50L47 48Z", "brick"),
      shape("M25 34Q24 28 32 28L35 32L28 38Z", "brown"), oval(44, 29, 3, 3, "brown"), line("M39 23L49 25", 2.5, "orange"),
      line("M35 46Q14 42 11 88", 8, "sky"),
      line("M4 90H26M42 92H64M78 95H94", 3, "cream"))

scene("b_skypark", "Malay", "三棟大樓頂著一艘船",
      bg("orange"),
      oval(84, 52, 12, 12, "yellow"),
      *[p for x in (8, 35, 62) for p in (
          shape(f"M{x} 82L{x + 5} 28H{x + 17}L{x + 22} 82Z", "cream"),
          shape(f"M{x + 11} 28H{x + 17}L{x + 22} 82H{x + 11}Z", "sky"),
          line(f"M{x + 5} 42H{x + 17}M{x + 4} 54H{x + 18}M{x + 3} 66H{x + 19}", 2.5, "roof"))],
      *[oval(x, 17, 5, 4.5, "green") for x in (16, 26, 38, 52, 62, 74)],
      shape("M2 19H99Q94 31 82 31H14Q4 30 2 19Z", "brown"),
      rect(0, 80, 100, 20, "night"),
      line("M10 88H28M38 93H56M64 87H80", 3, "yellow"))

scene("b_supertree", "Malay", "夜裡發亮的巨型人工樹",
      bg("night"),
      *[p for x, y, s in ((14, 50, 0.45), (86, 44, 0.5)) for p in (
          shape(f"M{x - 5} 100Q{x - 2} 80 {x - 5} {y + 16}L{n(x - 40 * s)} {y}H{n(x + 40 * s)}L{x + 5} {y + 16}Q{x + 2} 80 {x + 5} 100Z", "green"),
          oval(x, y, 40 * s, 4, "leaf"))],
      shape("M39 100Q46 70 41 50Q36 32 10 20H90Q64 32 59 50Q54 70 61 100Z", "brick"),
      line("M45 96Q49 70 45 50Q40 34 24 22M50 96V22M55 96Q51 70 55 50Q60 34 76 22", 2.8, "yellow"),
      oval(50, 19, 41, 7, "orange"),
      *[oval(x, y, 2.4, 2.4, "yellow") for x, y in ((18, 18), (34, 21), (50, 22), (66, 21), (82, 18))],
      line("M-2 74Q50 86 102 70", 5, "yellow"),
      oval(30, 102, 22, 10, "leaf"), oval(74, 102, 22, 10, "leaf"))

scene("b_twintower", "Malay", "中間有天橋的雙子星塔",
      bg("yellow"),
      *[p for x in (28, 72) for p in (
          line(f"M{x} 16V4", 3, "night"),
          shape(f"M{x - 5} 24Q{x - 4} 14 {x} 11Q{x + 4} 14 {x + 5} 24Z", "night"),
          rect(x - 8, 22, 16, 12, "night"), rect(x - 11, 32, 22, 16, "night"), rect(x - 14, 46, 28, 54, "night"),
          line(f"M{x - 6} 28H{x + 6}M{x - 9} 40H{x + 9}M{x - 11} 54H{x + 11}M{x - 11} 66H{x + 11}M{x - 11} 78H{x + 11}", 3, "sky"))],
      line("M42 74L50 61L58 74", 3.5, "roof"), rect(40, 56, 20, 6, "brick"),
      oval(8, 98, 20, 13, "green"), oval(50, 100, 20, 13, "green"), oval(94, 98, 18, 13, "green"))

scene("b_shophouse", "Malay", "貼著花磚的彩色老屋",
      bg("night"),
      *[p for x, wall, door, tile in ((2, "leaf", "brick", "orange"), (51, "orange", "green", "brick")) for p in (
          shape(f"M{x + 12} 18Q{x + 14} 6 {x + 23.5} 6Q{x + 33} 6 {x + 35} 18Z", wall),
          rect(x, 18, 47, 82, wall), rect(x, 15, 47, 6, "cream"), oval(x + 23.5, 12, 3, 3, "cream"),
          *[arch(x + d, 27, 6, 50, "cream") for d in (9, 23.5, 38)],
          *[arch(x + d, 30, 4, 50, door) for d in (9, 23.5, 38)],
          rect(x, 53, 47, 11, "cream"),
          *[diamond(x + 6 + i * 11.7, 58.5, 5, 4.5, tile) for i in range(4)],
          arch(x + 23.5, 70, 8, 100, "cream"), arch(x + 23.5, 73, 5.5, 100, door),
          rect(x + 4, 72, 9, 14, door), rect(x + 34, 72, 9, 14, door))])

scene("b_rainbowstairs", "Malay", "通往石灰岩洞的彩色階梯",
      bg("sky"),
      shape("M-2 100V34Q8 10 28 16Q48 0 72 14Q94 12 102 38V100Z", "roof"),
      oval(14, 22, 16, 9, "green"), oval(50, 9, 20, 8, "green"), oval(86, 22, 16, 9, "green"),
      oval(2, 62, 9, 14, "green"), oval(98, 60, 9, 14, "green"),
      shape("M28 58Q26 26 44 28Q52 20 60 28Q76 26 72 58Z", "brown"),
      *[shape(f"M{n(38 - i * 3)} {50 + i * 6.25}H{n(62 + i * 3)}L{n(65 + i * 3)} {50 + (i + 1) * 6.25}H{n(35 - i * 3)}Z", c)
        for i, c in enumerate(("brick", "yellow", "sky", "orange", "leaf", "brick", "yellow", "sky"))],
      line("M38 50L12 102M62 50L88 102", 3.5, "cream"))

# ---------- 柬埔寨、印尼、菲律賓、緬甸 ----------

scene("b_angkor", "Isles", "日出時的五座石塔和倒影",
      bg("orange"),
      oval(50, 34, 24, 24, "yellow"),
      *[bud(x, t, w, 56, "brown") for x, t, w in ((50, 6, 10), (28, 20, 8.5), (72, 20, 8.5), (9, 34, 7), (91, 34, 7))],
      rect(0, 54, 100, 14, "brown"), rect(42, 50, 16, 8, "brown"),
      *[rect(x, 59, 4, 7, "orange") for x in (6, 16, 26, 36, 60, 70, 80, 90)], rect(47, 56, 6, 12, "yellow"),
      rect(0, 68, 100, 32, "brick"),
      *[bud(x, b, w, 70, "brown") for x, b, w in ((50, 99, 10), (28, 91, 8.5), (72, 91, 8.5), (9, 83, 7), (91, 83, 7))],
      line("M0 69H100", 4, "green"), line("M14 88H34M66 88H86M36 80H64", 2.5, "orange"))

scene("b_laketemple", "Isles", "湖上一高一矮的多層塔廟",
      bg("leaf"),
      shape("M-2 66V46Q24 20 52 40Q78 18 102 36V66Z", "green"),
      rect(0, 64, 100, 36, "sky"),
      oval(50, 82, 48, 8, "roof"), rect(14, 70, 46, 12, "brick"), rect(62, 72, 28, 10, "brick"),
      rect(30, 14, 14, 58, "orange"), line("M37 10V3", 3, "yellow"),
      *[roof(37 - w, y, 2 * w, 7, w * 0.55, "brown") for y, w in ((16, 9), (25, 11.5), (34, 14), (43, 16.5), (52, 19), (62, 22))],
      rect(70, 46, 12, 28, "orange"), line("M76 40V34", 3, "yellow"),
      *[roof(76 - w, y, 2 * w, 7, w * 0.55, "brown") for y, w in ((46, 9), (55, 12), (65, 15))],
      line("M8 94H30M48 96H70M80 92H94", 3, "cream"))

scene("b_splitgate", "Isles", "左右對開的石門和火山",
      bg("sky"),
      shape("M6 92L47 32H53L94 92Z", "night"), shape("M42 39L47 32H53L58 39L53 44L50 40L46 44Z", "cream"),
      oval(42, 70, 12, 4.5, "cream"), oval(60, 77, 14, 4.5, "cream"),
      *[p for f in (lambda v: v, lambda v: 100 - v) for p in (
          shape(f"M{f(36)} 6L{f(31)} 14V22H{f(27)}V34H{f(21)}V46H{f(15)}V58H{f(8)}V72H{f(0)}V92H{f(36)}Z", "brick"),
          line(f"M{f(33)} 24H{f(29)}M{f(33)} 36H{f(23)}M{f(33)} 48H{f(17)}M{f(33)} 60H{f(10)}M{f(33)} 74H{f(3)}", 3.5, "orange"),
          line(f"M{f(27)} 22L{f(24)} 16M{f(21)} 34L{f(18)} 28M{f(15)} 46L{f(12)} 40M{f(8)} 58L{f(5)} 52", 3.5, "brick"))],
      rect(0, 88, 100, 12, "green"), shape("M36 84H64L78 100H22Z", "cream"), line("M33 92H67", 2.5, "roof"))

scene("b_seaswing", "Isles", "立在海水裡的鞦韆",
      bg("yellow"),
      oval(50, 50, 19, 19, "orange"),
      rect(0, 54, 100, 46, "sky"),
      line("M38 60H62M42 67H58", 3, "yellow"),
      line("M16 92L25 16M84 92L75 16M10 18H90", 6.5, "brown"),
      line("M39 18V72M61 18V72", 2.8, "brown"), line("M34 74H66", 7, "brick"),
      *[shape(f"M{x} 18Q{x + s * 2} 4 {x + s * 18} 8Q{x + s * 12} 18 {x} 18Z", "green") for x, s in ((14, 1), (86, -1))],
      shape("M14 18Q2 20 2 34Q14 32 14 18Z", "green"), shape("M86 18Q98 20 98 34Q86 32 86 18Z", "green"),
      line("M6 92H28M72 92H94M40 90H58", 3.5, "cream"))

scene("b_bellstupa", "Isles", "一座座鐘形的鏤空佛塔",
      bg("leaf"),
      shape("M-2 62L30 34Q38 40 46 34L102 62V100H-2Z", "green"),
      *[p for x in (12, 88) for p in (
          line(f"M{x} 44V32", 4, "roof"), shape(f"M{x - 13} 82Q{x - 12} 46 {x} 44Q{x + 12} 46 {x + 13} 82Z", "roof"),
          *[diamond(x + a, b, 2.5, 4, "leaf") for a, b in ((-4, 60), (4, 60), (-7, 71), (0, 71), (7, 71))])],
      shape("M46 22L50 3L54 22Z", "roof"), rect(42, 20, 16, 10, "roof"),
      shape("M22 80Q22 34 42 30H58Q78 34 78 80Z", "cream"), shape("M25 80Q25 37 43 33H57Q75 37 75 80Z", "roof"),
      *[diamond(x, y, 4, 5.5, "yellow") for y, xs in ((44, (43, 57)), (56, (36, 50, 64)), (69, (33, 44.5, 55.5, 67))) for x in xs],
      rect(17, 78, 66, 8, "cream"), rect(0, 86, 100, 14, "roof"), line("M6 93H94", 3, "cream"))

scene("b_volcano", "Isles", "日出時冒煙的火山和雲海",
      bg("brick"),
      oval(18, 40, 13, 13, "yellow"),
      *[oval(x, y, r, r, "cream") for x, y, r in ((66, 34, 7), (72, 24, 9), (62, 16, 9), (74, 9, 10))],
      shape("M20 84L48 50Q54 46 58 40H76Q80 48 102 70V84Z", "roof"),
      oval(67, 41, 9, 3.5, "orange"),
      shape("M-6 88L22 52H34L62 88Z", "night"),
      line("M23 57L6 84M26 57L20 84M30 57L36 84M33 57L50 84", 2.2, "sky"),
      *[oval(x, y, rx, ry, "cream") for x, y, rx, ry in ((8, 84, 20, 8), (42, 86, 24, 8), (82, 82, 26, 9))],
      rect(0, 86, 100, 14, "cream"), line("M10 94H36M56 93H86", 3.5, "orange"))

scene("b_chocohills", "Isles", "一整片巧克力色的圓丘",
      bg("sky"),
      oval(80, 16, 9, 9, "yellow"),
      dome(14, 38, 20, 62, "orange"), dome(52, 32, 22, 62, "orange"), dome(90, 38, 20, 62, "orange"),
      rect(0, 58, 100, 42, "green"),
      dome(32, 44, 24, 76, "brick"), dome(76, 46, 24, 76, "brick"),
      dome(4, 60, 24, 94, "brown"), dome(52, 58, 28, 94, "brown"), dome(100, 62, 24, 94, "brown"),
      rect(0, 92, 100, 8, "leaf"),
      *[oval(x, y, 6, 5, "leaf") for x, y in ((24, 88), (80, 88), (16, 92), (30, 93), (74, 93), (86, 92))])

scene("b_jeepney", "Isles", "車身彩繪的長吉普公車",
      bg("green"),
      rect(0, 84, 100, 16, "roof"),
      line("M10 19H58", 4, "cream"), line("M14 19V26M34 19V26M54 19V26", 3, "cream"),
      shape("M2 32Q2 24 10 24H62Q68 24 70 30L75 50H92Q98 50 98 58V78H2Z", "cream"),
      shape("M2 32Q2 24 10 24H62Q68 24 70 30L70.5 32Z", "brick"),
      *[rect(x, 35, 13, 14, "night") for x in (6, 22, 38)], shape("M55 35H66L70 49H55Z", "sky"),
      rect(2, 53, 72, 7, "brick"), rect(2, 60, 72, 6, "yellow"), rect(2, 66, 72, 7, "sky"),
      *[diamond(x, 60, 5, 5, "orange") for x in (12, 28, 44, 60)],
      line("M80 58H92M80 65H92", 3, "roof"), oval(94, 56, 4.5, 4.5, "yellow"), rect(74, 74, 26, 5, "brick"),
      *[p for x in (22, 80) for p in (oval(x, 80, 11, 11, "brown"), oval(x, 80, 4.5, 4.5, "cream"))])

scene("b_balloonplain", "Isles", "平原上的佛塔和熱氣球",
      bg("cream"),
      oval(50, 78, 80, 18, "yellow"),
      shape("M62 58H70L68 66H64Z", "brown"),
      shape("M66 58Q46 40 46 26Q46 6 66 6Q86 6 86 26Q86 40 66 58Z", "orange"),
      shape("M66 58Q56 40 56 26Q57 8 66 6Q75 8 76 26Q76 40 66 58Z", "night"),
      shape("M66 58Q62 40 62 26Q63 8 66 6Q69 8 70 26Q70 40 66 58Z", "orange"),
      shape("M20 40Q12 32 12 26Q12 17 20 17Q28 17 28 26Q28 32 20 40Z", "sky"), rect(18, 41, 4, 4, "brown"),
      line("M32 52V42", 3, "brick"), shape("M22 70Q24 54 32 48Q40 54 42 70Z", "brick"),
      rect(14, 68, 36, 9, "brick"), rect(8, 76, 48, 14, "brick"), arch(32, 74, 5, 90, "brown"),
      line("M16 72H48M10 80H24M40 80H54", 2.5, "orange"),
      line("M82 70V62", 3, "brick"), shape("M74 82Q76 70 82 66Q88 70 90 82Z", "brick"), rect(70, 80, 24, 10, "brick"),
      rect(0, 88, 100, 12, "green"), oval(4, 88, 9, 8, "green"), oval(62, 89, 9, 7, "green"), oval(99, 88, 8, 8, "green"))


# ---------- 中文名稱與比對字 ----------

def info(key, name, *words):
    NAMES[key], WORDS[key] = name, list(words)


info("b_tomyum", "冬蔭功", "冬蔭", "冬陰功", "泰式酸辣湯", "酸辣蝦湯", "Tom Yum", "Tom Yam", "Tomyum", "ต้มยำ")
info("b_somtam", "青木瓜沙拉", "青木瓜沙拉", "涼拌青木瓜", "涼拌木瓜絲", "Som Tam", "Somtam", "Som Tum", "Somtum", "Papaya Salad", "ส้มตำ", "Gỏi đu đủ")
info("b_mangorice", "芒果糯米飯", "芒果糯米", "芒果飯", "Mango Sticky Rice", "ข้าวเหนียวมะม่วง", "Xôi xoài")
info("b_thaitea", "泰式奶茶", "泰式奶茶", "泰奶", "手標泰茶", "手標茶", "Thai Tea", "Thai Milk Tea", "ChaTraMue", "Cha Tra Mue", "ชาไทย", "ชาตรามือ")
info("b_chickenrice", "海南雞飯", "海南雞", "文東記", "水門雞飯", "紅大哥", "Chicken Rice", "Khao Man Gai", "Nasi Ayam", "ข้าวมันไก่", "Cơm gà")
info("b_muaythai", "泰拳擂台", "泰拳", "拳擊場", "擂台", "Muay Thai", "Boxing Stadium", "Rajadamnern Stadium", "มวยไทย", "สนามมวย")
info("b_whitetemple", "白色寺廟", "白廟", "白龍廟", "White Temple", "Wat Rong Khun", "วัดร่องขุ่น")
info("b_railmarket", "鐵道市場", "鐵道市場", "鐵路市場", "美功鐵道", "美功市場", "火車街", "Maeklong", "Mae Klong", "Railway Market", "Train Street", "ตลาดร่มหุบ", "ตลาดแม่กลอง", "Phố đường tàu")
info("b_seapool", "海景泳池飯店", "無邊際泳池", "海景泳池", "泳池別墅", "海景飯店", "海景酒店", "海島度假村", "Infinity Pool", "Pool Villa", "Beach Resort", "Pool Access")

info("b_springroll", "生春捲", "生春捲", "越南春捲", "米紙捲", "Gỏi cuốn", "Goi Cuon", "Summer Roll", "Fresh Spring Roll", "ปอเปี๊ยะสด")
info("b_phin", "滴漏咖啡", "滴漏咖啡", "越南咖啡", "越式咖啡", "雞蛋咖啡", "Cà phê", "Ca Phe", "Vietnamese Coffee", "Egg Coffee", "Cafe Giảng", "Trung Nguyên", "Highlands Coffee")
info("b_coconut", "椰子", "椰子", "椰青", "Coconut", "มะพร้าว", "Nước dừa", "Es Kelapa", "Buko Juice")
info("b_aodai", "奧黛", "奧黛", "越南長衫", "越南國服", "Áo dài", "Ao Dai")
info("b_nonla", "斗笠", "斗笠", "草帽村", "Nón lá", "Non La", "Conical Hat", "Làng nón")
info("b_cyclo", "人力三輪車", "人力三輪車", "三輪車遊", "三輪車夫", "Xích lô", "Xich Lo", "Cyclo Tour", "Cyclo Ride", "Trishaw", "Becak", "Beca Melaka", "Pedicab")
info("b_dune", "沙丘", "沙丘", "滑沙", "美奈白沙", "美奈紅沙", "Sand Dune", "Mui Ne Dune", "Đồi cát", "Gumuk Pasir")
info("b_terrace", "梯田", "梯田", "德格拉朗", "Rice Terrace", "Tegallalang", "Tegalalang", "Jatiluwih", "Banaue", "Batad", "Mù Cang Chải", "Ruộng bậc thang", "Mường Hoa", "นาขั้นบันได")
info("b_postoffice", "法式黃色郵局", "中央郵局", "百年郵局", "法式郵局", "Saigon Central Post Office", "Saigon Post Office", "Bưu điện")
info("b_waterpuppet", "水上木偶戲台", "水上木偶", "水上人偶", "水木偶", "水偶戲", "昇龍木偶", "Water Puppet", "Múa rối nước", "Thăng Long Puppet")
info("b_cave", "鐘乳石洞", "鐘乳石", "溶洞", "天堂洞", "峰牙洞", "驚訝洞", "天宮洞", "韓松洞", "Limestone Cave", "Paradise Cave", "Phong Nha", "Sơn Đoòng", "Sung Sot", "Sửng Sốt", "Động Thiên Đường", "Gua Tempurung")

info("b_bakkutteh", "肉骨茶", "肉骨茶", "排骨藥燉", "Bak Kut Teh", "Bakuteh", "Song Fa", "黃亞細")
info("b_laksa", "叻沙", "叻沙", "喇沙", "Laksa")
info("b_satay", "沙嗲", "沙嗲", "沙爹", "老巴剎", "Satay", "Sate Ayam", "Sate Kambing", "Lau Pa Sat", "สะเต๊ะ")
info("b_chillicrab", "辣椒螃蟹", "辣椒螃蟹", "辣椒蟹", "黑胡椒螃蟹", "黑胡椒蟹", "珍寶海鮮", "Chilli Crab", "Chili Crab", "Pepper Crab", "Jumbo Seafood")
info("b_merlion", "噴水獅頭雕像", "魚尾獅", "Merlion", "Singa Laut")
info("b_skypark", "三棟連頂大樓", "濱海灣金沙", "新加坡金沙", "金沙空中花園", "Marina Bay Sands", "Sands SkyPark")
info("b_supertree", "巨型人工樹", "濱海灣花園", "擎天樹", "超級樹", "天空樹叢", "Gardens by the Bay", "Supertree", "OCBC Skyway")
info("b_twintower", "雙子星塔", "雙子星塔", "雙峰塔", "吉隆坡雙子", "國油", "Petronas", "KL Twin Tower", "Menara Berkembar", "KLCC")
info("b_shophouse", "彩色瓷磚老屋", "峇峇娘惹", "娘惹文化", "娘惹老屋", "土生華人", "僑生博物館", "加東老街", "加東彩色", "如切路", "Peranakan", "Katong", "Joo Chiat", "Koon Seng", "Baba Nyonya", "Baba & Nyonya")
info("b_rainbowstairs", "岩洞彩色階梯", "黑風洞", "彩虹階梯", "彩色階梯", "Batu Cave", "பத்து மலை")

info("b_angkor", "吳哥窟", "吳哥", "巴戎寺", "塔普倫寺", "女王宮", "Angkor", "Bayon", "Ta Prohm", "Banteay Srei", "អង្គរ")
info("b_laketemple", "湖中多層塔廟", "水神廟", "布拉坦湖", "百沙基", "聖泉廟", "峇里島海神廟", "塔那羅特", "Ulun Danu", "Danau Beratan", "Lake Bratan", "Besakih", "Tirta Empul", "Tanah Lot", "Taman Ayun")
info("b_splitgate", "峇里島裂門", "天空之門", "天堂之門", "裂門", "善惡門", "藍普洋", "冷布揚", "Lempuyang", "Gates of Heaven", "Heaven Gate", "Handara Gate", "Candi Bentar")
info("b_seaswing", "海邊鞦韆", "鞦韆", "吉利群島", "吉利島", "Bali Swing", "Sea Swing", "Ocean Swing", "Gili Trawangan", "Gili Air", "Gili Meno", "Ayunan")
info("b_bellstupa", "鐘形佛塔群", "婆羅浮屠", "日惹佛塔", "Borobudur", "Candi Mendut", "Candi Pawon")
info("b_volcano", "火山日出", "火山日出", "布羅莫", "婆羅摩火山", "宜珍火山", "伊真火山", "巴杜爾火山", "巴圖爾火山", "馬榮火山", "塔爾火山", "Mount Bromo", "Gunung Bromo", "Bromo Tengger", "Mount Batur", "Gunung Batur", "Kawah Ijen", "Ijen Crater", "Mount Merapi", "Gunung Merapi", "Mayon Volcano", "Mount Mayon", "Taal Volcano", "Penanjakan")
info("b_chocohills", "巧克力色圓丘群", "巧克力山", "巧克力丘", "Chocolate Hill")
info("b_jeepney", "彩色吉普公車", "吉普尼", "吉普公車", "Jeepney", "Dyip")
info("b_balloonplain", "平原佛塔與熱氣球", "蒲甘", "瑞山陀", "Old Bagan", "New Bagan", "Bagan Temple", "Balloons over Bagan", "Bagan Archaeological", "Shwesandaw", "ပုဂံ")


# ---------- 預覽 ----------

GROUPS = {"Thai": "泰國", "Viet": "越南", "Malay": "新加坡、馬來西亞", "Isles": "柬埔寨、印尼、菲律賓、緬甸"}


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
</style><h2>B 區　東南亞　{len(SCENES)} 種</h2><div class="grid">{cells}</div>"""


def shoot(html, png, w, h, scale=2):
    # 暫存檔放系統暫存資料夾，檔名不重複，幾個人同時跑不會互蓋
    with tempfile.TemporaryDirectory() as d:
        tmp = Path(d) / "b.html"
        tmp.write_text(html, "utf8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--force-device-scale-factor={scale}",
                        f"--window-size={w},{h}", f"--screenshot={png}", tmp.as_uri()], check=True, capture_output=True)


if __name__ == "__main__":
    assert set(SCENES) == set(NAMES) == set(WORDS) and all(FILES[k] in GROUPS for k in SCENES)
    shoot(page(False), HERE / "預覽-b-淺色.png", 1200, 1270)
    shoot(page(True), HERE / "預覽-b-深色.png", 1200, 1270)
    print(len(SCENES), "種")
