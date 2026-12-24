# G 區「玩」的場景圖座標，44 種。格式、顏色、函式沿用上一層的 scenes.py（那份不改）。
# 跑法：python scenes_g.py，重出「預覽-g-淺色.png」「預覽-g-深色.png」。還沒進 app。
# 路徑只用 M L H V Q T C Z（大寫），之後可以直接交給 build.py 轉 Swift。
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

SCENES, LABELS, FILES, NAMES, WORDS = {}, {}, {}, {}, {}


def scene(key, file, label, *pieces):
    SCENES[key], LABELS[key], FILES[key] = list(pieces), label, file


def words(key, name, *found):
    """name 是預覽用的中文名稱，found 是站名比對字"""
    NAMES[key], WORDS[key] = name, list(found)


def n(v):
    v = round(v, 1)
    return str(int(v)) if v == int(v) else str(v)


def orbit(cx, cy, rx, ry, deg, width, ink):
    """斜的橢圓圈（ring 不能轉，用四段 C 畫）"""
    k, a = 0.5523, math.radians(deg)

    def p(x, y):
        return f"{n(cx + x * math.cos(a) - y * math.sin(a))} {n(cy + x * math.sin(a) + y * math.cos(a))}"
    d = f"M{p(rx, 0)}"
    for x1, y1, x2, y2, x, y in ((rx, k * ry, k * rx, ry, 0, ry), (-k * rx, ry, -rx, k * ry, -rx, 0),
                                 (-rx, -k * ry, -k * rx, -ry, 0, -ry), (k * rx, -ry, rx, -k * ry, rx, 0)):
        d += f"C{p(x1, y1)} {p(x2, y2)} {p(x, y)}"
    return line(d, width, ink)


# ---------- 樂園、看表演 ----------

words("g_ferris", "摩天輪", "摩天輪", "觀覽車", "Ferris Wheel", "観覧車", "대관람차", "ชิงช้าสวรรค์", "Vòng quay")
scene("g_ferris", "Play", "遊樂園的摩天輪",
      bg("yellow"),
      rect(0, 90, 100, 10, "green"),
      line("M50 45L30 92M50 45L70 92", 5, "brown"),
      line("M50 11V79M16 45H84M26 21L74 69M74 21L26 69", 2.5, "brick"),
      ring(50, 45, 34, 34, 5, "brick"),
      *[oval(round(50 + 34 * math.cos(math.radians(a)), 1), round(45 + 34 * math.sin(math.radians(a)), 1), 8, 8, c)
        for a, c in zip(range(0, 360, 45), ("night", "orange", "green", "cream") * 2)],
      oval(50, 45, 7, 7, "cream"))

words("g_carousel", "旋轉木馬", "旋轉木馬", "Carousel", "Merry-Go-Round", "メリーゴーランド", "회전목마", "ม้าหมุน")
scene("g_carousel", "Play", "條紋頂的旋轉木馬",
      bg("leaf"),
      rect(40, 40, 20, 48, "orange"),
      line("M13 40V88M87 40V88", 4, "brown"),
      line("M50 12V4", 3, "brown"),
      shape("M50 9L98 36H2Z", "brick"), shape("M50 9L42 36H22Z", "cream"), shape("M50 9L58 36H78Z", "cream"),
      *[oval(x, 37, 8, 6, c) for x, c in zip((10, 26, 42, 58, 74, 90), ("yellow", "brick") * 3)],
      rect(2, 32, 96, 5, "yellow"),
      line("M56 42V86", 3, "yellow"),
      line("M44 66L33 70L36 78M49 68L42 80M70 66L80 71L77 79M65 68L70 80", 5, "cream"),
      line("M74 59Q85 59 83 70", 5, "brown"),
      oval(58, 62, 18, 9, "cream"),
      shape("M42 66L40 54L29 58Q23 58 24 52L35 43L38 38L42 42Q52 46 60 56Z", "cream"),
      line("M44 43Q52 47 55 54", 4, "brown"),
      shape("M51 53H66V62Q58 68 51 62Z", "brick"),
      rect(4, 86, 92, 7, "brick"), rect(0, 93, 100, 7, "green"))

words("g_waterpark", "水上樂園滑水道", "水上樂園", "滑水道", "水樂園", "Water Park", "Waterpark", "ウォーターパーク", "워터파크", "สวนน้ำ", "Công viên nước")
scene("g_waterpark", "Play", "彎彎的滑水道衝進池子",
      bg("sky"),
      line("M72 16V84M92 16V84M72 50L92 68M92 50L72 68", 4, "brown"),
      shape("M82 2L100 17H64Z", "brick"), rect(66, 32, 32, 5, "brown"),
      rect(0, 80, 100, 20, "night"),
      line("M80 24C40 18 12 28 22 42C32 56 78 44 74 60C71 72 40 64 32 84", 17, "orange"),
      line("M80 24C40 18 12 28 22 42C32 56 78 44 74 60C71 72 40 64 32 84", 7, "yellow"),
      *[oval(x, y, 7, 6, "cream") for x, y in ((20, 86), (31, 89), (43, 86))],
      ring(74, 88, 11, 5, 5, "brick"))

words("g_castle", "樂園城堡", "迪士尼", "Disney", "ディズニー", "디즈니", "魔法王國", "夢幻樂園", "童話城堡", "Magic Kingdom")
scene("g_castle", "Play", "放著煙火的童話城堡",
      bg("night"),
      line("M18 10V16M18 26V32M7 21H13M23 21H29M10 13L14 17M26 13L22 17M10 29L14 25M26 29L22 25", 3, "orange"),
      line("M82 6V12M82 22V28M71 17H77M87 17H93M74 9L78 13M90 9L86 13M74 25L78 21M90 25L86 21", 3, "yellow"),
      rect(20, 62, 60, 30, "cream"),
      rect(12, 54, 15, 38, "cream"), rect(73, 54, 15, 38, "cream"),
      rect(29, 46, 11, 40, "cream"), rect(60, 46, 11, 40, "cream"), rect(42, 34, 16, 50, "cream"),
      shape("M50 4L61 35H39Z", "sky"), shape("M34.5 24L43 47H26Z", "sky"), shape("M65.5 24L74 47H57Z", "sky"),
      shape("M19.5 34L30 55H9Z", "sky"), shape("M80.5 34L91 55H70Z", "sky"),
      rect(47, 41, 6, 10, "yellow"), rect(17, 62, 5, 8, "yellow"), rect(78, 62, 5, 8, "yellow"),
      shape("M40 92V76Q40 66 50 66Q60 66 60 76V92Z", "brick"),
      rect(0, 91, 100, 9, "green"))

words("g_cinema", "電影院", "電影院", "威秀影城", "秀泰影城", "國賓影城", "戲院", "Cinema", "Movie Theater", "映画館", "영화관", "โรงภาพยนตร์", "Rạp chiếu phim")
scene("g_cinema", "Play", "場記板和一桶爆米花",
      bg("brick"),
      shape("M6 27L70 8L73 19L9 38Z", "cream"),
      shape("M18 23.5L29 20.2L25 33.2L14 36.5ZM40 17L51 13.7L47 26.7L36 30ZM62 10.4L70 8L73 19L58 23.4Z", "brown"),
      rect(6, 38, 66, 46, "roof"), rect(6, 38, 66, 9, "cream"),
      shape("M14 38H25L20 47H9ZM36 38H47L42 47H31ZM58 38H69L64 47H53Z", "brown"),
      shape("M18 55L36 65L18 75Z", "yellow"),
      *[oval(x, y, 9, 8, c) for x, y, c in ((56, 56, "yellow"), (88, 56, "yellow"), (64, 48, "cream"), (81, 48, "yellow"),
                                            (72, 43, "yellow"), (72, 55, "cream"))],
      shape("M46 58H98L91 98H53Z", "cream"),
      shape("M56.4 58H66.8L68.2 98H60.6ZM77.2 58H87.6L83.4 98H75.8Z", "night"))

words("g_concert", "演唱會", "演唱會", "音樂節", "Livehouse", "Live House", "Live Concert", "Concert Arena", "ライブハウス", "콘서트", "คอนเสิร์ต")
scene("g_concert", "Play", "燈光下的麥克風和音箱",
      bg("night"),
      shape("M50 86L-6 34V6Z", "sky"), shape("M50 86L10 -4H30Z", "orange"),
      shape("M50 86L90 -4H70Z", "leaf"), shape("M50 86L106 34V6Z", "yellow"),
      rect(0, 80, 100, 20, "brown"),
      *[p for x in (2, 74) for p in (rect(x, 44, 24, 40, "roof"), oval(x + 12, 53, 5, 5, "cream"), oval(x + 12, 70, 9, 9, "cream"),
                                     oval(x + 12, 70, 4, 4, "brown"))],
      line("M50 88V44M40 90H60", 4, "cream"),
      shape("M43 32H57L53 52H47Z", "brick"), oval(50, 25, 11, 12, "cream"), rect(39, 28, 22, 5, "brick"),
      *[oval(x, 93, 3, 3, "yellow") for x in (10, 26, 74, 90)])

# ---------- 運動 ----------

words("g_baseball", "棒球場", "棒球", "Baseball", "Ballpark", "野球", "야구장", "甲子園", "巨蛋", "ドーム球場")
scene("g_baseball", "Play", "棒球和球棒",
      bg("green"),
      shape("M50 6L104 58L50 110L-4 58Z", "orange"), shape("M50 26L82 58L50 90L18 58Z", "leaf"),
      shape("M50 0L58 8L50 16L42 8Z", "cream"),
      line("M12 92L28 76", 6, "brown"), shape("M24 76L70 18Q80 8 88 14Q94 22 84 32L28 80Z", "brown"),
      line("M9 89L15 95", 6, "brown"),
      oval(60, 66, 27, 27, "cream"),
      line("M44 47Q56 66 45 86M76 47Q64 66 75 86", 3, "brick"),
      line("M46 57L53 54M48 66H55M46 75L53 78M74 57L67 54M72 66H65M74 75L67 78", 2.5, "brick"))

words("g_soccer", "足球場", "足球", "Football Stadium", "Soccer", "Camp Nou", "Old Trafford", "サッカー", "축구", "สนามฟุตบอล", "Sân bóng đá")
scene("g_soccer", "Play", "球門前的一顆足球",
      bg("leaf"),
      rect(0, 58, 100, 42, "green"), rect(0, 70, 100, 12, "leaf"),
      rect(12, 16, 76, 46, "night"),
      line("M24 16V62M37 16V62M50 16V62M63 16V62M76 16V62M12 28H88M12 40H88M12 52H88", 1.5, "sky"),
      line("M12 64V15H88V64", 6, "cream"),
      oval(50, 72, 22, 22, "cream"),
      shape("M50 63L59 69.5L55.5 80H44.5L41 69.5Z", "brown"),
      line("M50 63V54M59 69.5L68 66M55.5 80L61 88M44.5 80L39 88M41 69.5L32 66", 3, "brown"),
      shape("M43 51.2Q50 49 57 51.2L50 57ZM71.5 67L65 66L68 58.5ZM28.5 67L35 66L32 58.5ZM58 92.5L60 86L67 86.5ZM42 92.5L40 86L33 86.5Z", "brown"))

words("g_golf", "高爾夫", "高爾夫", "Golf", "ゴルフ", "골프", "กอล์ฟ", "Sân gôn")
scene("g_golf", "Play", "果嶺上的球洞和旗桿",
      bg("sky"),
      oval(14, 58, 34, 22, "green"), oval(90, 58, 36, 26, "green"),
      oval(50, 96, 76, 36, "leaf"),
      oval(78, 78, 16, 6, "yellow"),
      oval(44, 78, 11, 4, "brown"),
      line("M44 78V12", 4, "brown"), shape("M45 10L82 23L45 37Z", "brick"),
      oval(24, 87, 8, 8, "cream"))

words("g_bowling", "保齡球", "保齡球", "Bowling", "ボウリング", "볼링", "โบว์ลิ่ง")


def pin(x, y, s):
    def p(dx, dy):
        return f"{n(x + dx * s)} {n(y - dy * s)}"
    return (shape(f"M{p(-7, 0)}Q{p(-15, 18)} {p(-5, 36)}Q{p(-3, 41)} {p(-6, 47)}Q{p(-8, 58)} {p(0, 58)}Q{p(8, 58)} {p(6, 47)}"
                  f"Q{p(3, 41)} {p(5, 36)}Q{p(15, 18)} {p(7, 0)}Z", "cream"),
            line(f"M{p(-3, 41)}L{p(3, 41)}M{p(-4, 36)}L{p(4, 36)}", 2.5, "brick"))


scene("g_bowling", "Play", "三支球瓶和一顆保齡球",
      bg("night"),
      rect(0, 72, 100, 28, "orange"),
      *pin(43, 76, 0.95), *pin(66, 84, 1.1), *pin(89, 76, 0.95),
      oval(24, 74, 21, 21, "brick"), oval(20, 64, 3, 3, "brown"), oval(29, 64, 3, 3, "brown"), oval(25, 72, 3, 3, "brown"))

words("g_iceskate", "滑冰場", "滑冰", "溜冰", "Ice Rink", "Ice Skating", "スケートリンク", "아이스링크", "스케이트장", "ลานสเก็ต")
scene("g_iceskate", "Play", "冰上的一隻冰刀鞋",
      bg("sky"),
      rect(0, 84, 100, 16, "cream"), line("M8 94H26M70 95H92", 2.5, "sky"),
      shape("M28 14H56V38Q60 50 78 53Q90 56 90 70H28Q24 44 28 14Z", "brick"),
      line("M29 14H55", 9, "cream"),
      line("M44 28L56 27M45 36L57 35M49 45L61 42", 4, "cream"),
      rect(26, 68, 65, 6, "brown"),
      line("M38 74V84M74 74V84", 6, "roof"), line("M26 86H84Q93 86 94 79", 5, "roof"))

words("g_kart", "卡丁車", "卡丁車", "小型賽車", "Go Kart", "Go-Kart", "Karting", "カート場", "ゴーカート", "카트장", "루지", "Luge", "斜坡滑車")
scene("g_kart", "Play", "從正面看的卡丁車",
      bg("leaf"),
      *[rect(x * 12.5, y * 10, 12.5, 10, "cream" if (x + y) % 2 else "brown") for y in range(2) for x in range(8)],
      shape("M22 44H78L112 100H-12Z", "roof"),
      shape("M32 62L35 30Q36 26 40 26H60Q64 26 65 30L68 62Z", "cream"), rect(42, 33, 16, 24, "orange"),
      line("M22 60V68M78 60V68", 15, "brown"),
      line("M14 74H86", 6, "cream"),
      shape("M34 58H66L74 86H26Z", "brick"), shape("M44 58H56L60 86H40Z", "yellow"),
      line("M36 56H64M50 56V64", 5, "brown"),
      line("M12 72V84M88 72V84", 17, "brown"),
      line("M28 88H72", 8, "orange"))

words("g_climb", "攀岩牆", "攀岩", "抱石", "Climbing Gym", "Rock Climbing", "Bouldering", "ボルダリング", "クライミング", "클라이밍", "ปีนผา")
scene("g_climb", "Play", "插滿彩色岩點的攀岩牆",
      bg("night"),
      shape("M0 0H90L68 46L82 100H0Z", "orange"),
      line("M0 46H68M34 0V46M46 46V100", 2, "brick"),
      shape("M40 10L66 14L50 38Z", "cream"), shape("M66 14L50 38L54 20Z", "yellow"),
      shape("M4 92L16 58L38 88Z", "green"), shape("M16 58L38 88L18 80Z", "leaf"),
      *[p for x, y, d, c in (
          (17, 20, "M6 20Q8 8 20 10Q30 14 26 24Q20 32 12 28Q6 26 6 20Z", "brick"),
          (32, 54, "M22 54Q26 46 36 48Q44 52 40 58Q34 64 26 60Q22 58 22 54Z", "yellow"),
          (62, 60, "M53 60Q54 50 64 52Q72 56 68 66Q62 72 56 68Q52 64 53 60Z", "brick"),
          (62, 86, "M52 84Q56 76 66 80Q74 86 68 92Q60 96 54 92Q50 88 52 84Z", "cream"))
        for p in (shape(d, c), oval(x, y, 2, 2, "brown"))],
      line("M88 -4V46", 4, "cream"),
      line("M80 56V76Q80 88 88 88T96 76V56Q96 47 88 47T80 56", 5.5, "sky"))

words("g_zipline", "飛索", "飛索", "溜索", "高空滑索", "叢林飛躍", "Zipline", "Zip Line", "Flight of the Gibbon", "ジップライン", "집라인", "짚라인", "ซิปไลน์")
scene("g_zipline", "Play", "樹林上空的飛索和座帶",
      bg("leaf"),
      *[oval(x, y, 20, 16, "green") for x, y in ((6, 96), (34, 100), (62, 98), (92, 94))],
      rect(3, 10, 9, 90, "brown"), oval(6, 6, 20, 14, "green"), rect(0, 60, 24, 6, "brown"),
      line("M7 24L104 52", 3, "brown"),
      shape("M36 26L72 36L52 54Z", "yellow"), oval(40, 28, 7, 7, "roof"), oval(66, 35.5, 7, 7, "roof"),
      line("M52 50V58M52 58L34 72M52 58L70 72", 4, "brown"),
      line("M36 57H68", 6, "night"),
      line("M35 74Q35 92 52 92Q69 92 69 74", 8, "brick"), line("M33 72H71", 8, "brick"), rect(46, 67, 12, 10, "yellow"))

words("g_balloon", "熱氣球", "熱氣球", "Hot Air Balloon", "Balloon Ride", "気球", "열기구", "บอลลูน", "Khinh khí cầu")
scene("g_balloon", "Play", "天上的大熱氣球",
      bg("sky"),
      *[oval(x, y, rx, ry, "cream") for x, y, rx, ry in ((10, 74, 18, 8), (18, 68, 10, 8), (92, 60, 16, 7), (86, 55, 9, 7))],
      shape("M88 8C97 8 100 15 98 21C96 26 92 28 91 32H85C84 28 80 26 78 21C76 15 79 8 88 8Z", "green"), rect(85, 34, 6, 4, "brown"),
      line("M39 68L43 84M57 68L53 84", 2.5, "brown"),
      shape("M48 6C76 6 86 26 82 42C78 56 62 60 58 72H38C34 60 18 56 14 42C10 26 20 6 48 6Z", "brick"),
      shape("M48 6C66 6 72 26 69 42C67 56 56 60 54 72H42C40 60 29 56 27 42C24 26 30 6 48 6Z", "yellow"),
      shape("M48 6C54 6 57 26 56 42C55 56 51 60 50 72H46C45 60 41 56 40 42C39 26 42 6 48 6Z", "orange"),
      shape("M39 82H57L55 95H41Z", "brown"))

# ---------- 水上 ----------

words("g_snorkel", "浮潛", "浮潛", "潛水", "Snorkel", "Diving", "Scuba", "シュノーケル", "ダイビング", "스노클링", "스쿠버", "ดำน้ำ", "Lặn biển")
scene("g_snorkel", "Play", "水裡的面鏡和呼吸管",
      bg("sky"),
      shape("M0 26Q12 18 25 26T50 26T75 26T100 26V100H0Z", "night"),
      line("M54 82H72Q86 82 86 68V22", 8, "orange"), line("M86 22V10", 9, "brick"), oval(52, 82, 6, 6, "cream"),
      line("M76 46L92 40", 6, "roof"),
      shape("M14 36H66Q78 36 78 48V56Q78 72 64 72Q52 72 48 62Q44 58 40 58Q36 58 34 62Q30 72 18 72Q4 72 4 56V48Q4 36 14 36Z", "yellow"),
      shape("M16 43H36V52Q32 65 19 65Q11 65 11 55V49Q11 43 16 43Z", "sky"), shape("M66 43H46V52Q50 65 63 65Q71 65 71 55V49Q71 43 66 43Z", "sky"),
      line("M18 55L26 47M54 55L62 47", 3, "cream"),
      shape("M14 88Q24 78 34 88L42 82V96L34 90Q24 98 14 88Z", "leaf"))

words("g_surf", "衝浪", "衝浪", "Surfing", "Surf School", "サーフィン", "서핑", "โต้คลื่น", "Lướt sóng")
scene("g_surf", "Play", "捲起的大浪和衝浪板",
      bg("orange"),
      oval(16, 20, 10, 10, "yellow"),
      shape("M102 100V28Q90 6 62 6Q28 8 16 46Q28 36 42 38Q34 62 52 74Q30 82 -2 78V100Z", "night"),
      line("M54 30Q48 56 68 74M70 24Q66 50 88 70M86 24Q86 42 102 54", 4, "sky"),
      line("M19 42Q30 9 62 8Q90 8 104 30", 8, "cream"),
      *[oval(x, y, r, r, "cream") for x, y, r in ((18, 44, 7), (27, 38, 7), (37, 35, 7))],
      shape("M12 92Q28 62 66 54Q56 84 12 92Z", "brick"), line("M22 86Q40 76 56 62", 3.5, "yellow"),
      line("M-4 96Q12 88 28 95T62 94T104 92", 6, "cream"))

words("g_kayak", "海上獨木舟", "獨木舟", "皮划艇", "Kayak", "Canoe", "カヤック", "カヌー", "카약", "คายัค", "Chèo thuyền kayak")
scene("g_kayak", "Play", "從上往下看的獨木舟和雙頭槳",
      bg("night"),
      shape("M100 48Q82 58 80 76Q72 90 54 100H100Z", "cream"), shape("M100 60Q90 66 88 80Q82 92 70 100H100Z", "yellow"),
      line("M8 22H22M34 10H46M8 52H18M28 92H40", 3, "sky"),
      shape("M10 90Q24 28 88 10Q74 74 10 90Z", "brick"), line("M20 80L36 64M66 34L79 20", 3, "yellow"),
      oval(50, 49, 11, 11, "brown"),
      line("M26 24L74 74", 4, "cream"), line("M19 17L28 26M72 72L81 81", 12, "yellow"))

words("g_fishing", "釣魚", "釣魚體驗", "釣魚池", "夜釣", "海釣", "釣場", "Fishing Tour", "Fishing Trip", "Fishing Pier", "釣り", "낚시", "ตกปลา", "Câu cá")
scene("g_fishing", "Play", "釣竿釣起一條魚",
      bg("yellow"),
      rect(0, 72, 100, 28, "night"), rect(0, 66, 26, 8, "brown"), rect(6, 72, 7, 28, "brown"),
      line("M4 62L18 44", 7, "brick"), line("M10 54Q34 14 72 8", 4, "brown"), oval(20, 47, 6, 6, "roof"),
      line("M72 8V30", 2, "brown"),
      shape("M72 60L56 82Q66 78 72 80Q80 78 88 82Z", "green"),
      shape("M72 26Q94 44 74 72H70Q50 44 72 26Z", "green"),
      shape("M72 26Q84 36 82 48Q72 52 62 48Q60 36 72 26Z", "leaf"), oval(66, 39, 2.5, 2.5, "brown"),
      line("M64 58Q72 62 80 58", 3, "leaf"),
      *[oval(x, y, rx, 5, "cream") for x, y, rx in ((58, 84, 9), (72, 87, 10), (87, 84, 9))],
      line("M30 90H44", 3, "sky"))

words("g_whale", "賞鯨", "賞鯨", "鯨魚", "Whale Watching", "ホエールウォッチング", "고래관광", "ชมวาฬ")
scene("g_whale", "Play", "海面上翹起的鯨魚尾巴",
      bg("sky"),
      oval(84, 18, 9, 9, "yellow"),
      shape("M34 80Q44 60 44 46Q24 48 6 20Q32 16 50 32Q68 16 94 20Q76 48 56 46Q56 60 66 80Z", "roof"),
      line("M16 25Q34 26 45 38M84 25Q66 26 55 38", 3, "cream"),
      shape("M0 74Q12 66 25 74T50 74T75 74T100 74V100H0Z", "night"),
      *[oval(x, y, rx, 6, "cream") for x, y, rx in ((30, 76, 9), (43, 79, 9), (57, 79, 9), (70, 76, 9))],
      line("M10 90H28M68 91H88", 3, "sky"))

words("g_dolphin", "海豚", "海豚", "Dolphin", "イルカ", "돌고래", "โลมา", "Cá heo")
scene("g_dolphin", "Play", "跳出水面的海豚",
      bg("orange"),
      rect(0, 78, 100, 22, "sky"),
      shape("M52 28Q56 10 72 10Q66 20 72 32Z", "night"),
      shape("M80 54Q86 66 72 82Q84 84 90 74Q98 80 106 72Q100 60 92 54Z", "night"),
      shape("M4 54Q12 46 20 46Q28 24 54 22Q86 22 94 60L82 62Q72 46 52 50Q36 60 22 58Q12 60 4 54Z", "night"),
      shape("M8 55Q20 56 30 50Q48 40 66 47Q56 47 50 51Q36 60 22 58Q14 59 8 55Z", "cream"),
      shape("M40 50Q42 66 56 70Q58 58 52 48Z", "night"), oval(30, 41, 2.5, 2.5, "cream"),
      *[oval(x, y, 9, 6, "cream") for x, y in ((66, 82), (80, 84), (93, 82))],
      oval(20, 22, 12, 12, "brick"), shape("M16 10.7Q26 22 16 33.3Q20 34.4 24 33.3Q34 22 24 10.7Q20 9.6 16 10.7Z", "cream"),
      line("M10 92H30M46 93H60", 3, "cream"))

# ---------- 戶外 ----------

words("g_camp", "露營", "露營", "營地", "Camping", "Campsite", "Glamping", "キャンプ場", "캠핑", "글램핑", "แคมป์ปิ้ง", "Cắm trại")
scene("g_camp", "Play", "夜裡亮著的帳篷和營火",
      bg("night"),
      shape("M78 10Q66 14 68 26Q72 38 84 36Q74 30 74 22Q74 14 78 10Z", "yellow"),
      shape("M8 30L24 66H-8Z", "green"), shape("M8 48L28 84H-12Z", "green"), shape("M92 44L108 84H76Z", "green"),
      rect(0, 80, 100, 20, "leaf"),
      line("M40 30L46 22M40 22L46 30", 3, "brown"),
      shape("M43 26L82 84H4Z", "orange"), shape("M43 26L58 84H28Z", "yellow"), shape("M43 26L43 84H28Z", "brick"),
      line("M66 94L88 88M66 88L88 94", 5, "brown"),
      shape("M77 62Q90 74 87 84Q84 90 77 90Q70 90 67 84Q65 76 71 72Q75 70 77 62Z", "brick"),
      shape("M77 74Q84 80 82 86Q77 90 72 86Q71 80 77 74Z", "yellow"))

words("g_bike", "單車", "單車", "自行車", "腳踏車", "Cycling", "Bike Rental", "Bicycle", "サイクリング", "レンタサイクル", "自転車", "자전거", "จักรยาน", "Xe đạp")
scene("g_bike", "Play", "一台單車",
      bg("leaf"),
      rect(0, 82, 100, 18, "cream"), oval(86, 52, 26, 30, "green"),
      ring(25, 65, 18, 18, 5, "brown"), ring(76, 65, 18, 18, 5, "brown"),
      line("M25 65L40 40H68L50 65H25M50 65L37 32M76 65L65 28", 5, "brick"),
      line("M29 31H45", 7, "brown"), line("M65 28H74Q80 28 78 34", 4, "brown"),
      shape("M72 34H92L89 48H75Z", "yellow"),
      oval(50, 65, 5, 5, "roof"))

words("g_horse", "騎馬場", "騎馬", "馬術", "Horse Riding", "Horseback", "Equestrian", "乗馬", "승마", "ขี่ม้า", "Cưỡi ngựa")
scene("g_horse", "Play", "柵欄前的一匹馬",
      bg("yellow"),
      rect(0, 78, 100, 22, "green"),
      line("M-4 62H104M-4 82H104", 6, "cream"), line("M10 52V100", 7, "cream"),
      shape("M104 18Q86 2 62 14Q82 30 78 60L82 104H104Z", "roof"),
      shape("M46 104Q54 82 50 68L36 80Q24 88 16 78Q12 72 18 62L38 30Q42 20 50 16L52 4L62 14Q84 22 88 48L92 104Z", "brown"),
      line("M24 56L39 74M37 66L56 20M39 74Q62 78 84 66", 3.5, "orange"),
      oval(44, 34, 3, 3, "cream"), oval(20, 73, 2, 2, "orange"))

# ---------- 動物、植物 ----------

words("g_butterfly", "蝴蝶園", "蝴蝶園", "蝴蝶館", "Butterfly", "蝶園", "バタフライ", "나비공원", "나비정원", "ผีเสื้อ")
scene("g_butterfly", "Play", "一隻展翅的大蝴蝶",
      bg("green"),
      *[p for s in (1, -1) for p in (
          shape(f"M50 54Q{50 + 14 * s} 58 {50 + 34 * s} 60Q{50 + 42 * s} 78 {50 + 26 * s} 90Q{50 + 10 * s} 92 50 60Z", "brown"),
          shape(f"M{50 + 5 * s} 62Q{50 + 16 * s} 64 {50 + 29 * s} 65Q{50 + 34 * s} 76 {50 + 24 * s} 84Q{50 + 13 * s} 84 {50 + 5 * s} 62Z", "yellow"),
          shape(f"M50 56Q{50 + 6 * s} 24 {50 + 32 * s} 12Q{50 + 50 * s} 8 {50 + 47 * s} 30Q{50 + 44 * s} 58 50 60Z", "brown"),
          shape(f"M{50 + 5 * s} 53Q{50 + 12 * s} 28 {50 + 32 * s} 19Q{50 + 42 * s} 17 {50 + 40 * s} 31Q{50 + 34 * s} 52 {50 + 5 * s} 53Z", "orange"),
          oval(50 + 31 * s, 29, 5, 5, "cream"), oval(50 + 23 * s, 73, 4, 4, "brick"))],
      line("M50 40V76", 7, "brown"), line("M50 38Q46 22 38 18M50 38Q54 22 62 18", 2.5, "brown"))

words("g_bird", "鳥園", "鳥園", "飛禽公園", "Bird Park", "Aviary", "Bird Paradise", "バードパーク", "花鳥園", "새공원", "สวนนก", "Vườn chim")
scene("g_bird", "Play", "樹枝上的大鸚鵡",
      bg("sky"),
      shape("M100 0Q70 2 66 22Q86 30 100 20Z", "green"), shape("M0 62Q18 58 24 74Q12 84 0 80Z", "green"),
      line("M54 62L44 100M60 64L56 102", 8, "night"), line("M58 62L50 98", 6, "yellow"),
      line("M-4 80Q50 68 104 76", 8, "brown"),
      shape("M28 32Q30 10 50 10Q70 12 72 38Q76 60 64 78H46Q32 64 34 46Z", "brick"),
      shape("M36 20Q20 18 18 34Q18 42 24 46Q26 36 36 36Z", "roof"),
      oval(41, 28, 9, 9, "cream"), oval(41, 27, 3, 3, "brown"),
      shape("M52 40Q74 36 76 56Q78 74 68 88Q50 72 52 40Z", "night"), shape("M52 40Q73 36 75 54Q62 60 53 54Z", "yellow"),
      line("M44 77V82M52 76V81", 5, "yellow"))

words("g_catcafe", "貓咪咖啡", "貓咖", "貓咪咖啡", "貓咪餐廳", "Cat Cafe", "Cat Café", "猫カフェ", "고양이 카페", "คาเฟ่แมว", "Cà phê mèo")
scene("g_catcafe", "Play", "咖啡杯旁的一隻貓",
      bg("brick"),
      line("M20 80Q0 78 6 60T8 40", 7, "cream"), line("M9.5 46Q9 42 8 40", 7, "orange"),
      shape("M16 86Q14 54 36 50Q60 54 58 86Z", "cream"),
      shape("M16 40L18 10L34 22ZM58 40L56 10L40 22Z", "cream"), shape("M20 26L21 17L28 22ZM54 26L53 17L46 22Z", "orange"),
      oval(37, 36, 22, 18, "cream"),
      shape("M37 18Q54 18 58 32Q48 38 42 30Q38 26 37 18Z", "orange"),
      oval(29, 35, 3, 4, "brown"), oval(46, 35, 3, 4, "brown"), shape("M34 42H41L37.5 46Z", "brown"),
      line("M22 54Q37 62 52 54", 5, "green"), oval(37, 61, 4, 4, "yellow"),
      rect(0, 84, 100, 16, "brown"),
      line("M72 46Q67 41 72 36T72 26M84 46Q79 41 84 36T84 26", 3.5, "yellow"),
      line("M90 62Q100 62 98 70T88 78", 5, "sky"),
      shape("M62 54H92Q92 86 80 88H74Q62 86 62 54Z", "sky"), oval(77, 55, 15, 4.5, "brown"))

words("g_orchard", "採果農場", "採果", "果園", "採草莓", "摘草莓", "草莓園", "蘋果園", "Orchard", "Fruit Picking", "Strawberry Farm", "いちご狩り", "果物狩り", "りんご園", "딸기농장", "과수원", "สวนผลไม้", "Vườn trái cây")
scene("g_orchard", "Play", "果樹下的一籃蘋果",
      bg("sky"),
      rect(0, 78, 100, 22, "leaf"),
      rect(80, 34, 10, 50, "brown"),
      *[oval(x, y, rx, ry, "green") for x, y, rx, ry in ((14, 10, 26, 22), (48, 8, 30, 24), (86, 16, 28, 28))],
      *[oval(x, y, 7, 7, "brick") for x, y in ((14, 18), (38, 22), (62, 14), (74, 32), (92, 24))],
      line("M18 66Q18 42 40 42T62 66", 5, "brown"),
      *[oval(x, y, 10, 10, c) for x, y, c in ((24, 62, "brick"), (56, 62, "brick"), (40, 58, "yellow"), (32, 66, "brick"), (48, 66, "brick"))],
      shape("M10 66H70L62 94H18Z", "orange"), line("M10 67H70", 6, "brown"),
      line("M16 78H64M28 72L30 92M40 72V92M52 72L50 92", 3, "brown"))

words("g_greenhouse", "溫室植物園", "植物園", "溫室", "Botanic Garden", "Botanical Garden", "Greenhouse", "Conservatory", "식물원", "온실", "สวนพฤกษศาสตร์", "Vườn bách thảo")
scene("g_greenhouse", "Play", "種滿植物的玻璃溫室",
      bg("yellow"),
      rect(0, 86, 100, 14, "leaf"),
      shape("M3 88V62Q4 48 18 48H82Q96 48 97 62V88Z", "sky"),
      oval(14, 82, 11, 14, "green"), oval(86, 82, 11, 14, "green"), oval(14, 74, 3.5, 3.5, "brick"), oval(86, 74, 3.5, 3.5, "brick"),
      line("M3 88V62Q4 48 18 48H82Q96 48 97 62V88", 4, "cream"),
      shape("M26 88V42Q28 14 50 12Q72 14 74 42V88Z", "sky"),
      line("M50 86V44", 4, "brown"),
      shape("M50 46Q40 30 30 42Q40 40 50 46ZM50 46Q60 30 70 42Q60 40 50 46ZM50 46Q36 44 32 58Q40 50 50 46ZM50 46Q64 44 68 58Q60 50 50 46ZM50 46Q43 34 50 24Q57 34 50 46Z", "green"),
      oval(36, 84, 8, 9, "green"), oval(64, 84, 8, 9, "green"),
      line("M26 88V42Q28 14 50 12Q72 14 74 42V88M26 62H74", 4, "cream"), line("M50 12V4", 4, "cream"),
      rect(0, 86, 100, 5, "brick"))

# ---------- 館 ----------

words("g_planetarium", "天文館", "天文館", "天文台", "星象館", "Planetarium", "Griffith Observatory", "Astronomical Observatory", "プラネタリウム", "천문대", "천문관", "ท้องฟ้าจำลอง", "Đài thiên văn")
scene("g_planetarium", "Play", "圓頂天文台和一顆土星",
      bg("night"),
      *[oval(x, y, 2, 2, "cream") for x, y in ((10, 12), (32, 8), (46, 20), (12, 36), (92, 44))],
      oval(72, 22, 13, 13, "orange"), orbit(72, 22, 23, 6, -20, 4, "yellow"), shape("M59.5 25.5Q58 9 72 9Q82 9 84.4 17Z", "orange"),
      shape("M12 74Q12 38 48 38Q84 38 84 74Z", "cream"),
      shape("M40 74L28 42Q34 38.5 42 38L56 74Z", "roof"),
      line("M46 66L30 34", 11, "sky"), line("M31.5 37L29 32", 14, "brick"),
      rect(8, 74, 80, 18, "brick"), rect(41, 78, 14, 14, "brown"), rect(17, 80, 12, 6, "yellow"), rect(67, 80, 12, 6, "yellow"),
      rect(0, 92, 100, 8, "green"))

words("g_science", "科學館", "科學館", "科學博物館", "科博館", "科教館", "Science Museum", "Science Center", "Science Centre", "科学館", "과학관", "พิพิธภัณฑ์วิทยาศาสตร์", "Bảo tàng Khoa học")
scene("g_science", "Play", "一個大原子模型",
      bg("brick"),
      line("M50 60V88", 5, "roof"), rect(28, 86, 44, 14, "roof"),
      *[orbit(50, 44, 40, 14, a, 3.5, "cream") for a in (0, 60, 120)],
      oval(46, 41, 7, 7, "yellow"), oval(54, 41, 7, 7, "orange"), oval(50, 49, 7, 7, "yellow"),
      oval(90, 44, 6, 6, "sky"), oval(30, 9.4, 6, 6, "sky"), oval(30, 78.6, 6, 6, "sky"))

words("g_dino", "恐龍館", "恐龍", "侏羅紀", "Dinosaur", "Jurassic", "Natural History Museum", "自然史博物館", "恐竜", "공룡박물관", "공룡공원", "ไดโนเสาร์", "Khủng long")
scene("g_dino", "Play", "展台上的恐龍骨架",
      bg("brown"),
      rect(8, 88, 84, 12, "orange"),
      line("M42 26Q56 28 62 44Q72 58 96 46", 6, "cream"),
      line("M51 33Q42 42 48 54M57 40Q49 50 55 62M63 48Q57 56 62 66", 4, "cream"),
      line("M46 44L36 48L38 55", 3, "cream"),
      line("M72 53L58 70L68 78L62 86H52M76 53L84 68L76 78L82 86H74", 5, "cream"),
      shape("M4 26Q6 12 22 12L32 6Q46 8 46 24L42 34L34 30L30 32H4Z", "cream"),
      shape("M6 32H10L8 37ZM13 32H17L15 37ZM20 32H24L22 37Z", "cream"),
      shape("M8 40L32 36L40 34L38 42Q24 48 10 46Z", "cream"),
      oval(33, 18, 5, 5, "brown"), oval(17, 20, 3, 3, "brown"))

words("g_railmuseum", "鐵道館", "鐵道館", "鐵道博物館", "鐵路博物館", "蒸汽火車", "Railway Museum", "Train Museum", "鉄道博物館", "鉄道館", "철도박물관", "พิพิธภัณฑ์รถไฟ")
scene("g_railmuseum", "Play", "冒煙的老蒸汽火車頭",
      bg("leaf"),
      oval(30, 14, 9, 7, "cream"), oval(46, 9, 13, 9, "cream"), oval(66, 11, 11, 7, "cream"),
      rect(0, 88, 100, 12, "brown"), line("M-4 88H104", 3, "roof"),
      shape("M16 24H34L30 32V46H20V32Z", "roof"),
      oval(46, 42, 7, 8, "yellow"),
      shape("M18 42H64V70H18Q10 68 10 56T18 42Z", "night"), rect(28, 42, 4, 28, "yellow"), rect(46, 42, 4, 28, "yellow"),
      rect(60, 30, 30, 42, "brick"), rect(67, 38, 16, 14, "sky"), rect(56, 24, 38, 7, "roof"),
      oval(10, 50, 5, 6, "yellow"),
      rect(8, 68, 84, 6, "brick"), shape("M12 72H22V86H2Z", "roof"),
      *[p for x in (34, 54) for p in (oval(x, 77, 10, 10, "roof"), oval(x, 77, 4, 4, "cream"))],
      oval(78, 75, 12, 12, "roof"), oval(78, 75, 5, 5, "cream"), line("M34 79H78", 3.5, "orange"))

words("g_carmuseum", "汽車館", "汽車博物館", "汽車館", "老爺車", "Car Museum", "Automobile Museum", "Motor Museum", "自動車博物館", "자동차박물관", "พิพิธภัณฑ์รถยนต์")
scene("g_carmuseum", "Play", "聚光燈下的一台老爺車",
      bg("night"),
      shape("M34 0H66L98 84H2Z", "yellow"),
      oval(50, 88, 48, 9, "cream"), rect(2, 88, 96, 8, "roof"), oval(50, 87, 48, 7, "cream"),
      shape("M50 52L56 32H80Q88 34 88 54Z", "brown"), shape("M55 51L60 38H69V51ZM73 38H79Q83 40 83 51H73Z", "sky"),
      shape("M16 74V54Q16 50 22 50L88 52Q94 54 94 74Z", "brick"),
      line("M26 57V67M33 57V67M40 57V67", 3, "brown"),
      shape("M4 76Q6 56 24 56Q38 58 42 72H62Q64 58 80 58Q94 60 97 76Z", "green"),
      oval(12, 52, 6, 6, "cream"), line("M12 58V64", 3, "roof"),
      *[p for x in (24, 80) for p in (oval(x, 76, 11, 11, "brown"), oval(x, 76, 6, 6, "cream"), oval(x, 76, 2.5, 2.5, "brown"))])

words("g_aviation", "航空館", "航空館", "航空博物館", "航空科學館", "Aviation Museum", "Air Museum", "Air and Space", "航空宇宙博物館", "항공박물관", "พิพิธภัณฑ์อากาศ")
scene("g_aviation", "Play", "機棚裡的雙翼螺旋槳飛機",
      bg("roof"),
      shape("M6 88V50Q6 12 50 12Q94 12 94 50V88Z", "sky"),
      rect(0, 86, 100, 14, "cream"),
      line("M42 66L34 82M58 66L66 82M34 82H66", 4, "brown"), oval(33, 83, 6, 8, "brown"), oval(67, 83, 6, 8, "brown"),
      line("M22 40V66M78 40V66M38 40L42 50M62 40L58 50", 3, "brown"),
      line("M10 38H90", 8, "yellow"), line("M16 66H84", 7, "yellow"),
      oval(50, 57, 17, 17, "brick"), oval(50, 57, 11, 11, "brown"),
      line("M36 80L64 34", 6, "cream"), oval(50, 57, 5, 5, "orange"))

words("g_lighthouse", "燈塔", "燈塔", "Lighthouse", "灯台", "등대", "ประภาคาร", "Hải đăng")
scene("g_lighthouse", "Play", "海邊亮著的紅白燈塔",
      bg("night"),
      shape("M50 24L-4 6V40Z", "yellow"), shape("M50 24L104 6V40Z", "yellow"),
      rect(0, 80, 100, 20, "sky"),
      shape("M40 34H60L68 88H32Z", "cream"),
      shape("M38.8 42H61.2L63.3 56H36.7ZM34.8 69H65.2L67.4 84H32.6Z", "brick"),
      rect(41, 18, 18, 14, "orange"), rect(35, 31, 30, 5, "roof"), shape("M50 5L63 19H37Z", "brick"),
      shape("M12 92Q18 78 34 80Q50 74 66 80Q82 78 90 92Z", "green"),
      line("M4 95H22M40 96H60M78 95H96", 3, "cream"))

# ---------- 動手做、室內玩 ----------

words("g_pottery", "陶藝課", "陶藝", "手拉坏", "Pottery", "Ceramic Workshop", "陶芸", "도자기 체험", "เครื่องปั้นดินเผา", "Làm gốm", "Bát Tràng")
scene("g_pottery", "Play", "轉盤上剛拉好的陶壺",
      bg("cream"),
      rect(44, 78, 12, 22, "brown"), shape("M12 74H88L80 90H20Z", "green"), oval(50, 74, 38, 8, "leaf"), oval(50, 72, 26, 5, "roof"),
      shape("M36 72Q14 54 32 36Q40 28 36 18H64Q60 28 68 36Q86 54 64 72Z", "brick"),
      oval(50, 18, 14, 4, "brown"),
      line("M27 46Q50 54 73 46M28 57Q50 65 72 57", 3.5, "orange"),
      line("M10 28Q14 14 26 10M90 28Q86 14 74 10", 3.5, "orange"))

words("g_cooking", "料理課", "料理課", "料理教室", "烹飪課", "廚藝課", "烹飪教室", "Cooking Class", "Cooking School", "Cookery", "쿠킹클래스", "요리교실", "สอนทำอาหาร", "Lớp học nấu ăn")
scene("g_cooking", "Play", "廚師帽和擀麵棍",
      bg("green"),
      oval(27, 32, 19, 18, "cream"), oval(73, 32, 19, 18, "cream"), oval(50, 24, 24, 20, "cream"),
      shape("M27 36H73L70 68H30Z", "cream"), line("M41 42V52M50 40V52M59 42V52", 3.5, "orange"),
      rect(29, 58, 42, 12, "brick"),
      line("M8 88L92 82", 6, "brown"), line("M27 86.6L73 83.4", 16, "orange"), line("M30 83L66 80.4", 3, "yellow"))

words("g_painting", "畫畫體驗", "畫畫", "繪畫體驗", "畫室", "Painting Class", "Paint and Sip", "Art Jamming", "絵画教室", "드로잉카페", "그림카페", "เวิร์กช็อปวาดภาพ", "Lớp vẽ")
scene("g_painting", "Play", "畫架上的畫和調色盤",
      bg("sky"),
      rect(0, 86, 100, 14, "orange"),
      line("M46 14V6M30 66L18 94M64 66L76 94", 5, "brown"),
      rect(12, 12, 70, 54, "cream"),
      rect(18, 18, 58, 42, "yellow"), oval(34, 30, 7, 7, "brick"), shape("M18 60V50L36 38L50 50L62 36L76 48V60Z", "night"),
      rect(8, 65, 78, 6, "brown"),
      line("M76 46L92 26", 5, "roof"), line("M92 26L96 20", 7, "brick"),
      shape("M42 80Q42 58 70 56Q98 58 98 78Q96 96 74 96Q66 96 66 89Q64 84 56 88Q42 92 42 80Z", "brown"),
      oval(54, 75, 5, 5, "brick"), oval(65, 66, 5, 5, "yellow"), oval(79, 66, 5, 5, "leaf"), oval(88, 76, 5, 5, "sky"), oval(80, 87, 5, 5, "cream"))

words("g_glass", "玻璃工坊", "玻璃工坊", "吹玻璃", "玻璃體驗", "Glass Studio", "Glassblowing", "Glass Blowing", "Murano", "ガラス工房", "吹きガラス", "유리공방", "เป่าแก้ว")
scene("g_glass", "Play", "火爐前吹玻璃的長管",
      bg("brown"),
      shape("M0 0H58V84H0Z", "brick"), line("M44 14H58M0 74H16M48 74H58M50 32H58", 3, "brown"),
      oval(22, 42, 27, 27, "yellow"), oval(22, 42, 17, 17, "cream"),
      line("M96 6L58 46", 5, "cream"), line("M96 6L84 18", 8, "sky"),
      shape("M64 42Q68 66 50 72Q32 74 28 58Q30 40 52 36Z", "orange"), line("M38 57Q40 48 49 46", 4, "cream"),
      rect(0, 84, 100, 16, "roof"),
      shape("M72 48H88Q83 56 89 63Q97 75 87 87H73Q63 75 71 63Q77 56 72 48Z", "sky"), line("M74 69Q72 75 75 80", 3.5, "cream"))

words("g_perfume", "香水調製", "香水", "調香", "Perfume", "Fragonard", "香水作り", "향수공방", "น้ำหอม", "Nước hoa")
scene("g_perfume", "Play", "有噴球的香水瓶和一朵花",
      bg("leaf"),
      rect(0, 84, 100, 16, "brick"),
      line("M58 30H74Q84 30 84 40", 4, "brown"), oval(84, 48, 11, 13, "brick"), line("M84 60V68", 5, "yellow"),
      rect(38, 36, 16, 12, "yellow"), rect(35, 24, 22, 13, "yellow"),
      shape("M28 46H64L78 60V80Q78 88 70 88H22Q14 88 14 80V60Z", "cream"),
      shape("M21 64H71V78Q71 81 68 81H24Q21 81 21 78Z", "orange"), line("M27 58L33 53", 3.5, "sky"),
      *[oval(x, y, 2.5, 2.5, "cream") for x, y in ((26, 28), (16, 22), (16, 34), (6, 16), (6, 28), (6, 40))],
      *[oval(x, y, 6, 6, "cream") for x, y in ((86, 78), (93, 84), (90, 92), (81, 92), (78, 84))], oval(85.5, 86, 5, 5, "yellow"))

words("g_studio", "攝影棚", "攝影棚", "寫真館", "照相館", "Photo Studio", "Photography Studio", "Film Studio", "フォトスタジオ", "写真館", "사진관", "포토스튜디오", "สตูดิโอถ่ายภาพ", "Chụp ảnh")
scene("g_studio", "Play", "柔光燈前架好的相機",
      bg("yellow"),
      shape("M10 14H60V66Q58 80 70 92H-6Q12 80 10 66Z", "cream"), line("M6 13H64", 6, "brown"),
      line("M84 36V92M84 92L74 98M84 92L94 98", 4, "brown"),
      shape("M68 10L98 4L102 38L74 40Z", "night"), shape("M72 14L78 36L74 40L68 10Z", "cream"),
      line("M42 66L26 98M42 66L58 98M42 66V94", 5, "brown"),
      rect(28, 28, 18, 10, "roof"), shape("M16 36H66Q70 36 70 40V64Q70 68 66 68H16Q12 68 12 64V40Q12 36 16 36Z", "roof"),
      rect(12, 44, 58, 5, "brick"),
      oval(42, 53, 15, 15, "brown"), oval(42, 53, 10, 10, "sky"), oval(38, 49, 3, 3, "cream"), oval(62, 41, 3, 3, "yellow"))

words("g_escape", "密室逃脫", "密室逃脫", "實境遊戲", "Escape Room", "Escape Game", "脱出ゲーム", "방탈출", "ห้องปริศนา", "Phòng thoát hiểm")
scene("g_escape", "Play", "門上鐵鍊鎖著的大鎖",
      bg("brick"),
      rect(12, 6, 76, 94, "brown"), rect(20, 14, 26, 32, "brick"), rect(54, 14, 26, 32, "brick"), rect(20, 78, 60, 22, "brick"),
      *[ring(round(50 + i * 11, 1), round(52 + i * k * 9, 1), 6, 5, 3.5, "cream") for k in (1, -1) for i in (-4, -3, -2, 2, 3, 4)],
      line("M37 48V36Q37 22 50 22T63 36V48", 7, "cream"),
      shape("M30 46H70Q74 46 74 50V76Q74 82 68 82H32Q26 82 26 76V50Q26 46 30 46Z", "yellow"),
      oval(50, 59, 6, 6, "brown"), shape("M47 60H53L56 74H44Z", "brown"))

words("g_boardgame", "桌遊", "桌遊", "桌上遊戲", "Board Game", "Boardgame", "ボードゲーム", "보드게임", "บอร์ดเกม", "Trò chơi cờ bàn")
scene("g_boardgame", "Play", "骰子、紙牌和跳棋盤",
      bg("green"),
      shape("M12 14L38 6L52 50L26 58Z", "brick"), shape("M38 8H66V54H38Z", "cream"),
      shape("M52 20L61 31L52 42L43 31Z", "orange"),
      shape("M0 76L50 58L100 76L50 104Z", "yellow"),
      *[shape(f"M{x} {y - 5}L{x + 13} {y}L{x} {y + 6}L{x - 13} {y}Z", "brown") for x, y in ((24, 77), (50, 68), (50, 87))],
      shape("M56 44L76 36L96 44L76 53Z", "cream"), shape("M56 44L76 53V78L56 68Z", "sky"), shape("M96 44L76 53V78L96 68Z", "cream"),
      line("M76 53V78M76 53L96 44", 1.5, "sky"),
      oval(76, 44.5, 5, 2.5, "brick"), oval(62, 53, 2.5, 3.5, "night"), oval(70, 69, 2.5, 3.5, "night"),
      oval(81, 70, 2.5, 3.5, "brick"), oval(86, 60, 2.5, 3.5, "brick"), oval(91, 50, 2.5, 3.5, "brick"),
      oval(24, 74, 10, 5, "night"), rect(14, 68, 20, 6, "night"), oval(24, 68, 10, 5, "sky"))


# ---------- 預覽 ----------

def svg(pieces):
    return '<svg viewBox="0 0 100 100">' + "".join(svg_piece(*p) for p in pieces) + "</svg>"


def page(dark, keys):
    cells = ""
    for k in keys:
        art = svg(SCENES[k])
        cells += (f'<div class="cell"><div class="card"><div class="art">{art}</div><b>{NAMES[k]}</b><i>{k}</i></div>'
                  f'<div class="side"><div class="t64">{art}</div><div class="t44">{art}</div></div></div>')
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
</style><div class="grid">{cells}</div>"""


def shoot(html, png, w, h, scale=2):
    with tempfile.TemporaryDirectory() as d:
        tmp = Path(d) / "g.html"
        tmp.write_text(html, "utf8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--force-device-scale-factor={scale}",
                        f"--window-size={w},{h}", f"--screenshot={png}", tmp.as_uri()], check=True, capture_output=True)


def check():
    assert len(SCENES) == 44 and set(SCENES) == set(NAMES) == set(WORDS), set(SCENES) ^ set(NAMES)
    assert all(p[-1] in INK for v in SCENES.values() for p in v)
    seen = {}
    for k, v in WORDS.items():
        for w in v:
            assert w not in seen, (w, k, seen[w])
            seen[w] = k


if __name__ == "__main__":
    check()
    if len(sys.argv) > 1:  # 只看其中幾張：python scenes_g.py 輸出.png g_dino g_glass
        shoot(page(False, sys.argv[2:]), sys.argv[1], 1200, 170 * ((len(sys.argv) - 2 + 5) // 6) + 30)
    else:
        rows = (len(SCENES) + 5) // 6
        for dark, name in ((False, "淺色"), (True, "深色")):
            shoot(page(dark, SCENES), HERE / f"預覽-g-{name}.png", 1200, 174 * rows + 24)
    print(len(SCENES), "種")
