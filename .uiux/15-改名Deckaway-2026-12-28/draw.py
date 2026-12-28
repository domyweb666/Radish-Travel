# Deckaway 圖示與牌背樣張。跑：python draw.py（在這個資料夾裡）。只畫樣張，不碰 app。
import math, io
from pathlib import Path
import resvg_py
from PIL import Image, ImageDraw, ImageFont
NIGHT, DEEP, YEL, ORG, BRICK, GREEN, LEAF, CREAM, BROWN, PUR = (
    '#2B2F6B', '#23275C', '#FFD257', '#FF9A3D', '#C4553A', '#3F7D4E', '#A8D5A2', '#FFF4E0', '#3A1A04', '#9A86C6')
H = Path(__file__).parent

def rr(x, y, w, h, r, f, extra=''):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{f}" {extra}/>'
def star(cx, cy, r, f, k=0.3):
    p = []
    for i in range(8):
        a = math.pi / 4 * i - math.pi / 2; q = r if i % 2 == 0 else r * k
        p.append(f'{cx+q*math.cos(a):.1f},{cy+q*math.sin(a):.1f}')
    return f'<polygon points="{" ".join(p)}" fill="{f}"/>'
def svg(w, h, body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}">{body}</svg>'
def bg(c):
    return f'<rect id="bg" width="1024" height="1024" fill="{c}"/>'

# ---------- 圖示 ----------
def hand(cx, cy, k, pip):
    # 一手牌：外面的先畫，中間那張在最上面。k 是縮放
    out = ''
    for a, c, m in ((-46, ORG, CREAM), (46, ORG, CREAM), (-23, CREAM, BRICK), (23, CREAM, BRICK), (0, ORG, CREAM)):
        out += (f'<g transform="translate({cx} {cy}) scale({k}) rotate({a})">' + rr(-126, -590, 252, 400, 40, c)
            + (star(0, -478, 66, m) if pip else '') + '</g>')
    return out

def icon_a():
    # 一手牌攤開，剛好是日出的光
    cx, cy = 512, 748
    return svg(1024, 1024, bg(NIGHT) + '<g id="layer-cards">' + hand(cx, cy, .9, True)
        + '</g><g id="layer-sun">' + f'<path d="M{cx-214} {cy}A214 214 0 0 1 {cx+214} {cy}Z" fill="{NIGHT}"/>'
        + f'<path d="M{cx-180} {cy}A180 180 0 0 1 {cx+180} {cy}Z" fill="{YEL}"/>'
        + rr(172, cy + 36, 680, 50, 25, CREAM) + '</g>')

def scene(x, y, w, h):
    # 拱窗裡：太陽、山、一條路。畫在 100×150 的格子
    return (f'<svg x="{x}" y="{y}" width="{w}" height="{h}" viewBox="0 0 100 150" overflow="visible">'
        '<clipPath id="arch"><path d="M0 150V50A50 50 0 0 1 100 50V150Z"/></clipPath><g clip-path="url(#arch)">'
        f'<rect width="100" height="150" fill="{NIGHT}"/><circle cx="50" cy="66" r="29" fill="{YEL}"/>'
        f'<path d="M0 84Q50 66 100 84V150H0Z" fill="{GREEN}"/>'
        f'<path d="M47 76H54C62 92 34 98 40 112C46 126 78 130 82 150H22C24 128 16 118 20 106C24 92 50 90 47 76Z" fill="{CREAM}"/></g>'
        f'<path d="M22 149H82V152H22Z" fill="{CREAM}"/></svg>')

def icon_b():
    # 一張牌，裡面是要去的地方
    return svg(1024, 1024, bg(ORG) + '<g id="layer-card" transform="rotate(-9 512 512)">'
        + rr(232, 122, 560, 780, 72, CREAM) + scene(300, 196, 424, 636) + '</g>')

def case(cx, cy, s, body, metal, mark):
    # 牌做成的行李箱。body 460×560，中心在 cx, cy
    g = (f'<path d="M-120 -270V-372A44 44 0 0 1 -76 -416H76A44 44 0 0 1 120 -372V-270" fill="none" stroke="{metal}" stroke-width="58"/>'
        + rr(-190, 270, 96, 96, 40, metal) + rr(94, 270, 96, 96, 40, metal)
        + rr(-270, -290, 540, 610, 76, body) + star(0, 15, 196, mark, .32)
        + star(-188, -208, 44, mark) + star(188, 238, 44, mark))
    return f'<g transform="translate({cx} {cy}) scale({s})">{g}</g>'

def icon_c():
    return svg(1024, 1024, bg(BRICK) + '<g id="layer-case">' + case(512, 540, 1, CREAM, YEL, NIGHT) + '</g>')

# ---------- 牌背 160×236，倒過來看也一樣 ----------
def frame(base, line, thin):
    return (rr(0, 0, 160, 236, 11, CREAM) + rr(6, 6, 148, 224, 7, base)
        + rr(11, 11, 138, 214, 4, 'none', f'stroke="{line}" stroke-width="2"')
        + rr(15.5, 15.5, 129, 205, 2, 'none', f'stroke="{thin}" stroke-width="1"'))
def twice(b):
    return b + f'<g transform="rotate(180 80 118)">{b}</g>'
def corners(c, r=7):
    return ''.join(star(x, y, r, c) for x in (28, 132) for y in (28, 208))

def back_a():
    cx, cy = 80, 112
    half = (hand(cx, cy, .115, True) + f'<path d="M{cx-27} {cy}A27 27 0 0 1 {cx+27} {cy}Z" fill="{NIGHT}"/>'
        + f'<path d="M{cx-23} {cy}A23 23 0 0 1 {cx+23} {cy}Z" fill="{YEL}"/>' + star(80, 32, 5, YEL))
    return svg(160, 236, frame(NIGHT, YEL, ORG) + twice(half) + rr(24, 115.5, 112, 5, 2.5, CREAM) + corners(YEL, 6))

def back_b():
    half = f'<circle cx="99" cy="73" r="13" fill="{YEL}"/>' + star(56, 72, 6, CREAM)
    return svg(160, 236, frame(ORG, CREAM, BRICK) + '<clipPath id="o"><ellipse cx="80" cy="118" rx="50" ry="80"/></clipPath><clipPath id="land"><path d="M20 104Q50 84 80 96T140 88V132Q110 152 80 140T20 148Z"/></clipPath>'
        + f'<ellipse cx="80" cy="118" rx="54" ry="84" fill="{CREAM}"/><g clip-path="url(#o)">'
        + rr(20, 30, 120, 176, 0, NIGHT) + twice(half)
        + f'<path d="M20 104Q50 84 80 96T140 88V132Q110 152 80 140T20 148Z" fill="{GREEN}"/>'
        + f'<path d="M97 90C104 108 62 108 80 118C98 128 56 128 63 146" fill="none" stroke="{CREAM}" stroke-width="10" clip-path="url(#land)"/></g>'
        + corners(CREAM))

def back_c():
    dots = ''
    for j in range(9):
        for i in range(6):
            x = 80 + (i - 2.5) * 21 + (0 if j % 2 else 10.5); y = 118 + (j - 4) * 23.5
            if 24 < x < 136 and ((x - 80) / 46) ** 2 + ((y - 118) / 52) ** 2 > 1:
                dots += star(x, y, 5.5, ORG)
    return svg(160, 236, frame(BRICK, YEL, ORG) + dots
        + f'<circle cx="80" cy="118" r="42" fill="{NIGHT}" stroke="{YEL}" stroke-width="2.5"/>' + case(80, 120, .074, CREAM, YEL, BRICK))

def png(s, w, h=None):
    return Image.open(io.BytesIO(bytes(resvg_py.svg_to_bytes(svg_string=s, width=w, height=h or w)))).convert('RGBA')
def mask(im, r):
    m = Image.new('L', (im.width*4, im.height*4), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, m.width-1, m.height-1], radius=int(r*4), fill=255)
    im = im.copy(); im.putalpha(m.resize(im.size, Image.LANCZOS)); return im

def main():
    sets = [('A', '牌扇日出', '五張牌攤開，就是日出的光', icon_a(), back_a()),
            ('B', '牌裡的風景', '一張牌，裡面是你要去的地方', icon_b(), back_b()),
            ('C', '牌做的行李箱', '把牌裝上提把就出門', icon_c(), back_c())]
    f = lambda z, b=False: ImageFont.truetype('C:/Windows/Fonts/msjh' + ('bd' if b else '') + '.ttc', z)
    cw, W, Ht = 560, 1680, 1560
    o = Image.new('RGB', (W, Ht), '#F7F4EC'); d = ImageDraw.Draw(o)
    d.rectangle([0, 800, W, Ht], fill=DEEP)
    for i, (k, n, t, ic, bk) in enumerate(sets):
        (H/'svg'/f'icon-{k}.svg').write_text(ic, encoding='utf8'); (H/'svg'/f'back-{k}.svg').write_text(bk, encoding='utf8')
        x = i * cw; c = x + cw // 2
        d.text((c, 52), f'{k}　{n}', font=f(38, True), fill='#1D1D1F', anchor='mm')
        d.text((c, 100), t, font=f(25), fill='#5F5B54', anchor='mm')
        im = mask(png(ic, 400), 400*.2237); o.paste(im, (c-200, 140), im)
        for z, cx in ((120, c-110), (58, c+20), (40, c+110)):
            s = mask(png(ic, z), z*.2237); o.paste(s, (cx-z//2, 650-z//2), s)
        b = png(bk, 380, round(380*236/160)); o.paste(b, (c-190, 890), b)
    d.text((W//2, 750), '上面是縮小後在主畫面、設定裡的樣子', font=f(24), fill='#5F5B54', anchor='mm')
    d.text((W//2, 845), '同一組的牌背', font=f(28, True), fill=CREAM, anchor='mm')
    o.save(H/'樣張.png')
if __name__ == "__main__":
    main()
