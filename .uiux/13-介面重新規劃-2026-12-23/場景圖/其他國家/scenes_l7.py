# 地標場景圖 L7：大邱慶州、河內下龍灣、洛杉磯、舊金山、張家界、杭州蘇州，35 筆（34 張，好萊塢環球影城共用大阪那張）。
# 座標格式、顏色、函式沿用上一層的 scenes.py（那份不改）。還沒進 app。
# 跑法：python scenes_l7.py，重出「預覽-l7-淺色.png」「預覽-l7-深色.png」；加 --blind 出沒有名字的 64 尺寸表（放 .claude/tmp/l7）。
# 路徑只用 M L H V Q C Z（大寫），之後可以直接交給 build.py 轉 Swift。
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

TMP = HERE.parents[3] / ".claude/tmp/l7"
SCENES, LABELS, FILES, NAMES, WORDS, ALIAS = {}, {}, {}, {}, {}, {}


def scene(key, file, label, *pieces):
    SCENES[key], LABELS[key], FILES[key] = list(pieces), label, file


def words(key, name, *found):
    NAMES[key], WORDS[key] = name, list(found)


def n(v):
    v = round(v, 1)
    return str(int(v)) if v == int(v) else str(v)


def n1(v): return round(v, 1)


def arch(x, y, w, h, ink):
    """上面是圓拱的門窗，x y 是左上角"""
    r = w / 2
    return shape(f"M{n(x)} {n(y + h)}V{n(y + r)}Q{n(x)} {n(y)} {n(x + r)} {n(y)}Q{n(x + w)} {n(y)} {n(x + w)} {n(y + r)}V{n(y + h)}Z", ink)


def lancet(x, y, w, h, ink):
    """尖拱窗"""
    return shape(f"M{n(x)} {n(y + h)}V{n(y + w * .7)}L{n(x + w / 2)} {n(y)}L{n(x + w)} {n(y + w * .7)}V{n(y + h)}Z", ink)


def eave(cx, y, half, rise, top, ink, tip=4):
    """往上翹的屋簷：y 是簷口，half 是簷口半寬，top 是屋脊半寬，tip 是翹起多少"""
    a, b, mid = cx - half, cx + half, top + (half - top) * 0.35
    return shape(f"M{n(cx - top)} {n(y - rise)}H{n(cx + top)}Q{n(cx + mid)} {n(y - 4)} {n(b)} {n(y - tip)}L{n(b - 3)} {n(y)}"
                 f"H{n(a + 3)}L{n(a)} {n(y - tip)}Q{n(cx - mid)} {n(y - 4)} {n(cx - top)} {n(y - rise)}Z", ink)


def turned(cx, cy, turn, *items):
    """一組 (x, y, w, h, 顏色) 的方塊，以 (cx, cy) 為中心一起轉"""
    a = math.radians(turn)
    out = []
    for x, y, w, h, ink in items:
        pts = [(cx + px * math.cos(a) - py * math.sin(a), cy + px * math.sin(a) + py * math.cos(a))
               for px, py in ((x, y), (x + w, y), (x + w, y + h), (x, y + h))]
        out.append(shape("M" + "L".join(f"{n(p)} {n(q)}" for p, q in pts) + "Z", ink))
    return out


def bends(pts, width, ink):
    """彎來彎去的路：pts 是每個彎的頂點，中間自動接順"""
    mid = [((a[0] + b[0]) / 2, (a[1] + b[1]) / 2) for a, b in zip(pts, pts[1:])]
    d = f"M{n(pts[0][0])} {n(pts[0][1])}L{n(mid[0][0])} {n(mid[0][1])}"
    for p, m in zip(pts[1:-1], mid[1:]):
        d += f"Q{n(p[0])} {n(p[1])} {n(m[0])} {n(m[1])}"
    return line(d + f"L{n(pts[-1][0])} {n(pts[-1][1])}", width, ink)


# ---------- 大邱、慶州 ----------

words("l39_01", "八公山桐華寺", "桐華寺", "桐华寺", "동화사", "Donghwasa", "Donghwa Temple", "八公山", "팔공산", "Palgongsan")
scene("l39_01", "Daegu", "山裡的彩繪木造寺院，旁邊一尊很高的石佛",
      bg("sky"),
      shape("M-2 56Q16 22 38 30Q58 4 82 22Q96 26 102 40V100H-2Z", "green"), oval(6, 62, 16, 12, "orange"), oval(60, 52, 12, 10, "orange"), oval(99, 58, 10, 12, "orange"),
      rect(62, 86, 36, 14, "roof"), rect(66, 80, 28, 7, "cream"),
      oval(80, 11, 3.6, 3.6, "cream"), oval(80, 18, 6, 7.5, "cream"),
      shape("M76 24H84L94 30Q97 42 93 58L90 60L89 81H71L70 60L67 58Q63 42 66 30Z", "cream"),
      line("M75 29Q80 38 85 29M71 36L73 46L79 48M89 36L87 46L81 48M74 56V78M80 58V78M86 56V78", 2, "roof"), oval(80, 46, 3, 3.6, "orange"),
      rect(7, 64, 44, 26, "brick"), rect(4, 58, 50, 7, "green"), line("M9 61.5H50", 2.4, "yellow"),
      *[rect(x, 65, 4, 25, "brown") for x in (7, 20, 34, 47)], rect(24, 71, 10, 19, "yellow"),
      eave(29, 59, 32, 17, 17, "roof", 6), line("M12 42H46", 4, "brown"),
      rect(0, 90, 60, 10, "cream"))

words("l39_02", "83 塔（E-World）", "83 塔", "83塔", "83타워", "83 Tower", "Woobang Tower", "우방타워", "E-World", "이월드", "友邦塔")
scene("l39_02", "Daegu", "山丘上的灰白色高塔和下面的遊樂園",
      bg("yellow"),
      line("M50 22V3", 3, "brick"),
      shape("M45 44H55L61 84H39Z", "cream"), line("M50 46V82", 2.5, "roof"),
      rect(44, 15, 12, 7, "cream"), shape("M38 22H62L66 27H34Z", "roof"), rect(34, 27, 32, 5, "sky"),
      shape("M30 32H70L66 38H34Z", "cream"), rect(36, 38, 28, 4, "sky"), shape("M35 42H65L57 49H43Z", "roof"),
      shape("M-2 82Q22 62 50 68Q80 62 102 80V100H-2Z", "green"),
      ring(18, 72, 14, 14, 3, "brick"), line("M18 58V86M4 72H32M8 62L28 82M28 62L8 82M18 72L11 92M18 72L25 92", 1.8, "brick"),
      *[oval(x, y, 2.8, 2.8, "cream") for x, y in ((18, 58), (18, 86), (4, 72), (32, 72), (8, 62), (28, 62), (8, 82), (28, 82))],
      line("M60 95Q68 95 72 82Q76 68 82 82Q86 94 104 88", 4, "orange"), line("M72 84V98M82 84V98M92 92V98", 2, "cream"))

words("l39_03", "金光石街", "金光石街", "金光石路", "김광석", "Kim Kwang-seok", "Kim Gwangseok", "Kim Kwangseok", "防川市場", "방천시장")
scene("l39_03", "Daegu", "堤防下的彩色牆，前面靠著一把木吉他",
      bg("sky"),
      rect(0, 14, 100, 72, "yellow"), rect(36, 14, 32, 72, "sky"), rect(68, 14, 32, 72, "brick"),
      rect(0, 8, 100, 8, "roof"), oval(12, 7, 14, 6, "green"), oval(46, 6, 18, 6, "green"), oval(84, 7, 16, 6, "green"),
      rect(0, 84, 100, 16, "cream"), line("M0 85H100", 2.5, "roof"),
      line("M13 46V31L25 28V43", 3, "brick"), oval(10, 47, 4, 3, "brick"), oval(22, 44, 4, 3, "brick"),
      line("M83 50V34Q89 36 91 42", 3, "yellow"), oval(80, 51, 4, 3, "yellow"),
      line("M54 50L70 20", 6, "brown"), line("M69 22L74 12", 9, "brown"), line("M66 13L72 16M70 20L79 20", 2, "cream"),
      oval(50, 57, 14, 13, "orange"), oval(40, 76, 20, 18, "orange"), shape("M29 69L39 53L60 62L53 82Z", "orange"),
      oval(48, 62, 5.5, 5.5, "brown"), line("M34 74L45 80", 4, "brown"), line("M41 75L68 23", 1.6, "cream"))

words("l39_04", "佛國寺（慶州）", "佛國寺", "佛国寺", "불국사", "Bulguksa")
scene("l39_04", "Daegu", "石砌高台上的彩繪木造殿和石階橋",
      bg("sky"),
      oval(16, 44, 34, 24, "green"), oval(88, 40, 30, 24, "green"),
      rect(-2, 40, 104, 14, "brick"), rect(-2, 36, 104, 5, "green"),
      *[rect(x, 40, 3, 14, "brown") for x in (6, 18, 66, 80, 93)],
      shape("M-4 37V28H104V37Z", "roof"),
      rect(24, 32, 32, 22, "brick"), rect(22, 27, 36, 6, "green"), line("M25 30H55", 2, "yellow"), rect(34, 36, 12, 18, "brown"),
      eave(40, 28, 27, 16, 15, "roof", 6), line("M26 12H54", 3.5, "brown"),
      rect(-2, 54, 104, 38, "cream"), rect(-2, 54, 104, 4, "roof"),
      line("M0 70H22M12 58V70M4 70V84M18 70V84M0 84H22M84 70H100M92 58V70M88 70V92", 2, "roof"),
      shape("M28 58H52L96 92H28Z", "orange"), arch(37, 70, 16, 22, "brown"),
      *[line(f"M{n(56 + i * 8.5)} {n(62 + i * 6.6)}H{n(47 + i * 8.5)}", 2, "brown") for i in range(5)],
      line("M54 52L98 86M28 56V90", 3.5, "roof"), line("M54 52V58M68 63V70M83 74V82M97 85V92", 3, "roof"),
      rect(0, 92, 100, 8, "leaf"))

words("l39_05", "東宮與月池（慶州）", "東宮與月池", "东宫与月池", "東宮和月池", "雁鴨池", "雁鸭池", "동궁과 월지", "안압지", "Donggung", "Wolji", "Anapji")
scene("l39_05", "Daegu", "夜裡亮著燈的水邊樓閣和倒影",
      bg("night"),
      oval(84, 13, 5, 5, "cream"),
      oval(4, 42, 24, 16, "green"), oval(98, 44, 20, 14, "green"),
      rect(24, 30, 52, 16, "yellow"), *[rect(x, 30, 3.5, 16, "brick") for x in (24, 36, 48.5, 61, 72.5)], rect(20, 26, 60, 5, "orange"),
      eave(50, 27, 40, 17, 22, "roof", 6), line("M29 10H71", 3.5, "cream"),
      rect(16, 44, 68, 4, "cream"), rect(-2, 48, 104, 9, "orange"), line("M10 48V57M26 48V57M42 48V57M58 48V57M74 48V57M90 48V57", 1.8, "brick"),
      rect(-2, 57, 104, 6, "brick"),
      shape("M20 65H80V70H76V80H86L72 94H28L14 80H24V70H20Z", "orange"), shape("M26 70H74V79H26Z", "yellow"),
      line("M10 67H40M56 72H94M18 78H48M62 83H88M26 88H56M44 94H78", 2.6, "night"))

words("l39_06", "瞻星臺（慶州）", "瞻星臺", "瞻星台", "첨성대", "Cheomseongdae")
scene("l39_06", "Daegu", "瓶子形的石造圓塔，中間一個方窗",
      bg("orange"),
      oval(18, 20, 8, 8, "yellow"),
      oval(14, 84, 34, 18, "green"), oval(90, 84, 30, 16, "green"), rect(0, 82, 100, 18, "leaf"),
      shape("M35 24H65Q64 44 72 60Q78 74 77 88H23Q22 74 28 60Q36 44 35 24Z", "cream"),
      line("M35 32H65M35 40H42M58 40H65M33 48H42M58 48H67M30 56H70M27 64H73M25 72H75M24 80H76", 2, "roof"),
      line("M50 25V31M44 57V63M58 57V63M36 65V71M50 65V71M64 65V71M42 73V79M58 73V79M34 81V87M50 81V87M66 81V87", 1.8, "roof"),
      rect(43, 38, 14, 13, "brown"),
      rect(30, 17, 40, 8, "cream"), rect(34, 9, 32, 8, "cream"), line("M30 17H70M30 25H70", 2, "roof"), rect(40, 11.5, 6, 5.5, "roof"), rect(54, 11.5, 6, 5.5, "roof"),
      rect(17, 87, 66, 7, "roof"))

# ---------- 河內、下龍灣 ----------

words("l40_02", "還劍湖龜塔", "還劍湖", "还剑湖", "龜塔", "龟塔", "Hồ Hoàn Kiếm", "Hoan Kiem Lake", "Tháp Rùa", "Turtle Tower", "Hồ Gươm")
scene("l40_02", "Hanoi", "湖中小島上的三層小石塔，有很多拱窗",
      bg("yellow"),
      shape("M-2 58V40Q12 26 26 36Q40 22 56 32Q74 20 86 32Q96 30 102 38V58Z", "green"),
      rect(0, 56, 100, 44, "night"),
      oval(50, 72, 40, 7, "leaf"),
      rect(26, 50, 48, 22, "cream"), *[arch(x, 55, 8, 17, "brown") for x in (29.5, 40.5, 51.5, 62.5)],
      rect(22, 46, 56, 5, "roof"),
      rect(32, 29, 36, 17, "cream"), *[arch(x, 33, 7, 12, "brown") for x in (35.5, 46.5, 57.5)],
      rect(28, 26, 44, 4, "roof"),
      rect(40, 14, 20, 12, "cream"), oval(50, 20, 3.5, 3.5, "brown"), eave(50, 15, 17, 8, 6, "roof", 4),
      shape("M28 80H72L68 84H32ZM34 88H66L62 92H38Z", "cream"), line("M6 68H18M82 84H94M8 90H22M80 64H92", 2.6, "sky"))

words("l40_03", "棲旭橋（玉山祠）", "棲旭橋", "栖旭桥", "Cầu Thê Húc", "The Huc Bridge", "Thê Húc", "玉山祠", "Đền Ngọc Sơn", "Ngoc Son Temple")
scene("l40_03", "Hanoi", "通往小島的紅色拱形木橋",
      bg("cream"),
      oval(14, 34, 26, 18, "leaf"), oval(46, 36, 26, 14, "leaf"),
      rect(0, 50, 100, 50, "green"),
      oval(92, 58, 26, 9, "brown"), line("M88 56V34", 6, "brown"), oval(78, 26, 18, 15, "green"), oval(94, 18, 20, 18, "green"),
      rect(78, 40, 18, 16, "yellow"), rect(83, 45, 8, 11, "brown"), eave(87, 41, 15, 8, 6, "roof", 4),
      *[line(f"M{x} {y}V{y + 24}", 3.5, "brick") for x, y in ((8, 66), (20, 60), (32, 56), (44, 54), (56, 54), (68, 55))],
      *[line(f"M{x + 4} {y + 2}V{y + 18}", 2, "brown") for x, y in ((8, 66), (20, 60), (32, 56), (44, 54), (56, 54), (68, 55))],
      line("M-4 72Q38 46 80 56", 8, "brick"), line("M-4 56Q38 32 80 42", 4, "brick"),
      *[line(f"M{x} {y}V{y + 14}", 3, "brick") for x, y in ((2, 53), (14, 48), (26, 44), (38, 42), (50, 41), (62, 41), (74, 41))],
      line("M-4 64Q38 39 80 49", 2, "yellow"),
      line("M4 94H28M40 90H62M72 78H92M66 96H84", 3, "leaf"))

words("l40_04", "聖若瑟教堂", "聖若瑟教堂", "圣若瑟教堂", "河內大教堂", "Nhà thờ Lớn Hà Nội", "St. Joseph's Cathedral", "St Joseph's Cathedral", "Saint Joseph Cathedral")
scene("l40_04", "Hanoi", "深灰色的哥德式教堂，兩座方形平頂鐘塔",
      bg("orange"),
      rect(32, 42, 36, 48, "roof"), shape("M30 44L50 24L70 44Z", "roof"), line("M50 24V12M45 16H55", 3, "brown"),
      rect(8, 16, 27, 74, "roof"), rect(65, 16, 27, 74, "roof"),
      *[p for x in (8, 65) for p in (
          *[rect(x + d, 10, 5, 7, "roof") for d in (0, 11, 22)],
          lancet(x + 5, 22, 7, 20, "brown"), lancet(x + 15, 22, 7, 20, "brown"),
          lancet(x + 9, 50, 9, 16, "brown"), line(f"M{x - 1} 18H{x + 28}M{x - 1} 46H{x + 28}M{x - 1} 70H{x + 28}", 2.6, "cream"), lancet(x + 8, 74, 11, 16, "brown"))],
      oval(50, 52, 8.5, 8.5, "cream"), oval(50, 52, 6, 6, "sky"), line("M50 46V58M44 52H56", 1.8, "cream"),
      line("M35 66H65", 2.6, "cream"), lancet(42, 70, 16, 20, "brown"), line("M50 74V90", 1.8, "yellow"),
      rect(0, 90, 100, 10, "cream"))

words("l40_05", "文廟奎文閣", "河內文廟", "河内文庙", "奎文閣", "奎文阁", "Văn Miếu", "Khuê Văn Các", "Temple of Literature")
scene("l40_05", "Hanoi", "四根白柱撐起的紅色樓閣，中間一扇圓形放射窗",
      bg("leaf"),
      oval(10, 36, 24, 28, "green"), oval(92, 36, 24, 28, "green"),
      rect(0, 68, 100, 20, "brick"), rect(0, 65, 100, 5, "roof"),
      rect(29, 54, 42, 34, "leaf"), rect(27, 54, 10, 36, "cream"), rect(63, 54, 10, 36, "cream"), rect(40, 58, 5, 30, "cream"), rect(55, 58, 5, 30, "cream"),
      rect(24, 28, 52, 24, "brick"), rect(20, 50, 60, 6, "brick"), line("M21 50H79", 2.4, "yellow"),
      oval(50, 40, 9.5, 9.5, "yellow"), oval(50, 40, 3.6, 3.6, "brick"), line("M50 31V49M41 40H59M43.6 33.6L56.4 46.4M56.4 33.6L43.6 46.4", 1.8, "brick"),
      line("M29 31V48M71 31V48", 2.6, "yellow"),
      eave(50, 28, 38, 9, 24, "roof", 7), rect(34, 13, 32, 7, "brick"), eave(50, 14, 27, 8, 13, "roof", 6), line("M39 6H61", 3, "brown"),
      shape("M36 88H64L74 100H26Z", "cream"), rect(0, 88, 28, 12, "green"), rect(72, 88, 28, 12, "green"))

words("l40_06", "河內歌劇院", "河內歌劇院", "河内歌剧院", "河內大劇院", "Nhà hát Lớn Hà Nội", "Hanoi Opera House")
scene("l40_06", "Hanoi", "黃牆白柱、灰色圓頂的法式劇院和大階梯",
      bg("sky"),
      shape("M30 30Q32 14 50 14Q68 14 70 30Z", "roof"), line("M50 14V7", 2.5, "roof"),
      rect(4, 40, 92, 46, "yellow"),
      *[p for x in (15, 85) for p in (rect(x - 9, 28, 18, 14, "yellow"), shape(f"M{x - 11} 29Q{x - 9} 14 {x} 12Q{x + 9} 14 {x + 11} 29Z", "roof"), line(f"M{x} 12V5", 2.5, "roof"), oval(x, 23, 3, 3, "cream"))],
      rect(26, 28, 48, 10, "yellow"), line("M25 28H75", 3, "cream"),
      rect(3, 38, 94, 4.5, "cream"),
      rect(28, 43, 44, 26, "brown"), *[rect(x, 43, 4.5, 26, "cream") for x in (27, 37, 47.8, 58.5, 68.5)],
      *[arch(x, 47, 8, 16, "brown") for x in (11, 81)], *[arch(x, 73, 7, 13, "brown") for x in (12, 32, 46.5, 61, 81)],
      rect(3, 67, 94, 4, "cream"),
      shape("M22 86H78L86 100H14Z", "cream"), line("M21 90.5H79M18 95.5H82", 2, "roof"), rect(0, 86, 14, 14, "green"), rect(86, 86, 14, 14, "green"))

words("l40_07", "火車街", "火車街", "火车街", "Phố đường tàu", "Hanoi Train Street", "Train Street")
scene("l40_07", "Hanoi", "老屋夾著的窄巷，中間是鐵軌",
      bg("sky"),
      shape("M20 100L46 54H54L80 100Z", "roof"),
      shape("M-2 -2H26L46 34V56L22 100H-2Z", "yellow"), shape("M102 -2H74L54 34V56L78 100H102Z", "leaf"),
      shape("M26 -2L46 34V56L38 70V20Z", "orange"), shape("M74 -2L54 34V56L62 70V20Z", "green"),
      rect(4, 12, 11, 17, "brown"), rect(19, 20, 8, 14, "brown"), rect(85, 12, 11, 17, "brown"), rect(73, 20, 8, 14, "brown"),
      line("M0 33H30M100 33H70", 4, "brown"),
      shape("M-2 44H30L38 54H-2Z", "brick"), shape("M102 44H70L62 54H102Z", "brick"),
      rect(4, 56, 20, 26, "brown"), rect(76, 56, 20, 26, "brown"),
      line("M20 6Q50 26 80 6", 1.8, "brown"), *[oval(x, y, 4.5, 5.5, c) for x, y, c in ((34, 16, "brick"), (50, 20, "yellow"), (66, 16, "brick"))],
      line("M45 50H55M43 58H57M41 67H59M37 78H63M33 91H67", 3.5, "brown"), line("M48 42L35 104M52 42L65 104", 3, "cream"),
      rect(4, 81, 17, 4, "cream"), line("M8 85V97M17 85V97", 3, "cream"), rect(9, 74, 7, 7, "cream"),
      rect(79, 81, 17, 4, "cream"), line("M83 85V97M92 85V97", 3, "cream"), rect(84, 74, 7, 7, "cream"))

words("l40_08", "胡志明陵寢", "胡志明陵", "胡志明紀念堂", "巴亭廣場", "巴亭广场", "Lăng Chủ tịch Hồ Chí Minh", "Lăng Bác", "Ho Chi Minh Mausoleum", "Quảng trường Ba Đình", "Ba Dinh Square")
scene("l40_08", "Hanoi", "灰色花崗岩的方形陵寢，一圈方柱和階梯台座",
      bg("cream"),
      oval(6, 72, 16, 14, "green"), oval(94, 72, 16, 14, "green"),
      rect(26, 14, 48, 5, "roof"), rect(20, 19, 60, 10, "roof"),
      rect(26, 29, 48, 32, "brown"), *[rect(x, 29, 6, 32, "roof") for x in (24, 35.5, 47, 58.5, 70)],
      rect(20, 60, 60, 7, "roof"), rect(12, 69, 76, 7, "roof"), rect(4, 78, 92, 7, "roof"),
      rect(34, 21.5, 32, 5, "brick"), rect(44, 44, 12, 17, "yellow"), rect(42, 67, 16, 18, "cream"), line("M42 71H58M42 76H58M42 81H58", 1.8, "roof"),
      rect(0, 85, 100, 15, "leaf"), rect(42, 85, 16, 15, "cream"), line("M10 92H32M68 92H90", 3, "green"))

# ---------- 洛杉磯 ----------

words("l41_01", "好萊塢標誌", "好萊塢標誌", "好萊塢標志", "好莱坞标志", "好萊塢山", "Hollywood Sign", "Hollywood Hills", "Lake Hollywood Park")
scene("l41_01", "LA", "山坡上一排白色立牌",
      bg("sky"),
      shape("M77 24L79.6 2H80.4L83 24Z", "roof"),
      shape("M-2 40Q12 22 32 28Q56 6 80 20Q94 22 102 32V100H-2Z", "orange"), shape("M56 14Q66 34 62 60H102V32Q94 22 80 20Q68 13 56 14Z", "brick"),
      shape("M-2 68Q20 56 46 64Q74 56 102 64V100H-2Z", "green"),
      *[p for x, y in ((9, 47), (18.2, 44.5), (27.4, 45), (36.6, 42), (45.8, 43), (55, 40.5), (64.2, 42), (73.4, 41.5), (82.6, 44)) for p in (
          line(f"M{n(x + 1.5)} {n(y + 10)}V{n(y + 15)}M{n(x + 6)} {n(y + 10)}V{n(y + 15)}", 1.4, "brown"), rect(x, y, 7.4, 12, "cream"))],
      oval(12, 76, 10, 6, "leaf"), oval(40, 86, 14, 7, "leaf"), oval(68, 74, 9, 5, "leaf"), oval(90, 88, 13, 8, "leaf"))

words("l41_02", "格里斐斯天文台", "格里斐斯天文台", "格里菲斯天文台", "葛瑞菲斯天文台", "格里菲斯公園", "Griffith Observatory", "Griffith Park")
scene("l41_02", "LA", "山上的白色天文台，一大兩小的銅色圓頂",
      bg("night"),
      *[oval(x, y, 1.5, 1.5, "cream") for x, y in ((10, 12), (26, 24), (82, 10), (93, 28), (18, 38), (72, 22))],
      shape("M27 46Q27 18 50 18Q73 18 73 46Z", "orange"), line("M50 19V45M39 22Q35 32 35 45M61 22Q65 32 65 45", 2.4, "brick"),
      rect(25, 44, 50, 9, "cream"), line("M30 49H70", 2.4, "roof"), rect(30, 53, 40, 21, "cream"),
      rect(4, 60, 92, 14, "cream"),
      *[p for x in (13, 87) for p in (shape(f"M{x - 10} 53Q{x - 10} 40 {x} 40Q{x + 10} 40 {x + 10} 53Z", "orange"), line(f"M{x} 41V52", 2, "brick"), rect(x - 11, 52, 22, 22, "cream"), rect(x - 3, 59, 6, 15, "roof"))],
      *[rect(x, 64, 4, 10, "roof") for x in (28, 68)], arch(43, 58, 14, 16, "brown"),
      shape("M-2 74H102V100H-2Z", "green"), shape("M44 74H56L64 100H36Z", "leaf"), rect(48, 72, 4, 18, "cream"), rect(45, 88, 10, 5, "cream"),
      oval(10, 90, 14, 8, "brown"), oval(90, 90, 14, 8, "brown"))

words("l41_03", "聖塔莫尼卡碼頭", "聖塔莫尼卡碼頭", "圣塔莫尼卡码头", "聖莫尼卡碼頭", "圣莫尼卡码头", "Santa Monica Pier", "Pacific Park")
scene("l41_03", "LA", "伸進海裡的木造碼頭，上面有摩天輪和雲霄飛車",
      bg("orange"),
      rect(0, 68, 100, 32, "night"),
      line("M56 62V44M66 62V32M76 62V34M88 62V48", 2.4, "cream"),
      line("M50 62Q56 62 58 46Q64 24 72 32Q80 44 88 46Q98 46 97 62", 4.5, "yellow"),
      ring(28, 34, 24, 24, 4, "brick"), line("M28 10V58M4 34H52M11 17L45 51M45 17L11 51", 2, "cream"), line("M28 34L18 62M28 34L38 62", 3.5, "brown"), oval(28, 34, 4, 4, "yellow"),
      *[oval(x, y, 4, 4, c) for x, y, c in ((28, 10, "yellow"), (45, 17, "cream"), (52, 34, "yellow"), (45, 51, "cream"), (11, 51, "cream"), (4, 34, "yellow"), (11, 17, "cream"))],
      rect(0, 61, 100, 8, "brown"),
      *[line(f"M{x} 66V86", 3.5, "brown") for x in (8, 24, 40, 56, 72, 88)], line("M8 82L24 70M40 82L56 70M72 82L88 70", 2, "brown"),
      line("M12 92H30M48 94H64M78 90H94", 3, "sky"))

words("l41_04", "迪士尼音樂廳", "迪士尼音樂廳", "迪士尼音乐厅", "華特迪士尼音樂廳", "Walt Disney Concert Hall", "Disney Concert Hall")


def sail(x1, x2, tx1, ty1, tx2, ty2, foot=86):
    """一片往上張開的鋼板：下面 x1 到 x2，上面兩個角，右邊三分之一在暗面"""
    a, b, ty = x1 + (x2 - x1) * .64, tx1 + (tx2 - tx1) * .64, ty1 + (ty2 - ty1) * .64 + 3
    left = f"M{n(x1)} {foot}Q{n(x1 + 3)} {n((foot + ty1) / 2)} {n(tx1)} {n(ty1)}"
    top = f"Q{n((tx1 + tx2) / 2)} {n((ty1 + ty2) / 2 + 7)} {n(tx2)} {n(ty2)}"
    right = f"Q{n(x2 - 4)} {n((foot + ty2) / 2)} {n(x2)} {foot}"
    return [shape(left + top + right + "Z", "cream"),
            shape(f"M{n(a)} {foot}Q{n(a)} {n((foot + ty) / 2)} {n(b)} {n(ty)}Q{n((b + tx2) / 2)} {n((ty + ty2) / 2 + 1.5)} {n(tx2)} {n(ty2)}{right}Z", "sky"),
            line(left + top + right, 1.8, "roof")]


scene("l41_04", "LA", "銀色鋼板彎成像船帆的音樂廳",
      bg("orange"),
      rect(0, 84, 100, 16, "roof"), shape("M12 86V52L40 42L84 42L90 60V86Z", "roof"),
      *sail(56, 86, 54, 22, 92, 14), *sail(28, 64, 24, 26, 66, 6), *sail(76, 97, 70, 50, 101, 40), *sail(5, 36, -1, 50, 37, 38), *sail(24, 76, 17, 66, 78, 52),
      shape("M42 86V77Q50 70 58 77V86Z", "brown"),
      shape("M30 86H70L80 100H20Z", "cream"), line("M27 91H73M23 96H77", 2, "roof"))

words("l41_05", "加州迪士尼樂園", "加州迪士尼", "加州迪斯尼", "洛杉磯迪士尼", "Disneyland Park", "Disneyland Resort", "Disneyland California", "Anaheim Disneyland", "Disney California Adventure")
scene("l41_05", "LA", "小小的童話城堡和護城河上的橋",
      bg("leaf"),
      oval(8, 66, 20, 24, "green"), oval(92, 66, 20, 24, "green"),
      rect(41, 26, 18, 30, "pink"), shape("M37 28L50 5L63 28Z", "night"), oval(50, 36, 3.5, 4.5, "brown"),
      rect(24, 40, 14, 40, "pink"), shape("M21 42L31 22L41 42Z", "night"), rect(62, 40, 14, 40, "pink"), shape("M59 42L69 22L79 42Z", "night"),
      rect(16, 56, 68, 26, "cream"), *[rect(x, 51, 7, 6, "cream") for x in (16, 28, 40.5, 52.5, 65, 77)],
      rect(29, 47, 4, 6, "brown"), rect(67, 47, 4, 6, "brown"),
      arch(40, 60, 20, 22, "brown"), arch(44, 65, 12, 17, "yellow"),
      line("M50 6V1", 2, "yellow"),
      rect(0, 81, 100, 19, "sky"), shape("M40 81H60L70 100H30Z", "brick"), line("M38 87H62M35 93H65", 2, "brown"),
      line("M8 90H22M78 90H92", 2.6, "cream"))

# 跟大阪環球影城是同一種樂園，共用 L1 的地球噴泉
ALIAS["l41_06"] = "l03_04"
words("l41_06", "好萊塢環球影城", "好萊塢環球影城", "好莱坞环球影城", "洛杉磯環球影城", "Universal Studios Hollywood", "Universal CityWalk")

words("l41_07", "棕櫚樹大道（比佛利山）", "比佛利山", "比弗利山", "比佛利", "羅迪歐大道", "Beverly Hills", "Beverly Drive", "Rodeo Drive")


def palm(x, foot, top, k):
    """很高很細的棕櫚樹"""
    a = [f"M{n(x)} {n(top)}Q{n(x + dx * k * .6)} {n(top + my * k)} {n(x + dx * k)} {n(top + dy * k)}" for dx, my, dy in
         ((-13, -7, 6), (13, -7, 6), (-10, -12, -5), (10, -12, -5), (-6, 2, 11), (6, 2, 11), (0, -8, -11))]
    return [line(f"M{n(x)} {n(foot)}V{n(top)}", round(2.6 * k, 1), "brown"), line("".join(a), round(3.6 * k, 1), "green")]


scene("l41_07", "LA", "筆直馬路兩旁很高很細的棕櫚樹",
      bg("yellow"),
      oval(50, 64, 13, 13, "orange"),
      rect(0, 72, 100, 28, "leaf"), oval(16, 72, 20, 5, "green"), oval(84, 72, 20, 5, "green"),
      shape("M46 72H54L88 100H12Z", "roof"), line("M50 76V79M50 84V88M50 94V99", 2.5, "yellow"),
      *[p for x, foot, top, k in ((37, 74, 50, .5), (63, 74, 50, .5), (26, 79, 36, .85), (74, 79, 36, .85), (12, 92, 20, 1.2), (88, 92, 20, 1.2)) for p in palm(x, foot, top, k)])

# ---------- 舊金山 ----------

words("l42_02", "彩繪女士", "彩繪女士", "彩绘女士", "Painted Ladies", "Alamo Square", "Postcard Row", "阿拉莫廣場")


def lady(x, y, ink):
    """尖屋頂的維多利亞式木屋"""
    return [rect(x, y, 21, 90 - y, ink), shape(f"M{x - 1.5} {y + 1}L{x + 10.5} {y - 17}L{x + 22.5} {y + 1}Z", "brown"), shape(f"M{x + 3} {y + 1}L{x + 10.5} {y - 10.5}L{x + 18} {y + 1}Z", ink),
            oval(x + 10.5, y - 3, 2, 2.4, "brown"),
            rect(x + 2, y + 5, 11, 26, "cream"), rect(x + 4, y + 7, 3, 8, "night"), rect(x + 8.3, y + 7, 3, 8, "night"), rect(x + 4, y + 20, 3, 8, "night"), rect(x + 8.3, y + 20, 3, 8, "night"),
            rect(x + 15, y + 7, 3.6, 8, "night"), rect(x + 14.5, y + 20, 4.6, 13, "brown")]


scene("l42_02", "SF", "斜坡上一排粉彩色尖頂木屋，後面是高樓",
      bg("orange"),
      rect(4, 14, 12, 40, "night"), rect(18, 24, 11, 30, "night"), shape("M42 44L49 1L56 44Z", "night"), rect(60, 12, 13, 40, "night"), rect(76, 26, 10, 30, "night"), rect(88, 18, 12, 40, "night"),
      *lady(4, 44, "sky"), *lady(27, 47, "yellow"), *lady(50, 50, "leaf"), *lady(73, 53, "brick"),
      shape("M-2 78Q50 80 102 90V100H-2Z", "green"))

words("l42_03", "九曲花街", "九曲花街", "倫巴底街", "伦巴底街", "Lombard Street")
scene("l42_03", "SF", "陡坡上連續急彎的紅磚路，中間種滿花",
      bg("sky"),
      shape("M-2 26Q50 10 102 26V100H-2Z", "green"),
      rect(4, 14, 14, 18, "cream"), roof(2, 15, 18, 5, 4, "roof"), rect(8, 20, 5, 6, "night"), rect(22, 10, 12, 16, "yellow"), roof(20, 11, 16, 5, 4, "brown"), rect(26, 15, 4, 5, "night"),
      rect(82, 14, 14, 18, "cream"), roof(80, 15, 18, 5, 4, "roof"), rect(87, 20, 5, 6, "night"), rect(66, 10, 12, 16, "orange"), roof(64, 11, 16, 5, 4, "brown"), rect(70, 15, 4, 5, "night"),
      bends([(50, 14), (50, 20), (76, 25), (22, 33), (80, 42), (16, 52), (86, 63), (10, 75), (92, 87), (30, 99), (30, 108)], 9, "cream"),
      bends([(50, 14), (50, 20), (76, 25), (22, 33), (80, 42), (16, 52), (86, 63), (10, 75), (92, 87), (30, 99), (30, 108)], 6, "brick"),
      *[oval(n1(x + dx * k), n1(y + dy * k), n1(2.5 * k), n1(2.5 * k), c) for x, y, k in ((25, 27, .8), (78, 34, .85), (21, 43, .95), (81, 53, 1), (16, 64, 1.1), (86, 76, 1.2), (14, 88, 1.3))
        for dx, dy, c in ((-7, 1, "yellow"), (-2.5, -2.5, "orange"), (2.5, 1.5, "cream"), (7, -1.5, "yellow"), (-3, 4.5, "leaf"), (7, 4, "leaf"))])

words("l42_04", "惡魔島", "惡魔島", "恶魔岛", "阿爾卡特拉斯", "Alcatraz")
scene("l42_04", "SF", "海灣中間的岩石小島，上面有監獄和燈塔",
      bg("yellow"),
      shape("M-2 58V48Q20 38 44 46Q74 36 102 46V58Z", "leaf"),
      rect(0, 57, 100, 43, "night"),
      rect(76, 12, 8, 34, "cream"), rect(73, 10, 14, 4, "brown"), rect(76, 5, 8, 6, "orange"),
      rect(22, 30, 48, 16, "cream"), rect(20, 27, 52, 4, "roof"), *[rect(x, 34, 3.2, 8, "brown") for x in (26, 32.5, 39, 45.5, 52, 58.5, 65)],
      line("M14 46V30M20 46V30", 2, "brown"), oval(17, 27, 5.5, 5, "roof"),
      shape("M2 76L8 58L16 46H86L94 60L99 76Z", "brown"), shape("M8 58L16 45H86L92 56L78 52L66 58L50 51L36 58L22 52Z", "green"),
      line("M20 62L16 74M36 64L34 74M54 62L56 74M72 62L76 74", 2.6, "orange"),
      line("M0 78H100", 3, "cream"), line("M8 88H26M42 92H60M74 86H92", 3, "sky"))

words("l42_05", "漁人碼頭", "漁人碼頭", "渔人码头", "Fisherman's Wharf", "Fishermans Wharf", "39 號碼頭", "39號碼頭", "Pier 39")


def sealion(x, y, k, face, a, b):
    """趴著抬頭的海獅，face 1 向右、-1 向左"""
    def p(dx, dy): return f"{n(x + dx * k * face)} {n(y + dy * k)}"
    return [shape(f"M{p(-28, 6)}L{p(-22, 1)}Q{p(-8, -8)} {p(3, -8)}Q{p(8, -14)} {p(8, -22)}Q{p(9, -30)} {p(17, -30)}L{p(26, -28)}Q{p(28, -24)} {p(22, -22)}Q{p(21, -8)} {p(18, 6)}L{p(24, 10)}L{p(-20, 10)}Z", a),
            shape(f"M{p(8, 0)}Q{p(16, -2)} {p(14, 10)}L{p(0, 11)}Z", b), oval(round(x + 17 * k * face, 1), round(y - 25.5 * k, 1), round(1.7 * k, 1), round(1.7 * k, 1), "cream")]


scene("l42_05", "SF", "木碼頭上躺著一群海獅，後面停著漁船",
      bg("sky"),
      rect(0, 42, 100, 58, "night"),
      line("M72 36V8", 3, "brown"), line("M72 12L92 32M72 12L54 30", 1.8, "brown"), rect(62, 22, 18, 13, "cream"), rect(66, 25, 10, 5, "night"), shape("M44 34H98L90 48H52Z", "brick"), line("M48 38H94", 2.4, "cream"),
      rect(2, 50, 58, 8, "orange"), *sealion(20, 44, .58, -1, "brown", "roof"), *sealion(43, 44, .58, 1, "roof", "brown"),
      rect(24, 88, 76, 8, "orange"), rect(24, 95, 76, 4, "brown"), rect(2, 57, 58, 4, "brown"),
      *sealion(62, 77, 1.12, 1, "brown", "roof"),
      line("M4 72H18M2 84H14M26 72H36", 2.8, "sky"))

words("l42_06", "叮噹車", "叮噹車", "叮當車", "叮当车", "舊金山纜車", "旧金山缆车", "San Francisco Cable Car", "Cable Car Museum", "Powell-Hyde")
scene("l42_06", "SF", "爬在陡坡上的紅褐色木造小纜車",
      bg("sky"),
      rect(0, 34, 60, 40, "night"), oval(18, 34, 11, 5, "brown"), rect(12, 25, 12, 5, "cream"), line("M4 44H16M26 48H38", 2.4, "sky"),
      rect(80, 4, 20, 50, "yellow"), rect(84, 10, 5, 8, "brown"), rect(92, 10, 5, 8, "brown"), rect(84, 24, 5, 8, "brown"), rect(92, 24, 5, 8, "brown"),
      shape("M-2 100V92L102 52V100Z", "roof"), line("M-2 97L102 57", 2.4, "cream"),
      *turned(49, 52, -21,
              (-36, 15, 72, 5, "brown"), (-30, 20, 12, 5, "brown"), (18, 20, 12, 5, "brown"),
              (-2, -14, 34, 30, "brick"), (2, -10, 7, 13, "cream"), (12, -10, 7, 13, "cream"), (22, -10, 7, 13, "cream"), (-2, 6, 34, 3, "yellow"),
              (-34, 2, 32, 14, "brick"), (-34, 6, 32, 3, "yellow"), (-30, -4, 24, 6, "orange"),
              (-34, -14, 3, 18, "brown"), (-19, -14, 3, 18, "brown"),
              (-39, -20, 76, 6, "cream"), (-26, -26, 50, 6, "brick"), (-30, -29, 58, 3.5, "cream")))

# ---------- 張家界 ----------

words("l43_02", "天門洞", "天門洞", "天门洞", "天門山", "天门山", "Tianmen Cave", "Tianmen Mountain", "Heaven's Gate Mountain")
scene("l43_02", "Zhangjiajie", "高山岩壁中間的大拱洞和長長的階梯",
      bg("sky"),
      shape("M-2 30L10 16L24 20L36 6L62 5L76 18L90 12L102 26V100H-2Z", "roof"),
      line("M12 26L18 48M26 26L28 44M76 28L73 46M88 22L84 46", 3, "brown"),
      shape("M39 62L40 44L37 32L42 18L50 13L58 17L63 30L60 45L62 62Z", "sky"),
      shape("M-2 44Q16 48 28 62L42 100H-2Z", "green"), shape("M102 44Q84 48 72 62L58 100H102Z", "green"),
      shape("M34 60H66L60 76L64 100H36L40 76Z", "brown"),
      shape("M44 60H56L64 100H36Z", "cream"), line("M44 66H56M43 72H57M42 78H58M40.5 85H59.5M39 92H61", 2, "roof"),
      oval(14, 58, 18, 5, "cream"), oval(88, 60, 16, 4.5, "cream"))

words("l43_03", "天門山盤山公路", "天門山盤山公路", "天门山盘山公路", "通天大道", "九十九彎", "99道彎", "99道弯", "Tianmen Mountain Road", "Tongtian Avenue", "Tianmen Winding Road")
scene("l43_03", "Zhangjiajie", "山坡上一層層折返往上的髮夾彎",
      bg("sky"),
      # 後面的岩峰，中間是天門洞
      shape("M34 52L42 18L52 6H72L82 16L92 50Z", "roof"), arch(59, 27, 8, 14, "sky"),
      shape("M-2 44Q10 26 24 30Q38 34 46 40Q72 30 102 40V102H-2Z", "green"),
      shape("M-2 60Q14 48 30 58V102H-2Z", "leaf"),
      # 一層層折返的公路，下面是擋土牆，越近越寬
      *[p for x0, x1, y, w in ((52, 72, 42, 3), (42, 74, 50, 4), (38, 80, 60, 5.4), (24, 82, 73, 7), (22, 104, 90, 9)) for p in (
          line(f"M{x0} {n(y + w * .7)}H{x1}", w, "brown"),)],
      line("M56 42H70Q75 42 75 46Q75 50 69 50", 3, "cream"),
      line("M69 50H46Q39 50 39 55Q39 60 47 60", 4, "cream"),
      line("M47 60H74Q82 60 82 66.5Q82 73 73 73", 5.4, "cream"),
      line("M73 73H32Q21 73 21 81.5Q21 90 33 90", 7, "cream"),
      line("M33 90H104", 9, "cream"),
      line("M40 90H48M56 90H64M72 90H80M88 90H96", 1.8, "orange"),
      rect(46, 65, 13, 7, "brick"), rect(48, 66.4, 9, 2.6, "sky"))

words("l43_04", "百龍天梯", "百龍天梯", "百龙天梯", "百龍電梯", "Bailong Elevator", "Hundred Dragons")
scene("l43_04", "Zhangjiajie", "貼在垂直岩壁外面的玻璃電梯",
      bg("sky"),
      shape("M-2 100V40L8 26L20 30L32 8L48 3L66 5L76 22L90 16L102 34V100Z", "orange"),
      line("M10 40V62M22 38V74M32 22V46M72 34V60M82 28V72M92 32V56M30 58V80M74 72V84", 3.5, "brick"),
      oval(10, 27, 10, 5, "green"), oval(90, 18, 9, 5, "green"), oval(49, 5, 15, 5, "green"),
      rect(41, 23, 22, 77, "roof"), rect(37, 17, 30, 7, "cream"), rect(41, 13, 22, 5, "roof"),
      line("M41 24V98M48.3 24V98M55.6 24V98M63 24V98", 1.8, "cream"), line("M41 38H63M41 52H63M41 66H63M41 80H63", 1.6, "cream"),
      rect(41.8, 28, 6, 11, "yellow"), rect(49, 56, 6, 11, "yellow"), rect(56.4, 41, 6, 11, "yellow"),
      oval(4, 90, 22, 16, "green"), oval(32, 97, 17, 12, "green"), oval(72, 97, 19, 13, "green"), oval(98, 88, 18, 18, "green"))

words("l43_05", "大峽谷玻璃橋", "大峽谷玻璃橋", "大峡谷玻璃桥", "張家界大峽谷", "张家界大峡谷", "Zhangjiajie Glass Bridge", "Zhangjiajie Grand Canyon", "雲天渡", "云天渡")
scene("l43_05", "Zhangjiajie", "跨過峽谷的透明玻璃橋",
      bg("sky"),
      shape("M-2 38Q16 18 36 30Q50 22 64 30Q84 18 102 36V60H-2Z", "green"),
      shape("M-2 50L22 44L44 48H56L78 44L102 50V100H-2Z", "brown"), line("M10 54L16 76M26 50L28 66M74 50L72 66M90 54L84 76", 3, "orange"),
      rect(41, 26, 4, 22, "roof"), rect(55, 26, 4, 22, "roof"),
      line("M43 27Q22 26 -4 -2M57 27Q78 26 104 -2", 3, "cream"),
      line("M35 25V54M25 20V64M14 12V76M65 25V54M75 20V64M86 12V76", 1.8, "cream"),
      shape("M44 46H56L98 102H2Z", "cream"),
      shape("M46 50H49.2L48.8 55H44.2ZM50.8 50H54L55.8 55H51.2ZM43 58H48.6L48 66H38.6ZM51.4 58H57L61.4 66H52ZM36.8 69.5H47.8L47 80.5H30ZM52.2 69.5H63.2L70 80.5H53ZM27.6 84.5H46.8L46 100H17.6ZM53.2 84.5H72.4L82.4 100H54Z", "sky"),
      line("M34 78L40 72M24 97L34 87M58 78L62 73M60 96L69 87", 2, "cream"))

words("l43_06", "鳳凰古城", "鳳凰古城", "凤凰古城", "沱江跳岩", "鳳凰虹橋", "凤凰虹桥", "Fenghuang Ancient", "Phoenix Ancient Town")
scene("l43_06", "Zhangjiajie", "河邊的高腳木樓、虹橋和水裡的跳石",
      bg("yellow"),
      shape("M-2 44Q24 12 52 28Q80 12 102 34V56H-2Z", "leaf"),
      rect(0, 56, 100, 44, "sky"),
      rect(36, 38, 66, 20, "cream"), *[arch(x, 44, 13, 14, "sky") for x in (43, 62, 81)],
      rect(42, 28, 60, 10, "brick"), *[rect(x, 30, 4, 6, "yellow") for x in (48, 57, 77, 86, 95)], roof(38, 29, 66, 7, 5, "roof"), rect(64, 17, 12, 6, "brick"), eave(70, 18, 12, 7, 4, "roof", 3),
      *[line(f"M{x} 56V74", 3, "brown") for x in (3, 13, 23, 33)], line("M3 72L13 61M23 72L33 61", 2, "brown"),
      rect(-2, 34, 40, 24, "orange"), rect(-2, 44, 40, 3.5, "brown"), *[rect(x, y, 5, 7, "brown") for x in (3, 13, 24) for y in (36, 49)], rect(-2, 56, 42, 4, "brown"),
      eave(17, 35, 25, 11, 13, "roof", 5),
      *[p for x in (4, 18.4, 32.8, 47.2, 61.6, 76, 90.4) for p in (rect(x, 84, 7.4, 8, "roof"), rect(x, 80, 7.4, 5, "cream"))],
      line("M46 66H62M74 71H92M10 97H26M56 97H74", 2.4, "cream"))

words("l43_07", "芙蓉鎮", "芙蓉鎮", "芙蓉镇", "王村古鎮", "王村瀑布", "Furong Town", "Furong Ancient Town", "Furongzhen", "Hibiscus Town")
scene("l43_07", "Zhangjiajie", "蓋在兩層瀑布上方的古鎮",
      bg("orange"),
      shape("M-2 26Q30 4 60 14Q86 6 102 22V50H-2Z", "leaf"),
      *[p for x, y, w in ((-2, 24, 26), (27, 18, 26), (56, 22, 22), (80, 18, 24)) for p in (
          rect(x, y, w, 24, "brown"), rect(x + 4, y + 5, 5, 6, "yellow"), rect(x + w - 9, y + 5, 5, 6, "yellow"), eave(x + w / 2, y + 2, w / 2 + 4, 9, w / 4, "roof", 4))],
      rect(0, 38, 100, 62, "green"),
      shape("M20 38H82V62H20Z", "cream"), line("M30 42V60M41 40V58M54 42V60M66 40V58M75 42V60", 3.4, "sky"),
      shape("M-2 60Q30 56 50 62Q76 56 102 62V72H-2Z", "brown"),
      shape("M10 66Q46 60 90 66V88H10Z", "cream"), line("M20 71V86M33 69V84M46 71V86M60 69V84M72 71V86M82 70V84", 3.4, "sky"),
      rect(0, 86, 100, 14, "night"), oval(22, 88, 14, 4, "cream"), oval(50, 89, 16, 4, "cream"), oval(78, 88, 14, 4, "cream"),
      oval(2, 52, 12, 10, "green"), oval(98, 50, 12, 10, "green"), oval(0, 80, 9, 9, "leaf"), oval(100, 80, 9, 9, "leaf"))

# ---------- 杭州、蘇州 ----------

words("l44_01", "西湖三潭印月", "三潭印月", "小瀛洲", "Three Pools Mirroring the Moon", "Three Pools", "杭州西湖", "Hangzhou West Lake")


def stone(x, y, k, body="cream", trim="roof"):
    """湖裡的葫蘆頂小石塔，y 是水面"""
    def p(dx, dy): return f"{n(x + dx * k)} {n(y + dy * k)}"
    def o(dx, dy, rx, ry, ink): return oval(round(x + dx * k, 1), round(y + dy * k, 1), round(rx * k, 1), round(ry * k, 1), ink)
    return [shape(f"M{p(-10, 1)}L{p(-7, -9)}L{p(7, -9)}L{p(10, 1)}Z", body), o(0, -19, 14, 12, body), line(f"M{p(-9, -8)}L{p(9, -8)}", round(2.6 * k, 1), trim),
            o(0, -19, 5.4, 5.4, "yellow"), o(-10.5, -19, 1.8, 3.8, "yellow"), o(10.5, -19, 1.8, 3.8, "yellow"),
            shape(f"M{p(0, -44)}Q{p(4, -34)} {p(19, -31)}L{p(16, -27)}L{p(-16, -27)}L{p(-19, -31)}Q{p(-4, -34)} {p(0, -44)}Z", trim),
            o(0, -43, 5, 4, body), o(0, -50, 3.6, 4, body), shape(f"M{p(-2.4, -52)}L{p(0, -60)}L{p(2.4, -52)}Z", body)]


scene("l44_01", "Hangzhou", "月光下湖面上的三座小石塔",
      bg("night"),
      oval(78, 18, 10, 10, "yellow"),
      shape("M-2 50V40Q18 26 42 36Q70 26 102 40V50Z", "green"),
      rect(0, 48, 100, 52, "sky"),
      line("M70 56H88M73 62H85M76 90H94", 3, "yellow"),
      *stone(15, 64, .55), *stone(84, 78, .62), *stone(46, 86, 1.25),
      line("M8 67H22M75 82H93M28 91H64M36 96H56", 2.6, "cream"))

words("l44_03", "雷峰塔", "雷峰塔", "Leifeng Pagoda", "雷峰夕照", "Leifeng")
scene("l44_03", "Hangzhou", "湖邊山丘上寬寬的五層塔，銅色屋簷",
      bg("yellow"),
      shape("M-2 78Q20 52 50 58Q82 52 102 76V90H-2Z", "green"),
      line("M50 14V3", 3, "orange"), oval(50, 10, 3, 3, "orange"),
      *[p for y, w in ((22, 13), (34, 16.5), (46, 20), (58, 23.5), (70, 27)) for p in (
          rect(50 - w, y, 2 * w, 9, "brick"), *[rect(50 + d * w - 2, y + 2, 4, 7, "cream") for d in (-.62, 0, .62)], line(f"M{n(49 - w)} {y + 9}H{n(51 + w)}", 1.8, "cream"))],
      *[eave(50, y, w, 7, w * .55, "brown", 4) for y, w in ((35, 23), (47, 27), (59, 31), (71, 35))], eave(50, 23, 20, 11, 2, "brown", 4),
      rect(16, 79, 68, 6, "cream"), rect(10, 85, 80, 5, "cream"), line("M16 85H84", 1.6, "roof"),
      rect(0, 89, 100, 11, "sky"), line("M10 95H28M66 95H88", 2.6, "cream"))

words("l44_04", "靈隱寺飛來峰", "靈隱寺", "灵隐寺", "飛來峰", "飞来峰", "Lingyin Temple", "Feilai Feng", "Feilaifeng")
scene("l44_04", "Hangzhou", "大樹下的黃牆寺院和溪邊的岩壁石刻",
      bg("leaf"),
      oval(16, 16, 28, 20, "green"), oval(54, 12, 26, 16, "green"),
      rect(2, 50, 50, 36, "yellow"), rect(20, 60, 14, 26, "brick"), arch(22.5, 64, 9, 22, "brown"), rect(6, 62, 8, 8, "brown"), rect(40, 62, 8, 8, "brown"),
      eave(27, 51, 32, 11, 21, "roof", 6), rect(12, 34, 30, 7, "brick"), eave(27, 35, 23, 11, 12, "roof", 6), line("M16 24H38", 3, "brown"),
      shape("M50 100L54 62L50 44L60 24L76 14L92 18L104 10V100Z", "roof"),
      line("M60 34L68 30M88 26L98 24M56 56L60 54M94 60L100 58", 2.6, "cream"),
      *[p for x, y, k in ((78, 48, 1.15), (63, 75, .8), (90, 77, .8)) for p in (
          arch(x - 10 * k, y - 15 * k, 20 * k, 29 * k, "brown"), oval(round(x, 1), round(y - 5 * k, 1), round(3.4 * k, 1), round(4 * k, 1), "cream"),
          shape(f"M{n(x - 8 * k)} {n(y + 13 * k)}Q{n(x - 7 * k)} {n(y)} {n(x)} {n(y - 1 * k)}Q{n(x + 7 * k)} {n(y)} {n(x + 8 * k)} {n(y + 13 * k)}Z", "cream"))],
      shape("M-2 86H54Q70 92 102 90V100H-2Z", "sky"), line("M8 93H26M44 96H62M78 95H92", 2.4, "cream"))

words("l44_06", "虎丘塔（蘇州）", "虎丘塔", "虎丘", "雲巖寺塔", "雲岩寺塔", "云岩寺塔", "Tiger Hill Pagoda", "Yunyan Pagoda", "Huqiu Tower")


def leaning(turn, foot):
    """七層磚塔整座歪一邊；(foot) 是塔腳中心"""
    a = math.radians(turn)

    def p(x, y): return f"{n(foot[0] + x * math.cos(a) - y * math.sin(a))} {n(foot[1] + x * math.sin(a) + y * math.cos(a))}"
    out = [shape(f"M{p(-9, -72)}L{p(0, -82)}L{p(9, -72)}Z", "brown"), line(f"M{p(0, -80)}L{p(0, -85)}", 2.5, "brown")]
    for i in range(7):
        y, w = -i * 10.4, 22 - i * 1.9
        out += [shape(f"M{p(-w, y)}L{p(-w + 1, y - 10.4)}L{p(w - 1, y - 10.4)}L{p(w, y)}Z", "roof"),
                shape(f"M{p(-w * .3, y)}L{p(-w * .3, y - 10.4)}L{p(w * .3, y - 10.4)}L{p(w * .3, y)}Z", "cream"),
                *[shape(f"M{p(c - 2.1, y)}L{p(c - 2.1, y - 5)}L{p(c, y - 7.4)}L{p(c + 2.1, y - 5)}L{p(c + 2.1, y)}Z", "brown") for c in (-w * .65, 0, w * .65)],
                shape(f"M{p(-w - 3, y - 10.6)}L{p(-w + 1, y - 7.8)}L{p(w - 1, y - 7.8)}L{p(w + 3, y - 10.6)}Z", "brown")]
    return out


scene("l44_06", "Hangzhou", "歪一邊的七層磚塔",
      bg("orange"),
      oval(6, 74, 22, 24, "green"), oval(94, 78, 18, 20, "green"),
      rect(0, 88, 100, 12, "leaf"), rect(22, 86, 56, 6, "cream"),
      *leaning(6, (46, 87)))


# ---------- 預覽 ----------

GROUPS = (("Daegu", "大邱・慶州"), ("Hanoi", "河內・下龍灣"), ("LA", "洛杉磯"), ("SF", "舊金山"),
          ("Zhangjiajie", "張家界"), ("Hangzhou", "杭州・蘇州"))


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


def blind(size, cols, keys=None):
    cells = "".join(f'<div style="width:{size}px;height:{size}px;border-radius:10px;overflow:hidden">{svg(k)}</div>' for k in keys or SCENES)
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
    assert set(SCENES) | set(ALIAS) == set(NAMES) == set(WORDS) and not set(SCENES) & set(ALIAS) and all(WORDS.values())
    assert all(ink in INK for v in SCENES.values() for _, _, ink in v)
    flat = [w.lower() for v in WORDS.values() for w in v]
    assert len(flat) == len(set(flat)), sorted({w for w in flat if flat.count(w) > 1})
    if "--blind" in sys.argv:
        shoot(blind(64, 8), TMP / "blind64.png", 8 * 76 + 12, 5 * 76 + 12, 2)
        for i in range(3):
            shoot(blind(300, 4, list(SCENES)[i * 12:i * 12 + 12]), TMP / f"big{i + 1}.png", 4 * 312 + 12, 3 * 312 + 12, 1)
    else:
        shoot(page(False), HERE / "預覽-l7-淺色.png", 1200, 1490)
        shoot(page(True), HERE / "預覽-l7-深色.png", 1200, 1490)
    print(len(SCENES), "張，共用", len(ALIAS))
