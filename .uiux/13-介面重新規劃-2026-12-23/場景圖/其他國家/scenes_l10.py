# L10 批：台北、基隆宜蘭、花蓮、台東、離島 26 個真的地標的場景圖座標。格式、顏色、函式都沿用上一層的 scenes.py（那份不改）。
# 跑法：python scenes_l10.py，重出 預覽-l10-淺色.png、預覽-l10-深色.png。還沒進 app。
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
NAMES = {}    # 地標的中文名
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


def n5(v): return round(v, 1)


def arch(x, w, top, bottom, ink):
    """圓拱的門窗，x 是左邊"""
    r = w / 2
    return shape(f"M{n(x)} {n(bottom)}V{n(top + r)}Q{n(x)} {n(top)} {n(x + r)} {n(top)}Q{n(x + w)} {n(top)} {n(x + w)} {n(top + r)}V{n(bottom)}Z", ink)


def gothic(x, w, top, bottom, ink):
    """尖拱的門窗"""
    r = w / 2
    return shape(f"M{n(x)} {n(bottom)}V{n(top + w * .8)}Q{n(x)} {n(top + w * .3)} {n(x + r)} {n(top)}Q{n(x + w)} {n(top + w * .3)} {n(x + w)} {n(top + w * .8)}V{n(bottom)}Z", ink)


def spike(cx, w, top, bottom, ink):
    """尖塔頂"""
    return shape(f"M{n(cx - w / 2)} {n(bottom)}L{n(cx)} {n(top)}L{n(cx + w / 2)} {n(bottom)}Z", ink)


def dome(cx, w, top, bottom, ink):
    """半圓偏高的圓頂"""
    r = w / 2
    h = bottom - top
    return shape(f"M{n(cx - r)} {n(bottom)}C{n(cx - r)} {n(bottom - h * .62)} {n(cx - r * .55)} {n(top)} {n(cx)} {n(top)}"
                 f"C{n(cx + r * .55)} {n(top)} {n(cx + r)} {n(bottom - h * .62)} {n(cx + r)} {n(bottom)}Z", ink)

# ---------- 台北（含新北） ----------

scene("l58_01", "L10", "白牆藍色八角屋頂的紀念堂和長階梯",
      bg("sky"),
      rect(0, 74, 100, 26, "green"),
      line("M50 12V6", 3, "yellow"), oval(50, 7, 3, 3, "yellow"),
      shape("M50 10Q55 23 73 29L71 34H29L27 29Q45 23 50 10Z", "night"),
      rect(33, 33, 34, 6, "cream"),
      shape("M34 38H66Q73 45 88 48L86 53H14L12 48Q27 45 34 38Z", "night"),
      line("M29 33H71M14 52H86", 1.8, "yellow"),
      shape("M20 53H80L84 76H16Z", "cream"),
      arch(41, 18, 57, 76, "roof"),
      rect(7, 74, 86, 8, "cream"), line("M7 82H93", 2, "orange"),
      shape("M35 74H65L78 100H22Z", "cream"), shape("M45 76H55L59 100H41Z", "night"),
      line("M33 80H43M57 80H67M30 86H42M58 86H70M27 92H41M59 92H73", 2, "orange"),
      oval(9, 92, 11, 6, "brick"), oval(91, 92, 11, 6, "brick"))
about("l58_01", "中正紀念堂", "中正紀念堂", "中正纪念堂", "自由廣場", "Chiang Kai-shek Memorial", "Liberty Square Taipei", "CKS Memorial Hall")

scene("l58_03", "L10", "從山上大石頭看出去的城市和高塔",
      bg("pink"),
      oval(24, 30, 12, 12, "yellow"),
      shape("M0 56Q20 44 40 54Q60 42 100 52V80H0Z", "purple"),
      line("M66 14V5", 2.4, "night"), rect(62, 13, 8, 7, "night"),
      *[shape(f"M57.5 {n(20 + i * 6.4)}H74.5L71.5 {n(26.8 + i * 6.4)}H60.5Z", "night") for i in range(6)],
      shape("M60 58H72L76 80H56Z", "night"),
      *[rect(x, y, w, 90 - y, c) for x, y, w, c in ((0, 60, 11, "night"), (12, 66, 10, "roof"), (23, 57, 10, "night"), (34, 65, 11, "roof"), (46, 61, 8, "night"),
                                                    (78, 62, 9, "roof"), (88, 55, 12, "night"))],
      *[rect(x, y, 3, 3, "yellow") for x, y in ((3, 64), (3, 70), (15, 70), (26, 62), (26, 68), (38, 69), (48, 66), (81, 66), (92, 60), (92, 66), (64.5, 64))],
      shape("M0 78Q30 70 52 80Q78 74 100 72V100H0Z", "green"),
      shape("M4 92Q2 76 16 71Q30 66 42 74Q52 80 50 92Z", "roof"), shape("M40 95Q42 83 54 82Q68 81 71 95Z", "brown"),
      line("M14 78Q22 73 32 76M49 88Q54 86 59 87", 2.6, "cream"),
      rect(0, 91, 100, 9, "green"))
about("l58_03", "象山看市景", "台北象山", "象山親山步道", "象山亲山步道", "象山夜景", "象山看夜景", "象山觀景", "象山六巨石", "象山登山步道", "Elephant Mountain Taipei", "Xiangshan Trail", "Elephant Mountain Trail")

scene("l58_05", "L10", "紅磚白條紋的八角樓",
      bg("sky"),
      shape("M12 32L36 16H64L88 32Z", "roof"),
      shape("M6 34L28 27V88L6 84Z", "brick"), shape("M94 34L72 27V88L94 84Z", "brick"),
      shape("M10 33V25L17 18L24 21V29Z", "brick"), shape("M90 33V25L83 18L76 21V29Z", "brick"),
      line("M9 25L17 17L25 21M91 25L83 17L75 21", 2.6, "cream"),
      rect(28, 26, 44, 62, "brick"), shape("M34 28V18L50 8L66 18V28Z", "brick"), line("M32 19L50 8L68 19", 3.4, "cream"),
      line("M28 29H72M28 40H34M66 40H72M28 48H72M28 57H34M66 57H72M28 66H34M66 66H72M28 75H34M66 75H72", 3, "cream"),
      line("M7 37L26 31M7 52L26 49M7 60L26 58M7 68L26 67M7 76L26 77M93 37L74 31M93 52L74 49M93 60L74 58M93 68L74 67M93 76L74 77", 2.8, "cream"),
      rect(45, 17, 10, 8, "night"),
      *[arch(x, 8, 33, 46, "night") for x in (36, 46, 56)],
      arch(41, 18, 57, 88, "cream"), arch(44, 12, 60, 88, "yellow"), line("M50 62V88", 2, "brown"),
      *[rect(x, y, 7, 9, "night") for x in (12.5, 80.5) for y in (39.5, 80 - 18)],
      rect(0, 87, 100, 13, "roof"), rect(38, 88, 24, 4, "cream"))
about("l58_05", "西門紅樓", "西門紅樓", "西门红楼", "紅樓劇場", "西門紅楼", "The Red House Taipei", "Ximen Red House", "Red House Theater")

scene("l58_06", "L10", "綠瓦黃牆的宮殿式博物館和白石階梯",
      bg("sky"),
      shape("M-2 60V30Q18 14 40 20Q66 6 84 22Q94 22 102 30V60Z", "leaf"),
      rect(0, 46, 100, 24, "yellow"), rect(0, 43, 100, 4, "green"),
      *[p for x in (12, 88) for p in (rect(x - 8, 38, 16, 12, "yellow"), shape(f"M{x} 27Q{x + 4} 34 {x + 13} 36L{x + 11} 40H{x - 11}L{x - 13} 36Q{x - 4} 34 {x} 27Z", "green"),
                                      line(f"M{x - 11} 40H{x + 11}", 1.8, "orange"))],
      rect(29, 34, 42, 30, "yellow"), rect(34, 36, 32, 8, "brick"),
      shape("M36 18H64Q68 28 81 31L79 36H21L19 31Q32 28 36 18Z", "green"), line("M36 18H64M21 36H79", 2.4, "orange"),
      *[rect(x, 37, 3, 7, "cream") for x in (40, 48.5, 57)],
      shape("M20 47H80Q84 54 92 55L90 58H10L8 55Q16 54 20 47Z", "green"), line("M10 58H90", 2, "orange"),
      # 白石平台：中間一個大拱門，兩邊階梯往上收
      rect(0, 64, 100, 28, "cream"), line("M0 65H100", 2.6, "orange"),
      shape("M33 92Q33 73 50 73Q67 73 67 92Z", "roof"), line("M30 92Q30 70 50 70Q70 70 70 92", 2, "orange"),
      *[line(f"M{n(27 - i * 3.6)} {n(70 + i * 5)}H{n(17 - i * 5)}M{n(73 + i * 3.6)} {n(70 + i * 5)}H{n(83 + i * 5)}", 2.4, "orange") for i in range(5)],
      rect(0, 91, 100, 9, "roof"), oval(3, 95, 12, 10, "green"), oval(97, 95, 12, 10, "green"))
about("l58_06", "國立故宮博物院", "國立故宮博物院", "国立故宫博物院", "台北故宮", "臺北故宮", "故宮北院", "National Palace Museum", "國立故宮", "国立故宮博物院", "국립고궁박물원")


def burst(cx, cy, r, ink, k=10, inner=.35, w=2.6):
    return line("".join(f"M{n(cx + r * inner * math.sin(i * 2 * math.pi / k))} {n(cy - r * inner * math.cos(i * 2 * math.pi / k))}"
                        f"L{n(cx + r * math.sin(i * 2 * math.pi / k))} {n(cy - r * math.cos(i * 2 * math.pi / k))}" for i in range(k)), w, ink)


scene("l58_07", "L10", "河邊疊起來的彩色貨櫃市集和煙火",
      bg("night"),
      burst(72, 22, 17, "orange", 12), burst(72, 22, 8, "yellow", 8), burst(28, 15, 9, "pink", 8),
      rect(12, 36, 42, 20, "brick"), rect(6, 56, 42, 22, "yellow"), rect(50, 56, 42, 22, "leaf"),
      line("M18 40V44M24 40V44M44 40V44M50 40V44", 2, "orange"),
      rect(17, 42, 32, 11, "yellow"), line("M28 42V53M38 42V53", 2, "brown"),
      rect(11, 62, 32, 16, "brown"), rect(55, 62, 32, 16, "brown"), rect(11, 70, 32, 8, "orange"), rect(55, 70, 32, 8, "orange"),
      line("M56 54V46M90 54V46M56 47H90", 2.2, "cream"),
      line("M54 38Q74 50 98 34", 1.8, "cream"), *[oval(x, y, 2.4, 2.4, "yellow") for x, y in ((62, 41.5), (70, 43.5), (78, 43), (86, 40.5), (94, 37))],
      rect(0, 78, 100, 5, "roof"), rect(0, 83, 100, 17, "sky"),
      line("M12 88H34M58 88H84M24 94H46M66 94H76", 2.6, "yellow"), line("M44 88H50M86 94H94M6 94H14", 2.4, "cream"))
about("l58_07", "大稻埕碼頭", "大稻埕碼頭", "大稻埕码头", "大稻埕貨櫃市集", "大稻埕河岸", "大稻埕煙火", "Dadaocheng Wharf", "Dadaocheng Pier")

scene("l58_08", "L10", "爬著藤蔓的老酒廠和高煙囪",
      bg("yellow"),
      shape("M80 8H90L93 84H77Z", "brick"), line("M79.5 20H90.5M79 32H91", 3, "cream"), rect(78, 6, 14, 5, "brown"),
      shape("M14 86V34L38 17L62 34V86Z", "roof"), line("M12 35L38 17L64 35", 4, "cream"),
      rect(33, 26, 10, 7, "yellow"),
      *[rect(x, y, 9, 10, "sky") for y in (39, 54) for x in (20, 33.5, 47)],
      *[line(f"M{x + 4.5} {y}V{y + 10}", 1.6, "roof") for y in (39, 54) for x in (20, 33.5, 47)],
      arch(30, 16, 69, 86, "brown"), arch(33, 10, 72, 86, "orange"),
      shape("M12 86V46Q18 42 19 52Q26 50 24 62Q32 62 28 74Q31 80 27 86Z", "green"),
      shape("M64 86V52Q56 50 57 60Q50 62 54 72Q49 78 52 86Z", "green"),
      oval(16, 56, 3, 3, "leaf"), oval(21, 68, 3, 3, "leaf"), oval(16, 77, 3, 3, "leaf"), oval(60, 66, 3, 3, "leaf"), oval(57, 78, 3, 3, "leaf"),
      rect(62, 66, 38, 22, "brick"), roof(58, 67, 46, 9, 7, "brown"), arch(70, 9, 72, 88, "night"), arch(85, 9, 72, 88, "night"),
      rect(0, 86, 100, 14, "leaf"), line("M8 94H34M52 94H88", 3, "green"))
about("l58_08", "華山 1914 文創園區", "華山1914", "華山 1914", "华山1914", "華山文創", "华山文创", "華山文化創意", "Huashan 1914", "Huashan Creative Park", "화산1914")

scene("l58_09", "L10", "冒著白煙的青綠色溫泉池",
      bg("green"),
      oval(14, 14, 24, 18, "leaf"), oval(88, 10, 22, 16, "leaf"), oval(50, 14, 22, 15, "green"),
      shape("M-2 48Q20 34 50 36Q82 34 102 46V84H-2Z", "roof"),
      shape("M4 58Q10 42 50 42Q92 42 96 58Q96 78 50 78Q6 78 4 58Z", "sky"),
      line("M14 64Q22 61 30 64M62 70Q72 66 84 69M34 73H50", 3, "leaf"),
      *[oval(x, y, r, r * .72, "orange") for x, y, r in ((9, 48, 5), (21, 43, 5), (80, 43, 5), (92, 49, 5))],
      # 往上飄的霧，水面上寬、上面細
      *[oval(x, y, rx, ry, "cream") for x, y, rx, ry in ((30, 57, 13, 4), (52, 60, 14, 4), (73, 57, 12, 4))],
      line("M30 56Q22 46 30 38T30 20", 6, "cream"), line("M52 58Q43 46 52 35T52 10", 7, "cream"), line("M73 56Q65 46 73 38T73 22", 6, "cream"),
      *[oval(x, y, rx, ry, c) for x, y, rx, ry, c in ((10, 80, 13, 9, "brown"), (32, 85, 14, 9, "roof"), (56, 83, 13, 9, "brown"), (77, 85, 13, 9, "roof"), (95, 79, 11, 9, "brown"))],
      rect(0, 88, 100, 12, "orange"), line("M0 82H100M0 91H100", 3, "cream"), *[rect(x, 78, 5, 22, "cream") for x in (5, 27, 49, 71, 92)])
about("l58_09", "北投地熱谷", "地熱谷", "地热谷", "北投溫泉", "北投温泉", "北投地獄谷", "Beitou Thermal Valley", "Beitou Hot Spring", "Hell Valley Beitou")

scene("l58_10", "L10", "夕陽下白色弧形塔柱的斜張橋",
      bg("orange"),
      oval(20, 48, 14, 14, "yellow"),
      rect(0, 66, 100, 34, "night"),
      # 從塔頂往兩邊拉的鋼索
      *[line(f"M{n(64 + i * .9)} {n(8 + i * 5)}L{n(4 + i * 12)} {n(62 - i * 1.6)}", 1.8, "cream") for i in range(5)],
      *[line(f"M{n(65 + i * 1.6)} {n(9 + i * 6)}L{n(101 - i * 5)} {n(61 - i * .6)}", 1.8, "cream") for i in range(3)],
      line("M-4 66Q44 47 104 62", 5.5, "cream"), line("M-4 70Q44 51 104 66", 2, "brick"),
      # 塔柱像船帆的桅杆：腳在右邊，往上彎向左邊
      shape("M60 3L67 5Q82 32 88 78H73Q76 34 60 3Z", "cream"), shape("M81 40Q86 58 88 78H81Q82 58 81 40Z", "sky"),
      rect(68, 77, 25, 6, "roof"),
      line("M10 74H32M16 81H28", 3, "yellow"),
      # 小船
      shape("M34 85H58L53 94H38Z", "cream"), line("M46 85V68", 2.4, "cream"), shape("M49 69V82H57Z", "brick"),
      line("M6 94H22M66 92H88", 2.6, "sky"))
about("l58_10", "淡水漁人碼頭情人橋", "淡水漁人碼頭", "淡水渔人码头", "淡水情人橋", "淡水情人桥", "漁人碼頭情人橋", "Tamsui Fisherman's Wharf", "Tamsui Lover's Bridge", "Lover's Bridge Tamsui", "淡水夕陽")

scene("l58_13", "L10", "像水簾一樣寬的瀑布和潭上的彩虹",
      bg("green"),
      oval(12, 8, 22, 14, "leaf"), oval(50, 4, 20, 12, "leaf"), oval(90, 9, 22, 14, "leaf"),
      shape("M-2 34L14 24L50 20L86 24L102 34V80H-2Z", "roof"),
      line("M0 44L12 40M0 56L10 53M2 67L10 65M100 44L90 40M100 56L91 53M98 67L91 65", 3, "brown"),
      # 馬蹄形的水簾
      shape("M12 32Q24 22 50 22Q76 22 88 32L92 72H8Z", "cream"),
      line("M20 34L17 68M32 30L30 64M44 28V66M57 28V62M69 30L71 67M80 34L84 66", 3.4, "sky"),
      line("M13 31Q26 21 50 21Q74 21 87 31", 3.4, "sky"),
      shape("M-2 74Q14 66 50 70Q86 66 102 74V102H-2Z", "sky"),
      *[oval(x, y, rx, 5, "cream") for x, y, rx in ((14, 73, 13), (34, 75, 14), (56, 74, 14), (77, 75, 13), (92, 73, 11))],
      line("M50 91Q58 62 97 60", 3.6, "brick"), line("M54 92Q62 66 97 64", 3.6, "yellow"), line("M58 93Q66 70 97 68", 3.6, "green"),
      line("M10 88H32M20 95H44", 3, "cream"))
about("l58_13", "十分瀑布", "十分瀑布", "Shifen Waterfall", "Shihfen Waterfall", "스펀폭포", "十份瀑布")

scene("l58_14", "L10", "海邊脖子細細、像女王側臉的岩石",
      bg("sky"),
      rect(0, 70, 100, 16, "night"), line("M4 76H18M80 75H96", 2.4, "sky"),
      shape("M-2 88Q18 78 40 82Q66 78 102 86V102H-2Z", "yellow"),
      # 細長的脖子，往下才散開
      shape("M14 102Q38 92 41 76Q42 68 39 58H60Q56 70 58 78Q62 92 88 102Z", "orange"), line("M47 70Q48 82 38 96M54 74Q56 86 68 97", 2.4, "yellow"),
      # 頭：往左上翹的髮髻，右邊是側臉（額頭、鼻子、嘴、下巴），只有輪廓，整顆都是坑坑疤疤的石頭
      shape("M25 3L31 6L36 14L48 16L60 20L68 28L70 36L78 44L73 47L76 51L72 54L74 58L71 65L62 68L55 66L42 66L36 54L26 44L17 34L13 22L17 10Z", "brown"),
      line("M40 20Q46 26 44 34Q50 42 47 52", 2.6, "brick"),
      *[oval(x, y, r, r * .85, "brick") for x, y, r in ((24, 13, 2.4), (21, 23, 2.8), (31, 21, 2.6), (27, 33, 2.8), (36, 30, 2.4), (36, 42, 2.6), (54, 25, 2.2),
                                                        (62, 31, 2.4), (54, 36, 2.6), (64, 42, 2.2), (57, 47, 2.4), (65, 52, 2), (56, 58, 2.4), (65, 61, 1.9))])
about("l58_14", "野柳女王頭", "野柳女王頭", "野柳女王头", "女王頭", "野柳地質公園", "野柳地质公园", "野柳", "Yehliu", "Queen's Head Rock", "예류")

scene("l58_15", "L10", "茶山上空的纜車車廂",
      bg("sky"),
      shape("M-2 74Q22 48 52 62Q78 42 102 58V102H-2Z", "green"),
      shape("M-2 88Q30 66 60 80Q84 72 102 78V102H-2Z", "leaf"),
      line("M-2 96Q30 74 62 88M20 102Q44 88 66 98M70 86Q86 80 102 86M74 97Q90 90 102 95", 3.6, "green"),
      # 後面的塔柱和另一台
      rect(84, 26, 5, 38, "roof"), line("M78 27H95", 4, "roof"),
      line("M-2 6L102 26", 2.6, "roof"),
      line("M68 20V28", 2.4, "roof"), shape("M62 28H74Q76 34 74 41H62Q60 34 62 28Z", "yellow"), rect(63, 31, 10, 5, "night"),
      # 主角車廂
      line("M34 13V26M28 13H40", 4, "roof"),
      shape("M17 26H51Q58 28 59 44Q59 62 52 68H16Q9 62 9 44Q10 28 17 26Z", "cream"),
      shape("M18 32H32V50H14Q14 36 18 32Z", "night"), shape("M50 32H36V50H54Q54 36 50 32Z", "night"),
      line("M20 46L27 35M41 46L48 35", 2.6, "sky"),
      rect(10, 53, 48, 6, "green"), rect(15, 66, 38, 4, "brown"), line("M34 28V66", 2.4, "roof"))
about("l58_15", "貓空纜車", "貓空纜車", "猫空缆车", "貓纜", "Maokong Gondola", "マオコンロープウェイ", "마오콩 곤돌라")

scene("l58_16", "L10", "高山草原上一頭長著彎角的水牛，後面是火山",
      bg("sky"),
      oval(20, 14, 13, 4.4, "cream"), oval(29, 11, 9, 4.4, "cream"),
      shape("M-2 54L22 30Q28 26 34 30L48 44L66 24Q71 20 77 24L102 50V70H-2Z", "purple"),
      shape("M-2 56Q28 44 58 54Q82 46 102 52V102H-2Z", "leaf"), shape("M-2 80Q40 68 102 82V102H-2Z", "green"),
      # 水牛：遠側的腳先畫
      line("M36 66V84M69 66V84", 6.4, "brown"),
      shape("M27 46Q38 38 52 41Q70 38 78 47Q83 56 80 68Q70 74 54 72Q40 75 30 69Q22 58 27 46Z", "roof"),
      line("M43 68V87M76 64V87", 7.4, "roof"), line("M43 87.5V88.5M76 87.5V88.5", 7.4, "brown"),
      line("M80 50Q88 56 86 70", 2.6, "roof"), oval(86, 72, 2.4, 3.6, "brown"),
      shape("M36 44Q28 38 20 42Q12 46 11 58Q9 66 15 68Q21 69 25 62Q34 62 38 56Z", "roof"),
      oval(14, 64, 5.4, 4.6, "pink"), oval(12.4, 63.4, 1.2, 1.4, "brown"), oval(20, 51, 2, 2, "cream"),
      shape("M31 47L42 49Q39 55 32 53Z", "brown"),
      line("M27 43Q44 40 46 24M22 42Q10 38 14 24", 5, "cream"),
      # 芒草
      *[p for x, y in ((8, 100), (20, 102), (58, 101), (90, 100)) for p in (
          line(f"M{x} {y}Q{x} {y - 12} {x - 4} {y - 17}M{x + 3} {y}Q{x + 4} {y - 11} {x + 8} {y - 15}", 1.8, "leaf"),
          line(f"M{x - 4} {y - 17}Q{x - 6} {y - 20} {x - 9} {y - 20}M{x + 8} {y - 15}Q{x + 10} {y - 18} {x + 13} {y - 18}", 3.4, "cream"))])
about("l58_16", "陽明山擎天崗", "陽明山", "阳明山", "擎天崗", "擎天岗", "陽明山國家公園", "擎天崗大草原", "Yangmingshan", "Yangmingshan National Park", "Qingtiangang", "양밍산")

# ---------- 基隆・宜蘭 ----------


def shophouse(x, w, top, ink, win, shutter="cream"):
    out = [rect(x, top, w, 68 - top, ink), rect(x, top, w, 3, shutter)]
    y = top + 7
    while y < 54:
        out += [rect(n5(x + w * .16), y, n5(w * .26), 6, win), rect(n5(x + w * .58), y, n5(w * .26), 6, win)]
        y += 11
    return out + [rect(n5(x + w * .2), 59, n5(w * .6), 9, "brown")]


scene("l59_01", "L10", "漁港邊一整排彩色房子和漁船",
      bg("sky"),
      shape("M-2 40V10Q24 2 48 18Q78 14 102 28V60H-2Z", "green"),
      *shophouse(0, 17, 30, "pink", "night"), *shophouse(17, 16, 22, "yellow", "brick"), *shophouse(33, 17, 32, "brick", "yellow"), *shophouse(50, 16, 20, "leaf", "night"),
      *shophouse(66, 17, 28, "orange", "night"), *shophouse(83, 17, 24, "purple", "yellow"),
      rect(0, 68, 100, 4, "cream"), rect(0, 72, 100, 28, "night"),
      # 房子的顏色映在水面上
      *[line(f"M{x + 2.5} 76H{x + w - 2.5}M{x + 4} 82H{x + w - 4}M{x + 2.5} 98H{x + w - 4}", 3, c) for x, w, c in (
          (0, 17, "pink"), (17, 16, "yellow"), (33, 17, "brick"), (50, 16, "leaf"), (66, 17, "orange"), (83, 17, "purple"))],
      # 漁船
      shape("M18 80H80L87 75L79 94H26Z", "cream"), line("M20 85.5H82", 3, "sky"),
      rect(30, 69, 20, 12, "cream"), rect(28, 66, 24, 4, "brick"), rect(33, 72, 5, 5, "night"), rect(42, 72, 5, 5, "night"),
      line("M62 80V56M62 58L76 78", 2.4, "cream"))
about("l59_01", "正濱漁港彩色屋", "正濱漁港", "正滨渔港", "正濱彩色屋", "正濱漁港彩色屋", "基隆彩色屋", "Zhengbin Fishing Harbor", "Zhengbin Port", "Zhengbin Harbour")

scene("l59_02", "L10", "斜斜從地面冒出來的石頭色三角建築",
      bg("yellow"),
      shape("M-2 52Q18 26 44 38Q74 18 102 40V64H-2Z", "green"),
      # 往左上翹起的楔形
      shape("M14 62L25 12L94 62Z", "roof"),
      shape("M14 62L25 12L37 20.7L28 62Z", "sky"), line("M20 38L33 40M17 50L30 52", 1.8, "night"), line("M26 14L19 62", 1.8, "night"),
      shape("M54 33L66 41.7L61 62H47Z", "sky"), line("M60 38L54 62", 1.8, "night"),
      *[line(f"M{a} {b}L{c} {d}", 3, k) for a, b, c, d, k in ((40, 30, 45, 34, "cream"), (37, 41, 43, 41, "orange"), (35, 52, 41, 52, "cream"), (44, 47, 46, 47, "orange"),
                                                              (70, 49, 75, 53, "cream"), (68, 56, 73, 56, "orange"), (79, 58, 82, 58, "cream"))],
      rect(0, 62, 100, 5, "leaf"),
      rect(0, 67, 100, 33, "sky"),
      shape("M16 67H92L40 90L27 98Z", "roof"), shape("M16 67H29L36 92L27 98Z", "night"),
      line("M8 74H34M46 79H80M20 86H40M58 90H74", 2.6, "cream"),
      line("M88 100V82M93 100V78M97 100V84M4 100V86M9 100V82", 2.6, "green"))
about("l59_02", "蘭陽博物館", "蘭陽博物館", "兰阳博物馆", "Lanyang Museum", "蘭陽博物馆", "란양박물관")

scene("l59_03", "L10", "海上像烏龜的島和日出",
      bg("orange"),
      oval(76, 28, 14, 14, "yellow"), line("M6 14H30M20 21H42", 4, "cream"),
      rect(0, 60, 100, 40, "sky"),
      # 龜頭在左、龜甲在中間、尾巴在右
      shape("M4 62Q0 56 3 48Q8 38 18 39Q27 41 28 52Q32 50 35 44Q44 26 57 25Q70 28 78 45Q83 54 90 57L100 62Z", "green"),
      line("M37 48Q57 41 77 48M46 34Q57 30 68 34M50 32L46 44M64 32L68 44M47 45L42 58M57 44V58M67 45L72 58", 2.4, "leaf"),
      shape("M4 62Q0 56 3 48L9 53L14 49L20 55L26 52L28 62Z", "brown"),
      shape("M0 62H100V66Q80 70 50 66Q22 72 0 66Z", "leaf"),
      line("M60 74H86M66 81H80M8 78H22M44 92H58M80 92H94", 3, "cream"),
      shape("M20 84H46L41 93H25Z", "brick"), rect(28, 77, 11, 7, "cream"), rect(30, 79, 7, 3, "night"))
about("l59_03", "龜山島", "龜山島", "龟山岛", "龜山島賞鯨", "龜山島牛奶海", "Guishan Island", "Turtle Island Yilan", "Kueishan Island", "구이산섬")

# ---------- 花蓮 ----------

scene("l60_01", "L10", "兩面大理石峭壁夾著一條溪，山壁上有公路洞口",
      bg("sky"),
      shape("M28 34L46 14L56 24L76 8V60H28Z", "green"), line("M46 22L52 40M66 24L60 42", 3, "leaf"),
      shape("M-2 -2H34L42 26L36 50L48 102H-2Z", "roof"),
      shape("M102 -2H70L60 26L67 50L56 74L62 102H102Z", "cream"),
      # 右邊峭壁的切面和紋理
      shape("M102 -2H88L80 22L88 48L78 76L84 102H102Z", "purple"),
      line("M71 10L80 15M64 28L76 34M69 50L82 56M61 76L74 81", 3.2, "roof"), line("M93 10L102 14M89 32L102 38M94 58L102 62M87 84L102 90", 3.2, "cream"),
      line("M-2 8Q12 2 18 12T36 14M-2 24Q12 16 20 26T36 28M-2 84Q12 76 20 84T42 84M-2 98Q12 90 22 97", 3.6, "cream"),
      # 鑿在山壁裡的路
      shape("M-2 42L35 47V65L-2 70Z", "brown"), line("M-2 69L40 63", 4.4, "orange"),
      *[shape(f"M{x} 42H{x + 7}L{x + 5} 69H{x + 2}Z", "roof") for x in (7, 22)],
      shape("M44 60H63Q54 76 66 102H40Q50 78 44 60Z", "sky"), line("M53 66Q50 82 54 97", 3, "cream"))
about("l60_01", "太魯閣峽谷", "太魯閣國家公園", "太魯閣峽谷", "太鲁阁国家公园", "太鲁阁峡谷", "燕子口步道", "九曲洞", "Taroko Gorge", "Taroko National Park", "タロコ渓谷", "타이루거")

scene("l60_02", "L10", "一層一層直落海裡的高山斷崖",
      bg("cream"),
      rect(0, 58, 100, 42, "sky"),
      shape("M40 60L52 38L62 32L76 60Z", "sky"),
      shape("M20 62L36 22L46 16L54 30L60 34L72 62Z", "leaf"),
      shape("M-2 -2H16L28 12L36 14L44 36L50 42L58 74H-2Z", "green"),
      shape("M36 14L44 36L50 42L58 74H46L42 54L34 42Z", "roof"),
      shape("M46 16L54 30L60 34L72 62H64L56 46L50 40Z", "roof"),
      line("M8 14L16 40M20 24L30 54M4 40L12 62", 3, "leaf"),
      # 岸邊的淺水、深水
      shape("M-2 74H58Q74 70 80 60H102V84Q60 96 -2 92Z", "sky"),
      shape("M102 76Q64 94 -2 88V102H102Z", "night"),
      line("M-2 76Q30 80 58 75Q70 70 76 62", 4, "cream"),
      line("M78 70H92M66 80H80M20 95H40M60 94H84", 2.6, "leaf"),
      oval(84, 20, 9, 9, "orange"))
about("l60_02", "清水斷崖", "清水斷崖", "清水断崖", "崇德礫石灘", "崇德步道", "匯德步道", "Qingshui Cliff", "Chingshui Cliff", "칭수이 단애")

scene("l60_03", "L10", "彎月形的礫石海灘和遠山",
      bg("sky"),
      oval(18, 14, 13, 5, "cream"), oval(28, 11, 10, 5, "cream"),
      shape("M20 46L42 22L54 30L70 12L86 26L102 18V48H20Z", "green"), shape("M44 46L60 32L72 38L86 28L102 36V48H44Z", "leaf"),
      rect(0, 45, 100, 55, "night"),
      line("M6 54H22M30 51H44M8 66H18", 2.6, "sky"),
      # 彎月形的灘，越近的石頭越大
      shape("M102 46Q56 46 38 62Q22 78 34 102H102Z", "cream"),
      line("M100 45Q54 46 35 61Q17 78 29 102", 7, "sky"), line("M100 47Q58 48 40 62Q23 78 35 102", 3, "cream"),
      shape("M102 54Q88 58 84 70Q80 84 90 102H102Z", "green"),
      *[oval(x, y, r, r * .7, c) for x, y, r, c in (
          (42, 96, 6, "roof"), (56, 97, 6.4, "brown"), (70, 96, 6, "roof"), (82, 97, 5, "purple"),
          (37, 86, 4.6, "purple"), (48, 87, 5, "roof"), (60, 87, 4.8, "roof"), (72, 86, 5, "brown"),
          (36, 77, 3.6, "roof"), (45, 78, 3.8, "brown"), (55, 78, 3.6, "purple"), (65, 77, 3.8, "roof"), (75, 77, 3.4, "roof"),
          (43, 70, 2.8, "roof"), (52, 70, 2.8, "roof"), (61, 69, 2.8, "brown"), (70, 69, 2.6, "roof"), (78, 68, 2.4, "purple"),
          (51, 63, 2.1, "brown"), (59, 62, 2.1, "roof"), (68, 62, 2, "roof"), (77, 61, 1.9, "roof"), (64, 56, 1.6, "roof"), (74, 55.5, 1.6, "brown"), (84, 54, 1.5, "roof"))])
about("l60_03", "七星潭", "七星潭", "Qixingtan", "Chihsing Tan", "Chisingtan", "치싱탄")

# ---------- 台東（含綠島蘭嶼） ----------

scene("l61_01", "L10", "稻田中間的筆直小路和一棵大樹",
      bg("sky"),
      oval(16, 15, 9, 9, "yellow"),
      shape("M-2 50V36Q16 24 32 34Q50 20 70 32Q88 24 102 34V50H-2Z", "purple"),
      rect(0, 46, 100, 54, "leaf"),
      line("M-2 54H34M-2 62H28M-2 72H20M-2 84H12M60 54H102M66 62H102M72 72H102M80 84H102", 3.4, "yellow"),
      shape("M42 46H47L70 102H6Z", "roof"), line("M41.5 47L7 102M47.5 47L69 102", 3, "cream"),
      line("M44.4 53V58M43 65V73M41 82V94", 2.4, "yellow"),
      # 路邊的茄苳樹：樹幹斜斜的，樹葉一層一層往路上伸
      oval(79, 81, 15, 3.2, "green"),
      line("M80 80Q80 66 76 56", 6, "brown"), line("M76 57L62 42M76 57L76 34M77 60L91 44", 4, "brown"),
      oval(61, 38, 14, 8, "green"), oval(74, 25, 17, 11, "green"), oval(90, 38, 12, 8, "green"), oval(84, 16, 11, 7, "green"),
      oval(70, 21, 7, 3, "leaf"), oval(57, 35, 5, 2.4, "leaf"), oval(91, 35, 5, 2.4, "leaf"))
about("l61_01", "伯朗大道", "伯朗大道", "金城武樹", "金城武树", "池上稻田", "Mr. Brown Avenue", "Brown Avenue Chishang", "Takeshi Kaneshiro Tree")

scene("l61_02", "L10", "像波浪一樣的拱橋通往小島",
      bg("yellow"),
      oval(64, 15, 10, 10, "orange"),
      rect(0, 48, 100, 52, "sky"),
      # 島和三塊大石
      shape("M0 54Q2 42 6 40L8 27L14 24L17 36L20 22L27 19L30 34L34 28L39 31L41 42Q46 46 48 54Z", "green"),
      shape("M6 40L8 27L14 24L17 36L20 22L27 19L30 34L34 28L39 31L41 42Z", "roof"),
      # 橋墩在兩拱中間，越靠近越大
      shape("M33 52H39V66H33Z", "roof"), shape("M46 56H55L56 77H45Z", "roof"), shape("M67 62H81L83 100H65Z", "roof"),
      line("M20 55Q27 42 36 55Q42 36 50 59Q60 28 74 66Q86 26 106 44", 8, "brick"),
      line("M20 51.5Q27 38.5 36 51.5Q42 32 50 55Q60 23 74 61Q86 21 106 39", 3, "cream"),
      shape("M-2 102V88Q12 82 26 90L34 102Z", "brown"), shape("M54 102Q62 90 80 92Q94 88 102 91V102Z", "brown"),
      line("M4 62H22M8 72H30M4 80H16M40 86H56M38 95H48M88 66H98M90 78H98", 3, "cream"))
about("l61_02", "三仙台", "三仙台", "三仙台八拱橋", "三仙臺", "Sanxiantai", "Sansiantai", "산셴타이")

scene("l61_03", "L10", "海邊鐵軌上的列車和紅色欄杆",
      bg("sky"),
      rect(0, 28, 100, 50, "night"), line("M8 36H28M36 42H50M4 46H20", 2.6, "sky"),
      shape("M54 44Q66 26 84 20Q92 16 102 4V60H54Z", "green"), line("M72 34L80 27M88 30L94 22", 3, "leaf"),
      # 月台和鐵軌
      shape("M-2 72L40 56H102V102H-2Z", "roof"),
      line("M36 82L10 102M60 82L48 102", 3, "cream"), line("M28 90H58M20 97H54", 3, "brown"),
      # 靠海那邊的紅欄杆
      line("M-2 62L36 48M-2 72L36 57", 3.6, "brick"), line("M4 60V74M15 56V70M26 52V65", 3.6, "brick"),
      # 列車：車頭朝左下，車身往右後方縮小
      shape("M34 48Q34 39 42 38L102 24V36L62 50Z", "brown"),
      shape("M61 46L102 32V62L61 82Z", "yellow"), shape("M61 65L102 48V54L61 73Z", "orange"),
      *[shape(f"M{a} {n(49.5 - (a - 61) * .34)}L{b} {n(49.5 - (b - 61) * .34)}V{n(61 - (b - 61) * .4)}L{a} {n(61 - (a - 61) * .4)}Z", "night") for a, b in ((66, 75), (79, 87), (91, 98))],
      shape("M33 52Q33 44 41 44H56Q63 44 63 52V83H33Z", "yellow"), rect(33, 64, 30, 9, "orange"),
      shape("M37 50H46.5V62H37ZM49.5 50H59V62H49.5Z", "night"), oval(39, 78, 3, 3, "cream"), oval(57, 78, 3, 3, "cream"), rect(35, 82, 27, 5, "brown"),
      shape("M70 102Q78 84 102 78V102Z", "green"), oval(92, 88, 8, 6, "leaf"))
about("l61_03", "多良車站", "多良車站", "多良车站", "多良火車站", "多良觀光車站", "Duoliang Station", "Duoliang Railway Station", "Taitung Duoliang")

scene("l61_05", "L10", "海邊草坡上的白色燈塔",
      bg("night"),
      shape("M50 21L102 6V34Z", "yellow"), shape("M42 21L-2 10V30Z", "yellow"),
      rect(0, 70, 100, 30, "sky"),
      shape("M-2 76Q22 60 52 66Q80 66 88 80Q80 88 50 88Q20 90 -2 88Z", "green"),
      shape("M40 34H54L58 74H36Z", "cream"), shape("M49 34H54L58 74H50Z", "sky"),
      rect(37, 30, 20, 4.5, "cream"), rect(41, 16, 12, 14, "yellow"), line("M47 16V30", 1.8, "roof"), dome(47, 16, 7, 17, "cream"), line("M47 8V4", 2.2, "cream"),
      rect(44, 44, 4, 6, "roof"), rect(43.5, 57, 4, 6, "roof"),
      rect(57, 62, 22, 13, "cream"), rect(55, 60, 26, 3.4, "leaf"), rect(61, 66, 4, 9, "roof"), rect(69, 66, 4, 9, "roof"),
      oval(12, 90, 12, 6, "brown"), oval(34, 93, 10, 5, "roof"), oval(84, 88, 9, 5, "brown"),
      line("M50 93H70M62 98H84M2 99H20", 2.8, "cream"),
      *[oval(x, y, 1.6, 1.6, "cream") for x, y in ((14, 44), (28, 52), (72, 46), (88, 52), (16, 58))])
about("l61_05", "綠島燈塔", "綠島燈塔", "绿岛灯塔", "台東綠島", "綠島環島", "Green Island Lighthouse", "Lyudao Lighthouse", "Green Island Taiwan")

scene("l61_06", "L10", "兩頭高高翹起的紅白黑拼板舟",
      bg("orange"),
      oval(74, 16, 9, 9, "yellow"),
      rect(0, 46, 100, 56, "sky"),
      shape("M42 47L49 28L57 19L64 29L72 47Z", "green"), line("M56 27L53 39M62 33L64 42", 2.6, "leaf"),
      line("M74 52H82M30 51H40", 2.4, "cream"),
      # 船底平、兩頭幾乎直直翹起來，靠近的左邊比較高
      shape("M9 6Q14 40 30 53Q40 60 56 60Q72 60 80 53Q90 45 94 24Q97 52 91 74Q88 84 80 85L22 90Q13 90 10 82Q2 48 9 6Z", "cream"),
      shape("M6.4 66Q24 78 52 77Q78 76 94.4 62Q93 70 91 75Q88 84 80 85L22 90Q13 90 10 82Q8 74 6.4 66Z", "brick"),
      line("M9 6Q14 40 30 53Q40 60 56 60Q72 60 80 53Q90 45 94 24", 3.4, "brick"),
      line("M7 61Q24 72.5 52 71.5Q78 70.5 94 57", 2.6, "brown"),
      # 船頭一圈一圈的圖案
      oval(18, 54, 5.6, 5.6, "brown"), oval(18, 54, 3.7, 3.7, "cream"), oval(18, 54, 1.8, 1.8, "brick"),
      # 靠在船舷上的槳
      line("M46 72L64 40M58 72L76 42", 2.4, "brown"),
      shape("M-2 86Q14 80 30 85T62 85T102 81V102H-2Z", "night"), line("M10 93H32M48 93H70M80 91H94M24 98H44", 2.6, "sky"))
about("l61_06", "蘭嶼拼板舟", "蘭嶼", "兰屿", "拼板舟", "蘭嶼飛魚", "Orchid Island", "Lanyu", "란위섬")

# ---------- 離島 ----------


def heart(cx, cy, k, t=0):
    pts = []
    for i in range(0, 360, 12):
        a = math.radians(i)
        x, y = 16 * math.sin(a) ** 3, -(13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a))
        c, s = math.cos(math.radians(t)), math.sin(math.radians(t))
        pts.append(f"{n(cx + k * (x * c - y * s))} {n(cy + k * (x * s + y * c))}")
    return "M" + "L".join(pts + pts[:1]) + "Z"


# 兩顆心都橫躺、尖端朝右，左邊那顆的尖端就是右邊那顆的凹口
HEART_L, HEART_R = heart(31, 35, 1.36, -72), heart(61.3, 44.9, 1.72, -72)


def wall(d, gap=4.6):
    """沿著線每隔一樣的距離放一顆石頭，路徑只收 M L Q C Z"""
    cur, pts = None, []
    for cmd, nums in re.findall(r"([MLQC])([^MLQCZ]*)", d):
        v = [float(t) for t in nums.split()]
        ctrl = list(zip(v[::2], v[1::2]))
        if cmd != "M":
            p = [cur] + ctrl
            for i in range(1, 61):
                q, t = p, i / 60
                while len(q) > 1:
                    q = [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t) for a, b in zip(q, q[1:])]
                pts.append(q[0])
        else:
            pts.append(ctrl[0])
        cur = ctrl[-1]
    kept = [pts[0]]
    for x, y in pts:
        if math.hypot(x - kept[-1][0], y - kept[-1][1]) >= gap:
            kept.append((x, y))
    return [oval(round(x, 1), round(y, 1), 3.2 if i % 2 else 2.9, 2.7 if i % 2 else 3, "brown" if i % 3 == 0 else "roof") for i, (x, y) in enumerate(kept)]


scene("l62_01", "L10", "海裡用石頭圍成的兩顆心",
      bg("sky"),
      shape("M44 -2H102V20Q88 8 70 10Q54 10 44 -2Z", "night"), line("M42 -2Q54 14 70 13Q88 12 102 24", 3, "cream"),
      shape(HEART_R, "leaf"), shape(HEART_L, "leaf"),
      line("M71 30Q79 34 82 43M52 62H62M30 24Q36 26 39 31", 3, "cream"),
      *wall("M20 19L-4 8"), *wall("M22 56Q22 78 36 104"),
      *wall(HEART_R), *wall(HEART_L),
      line("M48 86H72M58 94H84M4 66H14M6 86H18", 3, "cream"))
about("l62_01", "雙心石滬", "雙心石滬", "双心石沪", "澎湖石滬", "七美雙心", "Twin Hearts Stone Weir", "Double Heart Stone Weir", "Twin-Heart Fish Trap", "쌍심석호")

scene("l62_02", "L10", "白色大拱門後面是筆直的跨海公路",
      bg("sky"),
      oval(14, 14, 11, 4.5, "cream"), oval(88, 20, 11, 4.5, "cream"),
      rect(0, 54, 100, 20, "night"), line("M2 60H14M86 60H98M6 67H18", 2.4, "sky"),
      shape("M-2 76Q10 70 24 74V102H-2ZM102 76Q90 70 76 74V102H102Z", "green"),
      shape("M48 54H52L82 102H18Z", "roof"), line("M47 55L16 102M53 55L84 102", 3.4, "cream"),
      line("M50 60V65M50 72V79M50 87V97", 3, "yellow"),
      # 半圓拱門，頭細腳粗
      shape("M4 88V74Q6 18 50 18Q94 18 96 74V88H82V74Q80 28 50 28Q20 28 18 74V88Z", "cream"),
      line("M18 80V74Q20 28 50 28Q80 28 82 74V80", 2, "orange"),
      rect(0, 84, 22, 9, "brick"), rect(78, 84, 22, 9, "brick"),
      *[oval(x, y, 4, 3.4, "pink") for x, y in ((4, 97), (13, 96), (87, 96), (96, 97))])
about("l62_02", "澎湖跨海大橋", "澎湖跨海大橋", "澎湖跨海大桥", "跨海大橋澎湖", "Penghu Great Bridge", "Penghu Trans-Oceanic Bridge", "펑후대교")

scene("l62_03", "L10", "披著紅披風、咧著大嘴站著的石獅",
      bg("sky"),
      rect(0, 66, 100, 34, "leaf"),
      # 閩式老屋
      *[p for x in (-12, 82) for p in (rect(x, 50, 30, 24, "cream"),
                                      shape(f"M{x - 6} 37Q{x + 6} 46 {x + 15} 46Q{x + 24} 46 {x + 36} 37Q{x + 34} 50 {x + 31} 53H{x - 1}Q{x - 4} 50 {x - 6} 37Z", "orange"))],
      rect(22, 90, 56, 12, "cream"), line("M22 95H78", 2.4, "orange"),
      # 站直的石頭身體、兩隻腳掌
      shape("M36 46H64L68 86H32Z", "roof"), oval(41, 87, 9, 5, "roof"), oval(59, 87, 9, 5, "roof"), line("M50 68V88", 2.4, "cream"),
      line("M37 87V89.5M42 87V89.5M58 87V89.5M63 87V89.5", 1.8, "cream"),
      # 披風從肩膀兩邊垂下來，右邊被風吹開
      shape("M33 46H45Q36 62 35 86H18Q18 62 33 46Z", "brick"), shape("M55 46H67Q82 56 94 66Q90 76 84 84Q74 78 65 84Q64 62 55 46Z", "brick"),
      line("M30 56Q25 68 25 80M70 56Q78 64 84 72", 2.6, "orange"),
      line("M34 48Q50 56 66 48", 5.4, "yellow"), oval(50, 53, 4.4, 4.4, "yellow"),
      # 一圈捲捲的鬃毛
      *[p for x, y in ((24, 41), (19, 31), (20, 20), (28, 12), (38, 8), (50, 7), (62, 8), (72, 12), (80, 20), (81, 31), (76, 41)) for p in (oval(x, y, 7, 7, "roof"), oval(x, y, 3, 3, "cream"))],
      shape("M27 20Q28 8 50 8Q72 8 73 20L76 34Q74 48 50 48Q26 48 24 34Z", "roof"),
      # 眉毛、凸眼睛、大鼻子、咧開的嘴
      line("M31 17Q37 12 45 17M69 17Q63 12 55 17", 3.8, "yellow"),
      oval(38, 23, 5, 4.6, "cream"), oval(62, 23, 5, 4.6, "cream"), oval(39, 23.5, 2.3, 2.6, "brown"), oval(61, 23.5, 2.3, 2.6, "brown"),
      shape("M46 21H54L59 30H41Z", "yellow"),
      shape("M28 33Q50 36 72 33Q70 46 50 46Q30 46 28 33Z", "brick"),
      shape("M32 34.2Q50 36.6 68 34.2L67 38Q50 40.4 33 38Z", "cream"), line("M41 36V39M50 36V40M59 36V39", 1.4, "roof"))
about("l62_03", "金門風獅爺", "金門風獅爺", "金门风狮爷", "瓊林風獅爺", "琼林风狮爷", "Kinmen Wind Lion God", "Wind Lion God", "진먼 풍사야")


def stonehouse(x, y, w, h, body="cream"):
    dot = "yellow" if body == "cream" else "cream"
    return [rect(x, y, w, h, body), roof(x - 1.5, y + 1.5, w + 3, 6, 5, "brown"),
            rect(n5(x + w * .14), y + 4.5, 2.8, 4, "night"), rect(n5(x + w * .42), y + 4.5, 2.8, 4, "night"), rect(n5(x + w * .7), y + 4.5, 2.8, 4, "night"),
            rect(n5(x + w * .64), y + h - 6, 4.4, 6, "brick"),
            line(f"M{n(x + w * .14)} {y + h - 4}H{n(x + w * .36)}", 2, dot)]


scene("l62_04", "L10", "山坡上一層層的花崗石屋和海灣",
      bg("sky"),
      shape("M-2 60V22Q20 2 50 10Q82 12 102 44V102H-2Z", "green"),
      shape("M102 40Q92 46 88 58Q78 74 58 82Q36 92 -2 92V102H102Z", "night"),
      shape("M-2 86Q34 86 54 78Q76 70 86 54L92 58Q80 78 58 86Q34 96 -2 95Z", "yellow"),
      *stonehouse(14, 22, 17, 17), *stonehouse(38, 20, 17, 17, "cream"),
      *stonehouse(4, 42, 18, 18, "cream"), *stonehouse(27, 40, 19, 18), *stonehouse(52, 38, 18, 18, "cream"),
      *stonehouse(8, 64, 19, 18), *stonehouse(33, 62, 19, 17, "cream"), *stonehouse(58, 58, 16, 14),
      oval(82, 86, 9, 4, "green"), line("M64 95H78M88 72H98M30 98H44", 2.4, "sky"))
about("l62_04", "馬祖芹壁", "芹壁", "芹壁村", "芹壁聚落", "馬祖芹壁", "Qinbi Village", "Chinbi Village", "친비마을")


# ---------- 預覽 ----------

CITIES = {"58": "台北（含新北）", "59": "基隆・宜蘭", "60": "花蓮", "61": "台東（含綠島蘭嶼）", "62": "離島（澎湖・金門・馬祖）"}
def svg(pieces):
    from build import svg_piece
    return '<svg viewBox="0 0 100 100">' + "".join(svg_piece(*p) for p in pieces) + "</svg>"


def page(dark):
    body = ""
    for no, city in CITIES.items():
        keys = [k for k in SCENES if k.startswith(f"l{no}_")]
        body += f"<h2>{no} {city}　{len(keys)} 張</h2><div class='grid'>"
        for k in keys:
            art = svg(SCENES[k])
            body += (f'<div class="cell"><div class="card"><div class="art">{art}</div><b>{NAMES[k]}</b><i>{k}</i></div>'
                     f'<div class="side"><div class="t64">{art}</div><div class="t44">{art}</div></div><p>{LABELS[k]}</p></div>')
        body += "</div>"
    paper, card, ink, sub = ("#000", "#1C1C1E", "#F2F2F2", "#A0A0A6") if dark else ("#F7F4EE", "#fff", "#1D1D1F", "#66666D")
    return f"""<!doctype html><meta charset="utf-8"><style>
body{{margin:0;padding:20px;background:{paper};color:{ink};font-family:"Microsoft JhengHei",sans-serif;width:1160px}}
h2{{font-size:16px;line-height:22px;margin:20px 0 10px}}h2:first-child{{margin-top:0}}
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
    box_root = HERE.parents[3] / ".claude/tmp/l10"  # C 槽空間少，暫存放專案這邊
    box_root.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=box_root, ignore_cleanup_errors=True) as box:
        tmp = Path(box) / "l10.html"
        tmp.write_text(html, "utf8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--user-data-dir={Path(box) / 'chrome'}",
                        f"--force-device-scale-factor={scale}", f"--window-size={w},{h}", f"--screenshot={png}", tmp.as_uri()],
                       check=True, capture_output=True)


def check():
    from scenes import SCENES as seoul
    assert not set(SCENES) & set(seoul), "代號跟首爾的撞名"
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
    shoot(page(False), HERE / "預覽-l10-淺色.png", 1200, 1420)
    shoot(page(True), HERE / "預覽-l10-深色.png", 1200, 1420)
    print(len(SCENES), "張")
