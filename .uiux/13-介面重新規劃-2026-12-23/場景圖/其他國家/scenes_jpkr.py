# 日本 16 種、韓國其他城市 5 種場景圖的色塊座標。格式跟上一層的 scenes.py 一樣（100×100，由下往上疊）。
# 還沒進 app。改完在這個資料夾跑 `python scenes_jpkr.py`，重出 預覽-日韓-淺色.png、預覽-日韓-深色.png。
# 不畫人、不寫字、不放商標和國旗；只用 scenes.py 的 INK 那十個顏色。
import math
import subprocess
import sys
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from scenes import INK, bg, line, oval, rect, ring, roof, shape  # noqa: E402

SCENES = {}
LABELS = {}   # 給旁白讀的一句話
FILES = {}
NAMES = {}    # 種類的中文名
PLACES = {}   # 適用的站，舉例


def scene(key, file, name, label, places, *pieces):
    SCENES[key] = list(pieces)
    LABELS[key] = label
    FILES[key] = file
    NAMES[key] = name
    PLACES[key] = places


def blossom(cx, cy, r, turn=0):
    """一朵五瓣、瓣尖有缺口的櫻花"""
    def at(deg, k):
        a = math.radians(deg + turn - 90)
        return f"{round(cx + r * k * math.cos(a), 1):g} {round(cy + r * k * math.sin(a), 1):g}"
    d = ""
    for i in range(5):
        m = i * 72
        d += f"M{round(cx, 1):g} {round(cy, 1):g}Q{at(m - 46, .62)} {at(m - 11, 1)}L{at(m, .8)}L{at(m + 11, 1)}Q{at(m + 46, .62)} {round(cx, 1):g} {round(cy, 1):g}Z"
    return [shape(d, "cream"), oval(cx, cy, round(r * .24, 1), round(r * .24, 1), "brick")]


# ---------- 日本 ----------

scene("torii", "Japan", "神社鳥居", "紅色的神社鳥居", "伏見稻荷大社、明治神宮、嚴島神社",
      bg("leaf"),
      oval(14, 62, 26, 24, "green"), oval(88, 62, 26, 24, "green"),
      rect(0, 74, 100, 26, "green"), shape("M42 74H58L76 100H24Z", "cream"),
      shape("M27 34H36L34 90H23Z", "brick"), shape("M64 34H73L77 90H66Z", "brick"),
      rect(16, 46, 68, 7, "brick"), rect(46, 34, 8, 14, "brick"),
      shape("M10 25Q50 34 90 25L87 36Q50 42 13 36Z", "brick"),
      shape("M5 16Q50 28 95 16L91 27Q50 36 9 27Z", "brown"),
      rect(20, 86, 16, 7, "brown"), rect(64, 86, 16, 7, "brown"))

scene("pagoda", "Japan", "五重塔與寺", "五層屋頂的木塔", "清水寺、東寺、淺草寺、法隆寺",
      bg("yellow"),
      line("M50 22V4", 3, "brown"),
      *[p for i, y in enumerate((26, 41, 56, 71, 86))
        for p in (rect(41 - i * 2, y - 1, 18 + i * 4, 11, "brick"),
                  shape(f"M{24 - i * 3} {y - 3}Q{36 - i * 3} {y - 3} {42 - i * 2} {y - 10}H{58 + i * 2}Q{64 + i * 3} {y - 3} {76 + i * 3} {y - 3}L{73 + i * 3} {y + 2}H{27 - i * 3}Z", "roof"))],
      rect(45, 88, 10, 9, "brown"),
      oval(6, 94, 16, 14, "green"), oval(94, 94, 16, 14, "green"), rect(0, 96, 100, 4, "green"))

scene("jcastle", "Japan", "日本城", "石垣上的白牆天守", "大阪城、名古屋城、姬路城、熊本城",
      bg("sky"),
      shape("M20 70H80Q82 88 94 100H6Q18 88 20 70Z", "roof"),
      line("M30 80H40M52 78H62M66 90H76M42 91H54M24 92H30", 3, "cream"),
      rect(24, 52, 52, 20, "cream"), shape("M12 58L26 46H74L88 58Z", "green"),
      rect(31, 33, 38, 14, "cream"), shape("M21 38L33 27H67L79 38Z", "green"),
      rect(38, 17, 24, 11, "cream"), shape("M28 20L40 9H60L72 20Z", "green"),
      shape("M36 58L50 43L64 58Z", "cream"), shape("M42 58L50 49.5L58 58Z", "green"),
      shape("M37 11V4L43 8H57L63 4V11Z", "yellow"),
      *[rect(x, 62, 5, 6, "brown") for x in (32, 47.5, 63)], rect(39, 40, 5, 5, "brown"), rect(56, 40, 5, 5, "brown"))

scene("fuji", "Japan", "雪頂火山與湖", "山頂積雪的火山和湖", "河口湖、富士山五合目、箱根蘆之湖",
      bg("yellow"),
      shape("M-6 74Q28 60 41 20H59Q72 60 106 74Z", "night"),
      shape("M41 20H59Q62.9 32 68.7 41.7L61 38L56 49L49 40L42 50L38 39L31.3 41.7Q37.1 32 41 20Z", "cream"),
      rect(0, 72, 100, 28, "sky"), rect(0, 69, 100, 6, "green"),
      line("M20 84H40M56 82H68M48 92H78", 3, "cream"))

scene("onsen", "Japan", "露天溫泉", "冒熱氣的石頭溫泉和木桶", "箱根溫泉、草津溫泉、由布院、登別溫泉",
      bg("green"),
      *[oval(x, y, rx, ry, "roof") for x, y, rx, ry in ((10, 58, 15, 12), (32, 49, 15, 10), (60, 48, 17, 11), (88, 56, 16, 13))],
      oval(50, 76, 50, 25, "sky"),
      line("M26 62Q19 52 26 42T26 22M46 58Q39 48 46 38T46 18M66 58Q59 48 66 38T66 18", 4.5, "cream"),
      oval(4, 88, 16, 13, "roof"), oval(26, 97, 17, 10, "roof"),
      shape("M56 74H92L88 98H60Z", "orange"), line("M59 85H89", 4, "brown"),
      oval(74, 74, 18, 6, "brown"), oval(74, 74.5, 14, 3.5, "sky"))

scene("sushi", "Japan", "壽司", "木板上的兩貫壽司", "築地場外市場、迴轉壽司、豐洲市場",
      bg("night"),
      rect(0, 86, 100, 14, "brown"),
      rect(5, 71, 90, 9, "orange"), rect(16, 80, 11, 9, "orange"), rect(73, 80, 11, 9, "orange"),
      line("M21 60H39M63 60H81", 22, "cream"),
      shape("M4 54Q4 29 30 29Q56 29 56 54Q56 59 50 57Q30 48 10 57Q4 59 4 54Z", "orange"),
      line("M18 37L13 48M31 34L27 46M44 37L41 48", 3.5, "cream"),
      rect(56, 34, 34, 18, "yellow"), rect(68, 33, 10, 38, "brown"))

scene("ramen", "Japan", "拉麵", "筷子夾起麵的一碗拉麵", "一蘭拉麵、博多屋台、札幌拉麵橫丁",
      bg("sky"),
      shape("M64 56V26H88V56Z", "brown"),
      line("M30 54V20M37 54V20M44 54V20M51 54V20", 5, "yellow"),
      line("M10 24L92 12M10 15L92 8", 3.5, "brown"),
      oval(50, 56, 43, 11, "orange"),
      line("M30 58V40M37 58V40M44 58V40M51 58V40", 5, "yellow"),
      oval(68, 54, 11, 7, "cream"), oval(68, 54, 5.5, 3.5, "orange"),
      shape("M6 55Q28 65 50 65Q72 65 94 55Q90 82 66 90H34Q10 82 6 55Z", "brick"),
      line("M13 69Q50 86 87 69", 4, "cream"), rect(34, 89, 32, 6, "brick"))

scene("izakaya", "Japan", "居酒屋門口", "掛著紅燈籠和門簾的小店", "新宿回憶橫丁、道頓堀、澀谷橫丁",
      bg("brown"),
      rect(46, 22, 46, 78, "yellow"), line("M69 48V100M46 74H92", 3, "brown"),
      rect(42, 20, 54, 5, "orange"),
      *[rect(x, 25, 14, 25, "night") for x in (46, 62, 78)], rect(46, 25, 46, 8, "night"),
      rect(0, 0, 100, 12, "roof"),
      line("M24 12V26", 3, "cream"),
      oval(24, 52, 20, 25, "brick"),
      line("M7 44Q24 49 41 44M5 54Q24 59 43 54M8 64Q24 69 40 64", 2.5, "orange"),
      rect(14, 24, 20, 6, "roof"), rect(14, 74, 20, 6, "roof"))

scene("bamboo", "Japan", "竹林步道", "竹林中間的小路", "嵐山竹林小徑、報國寺竹庭",
      bg("leaf"),
      rect(0, 78, 100, 22, "green"), shape("M46 66H54L82 100H18Z", "cream"),
      *[p for x, w, ys in ((8, 11, (20, 52)), (25, 8, (8, 36, 64)), (38, 5, (22, 48)),
                           (62, 5, (14, 40)), (75, 8, (28, 58)), (92, 11, (14, 44)))
        for p in (rect(x - w / 2, 0, w, 72 + w * 1.4, "green"),
                  line("".join(f"M{x - w / 2} {y}H{x + w / 2}" for y in ys), 2.5, "leaf"))],
      shape("M43 12Q52 10 58 20Q48 22 43 12Z", "green"), shape("M57 30Q50 30 44 40Q54 40 57 30Z", "green"))

scene("sakura", "Japan", "櫻花河岸", "河邊盛開的櫻花", "目黑川、哲學之道、千鳥淵",
      bg("sky"),
      rect(0, 74, 100, 26, "night"), shape("M0 66Q50 72 100 66V78Q50 82 0 78Z", "green"),
      line("M-2 22Q30 20 52 38T92 48", 6, "brown"), line("M36 26Q50 14 66 14", 4, "brown"),
      *blossom(23, 27, 22), *blossom(68, 20, 19, 20), *blossom(53, 52, 18, 40), *blossom(88, 49, 15),
      *[oval(x, y, 4, 2.2, "cream") for x, y in ((18, 88), (42, 93), (64, 87), (86, 93))])

scene("lattice", "Japan", "紅白鐵塔", "紅白相間的高鐵塔", "東京鐵塔、名古屋電視塔、札幌電視塔",
      bg("sky"),
      line("M50 24V4", 3, "brick"),
      line("M48 24Q45 64 22 96M52 24Q55 64 78 96", 5, "brick"),
      line("M42 65L64 78M58 65L36 78", 3, "brick"),
      line("M50 9V14M46.5 39H53.5M44.5 48H55.5M34 78H66", 4, "cream"),
      line("M33 94Q50 68 67 94", 4, "brick"),
      rect(36, 56, 28, 9, "cream"), rect(36, 59, 28, 3, "roof"), rect(44, 24, 12, 6, "cream"),
      rect(0, 94, 100, 6, "green"))

scene("matcha", "Japan", "抹茶與和菓子", "一碗抹茶和三色糰子", "宇治平等院表參道、祇園甘味處、淺草茶屋",
      bg("yellow"),
      rect(0, 74, 100, 26, "brown"),
      rect(24, 74, 24, 10, "roof"), shape("M3 42H69Q68 78 46 78H26Q4 78 3 42Z", "roof"),
      oval(36, 42, 33, 11, "roof"), oval(36, 42, 27, 8, "green"), oval(32, 41, 13, 3.5, "leaf"),
      line("M84 12V92", 3.5, "brown"), line("M84 78V92", 3.5, "orange"),
      oval(84, 28, 12, 11, "brick"), oval(84, 48, 12, 11, "cream"), oval(84, 68, 12, 11, "green"))

scene("okonomi", "Japan", "鐵板大阪燒", "鐵板上淋醬的大阪燒", "道頓堀大阪燒、廣島御好燒村、月島文字燒街",
      bg("leaf"),
      rect(0, 32, 100, 68, "roof"),
      line("M30 24Q25 18 30 12T30 4M46 24Q41 18 46 12T46 4M62 24Q57 18 62 12T62 4", 3.5, "cream"),
      oval(46, 62, 42, 23, "orange"), rect(4, 53, 84, 9, "orange"), oval(46, 53, 42, 23, "orange"),
      oval(46, 52, 37, 18.5, "brown"), line("M24 64V72M42 70V78M62 68V74", 7, "brown"),
      line("M18 48L46 66M30 40L64 63M50 38L76 55M74 48L48 66M62 40L30 62M44 38L18 55", 3.5, "cream"),
      *[oval(x, y, 3, 2.2, "leaf") for x, y in ((22, 44), (40, 58), (54, 47), (60, 59), (72, 50), (36, 44))],
      line("M88 88L104 98", 8, "brick"), shape("M62 90L80 73L92 84L84 97Z", "cream"))

scene("snow", "Japan", "合掌屋雪景", "積雪的合掌屋", "白川鄉合掌村、五箇山、飛驒民俗村",
      bg("night"),
      oval(50, 100, 90, 30, "cream"),
      shape("M78 42L98 80H58Z", "cream"), shape("M78 52L92 80H64Z", "brown"), rect(74, 68, 8, 7, "yellow"),
      shape("M38 12L74 80H2Z", "cream"), shape("M38 28L64 80H12Z", "brown"),
      rect(16, 74, 44, 16, "brown"),
      rect(33, 44, 10, 8, "yellow"), rect(24, 60, 10, 9, "yellow"), rect(42, 60, 10, 9, "yellow"),
      rect(33, 76, 10, 14, "orange"),
      *[oval(x, y, 2.2, 2.2, "cream") for x, y in ((10, 14), (18, 36), (58, 12), (64, 32), (86, 14), (92, 34), (78, 28))])

scene("deer", "Japan", "鹿與公園", "草地上的一隻鹿", "奈良公園、春日大社、宮島",
      bg("leaf"),
      oval(86, 30, 26, 26, "green"), rect(83, 40, 6, 40, "brown"),
      rect(0, 80, 100, 20, "green"),
      line("M40 64V88M50 64V88M72 62V88M80 60V88", 5, "orange"),
      shape("M34 44Q56 46 76 46Q88 48 86 66Q70 74 40 70Q30 62 34 44Z", "orange"),
      shape("M24 26L38 24Q42 40 50 48L36 62Q28 46 24 26Z", "orange"),
      shape("M12 34Q14 24 28 20L38 24Q36 36 26 37L14 39Z", "orange"),
      shape("M36 24L48 18Q48 28 38 29Z", "orange"),
      line("M31 20Q26 12 30 4M29 12L20 8M35 20Q42 14 42 4M40 13L50 10", 3, "brown"),
      oval(27, 28, 2, 2, "brown"), oval(13, 36, 2.5, 2.5, "brown"),
      *[oval(x, y, 2.6, 2.6, "cream") for x, y in ((50, 53), (61, 52), (72, 53), (56, 61), (67, 61))],
      oval(86, 54, 4, 6, "cream"))

scene("canal", "Japan", "運河倉庫", "運河邊的紅磚倉庫", "小樽運河、函館金森紅磚倉庫、橫濱紅磚倉庫",
      bg("sky"),
      *[p for x, c in ((2, "brick"), (35, "cream"), (68, "brick"))
        for p in (shape(f"M{x} 62V34L{x + 15} 20L{x + 30} 34V62Z", c),
                  line(f"M{x - 1} 34L{x + 15} 20L{x + 31} 34", 5, "roof"),
                  shape(f"M{x + 9} 62V48Q{x + 9} 42 {x + 15} 42Q{x + 21} 42 {x + 21} 48V62Z", "brown"))],
      rect(0, 62, 100, 7, "roof"), rect(0, 69, 100, 31, "night"),
      line("M12 78H22M45 78H55M78 78H88M8 88H26M76 88H92", 3, "yellow"),
      line("M66.5 100V56", 4, "brown"), shape("M59 38H74L71 56H62Z", "yellow"), roof(56.5, 39, 20, 7, 6, "brown"))

# ---------- 韓國其他城市 ----------

scene("seaside", "Korea", "海邊城市沙灘", "有高樓和大橋的海灘", "釜山海雲臺、廣安里海灘、松島海水浴場",
      bg("sky"),
      rect(70, 10, 12, 46, "cream"), rect(84, 20, 14, 36, "roof"), rect(58, 28, 10, 28, "roof"),
      rect(0, 54, 100, 30, "night"),
      line("M-4 30Q8 46 16 26Q30 60 46 26Q50 40 57 46", 2.5, "cream"),
      rect(14, 24, 4, 38, "cream"), rect(44, 24, 4, 38, "cream"), rect(0, 47, 60, 5, "cream"),
      shape("M0 76Q30 68 56 78T100 76V100H0Z", "yellow"),
      line("M66 96L72 66", 3, "brown"),
      shape("M50 72Q56 54 74 58Q92 62 92 80Z", "brick"), shape("M64 75Q66 60 74 58Q82 62 78 78Z", "cream"))

HILL = ((62, 22, "yellow"), (82, 24, "brick"),
        (40, 42, "orange"), (60, 44, "cream"), (80, 46, "leaf"),
        (16, 62, "cream"), (36, 64, "brick"), (56, 66, "yellow"), (76, 68, "orange"),
        (-4, 82, "yellow"), (16, 84, "leaf"), (36, 86, "orange"), (56, 88, "sky"), (76, 88, "brick"))

scene("hillhouse", "Korea", "山坡彩色房子", "山坡上一層層彩色房子", "釜山甘川洞文化村、統營東皮郎壁畫村",
      bg("sky"),
      shape("M0 60Q30 40 60 18Q80 6 100 14V100H0Z", "green"),
      *[rect(x, y, 19, 20, c) for x, y, c in HILL],
      shape("".join(f"M{x - 1} {y}H{x + 20}V{y + 4}H{x - 1}Z" for x, y, _ in HILL), "roof"),
      shape("".join(f"M{x + 3} {y + 8}H{x + 8}V{y + 13}H{x + 3}ZM{x + 11} {y + 8}H{x + 16}V{y + 20}H{x + 11}Z" for x, y, _ in HILL), "brown"))

scene("stonegrandpa", "Korea", "石頭爺爺", "濟州的石頭爺爺和橘子", "濟州民俗村、城邑民俗村、濟州石文化公園",
      bg("sky"),
      rect(0, 86, 100, 14, "leaf"),
      shape("M28 28H72Q79 42 71 57Q82 66 77 92H23Q18 66 29 57Q21 42 28 28Z", "roof"),
      shape("M31 24Q32 5 50 5Q68 5 69 24Z", "roof"), line("M27 24H73", 8, "roof"),
      line("M32 30H68", 2, "brown"),
      oval(38.5, 39, 7, 5.5, "cream"), oval(61.5, 39, 7, 5.5, "cream"),
      oval(39.5, 39.5, 3, 3, "roof"), oval(60.5, 39.5, 3, 3, "roof"),
      shape("M47 37H53Q58 50 50 50Q42 50 47 37Z", "cream"), line("M41 57H59", 3, "cream"),
      line("M27 68Q36 74 50 71", 5, "cream"), line("M73 78Q64 85 50 82", 5, "cream"),
      *[oval(x, y, 1.8, 1.8, "brown") for x, y in ((44, 14), (57, 18), (62, 67), (36, 86), (66, 90))],
      oval(88, 86, 9, 8, "orange"), shape("M88 79Q91 70 100 73Q97 81 88 79Z", "green"))

scene("crater", "Korea", "火山口與海", "海邊的火山口和日出", "濟州城山日出峰、松岳山、牛島",
      bg("orange"),
      oval(18, 26, 11, 11, "yellow"),
      rect(0, 72, 100, 28, "night"),
      shape("M2 78Q16 60 24 40L30 34L37 38L44 31L52 35L60 30L68 35L76 32L84 40L94 78Z", "green"),
      oval(55, 44, 25, 6.5, "leaf"),
      shape("M2 78Q10 68 15 60L26 66L35 57L46 66L56 58L67 66L77 57L89 60L94 78Z", "roof"),
      line("M10 88H28M46 92H68M78 86H92", 3, "sky"))

scene("tomb", "Korea", "草丘古墳", "草地上圓圓的古墳", "慶州大陵苑、天馬塚、公州武寧王陵",
      bg("sky"),
      shape("M46 84C52 48 66 34 80 34C94 34 106 48 114 84Z", "leaf"), shape("M-22 84C-16 52 -4 40 8 40C22 40 32 54 38 84Z", "leaf"),
      rect(0, 80, 100, 20, "leaf"),
      shape("M4 86C10 40 28 20 48 20C68 20 86 40 92 86Z", "green"),
      *[oval(x, 86, 6, 5, "cream") for x in (8, 20, 76, 88)],
      shape("M30 90V62H66V90Z", "roof"), shape("M25 64L29 55H67L71 64Z", "cream"), rect(40, 68, 16, 22, "brown"),
      rect(24, 88, 48, 5, "cream"), rect(18, 93, 60, 5, "cream"))


# ---------- 預覽 ----------

GROUPS = (("Japan", "日本"), ("Korea", "韓國其他城市"))


def svg(pieces):
    from build import svg_piece
    return '<svg viewBox="0 0 100 100">' + "".join(svg_piece(*p) for p in pieces) + "</svg>"


def page(dark):
    body = ""
    for file, title in GROUPS:
        keys = [k for k in SCENES if FILES[k] == file]
        body += f"<h2>{title} {len(keys)} 種</h2><div class='grid'>"
        for k in keys:
            art = svg(SCENES[k])
            body += (f'<div class="cell"><div class="card"><div class="art">{art}</div><b>{NAMES[k]}</b><i>{k}</i></div>'
                     f'<div class="side"><div class="t64">{art}</div><div class="t44">{art}</div></div>'
                     f'<p>適用：{PLACES[k]}</p></div>')
        body += "</div>"
    paper, card, ink, sub = ("#000", "#1C1C1E", "#F2F2F2", "#A0A0A6") if dark else ("#F7F4EE", "#fff", "#1D1D1F", "#66666D")
    return f"""<!doctype html><meta charset="utf-8"><style>
body{{margin:0;padding:20px;background:{paper};color:{ink};font-family:"Microsoft JhengHei",sans-serif;width:1160px}}
h2{{font-size:16px;margin:0 0 10px}} .grid+h2{{margin-top:24px}}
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
    from build import CHROME
    tmp = HERE / "_tmp_jpkr.html"  # 跟別國的腳本分開，才不會互相蓋掉
    tmp.write_text(html, "utf8")
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--force-device-scale-factor={scale}",
                    f"--window-size={w},{h}", f"--screenshot={png}", tmp.as_uri()], check=True, capture_output=True)
    tmp.unlink()


# ---------- 比對字 ----------

# 站名裡有這些字就用這張圖。接的時候地標自己的圖（scenes_l*.py）要先比，同時比中好幾個就用字最長的。
WORDS = {
    "torii": ["鳥居", "神社", "稻荷", "八幡宮", "出雲大社", "八坂神社", "Torii", "Jinja", "Shinto Shrine", "Inari", "稲荷", "八幡宮前", "신사"],
    "pagoda": ["五重塔", "三重塔", "東寺", "醍醐寺", "日本寺院", "Five-storied Pagoda", "Five-Story Pagoda", "To-ji", "Toji Temple", "Daigo-ji", "五重の塔"],
    "jcastle": ["姬路城", "松本城", "彥根城", "松山城", "高知城", "日本城", "天守閣", "Himeji Castle", "Matsumoto Castle", "Hikone Castle", "姫路城", "彦根城", "天守"],
    "fuji": ["富士山", "河口湖", "山中湖", "蘆之湖", "富士五湖", "羊蹄山", "Mount Fuji", "Mt. Fuji", "Mt Fuji", "Lake Kawaguchi", "Kawaguchiko", "Lake Ashi", "芦ノ湖"],
    "onsen": ["溫泉", "露天風呂", "泡湯", "湯屋", "錢湯", "Onsen", "Hot Spring Bath", "温泉", "銭湯", "온천"],
    "sushi": ["壽司", "握壽司", "迴轉壽司", "築地場外", "藏壽司", "壽司郎", "Sushi", "Tsukiji", "Sushiro", "寿司", "すし", "鮨", "築地場外市場", "스시", "초밥"],
    "ramen": ["拉麵", "拉麵橫丁", "沾麵", "豚骨", "一蘭", "一風堂", "Ramen", "Tsukemen", "Ichiran", "Ippudo", "ラーメン", "らーめん", "つけ麺", "中華そば", "라멘"],
    "izakaya": ["居酒屋", "回憶橫丁", "橫丁", "黃金街", "先斗町", "Izakaya", "Yokocho", "Omoide Yokocho", "Golden Gai", "横丁", "思い出横丁", "酒場", "이자카야"],
    "bamboo": ["竹林", "嵐山竹林", "報國寺", "竹之庭", "Bamboo Grove", "Bamboo Forest", "Arashiyama Bamboo", "竹林の小径", "竹林の道", "죽녹원", "대나무숲"],
    "sakura": ["櫻花", "賞櫻", "夜櫻", "目黑川", "千鳥淵", "哲學之道", "上野恩賜公園", "Sakura", "Cherry Blossom", "Meguro River", "Philosopher's Path", "目黒川", "哲学の道", "お花見", "벚꽃"],
    "lattice": ["東京鐵塔", "東京塔", "东京塔", "東京タワー", "Tokyo Tower", "도쿄타워"],
    "matcha": ["抹茶", "和菓子", "宇治茶", "茶道體驗", "茶道体験", "中村藤吉", "辻利", "Matcha", "Wagashi", "Uji Tea", "Tea Ceremony", "甘味処", "お抹茶"],
    "okonomi": ["大阪燒", "御好燒", "廣島燒", "文字燒", "鐵板燒", "Okonomiyaki", "Monjayaki", "Monja", "Teppanyaki", "お好み焼き", "お好み焼", "もんじゃ", "鉄板焼"],
    "snow": ["合掌村", "合掌造", "白川鄉", "白川乡", "五箇山", "飛驒之里", "飛驒民俗村", "Shirakawa-go", "Shirakawago", "Gokayama", "Gassho", "白川郷", "飛騨の里"],
    "deer": ["奈良公園", "奈良公园", "奈良的鹿", "餵鹿", "小鹿公園", "Nara Park", "Nara Deer", "鹿せんべい", "나라공원"],
    "canal": ["小樽運河", "小樽运河", "金森紅磚倉庫", "金森倉庫", "運河倉庫", "Otaru Canal", "Kanemori", "Red Brick Warehouse", "金森赤レンガ", "赤レンガ倉庫", "오타루 운하"],
    "seaside": ["海雲臺海灘", "海雲台海灘", "海云台海滩", "廣安里", "廣安里海灘", "松島海水浴場", "松亭海水浴場", "Haeundae Beach", "Gwangalli", "Gwangan Beach", "Songjeong Beach", "해운대해수욕장", "해운대 해수욕장", "광안리"],
    "hillhouse": ["甘川洞", "甘川文化村", "東皮郎", "梨花洞壁畫村", "Gamcheon", "Dongpirang", "Ihwa Mural", "감천문화마을", "동피랑"],
    "stonegrandpa": ["石頭爺爺", "石头爷爷", "石爺爺", "多爾哈魯邦", "濟州石文化公園", "濟州民俗村", "城邑民俗村", "Dol hareubang", "Dolhareubang", "Jeju Stone Park", "돌하르방", "제주돌문화공원"],
    "crater": ["城山日出峰", "城山日出", "松岳山", "山房山", "Seongsan Ilchulbong", "Sunrise Peak", "Songaksan", "성산일출봉", "송악산"],
    "tomb": ["大陵苑", "天馬塚", "天马冢", "皇南大塚", "武寧王陵", "古墳", "Daereungwon", "Cheonmachong", "Tumuli Park", "Royal Tombs", "대릉원", "천마총", "무령왕릉"],
}


if __name__ == "__main__":
    from scenes import SCENES as SEOUL
    assert not set(SCENES) & set(SEOUL), "代號跟首爾的撞名"
    assert all(ink in INK for v in SCENES.values() for _, _, ink in v)
    shoot(page(False), HERE / "預覽-日韓-淺色.png", 1200, 910)
    shoot(page(True), HERE / "預覽-日韓-深色.png", 1200, 910)
    print(len(SCENES), "種")
