# 22 張行李箱貼紙。跑：python stickers.py（總覽）；python stickers.py export（輸出到 app 的 Assets）
import sys, json
from pathlib import Path
src=(Path(__file__).parent/'draw.py').read_text(encoding='utf-8').split('\nW=560;')[0]; exec(src)
I.update(
 sole='<path d="M36 10C52 6 60 18 58 34C57 44 56 50 58 60C62 78 56 94 42 94C28 94 24 80 27 64C29 52 22 44 22 32C22 20 27 12 36 10Z" fill="{a}"/><path d="M29 26H53M28 36H52M33 76H54M34 85H50" stroke="{d}" stroke-width="5" stroke-linecap="round"/><ellipse cx="42" cy="55" rx="9" ry="10" fill="{e}"/><path d="M68 26L80 18M71 40H86M68 54L80 62" stroke="{b}" stroke-width="5.5" stroke-linecap="round"/>',
 globe='<circle cx="46" cy="54" r="34" fill="{a}"/><path d="M22 38Q34 24 46 32Q52 40 42 46Q36 60 26 56Q16 50 22 38ZM56 52Q70 46 76 58Q74 74 62 78Q54 70 58 64Q50 60 56 52ZM40 70Q48 68 48 78Q44 84 38 80Z" fill="{b}"/><path d="M8 76Q40 6 84 22" fill="none" stroke="{c}" stroke-width="4" stroke-dasharray="7 6" stroke-linecap="round"/><g transform="translate(82 21) rotate(18)"><path d="M-14 -3H8Q16 -3 16 1Q16 4 8 4H-14Z" fill="{e}"/><path d="M-2 0L-10 -15H-4L7 -1ZM-2 2L-10 16H-4L7 3ZM-13 0L-18 -8H-13L-8 0Z" fill="{e}"/></g>',
 frame='<path d="M50 8L30 24H70Z" fill="none" stroke="{d}" stroke-width="3.5"/><circle cx="50" cy="8" r="4" fill="{d}"/><rect x="12" y="24" width="76" height="62" rx="4" fill="{a}"/><rect x="21" y="33" width="58" height="44" fill="{c}"/><circle cx="64" cy="46" r="7" fill="{e}"/><path d="M21 77V66L38 48L52 64L60 57L79 74V77Z" fill="{b}"/>',
 moon='<path d="M44 8A34 34 0 1 0 78 52A28 28 0 0 1 44 8Z" fill="{e}"/><path d="M70 30V22" stroke="{c}" stroke-width="3.5"/><rect x="62" y="28" width="17" height="5" rx="2" fill="{c}"/><rect x="58" y="32" width="25" height="28" rx="11" fill="{a}"/><path d="M66 33V59M75 33V59" stroke="{b}" stroke-width="3"/><rect x="62" y="59" width="17" height="5" rx="2" fill="{c}"/><path d="M70 64V74" stroke="{b}" stroke-width="4"/><circle cx="90" cy="16" r="3.5" fill="{c}"/><circle cx="88" cy="76" r="3" fill="{c}"/><circle cx="56" cy="15" r="2.6" fill="{c}"/>',
 bags='<path d="M8 40H54L58 88H4Z" fill="{b}"/><path d="M20 46V34Q20 22 31 22Q42 22 42 34V46" fill="none" stroke="{d}" stroke-width="5"/><path d="M46 30H88L94 88H40Z" fill="{a}"/><path d="M57 38V24Q57 11 67 11Q77 11 77 24V38" fill="none" stroke="{d}" stroke-width="5"/><path d="M42 66H92" stroke="{c}" stroke-width="8"/>',
 box='<path d="M50 16L90 32V74L50 92L10 74V32Z" fill="{a}"/><path d="M50 50L90 32V74L50 92Z" fill="{b}"/><path d="M28 24L68 41V56L60 52V45L20 28Z" fill="{c}"/><path d="M29 72L18 61Q16 54 23 53Q28 54 29 59Q31 55 36 58Q42 62 40 68Z" fill="{e}"/>',
 photos='<g transform="rotate(-14 40 50)"><rect x="12" y="20" width="50" height="60" rx="3" fill="{c}"/><rect x="17" y="25" width="40" height="38" fill="{a}"/></g><g transform="rotate(9 60 52)"><rect x="36" y="22" width="54" height="64" rx="3" fill="#fff"/><rect x="41" y="27" width="44" height="42" fill="{b}"/><circle cx="73" cy="39" r="6" fill="{e}"/><path d="M41 69V60L55 44L67 58L73 52L85 64V69Z" fill="{d}"/></g>',
 bill='<path d="M18 10H68V88L60 82L52 88L43 82L34 88L26 82L18 88Z" fill="{c}"/><path d="M28 26H58M28 39H58M28 52H44" stroke="{b}" stroke-width="5" stroke-linecap="round"/><circle cx="70" cy="66" r="21" fill="{a}"/><circle cx="70" cy="66" r="15" fill="{e}"/><path d="M70 56V76M64 61H74Q78 66 70 66Q62 66 66 71H76" fill="none" stroke="{a}" stroke-width="3.6"/>',
 fan='<g transform="rotate(-24 50 96)"><rect x="29" y="16" width="42" height="60" rx="5" fill="{a}"/></g><g transform="rotate(24 50 96)"><rect x="29" y="16" width="42" height="60" rx="5" fill="{b}"/></g><rect x="28" y="12" width="44" height="64" rx="5" fill="{c}"/><g transform="translate(50 45) scale(17)"><path d="M0 -1C.2 -.6 .9 -.25 .9 .25C.9 .56 .68 .74 .44 .74C.28 .74 .16 .66 .09 .54C.1 .74 .16 .88 .32 1H-.32C-.16 .88 -.1 .74 -.09 .54C-.16 .66 -.28 .74 -.44 .74C-.68 .74 -.9 .56 -.9 .25C-.9 -.25 -.2 -.6 0 -1Z" fill="{d}"/></g>',
 mark='<path d="M14 26Q32 16 50 28Q68 16 86 26V80Q68 70 50 82Q32 70 14 80Z" fill="{c}"/><path d="M50 28V82" stroke="{b}" stroke-width="3"/><path d="M23 38Q32 34 41 39M23 50Q32 46 41 51M23 62Q32 58 41 63" fill="none" stroke="{b}" stroke-width="4" stroke-linecap="round"/><path d="M60 14H78V62L69 53L60 62Z" fill="{a}"/><circle cx="69" cy="30" r="5" fill="{e}"/>',
 five='<rect x="14" y="20" width="72" height="68" rx="9" fill="{c}"/><path d="M14 38V29Q14 20 23 20H77Q86 20 86 29V38Z" fill="{a}"/><path d="M32 11V27M68 11V27" stroke="{d}" stroke-width="7" stroke-linecap="round"/><g fill="{b}"><circle cx="30" cy="52" r="7"/><circle cx="50" cy="52" r="7"/><circle cx="70" cy="52" r="7"/><circle cx="30" cy="73" r="7"/><circle cx="50" cy="73" r="7"/></g><path d="M62 74L68 80L79 66" fill="none" stroke="{e}" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/>',
 beach='<circle cx="80" cy="22" r="12" fill="{e}"/><path d="M50 24L58 88" stroke="{d}" stroke-width="5" stroke-linecap="round"/><path d="M8 56Q12 18 48 14Q82 16 92 46Q84 40 76 48Q66 40 58 50Q48 42 40 52Q30 44 24 54Q16 48 8 56Z" fill="{a}"/><path d="M48 14Q36 28 40 52Q48 42 58 50Q58 26 48 14Z" fill="{c}"/><path d="M4 86Q28 74 50 84T96 82V96H4Z" fill="{b}"/>')
D=dict((t[2],t) for t in A)
S=[('pull-1','第一站','sign',NIGHT,D['sign'][7],'circle'),('pull-30','腿好痠','shoe',YEL,D['shoe'][7],'shield'),('pull-100','鞋底磨平','sole',PINK,C(BRICK,NIGHT,d=CREAM,e=CREAM),'oval2'),
('city-3','三座城市','city',SKY,D['city'][7],'ticket'),('country-3','出國三次','globe',NIGHT,C('#6FB9D6',LEAF,e=YEL),'circle'),('again-2','又來了','again',GREEN,D['again'][7],'circle'),('long-7','放長假','beach',SKY,C(BRICK,YEL,d=BROWN,e=ORG),'oval'),
('eat-10','吃貨','bowl',ORG,D['bowl'][7],'circle'),('cafe-5','續命咖啡','cup',LEAF,D['cup'][7],'oval'),('nature-5','有山有海','mount',CREAM,C(PUR,GREEN,c='#fff',d='#6FB9D6',e=ORG),'penn'),('art-5','看展的人','frame',PUR,C(YEL,GREEN,c=CREAM,d=NIGHT,e=BRICK),'ticket'),('night-5','還不想睡','moon',NIGHT,C(BRICK,ORG,c=CREAM,e=YEL),'shield'),('shop-5','逛到腳軟','bags',YEL,C(BRICK,NIGHT,d=BROWN,c=CREAM),'circle'),
('photo-1','第一張照片','cam',PINK,D['cam'][7],'ticket'),('photo-50','相簿滿了','photos',GREEN,C(ORG,SKY,d=NIGHT,e=YEL),'circle'),('say-30','寫了 30 句','pen',CREAM,D['pen'][7],'shield'),('spend-20','都有記帳','bill',LEAF,C(BRICK,GREEN,c='#fff',e=YEL),'ticket'),('errand-5','替人跑腿','box',ORG,C(YEL,'#D9A93A',c=BRICK,e=BRICK),'circle'),
('plan-1','排好第一趟','map',BRICK,D['map'][7],'ticket'),('card-5','我的旅行牌','fan',SKY,C(BRICK,ORG,d=NIGHT),'oval2'),
('later-5','留一點下次','mark',PUR,C(BRICK,NIGHT,e=YEL),'shield'),('day-5','一天跑五站','five',ORG,C(BRICK,NIGHT,d=BROWN,e=GREEN,c=CREAM),'oval')]
SH['oval2']='<ellipse rx="45" ry="54" {}/>'
Z=dict(circle=.82,oval=.72,oval2=.76,ticket=.74,shield=.76,penn=.62)
def st(t,got=True):
    i,n,k,bg,c,sh=t; s=SH[sh]; z=Z[sh]; dy=dict(penn=15,shield=-1).get(sh,0)
    if not got: return s.format('fill="#EFEADD" stroke="#B9B1A0" stroke-width="2.4" stroke-dasharray="7 5"')+g(-50*z,-50*z+dy,z,f'<g opacity=".38">{ic(k,C("#8C8575","#ABA392",c="#D3CBBA" if k in("map","bill","five","beach") else "#EFEADD",d="#8C8575" if k not in("sole",) else "#EFEADD",e="#C3BBAA")).replace("#fff","#D6CFBF")}</g>')
    return (''.join(g(1.2,2+j*.9,1,s.format(f'fill="#000" stroke="#000" stroke-width="{10+j*.8}" stroke-linejoin="round" opacity=".055"')) for j in range(4))
        +s.format('fill="#fff" stroke="#fff" stroke-width="10" stroke-linejoin="round"')+s.format(f'fill="{bg}"')+g(-50*z,-50*z+dy,z,ic(k,c)))
def secret(): return SH['circle'].format('fill="#EFEADD" stroke="#B9B1A0" stroke-width="2.4" stroke-dasharray="7 5"')+tx(0,19,'?',54,'#A79F8E',700)
# 沒拿到的在深色模式用的顏色（米色底在黑底上比拿到的還亮）
DARK={"#EFEADD":"#262521","#B9B1A0":"#6B665A","#8C8575":"#E2DACA","#ABA392":"#BDB5A4","#D3CBBA":"#7A7467","#C3BBAA":"#A39B8A","#D6CFBF":"#7A7467","#A79F8E":"#8C8575"}
def night(b):
    for a,z in DARK.items(): b=b.replace(a,z)
    return b
def sq(b): return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="-66 -66 132 132">{b}</svg>'
if len(sys.argv)>1:
    R=H.parent.parent/'ios/Radish/Assets.xcassets/Stickers'; R.mkdir(exist_ok=True)
    info={"info":{"author":"xcode","version":1}}
    (R/'Contents.json').write_text(json.dumps({**info,"properties":{"provides-namespace":True}},indent=2))
    out=[(t[0],st(t)) for t in S]+[(t[0]+'-locked',st(t,False)) for t in S[:-2]]+[('secret-locked',secret())]
    n=0
    for name,b in out:
        d=R/(name+'.imageset'); d.mkdir(exist_ok=True); png(sq(b),660).save(d/(name+'.png'),optimize=True); n+=(d/(name+'.png')).stat().st_size
        im=[{"filename":name+'.png',"idiom":"universal"}]
        if name.endswith('-locked'):
            f=d/(name+'-dark.png'); png(sq(night(b)),660).save(f,optimize=True); n+=f.stat().st_size
            im.append({"appearances":[{"appearance":"luminosity","value":"dark"}],"filename":f.name,"idiom":"universal"})
        (d/'Contents.json').write_text(json.dumps({"images":im,**info},indent=2))
    print(len(out),n//1024,'KB')
else:
    o=Image.new('RGB',(8*230,6*250),BG)
    for j,t in enumerate(S):
        for q in (0,1):
            im=png(sq(st(t,q==0) if not(q and j>19) else secret()),220); o.paste(im,(j%8*230+5,(j//8+q*3)*250+5),im)
            im=lab(tx(115,16,t[1],17,INK,700),230,24); o.paste(im,(j%8*230,(j//8+q*3)*250+224),im)
    o.save(H/'貼紙總覽.png')
