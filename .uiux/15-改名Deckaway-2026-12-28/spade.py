# 黑桃旅行：行李箱上的星換成黑桃，左上右下兩個小的像撲克牌的角。跑：python spade.py
import re
from draw import *
_P = 'M0 -1C.2 -.6 .9 -.25 .9 .25C.9 .56 .68 .74 .44 .74C.28 .74 .16 .66 .09 .54C.1 .74 .16 .88 .32 1H-.32C-.16 .88 -.1 .74 -.09 .54C-.16 .66 -.28 .74 -.44 .74C-.68 .74 -.9 .56 -.9 .25C-.9 -.25 -.2 -.6 0 -1Z'
def spade(x, y, r, f, rot=0): return f'<path d="{_P}" fill="{f}" transform="translate({x} {y}) rotate({rot}) scale({r})"/>'
def scase(cx, cy, s, body, metal, mark, small=False):
    g = (f'<path d="M-120 -270V-372A44 44 0 0 1 -76 -416H76A44 44 0 0 1 120 -372V-270" fill="none" stroke="{metal}" stroke-width="58"/>'
        + rr(-190, 270, 96, 96, 40, metal) + rr(94, 270, 96, 96, 40, metal) + rr(-270, -290, 540, 610, 76, body) + spade(0, 15, 176, mark))
    if not small: g += spade(-196, -206, 48, mark) + spade(196, 236, 48, mark, 180)
    return f'<g transform="translate({cx} {cy}) scale({s})">{g}</g>'
def icon(): return svg(1024, 1024, bg(BRICK) + scase(512, 540, 1, CREAM, YEL, NIGHT))
def back():
    s = back_c(); return s.replace(case(80, 120, .074, CREAM, YEL, BRICK), scase(80, 120, .074, CREAM, YEL, NIGHT))
if __name__ == '__main__':
    assert back() != back_c()
    (H/'svg/icon-spade.svg').write_text(icon(), encoding='utf-8'); (H/'svg/back-spade.svg').write_text(back(), encoding='utf-8')
    png(icon(), 1024).convert('RGB').save(H/'icon-spade-1024.png')
    o = Image.new('RGB', (1180, 480), '#F7F4EC'); x = 30
    for z in (400, 180, 87, 58, 40):
        im = mask(png(icon(), z), z*.225); o.paste(im, (x, 40), im); x += z + 24
    im = png(back(), 236, 348); o.paste(im, (900, 40), im)
    pin = svg(1080, 1080, f'<rect width="1080" height="1080" fill="#CFE3EA"/>' + scase(540, 580, 1.05, BRICK, ORG, CREAM))
    for z, px in ((140, 454), (60, 620), (34, 700)): o.paste(png(pin, z), (px, 280))
    o.save(H/'黑桃-樣張.png')
