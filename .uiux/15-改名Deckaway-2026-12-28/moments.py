# 取代蘿蔔的兩種做法：到站那一下、世界地圖圖釘、收起一趟的回顧。跑：python moments.py
from draw import *
from PIL import Image, ImageDraw, ImageFont
BG, INK, SUB = '#F7F4EC', '#1D1D1F', '#5F5B54'
F = lambda z, b=False: ImageFont.truetype('C:/Windows/Fonts/msjh' + ('bd' if b else '') + '.ttc', z)

def g(x, y, s, rot, body): return f'<g transform="translate({x} {y}) scale({s}) rotate({rot})">{body}</g>'
def tower(i):
    # 四種簡單的站：塔、鳥居、碗、山。畫在 100×150
    a = [f'<rect x="42" y="50" width="16" height="70" fill="{BRICK}"/><path d="M28 120L50 40L72 120Z" fill="{BRICK}"/><rect x="34" y="78" width="32" height="7" fill="{CREAM}"/>',
         f'<rect x="26" y="66" width="9" height="60" fill="{BRICK}"/><rect x="65" y="66" width="9" height="60" fill="{BRICK}"/><path d="M12 52Q50 62 88 52V63Q50 72 12 63Z" fill="{BRICK}"/><rect x="22" y="78" width="56" height="7" fill="{BRICK}"/>',
         f'<path d="M20 82H80Q78 118 50 118Q22 118 20 82Z" fill="{BRICK}"/><ellipse cx="50" cy="82" rx="30" ry="8" fill="{ORG}"/><path d="M58 80L78 48M64 80L84 52" stroke="{CREAM}" stroke-width="4"/>',
         f'<path d="M4 122L50 48L96 122Z" fill="{PUR}"/><path d="M36 71L50 48L64 71L56 78L50 70L43 78Z" fill="{CREAM}"/>'][i % 4]
    return a
def face(i=0):
    # 牌面 160×236，中心在 0,0
    b = [NIGHT, GREEN, ORG, NIGHT][i % 4]
    return ('<g transform="translate(-80 -118)">' + rr(0, 0, 160, 236, 11, CREAM) + rr(6, 6, 148, 224, 6, 'none', f'stroke="{BROWN}" stroke-width="2"')
        + f'<svg x="18" y="22" width="124" height="186" viewBox="0 0 100 150"><clipPath id="ar{i}"><path d="M0 150V50A50 50 0 0 1 100 50V150Z"/></clipPath><g clip-path="url(#ar{i})">'
        + f'<rect width="100" height="150" fill="{b}"/><circle cx="50" cy="62" r="32" fill="{YEL}"/>{tower(i)}<rect y="118" width="100" height="32" fill="{GREEN if b != GREEN else LEAF}"/></g></svg></g>')
import re
BACK = '<g transform="translate(-80 -118)">' + re.sub(r'^<svg[^>]*>|</svg>$', '', back_c()) + '</g>'
def box(w=300, h=170):
    return (rr(-w/2 + 34, h - 8, 44, 34, 14, YEL) + rr(w/2 - 78, h - 8, 44, 34, 14, YEL)
        + rr(-w/2, 0, w, h, 30, BRICK) + rr(-w/2, 0, w, 26, 13, YEL) + star(0, 98, 46, CREAM, .32))
def stamp(txt=True, c=BRICK):
    return (f'<circle r="62" fill="none" stroke="{c}" stroke-width="7"/><circle r="50" fill="none" stroke="{c}" stroke-width="3"/>' + star(0, -2, 32, c, .32))

def shadow(x, y, w): return f'<ellipse cx="{x}" cy="{y}" rx="{w}" ry="9" fill="#E4DED0"/>'
def panel(w, h, body, c=BG): return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}"><rect width="{w}" height="{h}" rx="28" fill="{c}"/>{body}</svg>'
PW, PH = 300, 440
def a_frames():
    one = shadow(150, 405, 80) + g(150, 205, 1, 0, BACK)
    two = shadow(150, 405, 80) + g(150, 205, 1, 0, face(1))
    three = g(96, 215, .62, -14, face(0)) + g(204, 215, .62, 14, face(2)) + g(150, 180, .8, 0, face(1)) + g(150, 236, .8, 0, box())
    return [one, two, three]
def b_frames():
    one = shadow(150, 405, 80) + g(150, 205, 1, 0, face(1))
    two = one + g(182, 120, 1, -14, f'<circle r="68" fill="{BRICK}"/>' + rr(-20, -118, 40, 70, 16, BROWN))
    three = one + g(188, 262, .95, -14, f'<circle r="66" fill="{CREAM}"/>' + stamp())
    return [one, two, three]
MAP = ('#CFE3EA', '#F3EBDA')
def worldmap(pin):
    land = f'<path d="M250 40Q330 20 390 60Q360 110 330 150Q300 220 230 260Q190 250 210 200Q260 150 250 40Z" fill="{MAP[1]}"/><path d="M20 30Q90 20 120 80Q130 150 80 190Q30 180 10 120Z" fill="{MAP[1]}"/><path d="M150 262Q175 250 178 285Q165 312 148 300Z" fill="{MAP[1]}"/>'
    return panel(460, 330, land + pin(300, 120, 1.0) + pin(72, 118, .72) + pin(163, 268, .5), MAP[0])
def pin_bag(x, y, s):
    return g(x, y, .125 * s, 0, case(0, 0, 1.2, '#FFFFFF', '#FFFFFF', '#FFFFFF') + case(0, 0, 1, BRICK, ORG, CREAM))
def pin_stamp(x, y, s): return g(x, y, .6 * s, -10, f'<circle r="68" fill="{CREAM}"/>' + stamp())
def recap_a():
    b = ''
    for k, (x, r) in enumerate([(-190, -20), (-128, -12), (-64, -6), (0, 0), (64, 6), (128, 12), (190, 20)]):
        b += g(230 + x * .86, 128 + abs(x) * .16, .62, r, face(k))
    return panel(460, 330, b + g(230, 158, 1, 0, rr(-206, 0, 412, 130, 30, BRICK) + rr(-206, 0, 412, 24, 12, YEL) + star(0, 78, 36, CREAM, .32) + rr(-160, 124, 44, 26, 12, YEL) + rr(116, 124, 44, 26, 12, YEL)), '#FFF4EE')
def recap_b():
    b = ''
    cs = [BRICK, NIGHT, GREEN, ORG, NIGHT, BRICK, GREEN]
    for k, (x, y, r) in enumerate([(80, 90, -12), (190, 78, 8), (300, 96, -6), (404, 84, 14), (122, 226, 10), (246, 232, -10), (364, 224, 6)]):
        b += g(x, y, .72, r, stamp(c=cs[k]))
    return panel(460, 330, b, '#FFFFFF')

def main2():
    W, H2 = 1560, 1500
    o = Image.new('RGB', (W, H2), '#FFFFFF'); d = ImageDraw.Draw(o)
    rows = [('甲　翻牌，收進行李箱', ['到了，按「去過了」', '牌翻開，是這一站的圖', '掉進行李箱'], a_frames(), worldmap(pin_bag), recap_a(), '去越多趟，行李箱越大', '收起一趟：這趟的牌都在箱子裡'),
            ('乙　在牌上蓋章', ['到了，按「去過了」', '章蓋下來，手機震一下', '這張牌留著章'], b_frames(), worldmap(pin_stamp), recap_b(), '去越多趟，章越大', '收起一趟：一整頁的章')]
    for r, (t, caps, fr, wm, rc, c1, c2) in enumerate(rows):
        y = 20 + r * 740
        d.text((40, y + 40), t, font=F(40, True), fill=INK, anchor='lm')
        for i, b in enumerate(fr):
            im = png(panel(PW, PH, b), 320, round(320*PH/PW)); o.paste(im, (40 + i*340, y + 90), im)
            d.text((200 + i*340, y + 590), f'{i+1}　{caps[i]}', font=F(24), fill=SUB, anchor='mm')
        for k, (s, c) in enumerate(((wm, c1), (rc, c2))):
            im = png(s, 440, round(440*330/460)); o.paste(im, (1080, y + 90 + k*300 - k*0), im) if k == 0 else o.paste(im.resize((330, 237)), (1080, y + 455), im.resize((330, 237)))
            d.text((1080, y + (430 if k == 0 else 706)), c, font=F(24), fill=SUB, anchor='lm')
    o.save(H/'取代蘿蔔-樣張.png')
main2()
