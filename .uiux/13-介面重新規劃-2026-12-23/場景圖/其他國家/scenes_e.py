# E 區 40 種場景圖的色塊座標：美洲、大洋洲、中東、非洲、南亞。格式跟上一層的 scenes.py 一樣（100×100，由下往上疊）。
# 還沒進 app。改完在這個資料夾跑 `python scenes_e.py`，重出 預覽-e-淺色.png、預覽-e-深色.png。
# 不畫人、不寫字、不放商標和國旗；只用 scenes.py 的 INK 那十個顏色。
import re
import subprocess
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from scenes import INK, bg, line, oval, rect, ring, roof, shape  # noqa: E402

SCENES = {}
LABELS = {}  # 給旁白讀的一句話
FILES = {}
NAMES = {}   # 種類的中文名
WORDS = {}   # 站名裡出現這些字就用這張圖


def scene(key, file, label, *pieces):
    SCENES[key] = list(pieces)
    LABELS[key] = label
    FILES[key] = file


def r1(v): return f"{round(v, 1):g}"
def r1f(v): return round(v, 1)


def move(d, s, dx, dy, flip=False):
    """把一段只用 M L Q C Z 的路徑縮放、平移（flip 左右翻）"""
    n = [0]

    def one(m):
        v = float(m[0])
        n[0] += 1
        if n[0] % 2:
            return r1((-v if flip else v) * s + dx)
        return r1(v * s + dy)
    return re.sub(r"-?\d+(?:\.\d+)?", one, d)


def arch_y(x, x0, x1, y0, c):
    """二次曲線（控制點在正中間）在 x 的高度"""
    t = (x - x0) / (x1 - x0)
    return y0 - 2 * t * (1 - t) * (y0 - c)


# ---------- 美洲 ----------

scene("e_empire", "America", "一層一層往上縮的高樓",
      bg("orange"),
      rect(0, 66, 16, 34, "brown"), rect(84, 58, 16, 42, "brown"),
      line("M50 18V4", 3, "cream"),
      rect(44, 14, 12, 12, "cream"), rect(38, 22, 24, 78, "cream"), rect(30, 36, 40, 64, "cream"),
      rect(20, 66, 60, 34, "cream"), rect(12, 84, 76, 16, "cream"),
      *[rect(x, y, 4, 100 - y, "night") for x, y in ((24, 72), (33, 42), (42, 28), (54, 28), (63, 42), (72, 72))],
      rect(48.5, 28, 3, 72, "sky"),
      rect(5, 74, 6, 6, "yellow"), rect(89, 66, 6, 6, "yellow"), rect(89, 78, 6, 6, "yellow"))

scene("e_brooklyn", "America", "有兩個尖拱門的石塔吊橋",
      bg("yellow"),
      rect(0, 76, 100, 24, "night"),
      line("M4 45V84M12 32V84M88 32V84M96 45V84", 2, "roof"),
      line("M28 14L-4 34M28 14L-4 58M28 14L-2 84M28 14L14 84M72 14L104 34M72 14L104 58M72 14L102 84M72 14L86 84", 2, "roof"),
      shape("M22 12H78V100H67V48Q66 38 60.5 32Q55 38 54 48V100H46V48Q45 38 39.5 32Q34 38 33 48V100H22Z", "brick"),
      rect(18, 8, 64, 7, "brown"),
      shape("M33 78H67L92 100H8Z", "cream"), line("M50 82V100M41 82L30 100M59 82L70 100", 2, "orange"))

scene("e_goldengate", "America", "霧裡的紅色大吊橋",
      bg("sky"),
      oval(100, 74, 34, 24, "green"),
      rect(0, 78, 100, 22, "night"),
      line("M-6 26Q4 40 24 12Q50 78 76 12Q90 40 106 30", 3.5, "brick"),
      line("M6 32V60M34 32V60M42 43V60M50 46V60M58 43V60M66 32V60M90 32V60", 1.8, "brick"),
      *[p for x in (18, 70) for p in (
          rect(x, 8, 4.5, 80, "brick"), rect(x + 8.5, 8, 4.5, 80, "brick"),
          *[rect(x, y, 13, 5, "brick") for y in (10, 26, 42, 72)])],
      rect(0, 58, 100, 6, "brick"),
      oval(10, 88, 22, 9, "cream"), oval(38, 93, 26, 10, "cream"), oval(70, 90, 20, 8, "cream"), oval(94, 95, 18, 9, "cream"))

scene("e_canyon", "America", "一層一層的紅色峽谷",
      bg("cream"),
      oval(50, 22, 9, 9, "yellow"),
      shape("M20 40H80V100H20Z", "brick"), rect(20, 48, 60, 7, "orange"), rect(20, 62, 60, 7, "orange"),
      shape("M-2 22H22L25 36H31L33 50H37L39 66H43L45 84H-2Z", "orange"),
      shape("M-2 36H31L33 50H-2Z", "yellow"), shape("M-2 66H43L45 84H-2Z", "yellow"),
      shape("M-2 22H22L25 36H-2Z", "brick"),
      shape("M102 30H76L74 42H68L66 54H63L61 68H57L55 84H102Z", "orange"),
      shape("M102 42H68L66 54H102Z", "yellow"), shape("M102 68H57L55 84H102Z", "yellow"), shape("M102 30H76L74 42H102Z", "brick"),
      shape("M-2 84H102V102H-2Z", "brown"),
      shape("M48 70H53Q47 78 56 84Q66 91 60 100H40Q50 91 43 84Q38 77 48 70Z", "sky"))

scene("e_hotspring", "America", "冒著熱氣、一圈一圈顏色的熱泉",
      bg("sky"),
      *[shape(f"M{x} {t}L{x + 9} 36H{x - 9}Z", "green") for x, t in ((2, 12), (14, 18), (27, 10), (40, 17), (60, 17), (73, 9), (86, 17), (98, 11))],
      rect(0, 33, 100, 67, "leaf"),
      shape("M-4 58Q4 34 34 38Q62 28 82 40Q106 44 102 64Q98 90 62 88Q44 96 26 88Q-6 84 -4 58Z", "brown"),
      shape("M4 59Q10 40 38 42Q62 34 78 44Q98 48 95 63Q90 84 60 82Q44 88 28 82Q2 78 4 59Z", "orange"),
      shape("M13 60Q18 46 42 47Q62 42 74 49Q88 52 86 63Q80 77 58 76Q44 80 30 75Q12 72 13 60Z", "yellow"),
      shape("M22 60Q28 51 46 52Q74 47 78 61Q72 71 54 71Q24 73 22 60Z", "leaf"), shape("M29 60Q35 54 49 55Q68 52 71 61Q66 67 52 67Q32 68 29 60Z", "sky"), oval(51, 61, 13, 4, "night"),
      line("M37 54Q30 44 37 35T37 17M52 54Q45 41 52 31T52 11M67 54Q60 44 67 35T67 17", 4.5, "cream"),
      line("M-4 95H104", 6, "cream"))

scene("e_fountain", "America", "夜裡的音樂噴泉",
      bg("night"),
      rect(4, 48, 92, 34, "brown"), rect(38, 38, 24, 14, "brown"),
      *[rect(x, y, 5, 5, "yellow") for y in (54, 64) for x in (9, 20, 75, 86)],
      line("M46 78Q40 28 22 36Q12 42 10 72M54 78Q60 28 78 36Q88 42 90 72", 4, "sky"),
      line("M47 78Q44 44 34 48Q27 52 26 74M53 78Q56 44 66 48Q73 52 74 74", 4, "cream"),
      shape("M50 6Q57 40 56 80H44Q43 40 50 6Z", "cream"),
      rect(0, 78, 100, 22, "sky"),
      *[oval(x, 79, 6, 3, "cream") for x in (10, 26, 50, 74, 90)],
      line("M14 90H34M44 95H62M70 89H88", 3, "yellow"))

BOARD = "M0 -40Q15 -18 12 14Q10 32 4 42L-4 42Q-10 32 -12 14Q-15 -18 0 -40Z"

scene("e_waikiki", "America", "沙灘上的衝浪板和棕櫚樹",
      bg("sky"),
      shape("M-4 62Q10 54 20 40L34 45L48 39Q62 52 84 60V68H-4Z", "green"),
      rect(0, 60, 100, 20, "night"), line("M4 70H18M52 68H64", 3, "sky"), shape("M0 80Q40 72 100 80V100H0Z", "cream"),
      line("M88 92Q92 60 78 30", 6, "brown"),
      *[shape(move(d, 1, 78, 30), "green") for d in (
          "M0 0Q-14 -14 -28 4Q-14 -4 0 0Z", "M0 0Q-8 -22 -26 -18Q-12 -12 0 0Z", "M0 0Q6 -24 26 -18Q10 -12 0 0Z",
          "M0 0Q18 -14 32 6Q16 -2 0 0Z", "M0 0Q-14 2 -14 20Q-6 8 0 0Z", "M0 0Q14 4 14 22Q6 8 0 0Z")],
      shape(move(BOARD, .9, 50, 58), "yellow"), line("M50 32V88", 3, "orange"),
      shape(move(BOARD, 1.05, 24, 50), "brick"), line("M24 20V88", 4, "cream"), line("M12 62Q24 68 36 62", 5, "orange"))

scene("e_lava", "America", "流進海裡的火山熔岩",
      bg("night"),
      oval(24, 10, 14, 7, "roof"), oval(36, 7, 12, 6, "roof"),
      rect(0, 78, 100, 22, "sky"),
      shape("M-2 82V44L18 20H32L52 48Q66 50 70 60L74 84Z", "brown"),
      oval(25, 20, 8, 3, "yellow"),
      shape("M20 20H31Q30 34 40 44Q54 52 62 60L68 84H46Q50 68 38 60Q18 46 20 20Z", "brick"),
      shape("M23 20H28Q26 36 38 48Q52 56 58 64L62 84H52Q54 68 42 58Q22 44 23 20Z", "orange"),
      line("M26 24Q26 40 40 52Q54 60 57 82", 2.5, "yellow"),
      oval(46, 86, 9, 7, "cream"), oval(60, 88, 13, 9, "cream"), oval(76, 82, 11, 9, "cream"), oval(82, 68, 8, 7, "cream"),
      line("M8 92H26M84 94H96", 3, "night"))

LEAF = ("M0 -10L2 -6.2L4 -7.2L3.2 -2.2L5.8 -4.8L6.4 -3.2L9.4 -3.8L8.2 -0.4L9.6 0.8L4.6 4.6L5.2 6.6L0.6 6L0.6 11"
        "L-0.6 11L-0.6 6L-5.2 6.6L-4.6 4.6L-9.6 0.8L-8.2 -0.4L-9.4 -3.8L-6.4 -3.2L-5.8 -4.8L-3.2 -2.2L-4 -7.2L-2 -6.2Z")

scene("e_maple", "America", "秋天的楓樹林",
      bg("sky"),
      rect(0, 72, 100, 28, "yellow"),
      line("M32 76V44M68 76V44", 4, "cream"),
      *[p for x, y, c in ((32, 34, "yellow"), (68, 34, "yellow")) for p in (oval(x, y, 14, 16, c), oval(x, y + 12, 17, 10, c))],
      line("M12 84V40M50 78V36M88 84V40", 7, "brown"), line("M50 58L58 48M12 64L20 54M88 64L80 54", 4, "brown"),
      *[p for x, y, c in ((10, 26, "brick"), (50, 18, "orange"), (90, 26, "brick")) for p in (
          oval(x, y, 13, 15, c), oval(x - 10, y + 14, 13, 13, c), oval(x + 10, y + 14, 13, 13, c), oval(x, y + 18, 14, 11, c))],
      shape(move(LEAF, 1.5, 30, 86), "brick"), shape(move(LEAF, 1.5, 69, 82), "orange"))

scene("e_canoe", "America", "雪山湖上的一艘獨木舟",
      bg("cream"),
      shape("M-6 56L20 18L36 40L56 10L78 40L88 28L108 56Z", "night"),
      shape("M56 10L67 25L60 23L55 30L49 24L45 26.5Z", "sky"), shape("M20 18L28 29L22 28L17 32L12 30Z", "sky"),
      rect(0, 54, 100, 46, "sky"),
      *[shape(f"M{x} {y}L{x + 6} {y + 24}H{x - 6}Z", "green") for x, y in ((4, 34), (14, 38), (86, 36), (96, 30))],
      rect(0, 56, 100, 4, "green"),
      shape("M6 60Q14 72 28 73H72Q86 72 94 60Q100 90 70 90H30Q0 90 6 60Z", "brick"),
      shape("M16 70Q22 73 28 73H72Q78 73 84 70Q80 78 70 78H30Q20 78 16 70Z", "brown"),
      line("M66 50L50 82", 3.5, "yellow"), shape("M47 78L55 82Q53 95 45 98Q39 94 47 78Z", "yellow"),
      line("M8 96H28M70 97H92", 3, "cream"))

scene("e_capitol", "America", "夜裡亮著的圓頂國會",
      bg("night"),
      line("M50 14V6", 3, "yellow"), rect(46, 12, 8, 9, "cream"),
      shape("M33 46Q33 20 50 20Q67 20 67 46Z", "cream"), line("M42 42Q42 30 46 25M58 42Q58 30 54 25", 2, "sky"),
      rect(30, 44, 40, 5, "cream"), rect(33, 49, 34, 13, "yellow"),
      *[rect(x, 49, 3, 13, "cream") for x in (33, 40.75, 48.5, 56.25, 64)],
      rect(4, 64, 92, 24, "cream"), rect(28, 61, 44, 27, "cream"),
      *[rect(x, 71, 4, 12, "roof") for x in (9, 17, 79, 87)],
      roof(30, 70, 40, 9, 20, "sky"),
      *[rect(x, 72, 4, 16, "roof") for x in (33, 41, 55, 63)], rect(47, 72, 6, 16, "yellow"),
      rect(0, 88, 100, 12, "green"), shape("M42 88H58L66 100H34Z", "cream"))

scene("e_needle", "America", "頂上像飛碟的瞭望塔",
      bg("brick"),
      shape("M46 92L74 48L104 92Z", "night"), shape("M74 48L83 61.5L77 60L73 65L69 59L65 62Z", "cream"),
      shape("M36 96Q48 66 44 38H56Q52 66 64 96H57Q51 80 50 66Q49 80 43 96Z", "cream"),
      rect(43, 72, 14, 4, "cream"),
      line("M50 18V4", 3, "cream"),
      shape("M36 25Q40 14 50 14Q60 14 64 25Z", "cream"),
      shape("M22 30Q24 24 50 24Q76 24 78 30L60 40H40Z", "yellow"), line("M22 30H78", 4, "cream"),
      oval(14, 98, 26, 13, "green"), oval(84, 100, 30, 13, "green"), rect(0, 95, 100, 5, "green"))

scene("e_chichen", "America", "叢林裡的階梯金字塔",
      bg("green"),
      rect(0, 82, 100, 18, "leaf"),
      *[p for i in range(8) for p in (rect(34 - i * 4, 34 + i * 7, 32 + i * 8, 7, "cream"),
                                      rect(34 - i * 4, 38.5 + i * 7, 32 + i * 8, 2.5, "orange"))],
      shape("M43 34H57L62 90H38Z", "brown"),
      line("M44 41H56M43 48H57M43 55H57M42 62H58M42 69H58M41 76H59M41 83H59", 3, "yellow"),
      rect(37, 18, 26, 16, "cream"), rect(35, 16, 30, 5, "orange"), rect(45, 24, 10, 10, "brown"))

scene("e_cactus", "America", "夕陽下的巨大仙人掌",
      bg("orange"),
      oval(74, 40, 15, 15, "yellow"),
      shape("M64 80V62L70 56H104V80Z", "brick"),
      rect(0, 76, 100, 24, "brown"),
      line("M44 88V18", 17, "green"), line("M44 64H20V42", 11, "green"), line("M44 54H66V32", 11, "green"),
      line("M40 84V20M48 84V20M20 58V44M66 48V34", 2, "leaf"),
      oval(44, 9, 5, 4, "cream"), oval(80, 88, 9, 7, "green"), line("M80 84V92M75 86V91M85 86V91", 1.5, "leaf"))

scene("e_machu", "America", "尖山下的石砌古城和一隻羊駝",
      bg("sky"),
      oval(14, 20, 16, 6, "cream"),
      shape("M-4 60Q12 34 24 32Q34 34 46 58V70H-4Z", "green"),
      shape("M22 66Q42 40 48 12Q53 2 61 11Q72 38 104 58V70H22Z", "green"), line("M56 13Q54 30 61 42M49 30Q46 44 51 52", 3, "leaf"),
      rect(0, 56, 100, 44, "leaf"),
      *[p for y in (62, 75, 88) for p in (rect(0, y, 100, 5, "roof"), line(f"M12 {y}V{y + 5}M34 {y}V{y + 5}M56 {y}V{y + 5}M78 {y}V{y + 5}", 1.6, "leaf"))],
      shape("M4 62V47L12 38L20 47V62Z", "roof"), shape("M24 62V50H32V46H40V62Z", "roof"), rect(9.5, 50, 5, 12, "brown"), rect(30, 53, 4.5, 9, "brown"),
      line("M58 76V93M66 76V93M77 76V93M84 76V93", 4.6, "cream"),
      shape("M54 66Q56 60 64 60H78L79 42Q80 34 87 34Q97 35 97 41Q96 46 89 46L88 70Q87 80 78 80H62Q53 79 54 66Z", "cream"),
      line("M82 36L80 28M88 35L88 27", 3.6, "cream"), line("M58 66H76", 7, "brick"), line("M60 73H74", 2.6, "orange"), oval(89, 40, 1.6, 1.6, "brown"))

scene("e_sugarloaf", "America", "海灣邊像麵包的大岩山",
      bg("yellow"),
      oval(24, 24, 11, 11, "orange"),
      rect(0, 66, 100, 34, "night"),
      shape("M46 72Q46 18 68 18Q88 18 96 72Z", "roof"), line("M62 28Q56 42 57 56M74 28Q80 40 81 54", 3, "brown"),
      shape("M40 72Q54 56 70 60Q88 58 104 72Z", "green"),
      shape("M-4 72Q4 48 22 48Q40 50 48 72Z", "green"),
      line("M22 48L66 19", 1.8, "brown"), rect(37, 36, 12, 8, "brick"), line("M43 36V34", 2, "brown"),
      shape("M0 100V84Q50 72 100 92V100Z", "cream"), line("M58 78H70M78 82H92", 3, "sky"))

MOAI = ("M36 8Q36 4 42 4L58 6Q62 7 62 12L63 26Q70 29 68 33Q64 36 67 42L77 57Q78 63 70 63Q68 65 73 67Q75 70 70 71"
        "Q75 73 73 76Q69 78 71 84Q71 93 58 93L60 106L24 106Q36 78 33 54Q31 30 36 8Z")

scene("e_moai", "America", "草坡上一排巨大的石像",
      bg("leaf"),
      oval(84, 20, 9, 9, "yellow"),
      *[p for s, dx, dy in ((.42, 63, 48), (.6, 27, 32), (.92, -24, 3)) for p in (
          shape(move(MOAI, s, dx, dy), "roof"),
          line(move("M43 42L43 64", s, dx, dy), r1f(6 * s), "brown"),
          shape(move("M63 30L68 33Q64 36 67 42L57 38Q56 31 63 30Z", s, dx, dy), "brown"))],
      shape("M-2 88Q40 80 102 86V102H-2Z", "green"))

# ---------- 大洋洲 ----------

scene("e_opera", "Oceania", "海港邊像貝殼的歌劇院",
      bg("sky"),
      rect(0, 74, 100, 26, "night"),
      shape("M42 12Q72 26 72 68H38Q50 42 42 12Z", "cream"),
      shape("M42 12Q50 42 38 68H46Q54 40 42 12Z", "orange"),
      shape("M24 30Q48 40 52 68H20Q30 50 24 30Z", "cream"), shape("M24 30Q30 50 20 68H27Q34 48 24 30Z", "orange"),
      shape("M8 46Q28 52 32 68H4Q12 58 8 46Z", "cream"), shape("M8 46Q12 58 4 68H10Q15 58 8 46Z", "orange"),
      shape("M92 36Q64 44 60 68H96Q86 54 92 36Z", "cream"), shape("M92 36Q86 54 96 68H89Q81 54 92 36Z", "orange"),
      rect(0, 67, 100, 11, "brown"), line("M10 88H28M44 93H66M78 87H92", 3, "sky"))

scene("e_harbourarch", "Oceania", "海港上的鋼拱橋",
      bg("cream"),
      rect(0, 76, 100, 24, "night"), oval(90, 78, 26, 12, "green"), oval(10, 78, 26, 12, "green"), rect(0, 78, 100, 22, "night"),
      line("M14 58Q50 -30 86 58", 4, "roof"), line("M14 72Q50 -12 86 72", 4, "roof"),
      line("".join(f"M{x} {r1(arch_y(x, 14, 86, 58, -30))}L{x} {r1(arch_y(x, 14, 86, 72, -12))}"
                   f"L{x + 8} {r1(arch_y(x + 8, 14, 86, 58, -30))}" for x in range(14, 86, 8)), 1.8, "roof"),
      line("".join(f"M{x} {r1(arch_y(x, 14, 86, 72, -12))}V60" for x in (30, 40, 50, 60, 70)), 1.8, "roof"),
      rect(0, 58, 100, 6, "brick"),
      *[p for x in (6, 82) for p in (rect(x, 38, 12, 44, "orange"), rect(x - 1.5, 36, 15, 5, "brown"))],
      line("M28 88H46M58 94H76", 3, "sky"))

scene("e_uluru", "Oceania", "平原上一整塊紅色巨岩",
      bg("sky"),
      oval(82, 20, 9, 9, "yellow"),
      shape("M2 70Q6 44 22 40Q34 30 54 34Q80 34 90 48Q97 56 99 70Z", "brick"),
      line("M22 46Q18 56 20 64M36 40Q32 52 35 64M52 40Q50 52 53 64M68 42Q68 54 72 64M83 50Q84 58 87 64", 3, "brown"),
      rect(0, 68, 100, 32, "orange"),
      *[oval(x, y, w, h, "green") for x, y, w, h in ((14, 74, 9, 5), (62, 73, 8, 4), (88, 80, 11, 6), (38, 86, 12, 7))],
      line("M10 92H22M62 92H78", 3, "yellow"))

scene("e_reef", "Oceania", "五顏六色的珊瑚礁",
      bg("night"),
      rect(0, 0, 100, 8, "sky"),
      shape("M0 88Q40 78 100 88V100H0Z", "cream"),
      line("M24 88V44M24 72L8 56V44M24 64L40 50V38M8 56L2 50", 8, "brick"),
      line("M58 90V60M70 90V48M82 90V64", 11, "yellow"),
      *[oval(x, y, 2.6, 1.6, "brown") for x, y in ((58, 57), (70, 45), (82, 61))],
      shape("M22 94Q22 72 42 72Q62 72 62 94Z", "orange"), line("M30 86Q34 78 42 86T54 84", 3, "cream"),
      oval(92, 92, 14, 14, "leaf"), line("M92 96V84M86 96L83 88M98 96L101 88", 2.5, "green"),
      shape("M44 24Q56 14 68 24L78 16V34L68 28Q56 38 44 24Z", "sky"), oval(51, 24, 1.8, 1.8, "night"),
      ring(88, 30, 3, 3, 2, "sky"), ring(84, 18, 2, 2, 1.8, "sky"))

scene("e_kangaroo", "Oceania", "口袋裡裝著寶寶的袋鼠",
      bg("yellow"),
      rect(0, 84, 100, 16, "green"),
      line("M30 74Q22 90 2 88", 8, "brown"),
      shape("M60 24Q58 40 44 46Q22 54 24 76Q30 90 48 86Q66 82 68 62Q72 46 72 32Z", "brown"),
      shape("M61 22L56 3Q66 6 68 18Z", "brown"), shape("M66 20L68 3Q76 8 72 22Z", "brown"),
      shape("M58 24Q62 15 72 17Q80 20 88 28Q88 34 82 35Q70 38 62 34Z", "brown"),
      oval(74, 24, 1.9, 1.9, "cream"),
      line("M66 46L78 54L82 50", 5, "brown"),
      oval(60, 64, 10, 13, "orange"),
      line("M57 54L54 46M61 53L61 44", 3.5, "cream"), shape("M52 58Q53 50 61 51Q71 55 71 59Q69 64 60 64Q52 64 52 58Z", "cream"), oval(62, 56, 1.5, 1.5, "brown"),
      line("M50 64Q60 68 70 62", 3, "brown"),
      oval(38, 74, 15, 14, "brown"), line("M40 86L50 92H70", 7, "brown"), line("M28 66Q34 58 44 60", 2.5, "orange"))

scene("e_koala", "Oceania", "抱著樹幹的無尾熊",
      bg("green"),
      rect(62, 0, 18, 100, "brown"), line("M72 22L96 6", 7, "brown"),
      oval(90, 18, 5, 12, "leaf"), oval(80, 8, 4, 10, "leaf"), oval(98, 24, 4, 10, "leaf"),
      oval(42, 76, 26, 25, "sky"), oval(38, 80, 14, 17, "cream"),
      line("M50 62L74 58", 11, "sky"), line("M50 92L74 88", 11, "sky"),
      oval(16, 26, 14, 14, "sky"), oval(64, 26, 14, 14, "sky"), oval(16, 27, 8, 8, "cream"), oval(64, 27, 8, 8, "cream"),
      oval(40, 40, 26, 22, "sky"), oval(40, 44, 6, 9, "brown"), oval(27, 37, 3, 3, "brown"), oval(53, 37, 3, 3, "brown"))

scene("e_sheep", "Oceania", "牧場草坡上的綿羊",
      bg("sky"),
      oval(16, 60, 60, 24, "green"), oval(80, 66, 60, 26, "leaf"), rect(0, 72, 100, 28, "leaf"),
      oval(74, 14, 14, 6, "cream"), oval(84, 11, 9, 6, "cream"),
      line("M90 46V66M100 46V66", 4, "brown"), line("M78 52H104M78 60H104", 3, "brown"),
      line("M34 72V90M44 74V90M60 74V90M70 72V90", 5, "roof"),
      *[oval(x, y, r, r, "cream") for x, y, r in ((34, 54, 13), (46, 46, 14), (60, 46, 14), (72, 54, 13), (72, 66, 11),
                                                  (58, 68, 13), (42, 68, 13), (54, 58, 18))],
      line("M16 50L10 54M36 50L40 54", 6, "roof"), oval(26, 56, 10, 14, "roof"), oval(26, 44, 9, 6, "cream"),
      oval(22.5, 54, 1.6, 1.6, "cream"), oval(29.5, 54, 1.6, 1.6, "cream"),
      line("M8 92L12 86M88 94L92 88M80 92L78 87", 3, "green"))

scene("e_hobbit", "Oceania", "草丘裡有圓門的小屋",
      bg("orange"),
      rect(70, 12, 10, 26, "brick"), rect(68, 10, 14, 5, "brown"),
      shape("M-10 88Q0 22 50 22Q100 22 110 88Z", "green"),
      shape("M12 86Q14 40 50 38Q86 40 88 86Z", "cream"),
      oval(46, 64, 23, 23, "brown"), oval(46, 64, 18, 18, "yellow"), line("M46 47V81M36 49V79M56 49V79", 1.8, "orange"),
      oval(46, 64, 2.8, 2.8, "brown"),
      oval(79, 64, 8, 8, "brown"), oval(79, 64, 5, 5, "sky"), line("M79 59V69M74 64H84", 1.6, "brown"),
      rect(0, 84, 100, 16, "leaf"), shape("M32 84H60L74 100H22Z", "cream"),
      oval(10, 88, 9, 7, "green"), oval(88, 90, 10, 7, "green"),
      *[oval(x, y, 2, 2, "brick") for x, y in ((8, 86), (14, 89), (85, 88), (92, 90))])

scene("e_glowworm", "Oceania", "洞頂滿是藍光的螢光洞",
      bg("night"),
      shape("M0 0H100V34L94 20L88 30L80 12L72 24L64 10L54 20L46 8L36 22L28 12L20 30L12 18L6 36L0 30Z", "roof"),
      shape("M0 30Q14 52 8 76H0Z", "roof"), shape("M100 30Q86 52 92 76H100Z", "roof"),
      line("M20 32V48M36 24V44M54 22V52M72 26V46M88 32V50M46 10V30M64 12V34", 1.6, "sky"),
      *[oval(x, y, r, r, c) for x, y, r, c in (
          (20, 50, 3, "sky"), (36, 46, 3, "leaf"), (54, 54, 3.4, "sky"), (72, 48, 3, "leaf"), (88, 52, 3, "sky"), (46, 32, 2.8, "sky"),
          (64, 36, 2.8, "sky"), (28, 32, 2, "leaf"), (80, 34, 2, "sky"), (10, 12, 2.4, "sky"), (24, 8, 2.4, "leaf"), (40, 6, 2.2, "sky"),
          (58, 6, 2.2, "leaf"), (72, 8, 2.4, "sky"), (90, 12, 2.4, "leaf"))],
      rect(0, 74, 100, 26, "sky"), line("M10 82H24M74 80H92M12 94H30M78 92H90", 3, "night"),
      shape("M28 78H74L66 92H36Z", "brown"), line("M30 80H72", 3, "orange"))

scene("e_penguin", "Oceania", "岸邊的兩隻企鵝",
      bg("sky"),
      rect(0, 62, 100, 24, "night"), shape("M0 84Q30 76 100 82V100H0Z", "cream"),
      shape("M74 62L84 44L92 52L104 40V62Z", "cream"),
      line("M30 91H42M50 91H60", 6, "orange"),
      shape("M44 10Q60 10 61 28Q70 44 68 66Q66 90 45 90Q24 90 22 66Q20 44 28 28Q29 10 44 10Z", "roof"),
      shape("M45 38Q60 42 59 66Q58 85 45 85Q32 85 31 66Q30 42 45 38Z", "cream"),
      line("M25 44Q14 56 16 70M65 44Q76 56 74 70", 7, "roof"),
      oval(38, 25, 4.5, 4.5, "cream"), oval(52, 25, 4.5, 4.5, "cream"), oval(39, 25, 2, 2, "brown"), oval(51, 25, 2, 2, "brown"),
      shape("M39 30H51L45 38Z", "orange"),
      line("M78 95H92", 4, "orange"), oval(85, 78, 11, 17, "roof"), oval(85, 82, 7, 12, "cream"),
      oval(81.5, 68, 1.6, 1.6, "cream"), oval(88.5, 68, 1.6, 1.6, "cream"), shape("M81 71H89L85 76Z", "orange"))

# ---------- 中東與非洲 ----------

scene("e_pyramid", "Desert", "沙漠裡的金字塔",
      bg("sky"),
      oval(18, 20, 9, 9, "orange"),
      rect(0, 72, 100, 28, "cream"),
      shape("M-10 80L16 42L42 80Z", "yellow"), shape("M16 42L25 80H42Z", "orange"),
      shape("M18 80L60 18L78 80Z", "yellow"), shape("M60 18L78 80H102Z", "orange"),
      line("M50 34H64M40 48H68M30 62H72", 2, "orange"),
      shape("M0 86Q30 74 60 84T100 82V100H0Z", "brick"))

scene("e_camel", "Desert", "沙丘上披著毯子的駱駝",
      bg("cream"),
      oval(20, 22, 9, 9, "orange"),
      shape("M0 78Q30 62 58 74Q80 82 100 70V100H0Z", "yellow"),
      line("M26 58V88M36 60V88M56 60V88M65 58V88", 6, "brown"),
      line("M20 50Q13 56 14 66", 3, "brown"),
      line("M66 54Q84 56 80 28", 10, "brown"), shape("M74 18Q80 14 90 20Q98 22 96 29Q90 33 76 32Z", "brown"), line("M77 18L74 12", 4, "brown"),
      oval(84, 22, 1.7, 1.7, "cream"),
      shape("M18 58Q18 42 30 42Q38 18 46 18Q54 18 60 42Q72 44 72 56Q70 68 46 68Q20 68 18 58Z", "brown"),
      shape("M36 28Q46 8 56 28L62 56H30Z", "brick"), line("M34 38H58M32 48H60", 3, "yellow"),
      *[oval(x, 58, 2.4, 3, "orange") for x in (32, 39, 46, 53, 60)],
      line("M92 30Q84 44 60 40", 1.8, "brick"))

scene("e_lion", "Desert", "草原上的獅子",
      bg("yellow"),
      line("M84 66V36M84 48L74 36M84 48L94 34", 4, "brown"), oval(82, 28, 24, 8, "green"), oval(76, 22, 14, 6, "green"),
      rect(0, 78, 100, 22, "leaf"),
      line("M80 62Q96 60 92 76", 4, "orange"), oval(92, 80, 4, 5, "brown"),
      shape("M36 44Q60 42 74 48Q84 54 84 68V90H74V76H52V90H36Z", "orange"), rect(48, 78, 9, 12, "orange"), rect(66, 76, 8, 14, "orange"),
      *[oval(x, y, 11, 11, "brown") for x, y in ((32, 28), (48, 36), (53, 52), (47, 67), (32, 73), (16, 67), (10, 52), (16, 36))],
      oval(32, 50, 20, 20, "brown"),
      oval(20, 37, 5, 5, "orange"), oval(44, 37, 5, 5, "orange"), oval(32, 50, 15, 16, "orange"),
      oval(32, 59, 8, 6, "cream"), shape("M27 52H37L32 58Z", "brown"),
      oval(26, 46, 2, 2, "brown"), oval(38, 46, 2, 2, "brown"),
      line("M6 96L10 88M62 98L66 91M90 97L94 91", 3, "green"))

scene("e_baobab", "Desert", "樹幹很粗的猴麵包樹",
      bg("orange"),
      oval(76, 58, 18, 18, "yellow"),
      rect(0, 78, 100, 22, "brick"),
      line("M82 80V60M82 62L76 56M82 62L88 55", 4, "brown"), rect(79, 62, 7, 20, "brown"), oval(75, 54, 5, 3, "green"), oval(89, 53, 5, 3, "green"),
      shape("M26 86Q34 78 32 58Q31 44 34 34H54Q57 44 56 58Q54 78 62 86Z", "brown"),
      line("M38 38L28 24L14 20M30 27L26 12M42 36L42 14M42 24L50 12M50 38L60 24L74 20M58 27L62 12", 5, "brown"),
      *[oval(x, y, w, 5, "green") for x, y, w in ((13, 18, 11), (27, 10, 10), (45, 9, 11), (63, 10, 10), (76, 18, 11))],
      line("M10 92H24M70 93H90", 3, "orange"))

scene("e_petra", "Desert", "峽谷縫隙裡的岩壁神殿",
      bg("sky"),
      rect(12, 12, 78, 88, "orange"),
      shape("M42 27Q44 17 50 11Q56 17 58 27Z", "cream"), rect(43, 26, 14, 18, "cream"), rect(47, 30, 6, 14, "brick"),
      roof(24, 28, 15, 8, 4, "cream"), roof(61, 28, 15, 8, 4, "cream"),
      rect(24, 28, 15, 16, "brick"), rect(61, 28, 15, 16, "brick"),
      *[rect(x, 28, 3.5, 16, "cream") for x in (25, 34.5, 62, 71.5)],
      rect(22, 44, 56, 5, "cream"), roof(30, 58, 40, 9, 20, "cream"), rect(22, 58, 56, 5, "cream"),
      rect(24, 63, 52, 29, "brick"),
      *[rect(x, 63, 4.5, 29, "cream") for x in (25, 34, 43, 52.5, 61.5, 70.5)], rect(47.5, 68, 5, 24, "brown"),
      rect(10, 90, 80, 10, "yellow"),
      shape("M0 0H30L22 20L25 34L17 52L22 72L16 88L22 100H0Z", "brown"),
      shape("M100 0H66L78 16L75 34L83 50L78 66L85 84L77 100H100Z", "brown"))

scene("e_cappadocia", "Desert", "熱氣球飛過尖尖的奇岩",
      bg("sky"),
      *[p for x, y, r, a, b in ((66, 26, 19, "brick", "yellow"), (20, 20, 11, "orange", "cream"))
        for p in (shape(f"M{x - r} {y}Q{x - r} {y - r} {x} {y - r}Q{x + r} {y - r} {x + r} {y}Q{x + r * .8:g} {y + r * .7:g} {x + r * .25:g} {y + r * 1.25:g}H{x - r * .25:g}Q{x - r * .8:g} {y + r * .7:g} {x - r} {y}Z", a),
                  shape(f"M{x} {y - r}Q{x + r * .75:g} {y} {x + r * .2:g} {y + r * 1.25:g}H{x - r * .2:g}Q{x - r * .75:g} {y} {x} {y - r}Z", b),
                  rect(x - r * .25, y + r * 1.45, r * .5, r * .32, "brown"))],
      oval(50, 100, 80, 22, "yellow"),
      shape("M2 94Q10 66 14 52H26Q30 66 40 94Z", "cream"), shape("M9 54Q20 34 31 54Z", "brown"),
      shape("M32 98Q42 80 45 68H57Q60 80 70 98Z", "orange"), shape("M41 70Q51 52 61 70Z", "roof"),
      shape("M66 96Q76 76 78 66H88Q92 78 102 96Z", "cream"), shape("M74 68Q83 48 92 68Z", "brown"),
      rect(17, 74, 7, 10, "brown"), rect(80, 80, 7, 9, "brown"), oval(51, 84, 3, 4, "brown"))

scene("e_burj", "Desert", "一節一節往上縮的最高尖塔",
      bg("cream"),
      oval(20, 26, 10, 10, "yellow"),
      rect(0, 78, 18, 22, "orange"), rect(14, 84, 14, 16, "brick"), rect(76, 74, 12, 26, "orange"), rect(86, 82, 14, 18, "brick"),
      line("M50 24V4", 2.5, "night"),
      *[p for x, y, w, c in ((29, 76, 7, "night"), (64, 70, 7, "night"), (35, 58, 7, "night"), (58, 52, 7, "night"),
                             (41, 38, 6, "night"), (53, 32, 6, "night"), (46, 18, 8, "night"))
        for p in (rect(x, y, w, 100 - y, c), rect(x + w - 2.4, y, 2.4, 100 - y, "sky"))],
      line("M30 88H70", 2, "cream"), line("M36 68H64", 2, "cream"), line("M42 48H58", 2, "cream"),
      rect(0, 95, 100, 5, "leaf"))

scene("e_sailhotel", "Desert", "海上像風帆的飯店",
      bg("orange"),
      oval(80, 22, 10, 10, "yellow"),
      rect(0, 78, 100, 22, "night"),
      shape("M36 12Q80 34 80 84H36Z", "cream"),
      *[shape(d, "sky") for d in ("M42 28Q56 36 62 46H42Z", "M42 51H65Q68 57 69 63H42Z", "M42 68H70Q71 73 71 80H42Z")],
      line("M36 10Q82 32 81 84", 4, "roof"), line("M36 86V4", 4, "roof"),
      line("M36 24H24", 3, "roof"), oval(22, 23, 9, 3, "green"),
      shape("M22 88Q26 82 36 82H86Q94 83 96 88Z", "yellow"), line("M0 86H26", 3, "cream"),
      line("M10 94H30M50 95H74", 3, "sky"))

TILE = "M0 -7L4 0L0 7L-4 0Z"


def lamp(x, y, r, base, a, b):
    """一盞圓形的馬賽克玻璃吊燈"""
    k = r / 18
    return (line(f"M{x} -4V{r1(y - r - 3)}", 2.4, "yellow"),
            shape(f"M{r1(x - 5 * k)} {r1(y - r - 5 * k)}H{r1(x + 5 * k)}L{r1(x + 9 * k)} {r1(y - r + 4 * k)}H{r1(x - 9 * k)}Z", "yellow"),
            oval(x, y, r, r, base),
            *[shape(move(TILE, k, x + dx * k, y + dy * k), c) for dx, dy, c in (
                (0, -9, a), (0, 9, a), (-9, 0, b), (9, 0, b))],
            oval(x, y, r1f(3.4 * k), r1f(3.4 * k), "cream"),
            shape(f"M{r1(x - 6 * k)} {r1(y + r - 1.5 * k)}H{r1(x + 6 * k)}L{x} {r1(y + r + 9 * k)}Z", "yellow"))


scene("e_lamp", "Desert", "掛著的彩色玻璃燈",
      bg("brown"),
      oval(50, 58, 46, 42, "brick"),
      line("M50 -4V16M33 38L50 14L67 38", 2.6, "yellow"),
      shape("M36 30Q40 20 50 17Q60 20 64 30Z", "yellow"),
      oval(50, 56, 30, 28, "night"),
      *[shape(f"M{x} {y - 7}L{x + 5.4} {y}L{x} {y + 7}L{x - 5.4} {y}Z", c) for x, y, c in (
          (50, 39, "yellow"), (38, 44, "sky"), (62, 44, "sky"), (30, 56, "orange"), (70, 56, "orange"), (38, 68, "leaf"), (62, 68, "leaf"), (50, 73, "yellow"),
          (50, 56, "cream"), (41, 56, "brick"), (59, 56, "brick"))],
      shape("M37 81H63Q60 89 53 90L50 99L47 90Q40 89 37 81Z", "yellow"),
      *lamp(11, 26, 11, "green", "yellow", "leaf"), *lamp(89, 26, 11, "sky", "night", "orange"))

scene("e_spice", "Desert", "堆成尖山的香料",
      bg("green"),
      rect(0, 82, 100, 18, "leaf"),
      *[p for x, b, w, c in ((30, 42, 15, "leaf"), (70, 42, 15, "orange"), (16, 68, 14, "orange"), (84, 68, 14, "yellow"), (50, 70, 16, "brick"))
        for p in (
          shape(f"M{x - w} {b}Q{x - w - 4} {b + 20} {x - w + 3} {b + 25}H{x + w - 3}Q{x + w + 4} {b + 20} {x + w} {b}Z", "brown"),
          oval(x, b, w + 2, 5, "cream"),
          shape(f"M{x - w + 1} {b}Q{x - 5} {b - 12} {x} {b - 30}Q{x + 5} {b - 12} {x + w - 1} {b}Q{x} {b + 5} {x - w + 1} {b}Z", c))])

# ---------- 南亞 ----------

scene("e_taj", "SouthAsia", "倒映在水池裡的白色陵墓",
      bg("brick"),
      *[p for x in (9, 91) for p in (rect(x - 2.5, 34, 5, 42, "cream"), shape(f"M{x - 4} 34Q{x - 4} 27 {x} 24Q{x + 4} 27 {x + 4} 34Z", "cream"),
                                     rect(x - 4, 46, 8, 2.5, "cream"), rect(x - 4, 60, 8, 2.5, "cream"))],
      line("M50 16V6", 2.4, "yellow"),
      shape("M37 42Q27 28 42 19Q48 16 50 11Q52 16 58 19Q73 28 63 42Z", "cream"),
      *[p for x in (28, 72) for p in (shape(f"M{x - 6} 44Q{x - 9} 36 {x} 30Q{x + 9} 36 {x + 6} 44Z", "cream"),)],
      rect(20, 44, 60, 32, "cream"), rect(38, 40, 24, 36, "cream"),
      shape("M42 76V56Q42 50 50 45Q58 50 58 56V76Z", "orange"), shape("M46 76V62Q46 58 50 55Q54 58 54 62V76Z", "brown"),
      *[shape(f"M{x - 4} {y}V{y - 6}Q{x - 4} {y - 9} {x} {y - 11}Q{x + 4} {y - 9} {x + 4} {y - 6}V{y}Z", "orange")
        for x in (29, 71) for y in (60, 75)],
      rect(2, 75, 96, 5, "cream"), rect(0, 80, 100, 20, "green"),
      shape("M42 80H58L66 100H34Z", "sky"), line("M50 82V98", 3, "cream"),
      *[shape(f"M{x} {y}Q{x + 5} {y + 10} {x + 4} {y + 14}H{x - 4}Q{x - 5} {y + 10} {x} {y}Z", "leaf") for x, y in ((34, 80), (66, 80), (20, 84), (80, 84))])

HAWA = ((10, 56), (23.4, 44), (36.7, 32), (50, 20), (63.3, 32), (76.6, 44), (90, 56))

scene("e_hawamahal", "SouthAsia", "滿是小窗的蜂巢宮殿",
      bg("leaf"),
      *[p for x, y in HAWA for p in (
          line(f"M{x} {y - 8}V{y - 14}", 1.8, "yellow"),
          shape(f"M{x - 6.7:g} {y + 1}Q{x - 6.7:g} {y - 9} {x} {y - 10}Q{x + 6.7:g} {y - 9} {x + 6.7:g} {y + 1}Z", "cream"),
          rect(round(x - 6.7, 1), y, 13.4, 94 - y, "orange"))],
      *[rect(round(x - 6.7, 1), yy, 13.4, 2.2, "cream") for x, y in HAWA for yy in range(y, 82, 12)],
      *[shape(f"M{x - 3.4:g} {yy + 11}V{yy + 7}Q{x - 3.4:g} {yy + 3.6} {x} {yy + 3.6}Q{x + 3.4:g} {yy + 3.6} {x + 3.4:g} {yy + 7}V{yy + 11}Z", "brick")
        for x, y in HAWA for yy in range(y, 80, 12)],
      rect(3, 80, 94, 14, "brick"),
      *[shape(f"M{x - 4} 94V88Q{x - 4} 84 {x} 83Q{x + 4} 84 {x + 4} 88V94Z", "brown") for x in (23.4, 50, 76.6)],
      rect(0, 93, 100, 7, "cream"))

scene("e_overwater", "SouthAsia", "架在淺海上的水上屋",
      bg("cream"),
      oval(80, 22, 10, 10, "orange"),
      rect(0, 52, 100, 48, "sky"), rect(0, 52, 100, 5, "night"),
      line("M58 72V80M68 72V80M78 72V80", 3, "brown"),
      rect(56, 54, 26, 16, "yellow"), rect(65, 58, 8, 12, "brown"), roof(50, 56, 38, 20, 15, "brown"), rect(53, 69, 50, 4, "brown"),
      line("M14 80V94M28 80V94M42 80V94", 4, "brown"),
      rect(10, 54, 36, 24, "yellow"), rect(15, 60, 10, 18, "brown"), rect(31, 61, 10, 9, "sky"),
      shape("M2 57L20 26Q28 20 36 26L54 57Z", "brown"), line("M12 50H44M18 39H38", 2.5, "orange"),
      rect(4, 77, 52, 5, "brown"), line("M56 80L64 92M58 88H63", 2.4, "brown"),
      line("M70 90H90M8 98H30M80 82H96", 3, "cream"))


NAMES.update({
    "e_empire": "階梯狀摩天大樓", "e_brooklyn": "石塔吊橋", "e_goldengate": "紅色大吊橋", "e_canyon": "大峽谷", "e_hotspring": "彩色熱泉",
    "e_fountain": "音樂噴泉", "e_waikiki": "衝浪板與棕櫚", "e_lava": "火山熔岩入海", "e_maple": "楓葉林", "e_canoe": "湖上獨木舟",
    "e_capitol": "圓頂國會", "e_needle": "太空針塔", "e_chichen": "階梯金字塔", "e_cactus": "仙人掌沙漠", "e_machu": "山上古城遺跡",
    "e_sugarloaf": "海灣麵包山", "e_moai": "巨石像", "e_opera": "貝殼屋頂歌劇院", "e_harbourarch": "鋼拱橋", "e_uluru": "紅色巨岩",
    "e_reef": "珊瑚礁", "e_kangaroo": "袋鼠", "e_koala": "無尾熊", "e_sheep": "綿羊牧場", "e_hobbit": "圓門草丘小屋",
    "e_glowworm": "螢光洞", "e_penguin": "企鵝", "e_pyramid": "沙漠金字塔", "e_camel": "駱駝", "e_lion": "獅子草原",
    "e_baobab": "猴麵包樹", "e_petra": "岩壁神殿", "e_cappadocia": "奇岩熱氣球", "e_burj": "最高尖塔", "e_sailhotel": "帆形飯店",
    "e_lamp": "彩色玻璃燈", "e_spice": "香料市場", "e_taj": "白色圓頂陵墓", "e_hawamahal": "粉紅蜂巢宮", "e_overwater": "水上屋",
})

WORDS.update({
    "e_empire": ["帝國大廈", "克萊斯勒大樓", "洛克斐勒中心", "巨石之頂", "Empire State", "Chrysler Building", "Rockefeller Center", "Top of the Rock"],
    "e_brooklyn": ["布魯克林大橋", "曼哈頓大橋", "Brooklyn Bridge", "Manhattan Bridge"],
    "e_goldengate": ["金門大橋", "金門橋", "獅門大橋", "Golden Gate", "Lions Gate Bridge"],
    "e_canyon": ["大峽谷國家公園", "科羅拉多大峽谷", "馬蹄灣", "羚羊峽谷", "錫安國家公園", "布萊斯峽谷", "Grand Canyon", "Horseshoe Bend", "Antelope Canyon", "Zion National Park", "Bryce Canyon"],
    "e_hotspring": ["大稜鏡", "黃石公園", "黃石國家公園", "懷奧塔普", "香檳池", "Grand Prismatic", "Yellowstone", "Wai-O-Tapu", "Champagne Pool"],
    "e_fountain": ["音樂噴泉", "噴泉秀", "水舞秀", "貝拉吉奧", "百樂宮", "杜拜噴泉", "Bellagio", "Dubai Fountain", "Fountain Show"],
    "e_waikiki": ["威基基", "鑽石頭山", "黃金海岸", "邦代海灘", "Waikiki", "Diamond Head", "Bondi Beach", "Surfers Paradise"],
    "e_lava": ["夏威夷火山", "基拉韋厄", "熔岩流", "Kilauea", "Kīlauea", "Hawaii Volcanoes", "Hawaiʻi Volcanoes", "Lava Flow"],
    "e_maple": ["楓葉大道", "阿岡昆", "勞倫欽", "翠湖山莊", "楓樹林", "Algonquin", "Mont-Tremblant", "Laurentian", "Laurentides", "Maple Forest"],
    "e_canoe": ["露易絲湖", "路易斯湖", "夢蓮湖", "翡翠湖", "班夫", "傑士伯", "瑪琳湖", "Lake Louise", "Moraine Lake", "Emerald Lake", "Banff", "Jasper National Park", "Maligne Lake"],
    "e_capitol": ["國會山莊", "美國國會大廈", "州議會大廈", "US Capitol", "U.S. Capitol", "State Capitol", "Capitolio"],
    "e_needle": ["太空針塔", "加拿大國家電視塔", "奧克蘭天空塔", "卡加利塔", "Space Needle", "CN Tower", "Auckland Sky Tower", "Calgary Tower"],
    "e_chichen": ["奇琴伊察", "契琴伊薩", "馬雅金字塔", "特奧蒂瓦坎", "太陽金字塔", "提卡爾", "Chichén Itzá", "Chichen Itza", "Teotihuacán", "Teotihuacan", "Tikal"],
    "e_cactus": ["仙人掌", "巨人柱", "約書亞樹", "死亡谷", "紀念碑谷", "Saguaro", "Joshua Tree", "Death Valley", "Monument Valley", "Cactus"],
    "e_machu": ["馬丘比丘", "印加古道", "歐雁台", "皮薩克遺跡", "Machu Picchu", "Inca Trail", "Ollantaytambo", "Písac", "Huayna Picchu"],
    "e_sugarloaf": ["糖麵包山", "麵包山", "科帕卡瓦納", "Sugarloaf", "Pão de Açúcar", "Copacabana"],
    "e_moai": ["摩艾", "復活節島", "巨石像", "Moai", "Rapa Nui", "Easter Island", "Isla de Pascua", "Ahu Tongariki"],
    "e_opera": ["雪梨歌劇院", "悉尼歌劇院", "環形碼頭", "Sydney Opera House", "Circular Quay"],
    "e_harbourarch": ["雪梨港灣大橋", "雪梨大橋", "港灣大橋", "Sydney Harbour Bridge", "Harbour Bridge", "BridgeClimb"],
    "e_uluru": ["烏魯魯", "艾爾斯岩", "卡塔丘塔", "Uluru", "Uluṟu", "Ayers Rock", "Kata Tjuta"],
    "e_reef": ["大堡礁", "珊瑚礁", "珊瑚海", "聖靈群島", "寧格魯", "Great Barrier Reef", "Coral Reef", "Whitsunday", "Ningaloo"],
    "e_kangaroo": ["袋鼠", "袋鼠島", "Kangaroo", "Wallaby"],
    "e_koala": ["無尾熊", "考拉", "龍柏動物園", "Koala", "Lone Pine"],
    "e_sheep": ["綿羊", "羊毛秀", "愛哥頓", "華特峰", "Agrodome", "Walter Peak", "Sheep Farm", "Sheep Station"],
    "e_hobbit": ["哈比村", "哈比人", "瑪塔瑪塔", "魔戒場景", "Hobbiton", "Hobbit", "Matamata"],
    "e_glowworm": ["螢火蟲洞", "螢光洞", "藍光蟲", "懷托摩", "蒂阿瑙", "Glowworm", "Glow Worm", "Waitomo", "Te Anau Caves"],
    "e_penguin": ["企鵝", "菲利普島", "奧瑪魯", "博爾德斯海灘", "Penguin", "Phillip Island", "Oamaru Blue", "Boulders Beach"],
    "e_pyramid": ["吉薩", "古夫金字塔", "埃及金字塔", "人面獅身", "薩卡拉", "Giza", "Great Pyramid", "Pyramids of", "Saqqara", "Sphinx", "أهرام", "الجيزة"],
    "e_camel": ["駱駝", "撒哈拉", "瓦地倫", "梅爾祖卡", "沙漠衝沙", "Camel", "Sahara", "Wadi Rum", "Merzouga", "Desert Safari"],
    "e_lion": ["獅子園", "獅子保護區", "馬賽馬拉", "塞倫蓋提", "克魯格國家公園", "恩戈羅恩戈羅", "Lion Park", "Maasai Mara", "Masai Mara", "Serengeti", "Kruger", "Ngorongoro"],
    "e_baobab": ["猴麵包樹", "麵包樹大道", "Baobab", "Morondava"],
    "e_petra": ["佩特拉", "卡茲尼神殿", "瑪甸沙勒", "Petra", "Al-Khazneh", "Al Khazneh", "Hegra", "البتراء"],
    "e_cappadocia": ["卡帕多奇亞", "卡帕多細亞", "格雷梅", "哥樂美", "仙人煙囪", "Cappadocia", "Kapadokya", "Göreme", "Goreme", "Uçhisar"],
    "e_burj": ["哈里發塔", "杜拜塔", "Burj Khalifa", "برج خليفة"],
    "e_sailhotel": ["帆船飯店", "帆船酒店", "阿拉伯塔", "Burj Al Arab", "برج العرب"],
    "e_lamp": ["伊斯坦堡大巴扎", "有頂大市集", "馬賽克燈", "土耳其燈", "Grand Bazaar", "Kapalıçarşı", "Mosaic Lamp"],
    "e_spice": ["香料市場", "香料市集", "埃及市集", "香料老街", "Spice Market", "Spice Souk", "Spice Bazaar", "Mısır Çarşısı"],
    "e_taj": ["泰姬瑪哈", "泰姬陵", "胡馬雍陵", "Taj Mahal", "Humayun", "ताजमहल", "ताज महल"],
    "e_hawamahal": ["風之宮", "粉紅城市", "Hawa Mahal", "हवा महल"],
    "e_overwater": ["水上屋", "馬爾地夫", "波拉波拉", "Maldives", "Bora Bora", "Overwater", "Water Villa"],
})


# ---------- 預覽 ----------

def svg(pieces):
    from build import svg_piece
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
</style><h2>E 區：美洲、大洋洲、中東、非洲、南亞 {len(SCENES)} 種</h2><div class="grid">{cells}</div>"""


def shoot(html, png, w, h, scale=2):
    from build import CHROME
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as d:
        tmp = Path(d) / "e.html"
        tmp.write_text(html, "utf8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--force-device-scale-factor={scale}",
                        f"--window-size={w},{h}", f"--screenshot={png}", tmp.as_uri()], check=True, capture_output=True)


if __name__ == "__main__":
    from scenes import SCENES as SEOUL
    assert not set(SCENES) & set(SEOUL), "代號跟首爾的撞名"
    assert set(SCENES) == set(NAMES) == set(WORDS), set(SCENES) ^ set(NAMES) | set(SCENES) ^ set(WORDS)
    assert all(ink in INK for v in SCENES.values() for _, _, ink in v)
    every = [w for v in WORDS.values() for w in v]
    assert len(every) == len(set(every)), "比對字重複"
    shoot(page(False), HERE / "預覽-e-淺色.png", 1200, 1250)
    shoot(page(True), HERE / "預覽-e-深色.png", 1200, 1250)
    print(len(SCENES), "種")
