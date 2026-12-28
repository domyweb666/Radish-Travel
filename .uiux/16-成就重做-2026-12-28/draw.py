# 成就重做的三種樣子：甲 行李箱貼紙、乙 護照章、丙 一副撲克牌。同一批成就、同一個人的進度。跑：python draw.py
import sys, io, math
from pathlib import Path
H=Path(__file__).parent; sys.path.insert(0,str(H.parent/'15-改名Deckaway-2026-12-28'))
from draw import NIGHT,DEEP,YEL,ORG,BRICK,GREEN,LEAF,CREAM,BROWN,PUR
import resvg_py
from PIL import Image
from spade import spade
SKY,PINK,ROOF='#9DD3E8','#F2A7A3','#4A4A50'
BG,INK,SUB='#F7F4EC','#1D1D1F','#77726A'
# 圖都畫在 100×100。{a} 主色 {b} 副色 {c} 亮 {d} 深 {e} 點綴
I=dict(
 sign='<rect x="46" y="20" width="8" height="70" fill="{d}"/><path d="M20 26H70L82 37L70 48H20Z" fill="{a}"/><path d="M80 54H34L22 64L34 74H80Z" fill="{b}"/><circle cx="50" cy="16" r="6" fill="{e}"/>',
 shoe='<path d="M14 40C22 46 32 44 36 34L44 30C50 46 64 52 82 54C90 55 92 62 91 70H14Z" fill="{a}"/><rect x="11" y="68" width="82" height="11" rx="5" fill="{c}"/><path d="M42 42L52 35M49 49L58 41M57 54L65 46" stroke="{c}" stroke-width="4" stroke-linecap="round"/><path d="M14 40C20 45 28 45 33 40V55H14Z" fill="{b}"/><path d="M8 26H24M4 34H16" stroke="{e}" stroke-width="4" stroke-linecap="round"/>',
 city='<circle cx="68" cy="30" r="13" fill="{e}"/><rect x="12" y="46" width="22" height="42" fill="{a}"/><rect x="38" y="24" width="20" height="64" fill="{b}"/><path d="M48 8L52 24H44Z" fill="{b}"/><rect x="62" y="52" width="26" height="36" fill="{a}"/><path d="M17 54h5v6h-5zM25 54h5v6h-5zM17 66h5v6h-5zM25 66h5v6h-5zM43 32h4v6h-4zM50 32h4v6h-4zM43 46h4v6h-4zM50 46h4v6h-4zM43 60h4v6h-4zM50 60h4v6h-4zM68 60h5v6h-5zM78 60h5v6h-5zM68 72h5v6h-5zM78 72h5v6h-5z" fill="{c}"/>',
 again='<path d="M82 50A32 32 0 1 1 68 24" fill="none" stroke="{a}" stroke-width="9" stroke-linecap="round"/><path d="M60 8L84 24L60 36Z" fill="{a}"/><path d="M50 34C41 34 35 40 35 48C35 59 50 70 50 70C50 70 65 59 65 48C65 40 59 34 50 34Z" fill="{b}"/><circle cx="50" cy="48" r="6" fill="{c}"/>',
 week='<path d="M10 78Q50 58 90 78V90H10Z" fill="{b}"/><circle cx="50" cy="44" r="19" fill="{e}"/><path d="M50 8V18M22 18L29 26M78 18L71 26M12 44H23M77 44H88" stroke="{e}" stroke-width="6" stroke-linecap="round"/><path d="M34 84V62M66 84V62" stroke="{d}" stroke-width="4"/><path d="M34 62Q50 82 66 62" fill="none" stroke="{a}" stroke-width="9"/>',
 cup='<path d="M20 40H70V64Q70 84 45 84Q20 84 20 64Z" fill="{a}"/><path d="M70 47H78Q86 47 86 56Q86 66 70 66" fill="none" stroke="{a}" stroke-width="7"/><ellipse cx="45" cy="41" rx="25" ry="7" fill="{d}"/><path d="M34 30Q28 22 34 12M46 30Q40 22 46 12M58 30Q52 22 58 12" fill="none" stroke="{b}" stroke-width="4.5" stroke-linecap="round"/><rect x="14" y="86" width="62" height="6" rx="3" fill="{b}"/>',
 bowl='<path d="M12 48H88Q86 86 50 86Q14 86 12 48Z" fill="{a}"/><rect x="34" y="84" width="32" height="8" rx="3" fill="{d}"/><path d="M18 48Q22 32 36 36Q44 24 56 34Q70 26 82 48Z" fill="{c}"/><circle cx="38" cy="42" r="8" fill="{e}"/><path d="M60 40L86 8M68 42L94 14" stroke="{d}" stroke-width="5" stroke-linecap="round"/><path d="M14 58Q32 68 50 58T86 58" fill="none" stroke="{c}" stroke-width="4"/>',
 cam='<rect x="10" y="32" width="80" height="50" rx="9" fill="{a}"/><path d="M34 32L40 20H60L66 32Z" fill="{a}"/><rect x="10" y="44" width="80" height="12" fill="{b}"/><circle cx="50" cy="57" r="20" fill="{c}"/><circle cx="50" cy="57" r="13" fill="{d}"/><circle cx="45" cy="52" r="4" fill="{c}"/><circle cx="79" cy="38" r="4" fill="{e}"/>',
 mount='<circle cx="72" cy="28" r="12" fill="{e}"/><path d="M4 78L38 22L72 78Z" fill="{a}"/><path d="M27 40L38 22L49 40L43 46L38 39L33 46Z" fill="{c}"/><path d="M44 78L68 44L94 78Z" fill="{b}"/><path d="M4 80Q16 72 28 80T52 80T76 80T98 80V92H4Z" fill="{d}"/>',
 pen='<rect x="16" y="14" width="56" height="74" rx="6" fill="{b}"/><rect x="16" y="14" width="12" height="74" rx="4" fill="{a}"/><path d="M36 32H62M36 46H62M36 60H52" stroke="{c}" stroke-width="5" stroke-linecap="round"/><path d="M56 74L82 36L92 43L66 81L54 86Z" fill="{e}"/>',
 bag='<path d="M22 36H78L84 88H16Z" fill="{a}"/><path d="M36 44V28Q36 14 50 14Q64 14 64 28V44" fill="none" stroke="{d}" stroke-width="6"/><path d="M50 74L36 60Q34 51 42 50Q48 50 50 56Q52 50 58 50Q66 51 64 60Z" fill="{c}"/>',
 map='<path d="M10 26L36 16L64 26L90 16V76L64 86L36 76L10 86Z" fill="{c}"/><path d="M36 16L64 26V86L36 76Z" fill="{b}"/><path d="M20 70Q34 50 48 58T78 34" fill="none" stroke="{a}" stroke-width="5" stroke-dasharray="8 6"/><path d="M72 28L84 40M84 28L72 40" stroke="{a}" stroke-width="6" stroke-linecap="round"/>')
C=lambda a,b,c=CREAM,d=BROWN,e=YEL:dict(a=a,b=b,c=c,d=d,e=e)
# 名稱、怎樣算、圖、角上的字、花色、拿到了沒(進度)、貼紙底色與圖的顏色、貼紙形狀
A=[('第一站','去過 1 站','sign','1站','S',1,NIGHT,C(BRICK,ORG,e=YEL,d=CREAM),'circle'),
('腿好痠','去過 30 站','shoe','30站','S',1,YEL,C(BRICK,ORG,e=NIGHT),'shield'),
('又來了','同一個城市去 2 趟','again','2趟','S',1,GREEN,C(CREAM,ORG,c=GREEN),'circle'),
('三座城市','去過 3 個城市','city','3城','S','2 / 3',SKY,C(NIGHT,BRICK),'ticket'),
('放長假','一趟玩滿 7 天','week','7天','S','5 / 7',SKY,C(BRICK,LEAF),'oval'),
('吃貨','去過 10 個吃的地方','bowl','10家','H',1,ORG,C(BRICK,CREAM,e=GREEN),'circle'),
('續命咖啡','去過 5 家咖啡店','cup','5家','H',1,LEAF,C(CREAM,BRICK,d=BROWN),'oval'),
('有山有海','去過 5 個看風景的地方','mount','5處','H','3 / 5',SKY,C(PUR,GREEN,d=NIGHT),'penn'),
('第一張照片','在一站放 1 張照片','cam','1張','D',1,PINK,C(NIGHT,BRICK,d=NIGHT),'ticket'),
('寫了 30 句','30 站寫了那一句','pen','30句','D','12 / 30',YEL,C(NIGHT,BRICK,e=ORG),'shield'),
('替人跑腿','代購買到 5 樣','bag','5樣','D','2 / 5',GREEN,C(ORG,BRICK),'circle'),
('排好第一趟','排出 1 趟行程','map','1趟','C',1,BRICK,C(BRICK,YEL,c=CREAM),'ticket')]
def ic(k,c): 
    s=I[k]
    for q,v in c.items(): s=s.replace('{'+q+'}',v)
    return s
def tx(x,y,s,z,f=INK,w=400,a='middle',x2=''): return f'<text x="{x}" y="{y}" font-family="Microsoft JhengHei" font-size="{z}" font-weight="{w}" fill="{f}" text-anchor="{a}" {x2}>{s}</text>'
def g(x,y,s,b,r=0): return f'<g transform="translate({x} {y}) rotate({r}) scale({s})">{b}</g>'
SH=dict(circle='<circle r="50" {}/>',oval='<ellipse rx="56" ry="43" {}/>',ticket='<rect x="-54" y="-40" width="108" height="80" rx="13" {}/>',
 shield='<path d="M-46 -46H46V6C46 32 22 46 0 56C-22 46 -46 32 -46 6Z" {}/>',penn='<path d="M-52 42L-6 -48Q0 -56 6 -48L52 42Q54 50 46 50H-46Q-54 50 -52 42Z" {}/>')
def sticker(t,got=True):
    n,_,k,_,_,_,bg,c,sh=t; s=SH[sh]; z=dict(circle=.74,oval=.66,ticket=.7,shield=.7,penn=.56)[sh]; dy=dict(penn=14,shield=-2).get(sh,0)
    if not got: return s.format(f'fill="#EFEADD" stroke="#B9B1A0" stroke-width="2.4" stroke-dasharray="7 5"')+g(-50*z,-50*z+dy,z,f'<g opacity=".34">{ic(k,C("#8C8575","#ABA392",c="#EFEADD",d="#8C8575",e="#ABA392"))}</g>')
    return (g(1.5,3.5,1,s.format('fill="#000" fill-opacity=".20" stroke="#000" stroke-opacity=".20" stroke-width="10" stroke-linejoin="round"'))+s.format('fill="#fff" stroke="#fff" stroke-width="10" stroke-linejoin="round"')+s.format(f'fill="{bg}"')+g(-50*z,-50*z+dy,z,ic(k,c)))
def stampm(t,got,col):
    n,_,k,q,_,_,_,_,sh=t; s=SH['circle' if sh in('circle','oval') else sh]; z=.56; dy=dict(penn=12).get(sh,-4)
    if not got: return s.format('fill="none" stroke="#C9BFA8" stroke-width="2" stroke-dasharray="3 5"')
    b=s.format(f'fill="none" stroke="{col}" stroke-width="4.5"')+g(0,0,.88,s.format(f'fill="none" stroke="{col}" stroke-width="1.8"'))+g(-50*z,-50*z+dy,z,ic(k,C(col,col,c="#FBF3DF",d=col,e=col)))
    return f'<g opacity=".88">{b}</g>'
def suit(x,y,r,s,f):
    if s=='S': return spade(x,y,r,f)
    p=dict(H='M0 .95C-.3 .6 -1 .2 -1 -.3C-1 -.72 -.7 -.9 -.48 -.9C-.22 -.9 -.06 -.72 0 -.5C.06 -.72 .22 -.9 .48 -.9C.7 -.9 1 -.72 1 -.3C1 .2 .3 .6 0 .95Z',D='M0 -1L.72 0L0 1L-.72 0Z')
    if s=='C': return g(x,y,r,f'<circle cy="-.48" r=".46" fill="{f}"/><circle cx="-.5" cy=".22" r=".46" fill="{f}"/><circle cx=".5" cy=".22" r=".46" fill="{f}"/><path d="M-.1 0H.1C.1 .5 .15 .8 .34 1H-.34C-.15 .8 -.1 .5 -.1 0Z" fill="{f}"/>')
    return f'<path d="{p[s]}" fill="{f}" transform="translate({x} {y}) scale({r})"/>'
def pcard(t,got):
    n,_,k,q,s,_,bg,c,_=t; col=NIGHT if s in 'SC' else BRICK
    num=''.join(ch for ch in q if ch.isdigit())
    if not got: return f'<rect x="-46" y="-64" width="92" height="128" rx="9" fill="#EFEADD" stroke="#B9B1A0" stroke-width="2" stroke-dasharray="6 5"/>'+tx(-34,-42,num,17,'#A79F8E',700,'middle')+suit(-34,-29,7,s,'#A79F8E')+g(-33,-28,.66,f'<g opacity=".34">{ic(k,C("#8C8575","#ABA392",c="#EFEADD",d="#8C8575",e="#ABA392"))}</g>')
    ck=dict(c); 
    if ck['a']==CREAM: ck['a']=ORG if k=='cup' else GREEN; ck['c']=CREAM
    if ck['d']==CREAM: ck['d']=BROWN
    if k in('pen','bowl'): ck['c']=YEL if k=='bowl' else CREAM
    if k=='map': ck['c']=LEAF
    if k=='bowl': ck['b']=ORG
    return f'<rect x="-46" y="-61" width="92" height="128" rx="9" fill="#000" opacity=".12"/><rect x="-46" y="-64" width="92" height="128" rx="9" fill="#FFFBF1" stroke="{BROWN}" stroke-width="1.4"/>'+tx(-34,-42,num,17,col,700)+suit(-34,-29,7,s,col)+g(34,29,1,suit(0,0,7,s,col)+tx(0,-7,num,17,col,700,x2=''),180).replace('translate(34 29)','translate(34 29)')+g(-33,-28,.66,ic(k,ck))
def phone(body,h=1): return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 390 844"><clipPath id="p"><rect width="390" height="844" rx="44"/></clipPath><g clip-path="url(#p)"><rect width="390" height="844" fill="{BG}"/>{body}</g><rect x="1" y="1" width="388" height="842" rx="43" fill="none" stroke="#D9D2C2" stroke-width="2"/></svg>'
def head(sub): return f'<circle cx="38" cy="66" r="20" fill="#fff"/><path d="M42 58L34 66L42 74" fill="none" stroke="{INK}" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>'+tx(20,124,'成就',32,INK,700,'start')+tx(20,150,sub,15,SUB,400,'start')
got=[t for t in A if t[5]==1]
def cell(x,y,t,b,dy=74): p='' if t[5]==1 else t[5]; return b+tx(x,y+dy,t[0],15,INK if t[5]==1 else SUB,700)+tx(x,y+dy+19,p or t[1],12 if not p else 13,SUB)
def pa():
    b=head('行李箱上貼了 7 張')
    b+=f'<path d="M140 190V178Q140 164 154 164H236Q250 164 250 178V190" fill="none" stroke="{YEL}" stroke-width="13"/>'+f'<rect x="60" y="436" width="40" height="22" rx="9" fill="{YEL}"/><rect x="290" y="436" width="40" height="22" rx="9" fill="{YEL}"/><rect x="24" y="186" width="342" height="258" rx="30" fill="{BRICK}"/>'
    b+=''.join(f'<rect x="{x}" y="186" width="16" height="258" fill="#B14A31"/>' for x in(62,312))+f'<rect x="24" y="186" width="342" height="258" rx="30" fill="none" stroke="#A8432C" stroke-width="3"/>'
    P=[(92,250,-10,.86),(194,240,6,.92),(300,254,-7,.84),(86,372,8,.86),(188,346,-9,.9),(300,362,10,.88),(196,418,0,.0)]
    for t,(x,y,r,s) in zip([A[0],A[1],A[2],A[5],A[6],A[8],A[11]],P):
        if s: b+=g(x,y,s,sticker(t),r)
    b=b.replace('</g>END','')+g(246,410,.62,sticker(A[11]),-5)
    b+=tx(20,500,'走到哪',20,INK,700,'start')
    for i,t in enumerate([A[1],A[2],A[3]]): b+=cell(75+i*120,566,t,g(75+i*120,562,.86,sticker(t,t[5]==1)))
    b+=tx(20,706,'吃喝玩',20,INK,700,'start')
    for i,t in enumerate([A[5],A[6],A[7]]): b+=cell(75+i*120,772,t,g(75+i*120,768,.86,sticker(t,t[5]==1)))
    return phone(b)
def pb():
    b=head('蓋了 7 個章'); page='#FBF3DF'
    b+=f'<rect x="16" y="172" width="358" height="500" rx="16" fill="{NIGHT}"/><rect x="24" y="180" width="342" height="484" rx="10" fill="{page}"/>'+''.join(f'<path d="M24 {y}Q110 {y-16} 195 {y}T366 {y}" fill="none" stroke="#EBDDBB" stroke-width="1.5"/>' for y in range(204,664,17))+f'<path d="M24 422H366" stroke="#D8C9A2" stroke-width="2"/>'
    P=[(A[0],86,244,-12,.98,BRICK),(A[1],198,250,7,.98,NIGHT),(A[2],306,240,-6,1,GREEN),(A[3],84,362,5,.95,0),(A[6],196,364,-10,.98,BRICK),(A[5],306,356,9,1,NIGHT),(A[8],90,492,-7,1,GREEN),(A[4],202,486,0,.92,0),(A[11],306,496,8,.98,BRICK),(A[7],92,602,4,.9,0),(A[9],200,602,-4,.86,0),(A[10],304,604,0,.88,0)]
    for t,x,y,r,s,c in P: b+=g(x,y,s,stampm(t,c!=0,c),r)
    b+=f'<rect x="16" y="692" width="358" height="112" rx="20" fill="#fff"/>'+g(74,748,.76,stampm(A[1],True,NIGHT),7)+tx(134,736,'腿好痠',19,INK,700,'start')+tx(134,760,'去過 30 站',14,SUB,400,'start')+tx(134,782,'2026/12/28 在東京',14,SUB,400,'start')
    return phone(b)
def pc():
    b=head('翻開了 7 張')
    for r,(s,n,L) in enumerate((('S','走到哪',[A[1],A[2],A[3]]),('H','吃喝玩',[A[5],A[6],A[7]]),('D','留下來的',[A[8],A[9],A[10]]))):
        y=196+r*224; col=NIGHT if s in'SC' else BRICK
        b+=suit(30,y-7,9,s,col)+tx(46,y,n,20,INK,700,'start')
        for i,t in enumerate(L): b+=cell(75+i*120,y+84,t,g(75+i*120,y+84,.98,pcard(t,t[5]==1)),82)
    return phone(b)
def png(s,w): return Image.open(io.BytesIO(bytes(resvg_py.svg_to_bytes(svg_string=s,width=w)))).convert('RGBA')
def lab(s,w,h): return png(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}">{s}</svg>',w)
W=560; o=Image.new('RGB',(3*W+160,1400),'#FFFFFF')
for i,(f,t,s) in enumerate(((pa,'甲　行李箱貼紙','走到一個，就貼一張在行李箱上'),(pb,'乙　護照章','走到一個，就在護照蓋一個章'),(pc,'丙　一副撲克牌','四種花色就是四類，角上是數字'))):
    x=40+i*(W+40); im=lab(tx(0,44,t,40,INK,700,'start')+tx(0,88,s,24,SUB,400,'start'),W,110); o.paste(im,(x,20),im)
    im=png(f(),W); o.paste(im,(x,150),im)
o.save(H/'樣張.png'); print(o.size)
