# 牌面場景圖的唯一來源：30 張圖的色塊座標（100×100 格子，由下往上疊）。
# 改圖只改這份，然後在這個資料夾跑 `python build.py`：會重寫 ios 的 SceneArt+*.swift 和這裡的預覽圖。
# 不畫人、不寫字、不放商標；只用 INK 這十二個顏色。

INK = {
    "sky": "#9DD3E8", "night": "#2B2F6B", "yellow": "#FFD257", "orange": "#FF9A3D", "brick": "#C4553A",
    "green": "#3F7D4E", "leaf": "#A8D5A2", "cream": "#FFF4E0", "brown": "#3A1A04", "roof": "#4A4A50",
    "pink": "#F2A7A3", "purple": "#9A86C6",
}


def rect(x, y, w, h, ink): return ("rect", (x, y, w, h), ink)
def oval(cx, cy, rx, ry, ink): return ("oval", (cx, cy, rx, ry), ink)
def roof(x, y, w, rise, inset, ink="roof"): return ("roof", (x, y, w, rise, inset), ink)
def shape(d, ink): return ("shape", (d,), ink)          # SVG path 填滿
def line(d, width, ink): return ("line", (d, width), ink)  # SVG path 描粗線，圓頭
def ring(cx, cy, rx, ry, width, ink): return ("ring", (cx, cy, rx, ry, width), ink)  # 圈，中間是空的
def bg(ink): return rect(0, 0, 100, 100, ink)


SCENES = {}
LABELS = {}
FILES = {}


def scene(key, file, label, *pieces):
    SCENES[key] = list(pieces)
    LABELS[key] = label
    FILES[key] = file


# ---------- 老房子與古蹟 ----------

scene("street", "Old", "兩間矮房子掛著燈籠",
      bg("sky"),
      rect(6, 54, 40, 46, "brick"), rect(54, 46, 40, 54, "brown"),
      roof(2, 56, 48, 12, 8), roof(50, 48, 48, 12, 8),
      oval(26, 76, 7, 7, "yellow"), oval(74, 72, 7, 7, "yellow"))

scene("hanok", "Old", "一排瓦屋頂",
      bg("sky"),
      oval(50, 50, 70, 22, "green"), rect(0, 64, 100, 36, "cream"),
      roof(-4, 66, 42, 16, 10), roof(30, 66, 42, 16, 10), roof(64, 66, 42, 16, 10),
      rect(12, 78, 10, 22, "brown"), rect(46, 78, 10, 22, "brown"), rect(80, 78, 10, 22, "brown"))

scene("palace", "Old", "兩層屋頂的磚紅宮殿",
      bg("sky"),
      rect(30, 32, 40, 16, "brick"), roof(18, 36, 64, 18, 14),
      rect(14, 58, 72, 34, "brick"), roof(4, 62, 92, 18, 14),
      rect(42, 72, 16, 20, "brown"), rect(0, 92, 100, 8, "cream"))

scene("fort", "Old", "石頭城牆和城門樓",
      bg("sky"),
      oval(50, 62, 76, 22, "green"),
      rect(32, 38, 36, 18, "brick"), roof(22, 42, 56, 16, 12),
      rect(0, 62, 100, 30, "cream"),
      *[rect(x, 54, 10, 9, "cream") for x in (-3, 13, 29, 45, 61, 77, 93)],
      shape("M39 92V80Q39 69 50 69Q61 69 61 80V92Z", "brown"),
      rect(0, 92, 100, 8, "leaf"),
      line("M87 54V26", 3, "brown"), shape("M87 25L73 31L87 38Z", "orange"))

scene("hanbok", "Old", "掛起來的一套韓服",
      bg("leaf"),
      line("M50 18V13Q50 7 55 8", 3, "brown"),
      shape("M36 44H64L86 92Q50 101 14 92Z", "brick"),
      shape("M40 20H60L94 46Q90 58 80 60L65 48V52H35V48L20 60Q10 58 6 46Z", "cream"),
      shape("M41 20H59L50 36Z", "yellow"),
      line("M50 40L43 72M50 40L58 64", 5, "green"), oval(50, 40, 6, 5, "green"))

# ---------- 高的地方與大建築 ----------

scene("tower", "Landmark", "山頂上的觀景塔",
      bg("sky"),
      line("M50 22V5", 3, "brick"),
      shape("M46 38H54L57 80H43Z", "cream"),
      rect(42, 17, 16, 9, "cream"), shape("M34 25H66L61 42H39Z", "roof"), rect(35, 29, 30, 5, "yellow"),
      oval(50, 100, 72, 30, "green"), oval(18, 84, 16, 12, "green"), oval(84, 84, 18, 13, "green"))

scene("sky", "Landmark", "夜裡很高的一棟塔樓",
      bg("night"),
      oval(20, 20, 8, 8, "yellow"),
      shape("M35 100Q39 40 47 7L49 17H51L53 7Q61 40 65 100Z", "cream"),
      shape("M50 17H51L53 7Q61 40 65 100H50Z", "sky"),
      rect(0, 72, 18, 28, "roof"), rect(18, 82, 14, 18, "brown"), rect(68, 78, 14, 22, "brown"),
      rect(82, 66, 18, 34, "roof"),
      rect(5, 78, 7, 6, "yellow"), rect(22, 88, 6, 5, "yellow"), rect(72, 84, 6, 5, "yellow"),
      rect(87, 73, 7, 6, "yellow"), rect(87, 85, 7, 6, "yellow"))

scene("museum", "Landmark", "方正的建築和柱子",
      bg("sky"),
      rect(0, 84, 100, 16, "leaf"), rect(8, 34, 84, 50, "cream"), rect(18, 48, 64, 36, "brown"),
      rect(28, 48, 6, 36, "cream"), rect(47, 48, 6, 36, "cream"), rect(66, 48, 6, 36, "cream"))

scene("ddp", "Landmark", "夜裡彎彎的銀白色建築",
      bg("night"),
      shape("M-2 84V58Q14 28 50 32Q86 36 102 52V84Z", "cream"),
      shape("M-2 84V74Q24 52 52 62Q80 70 102 62V84Z", "roof"),
      shape("M34 84Q38 68 54 70Q70 72 72 84Z", "yellow"),
      line("M14 50Q42 34 84 48", 3, "sky"),
      rect(0, 84, 100, 16, "leaf"))

scene("books", "Landmark", "一整面高高的書架",
      bg("brown"),
      *[rect(x, y, w, h, c) for x, y, w, h, c in (
          (8, 8, 11, 22, "brick"), (21, 12, 9, 18, "yellow"), (32, 8, 12, 22, "sky"), (58, 10, 10, 20, "green"),
          (70, 8, 9, 22, "orange"), (81, 13, 11, 17, "cream"),
          (8, 41, 9, 20, "leaf"), (19, 38, 12, 23, "orange"), (46, 38, 10, 23, "cream"), (58, 42, 12, 19, "brick"),
          (72, 38, 9, 23, "yellow"), (83, 40, 9, 21, "sky"),
          (8, 70, 12, 22, "yellow"), (22, 74, 9, 18, "cream"), (33, 69, 10, 23, "brick"), (45, 73, 12, 19, "sky"),
          (76, 69, 16, 23, "green"))],
      shape("M60 92L66 70L74 72L68 94Z", "orange"),
      rect(4, 30, 92, 4, "cream"), rect(4, 61, 92, 4, "cream"), rect(4, 92, 92, 4, "cream"))

scene("stage", "Landmark", "拉開的布幕和聚光燈",
      bg("night"),
      shape("M45 8H55L70 82H30Z", "yellow"),
      rect(0, 80, 100, 20, "orange"), oval(50, 82, 20, 5, "cream"),
      shape("M0 0H28Q28 36 10 54Q18 66 18 90H0Z", "brick"), shape("M100 0H72Q72 36 90 54Q82 66 82 90H100Z", "brick"),
      line("M3 54H11M97 54H89", 5, "yellow"),
      *[oval(x, 8, 13, 13, c) for x, c in ((10, "brick"), (30, "cream"), (50, "brick"), (70, "cream"), (90, "brick"))],
      rect(0, 0, 100, 9, "brown"))

# ---------- 吃的 ----------

scene("market", "Food", "橘色棚子下的小吃",
      bg("cream"),
      roof(2, 42, 96, 26, 10, "orange"), rect(8, 74, 84, 26, "brown"),
      oval(26, 64, 10, 10, "yellow"), oval(74, 64, 10, 10, "yellow"), oval(50, 64, 10, 10, "brick"))

scene("stall", "Food", "晚上亮著燈的小吃推車",
      bg("night"),
      rect(14, 34, 72, 30, "yellow"), rect(12, 34, 5, 34, "brown"), rect(83, 34, 5, 34, "brown"),
      *[p for x in (34, 50, 66) for p in (line(f"M{x} 44V64", 3, "brown"), oval(x, 48, 5, 5, "brick"),
                                          oval(x, 57, 5, 5, "orange"))],
      *[rect(8 + i * 14, 14, 14, 20, c) for i, c in enumerate(("brick", "cream") * 3)],
      *[oval(15 + i * 14, 34, 7, 7, c) for i, c in enumerate(("brick", "cream") * 3)],
      rect(8, 64, 84, 20, "brick"),
      oval(28, 88, 9, 9, "roof"), oval(72, 88, 9, 9, "roof"), oval(28, 88, 3, 3, "cream"), oval(72, 88, 3, 3, "cream"))

scene("tteok", "Food", "一鍋紅通通的炒年糕",
      bg("sky"),
      line("M6 58H94", 9, "roof"),
      oval(50, 58, 40, 32, "roof"), oval(50, 55, 34, 25, "brick"),
      line("M30 48L42 42M52 40L66 45M28 62L40 66M62 58L74 52M50 72L64 68", 8, "cream"),
      oval(50, 56, 8, 7, "cream"), oval(50, 56, 4, 4, "yellow"),
      line("M40 54L36 56M62 50L58 49M44 76L42 73M70 63L73 62", 3, "leaf"))

scene("soup", "Food", "冒著熱氣的一鍋湯",
      bg("orange"),
      rect(0, 82, 100, 18, "cream"),
      line("M36 28Q30 22 36 16T36 6M50 28Q44 22 50 16T50 6M64 28Q58 22 64 16T64 6", 4, "cream"),
      line("M8 54H92", 9, "brown"),
      shape("M14 48H86Q86 90 62 90H38Q14 90 14 48Z", "brown"),
      oval(50, 48, 36, 12, "roof"), oval(50, 48, 30, 8, "cream"),
      oval(40, 47, 9, 5, "yellow"), oval(58, 50, 6, 3, "brick"), oval(54, 44, 5, 2.5, "green"), oval(68, 47, 4, 2.5, "green"))

scene("grill", "Food", "烤網上的肉",
      bg("cream"),
      oval(50, 50, 44, 44, "roof"), oval(50, 50, 36, 36, "orange"),
      line("M26 30V70M38 20V80M50 17V83M62 20V80M74 30V70", 4, "roof"),
      shape("M24 36L50 26L55 41L29 51Z", "brick"), shape("M48 50L76 40L81 55L53 65Z", "brick"),
      shape("M26 61L46 54L51 69L31 76Z", "brick"),
      line("M29 41L49 33.5M53 55L75 47M31 66L45 61", 4, "cream"),
      oval(66, 72, 8, 6, "green"))

scene("feast", "Food", "擺滿小菜的一桌",
      bg("brown"),
      *[p for x, y, c in ((18, 20, "green"), (50, 15, "yellow"), (82, 20, "brick"), (15, 52, "orange"),
                          (18, 84, "yellow"), (50, 87, "brick"))
        for p in (oval(x, y, 13, 13, "cream"), oval(x, y, 8, 8, c))],
      oval(48, 51, 20, 20, "sky"), oval(48, 51, 14, 14, "cream"),
      line("M78 56V90", 4, "yellow"), oval(78, 50, 6, 9, "yellow"), line("M88 44V90M94 44V90", 3, "orange"))

scene("chicken", "Food", "一桶炸雞腿",
      bg("yellow"),
      line("M50 30V10M26 34L14 16M74 34L86 16", 5, "cream"),
      *[oval(x, y, 4, 4, "cream") for x, y in ((47, 8), (53, 8), (11, 17), (16, 12), (89, 17), (84, 12))],
      shape("M46 22H54Q56 30 66 38V60H34V38Q44 30 46 22Z", "brick"),
      shape("M17 26L23 21Q30 27 42 32Q50 44 46 60H26Q14 42 17 26Z", "orange"),
      shape("M83 26L77 21Q70 27 58 32Q50 44 54 60H74Q86 42 83 26Z", "orange"),
      shape("M18 54H82L75 94H25Z", "green"),
      shape("M31 54H43L45 94H35Z", "cream"), shape("M57 54H69L65 94H55Z", "cream"))

scene("fine", "Food", "銀蓋子蓋著的一盤菜",
      bg("green"),
      rect(0, 78, 100, 22, "brown"),
      shape("M16 72Q16 30 50 30Q84 30 84 72Z", "cream"),
      oval(50, 26, 6, 6, "yellow"), line("M28 62Q30 46 42 41", 4, "sky"),
      line("M10 75H90", 7, "yellow"))

scene("cafe", "Food", "一杯熱咖啡",
      bg("leaf"),
      rect(0, 76, 100, 24, "brown"),
      line("M38 32Q32 26 38 20T38 8M54 32Q48 26 54 20T54 8", 4, "cream"),
      line("M70 50Q86 48 84 58T66 70", 6, "cream"),
      shape("M20 44H74Q74 80 58 82H36Q20 80 20 44Z", "cream"),
      oval(47, 44, 27, 8, "cream"), oval(47, 44, 22, 5.5, "brown"),
      oval(47, 85, 36, 5, "orange"))

scene("beer", "Food", "兩杯滿滿的啤酒",
      bg("brown"),
      *[p for x in (12, 52) for p in (
          line(f"M{x + 28} 48H{x + 36}V72H{x + 28}", 5, "yellow"),
          rect(x, 38, 29, 48, "yellow"), rect(x + 6, 50, 5, 28, "orange"), rect(x + 17, 50, 5, 28, "orange"),
          oval(x + 4, 36, 8, 8, "cream"), oval(x + 14, 31, 10, 10, "cream"), oval(x + 25, 36, 8, 8, "cream"),
          rect(x, 36, 29, 8, "cream"))],
      rect(0, 86, 100, 14, "orange"))

# ---------- 逛街與晚上 ----------

scene("shop", "Fun", "兩個大購物袋",
      bg("yellow"),
      rect(0, 86, 100, 14, "cream"),
      line("M56 34V26Q56 14 67 14T78 26V34", 4, "brown"), rect(46, 32, 42, 58, "brick"),
      line("M24 54V48Q24 38 34 38T44 48V54", 4, "brown"), rect(12, 52, 44, 40, "green"),
      rect(12, 62, 44, 8, "leaf"))

scene("neon", "Fun", "晚上亮著招牌的街",
      bg("night"),
      rect(0, 20, 26, 80, "brown"), rect(76, 10, 24, 90, "brown"),
      shape("M34 100L46 66H54L66 100Z", "roof"),
      line("M26 26Q50 44 76 20", 2.5, "roof"),
      *[oval(x, y, 4, 4, "yellow") for x, y in ((36, 32), (50, 34), (64, 29))],
      oval(24, 54, 17, 17, "brick"), oval(19, 60, 5, 4, "cream"), line("M23 60V46L31 44V56", 3, "cream"),
      oval(27, 57, 5, 4, "cream"),
      shape("M60 42H84V34L98 48L84 62V54H60Z", "orange"),
      rect(72, 68, 20, 22, "sky"), rect(6, 78, 24, 12, "yellow"))

scene("ring", "Fun", "兩只戒指和一把小槌子",
      bg("leaf"),
      rect(0, 78, 100, 22, "brown"),
      line("M60 44L84 20", 6, "brown"), line("M74 12L92 30", 13, "roof"),
      ring(64, 66, 17, 17, 7, "cream"), ring(36, 56, 21, 21, 8, "yellow"),
      shape("M26 20H46L53 28L36 42L19 28Z", "sky"))

scene("kpop", "Fun", "三支應援手燈",
      bg("brick"),
      line("M24 56L34 94", 9, "roof"), oval(22, 44, 15, 15, "sky"),
      line("M76 56L66 94", 9, "roof"), oval(78, 44, 15, 15, "leaf"),
      line("M50 60V96", 12, "cream"), rect(40, 58, 20, 8, "roof"), oval(50, 38, 23, 23, "yellow"),
      shape("M50 53Q33 41 38 31Q44 23 50 32Q56 23 62 31Q67 41 50 53Z", "brick"))

scene("coaster", "Fun", "雲霄飛車",
      bg("sky"),
      oval(50, 100, 80, 20, "leaf"),
      line("M14 47V90M30 26V90M46 49V90M60 66V90M76 56V90M92 43V90", 3, "cream"),
      line("M-4 78C10 78 14 26 30 26C46 26 44 66 60 66C76 66 80 40 104 40", 6, "brick"),
      shape("M25.9 22.4L36.8 23.8L38.1 13.9L27.1 12.5ZM39.7 26.9L45.0 36.5L53.8 31.7L48.4 22.1ZM45.4 38.0L49.0 48.4L58.5 45.1L54.8 34.7Z", "night"),
      oval(80, 18, 9, 10, "orange"), shape("M76 26H84L80 32Z", "orange"), line("M80 32Q76 40 80 46", 2, "brown"))

scene("spa", "Fun", "圓頂的汗蒸窯和一疊毛巾",
      bg("sky"),
      shape("M10 84V54Q12 12 50 12Q88 12 90 54V84Z", "orange"),
      line("M22 44H34M66 44H78M42 26H58M16 62H26M74 62H84", 4, "brick"),
      shape("M33 84V64Q33 44 50 44Q67 44 67 64V84Z", "brown"),
      shape("M41 84V66Q41 54 50 54Q59 54 59 66V84Z", "yellow"),
      rect(0, 82, 100, 18, "brown"),
      line("M70 89H88", 9, "cream"), line("M70 80H88", 9, "leaf"), line("M70 71H88", 9, "cream"),
      oval(16, 87, 6, 7.5, "cream"), oval(29, 88, 6, 7.5, "cream"))

# ---------- 戶外 ----------

scene("park", "Outdoor", "樹和一條小路",
      bg("sky"),
      oval(80, 18, 9, 9, "yellow"),
      oval(50, 92, 90, 34, "leaf"),
      shape("M46 60H54Q58 78 78 100H26Q48 78 46 60Z", "cream"),
      rect(20, 52, 6, 26, "brown"), oval(23, 42, 18, 20, "green"),
      rect(78, 54, 5, 18, "brown"), oval(80, 48, 13, 15, "green"))

scene("river", "Outdoor", "河上的大橋",
      bg("yellow"),
      oval(72, 24, 10, 10, "orange"),
      rect(0, 54, 100, 46, "night"),
      line("M-14 50Q3 14 20 50Q42 14 64 50Q86 14 108 50", 4, "brick"),
      rect(16, 50, 8, 20, "roof"), rect(60, 50, 8, 20, "roof"),
      rect(0, 48, 100, 6, "roof"),
      line("M34 66H48M76 74H90M40 80H54", 3, "sky"),
      shape("M0 82Q40 82 100 96V100H0Z", "green"))

scene("boat", "Outdoor", "水面上一艘小船",
      bg("sky"),
      oval(50, 58, 62, 12, "green"), rect(0, 58, 100, 42, "night"),
      shape("M30 74H70L64 84H36Z", "brown"), shape("M52 44V72H68Z", "cream"))
