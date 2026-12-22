# 把 app 的首爾資料塞進 template.html，產出單檔 index.html
import json, pathlib
here = pathlib.Path(__file__).parent
R = here.parent.parent / 'ios/RadishCore/Sources/RadishCore/Resources'
d = json.loads((R / 'seoul.json').read_text(encoding='utf-8'))
c = json.loads((R / 'seoul-checked.json').read_text(encoding='utf-8'))
places = [p for p in d['places'] if p['id'] not in c['drop']] + [a['place'] for a in c['add']]
out, seen = [], set()
for p in places:
    if p['id'] in seen: continue
    seen.add(p['id'])
    f = c['facts'].get(p['id'], {})
    o = {k: p[k] for k in ('id', 'n', 'a', 's', 'c', 'ic', 'f', 'fee', 'b', 'star') if p.get(k)}
    tip = f.get('plainTip') or p.get('tip') or f.get('tip')
    if tip: o['tip'] = tip
    for k in ('parts', 'closed', 'partsOn'):
        if f.get(k): o[k] = f[k]
    out.append(o)
data = {'area': d['area'], 'adj': d['adj'], 'hotel': {k: v['n'] for k, v in d['hotel'].items()}, 'cat': d['cat'], 'places': out, 'checked': c['checked']}
t = (here / 'template.html').read_text(encoding='utf-8')
(here / 'index.html').write_text(t.replace('/*DATA*/null', json.dumps(data, ensure_ascii=False, separators=(',', ':'))), encoding='utf-8')
print(len(out))
if __import__('sys').argv[1:]:
    for o in out: print(o['id'], o['n'], o['a'], o['s'], o['c'], o.get('ic'), o.get('f'), o.get('fee'), o.get('tip', '')[:40])
