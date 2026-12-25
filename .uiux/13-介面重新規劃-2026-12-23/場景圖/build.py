# 讀 scenes.py，產生預覽（預覽-淺色.png、預覽-深色.png），再跑 export_app.py 把全部的圖匯出給 app。
# 跑法：python build.py（要有 Chrome）；只要預覽加 --preview；只對 app 的資料跟來源一不一樣加 --check
import json, re, subprocess, sys
from pathlib import Path
from scenes import INK, LABELS, SCENES

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
CORE = ROOT / "ios/RadishCore/Sources/RadishCore/Resources"
CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"


def svg_piece(kind, a, ink):
    f = INK[ink]
    if kind == "rect":
        return f'<rect x="{a[0]}" y="{a[1]}" width="{a[2]}" height="{a[3]}" fill="{f}"/>'
    if kind == "oval":
        return f'<ellipse cx="{a[0]}" cy="{a[1]}" rx="{a[2]}" ry="{a[3]}" fill="{f}"/>'
    if kind == "roof":
        x, y, w, rise, inset = a
        return f'<path d="M{x} {y}L{x + inset} {y - rise}H{x + w - inset}L{x + w} {y}Z" fill="{f}"/>'
    if kind == "ring":
        return f'<ellipse cx="{a[0]}" cy="{a[1]}" rx="{a[2]}" ry="{a[3]}" fill="none" stroke="{f}" stroke-width="{a[4]}"/>'
    if kind == "shape":
        return f'<path d="{a[0]}" fill="{f}"/>'
    return (f'<path d="{a[0]}" fill="none" stroke="{f}" stroke-width="{a[1]}" '
            'stroke-linecap="round" stroke-linejoin="round"/>')


def svg(key):
    # shape-rendering 不改，跟 Canvas 一樣有反鋸齒
    return '<svg viewBox="0 0 100 100">' + "".join(svg_piece(*p) for p in SCENES[key]) + "</svg>"


def names():
    table = json.loads((CORE / "scenes.json").read_text("utf8"))["scenes"]
    found = {}

    def walk(o):
        if isinstance(o, dict):
            if "id" in o and "n" in o:
                found[o["id"]] = o["n"]
            for v in o.values():
                walk(v)
        elif isinstance(o, list):
            for v in o:
                walk(v)
    walk(json.loads((CORE / "seoul.json").read_text("utf8")))
    walk(json.loads((CORE / "seoul-checked.json").read_text("utf8"))["add"])
    from export_app import load
    assert not set(table) - set(load()[1]), set(table) - set(load()[1])  # s_ 開頭的在 其他國家/scenes_l17.py
    have = [i for ids in table.values() for i in ids]
    assert len(have) == len(set(have)) and set(have) <= set(found), "有地點寫在兩張圖底下，或不在資料包裡"
    return table, found


def page(dark):
    table, found = names()
    cells = ""
    for key in SCENES:
        ids = table.get(key, [])  # 有專屬圖以後，有幾張首爾沒有站在用，留給別的城市
        who = "、".join(found[i] for i in ids)
        # 真的牌：iPhone 393 寬、左右各 20、間距 8，一張 112；內距 4，圖 104。大字的橫牌圖是 64
        cells += (f'<div class="cell"><div class="card"><div class="art">{svg(key)}</div>'
                  f'<b>{found[ids[0]] if ids else LABELS[key]}</b><i>{key}</i></div>'
                  f'<div class="side"><div class="t64">{svg(key)}</div><div class="t44">{svg(key)}</div></div>'
                  f'<p>{len(ids)} 站：{who}</p></div>')
    paper, card, ink, sub = ("#000", "#1C1C1E", "#F2F2F2", "#A0A0A6") if dark else ("#F7F4EE", "#fff", "#1D1D1F", "#66666D")
    return f"""<!doctype html><meta charset="utf-8"><style>
body{{margin:0;padding:20px;background:{paper};color:{ink};font-family:"Microsoft JhengHei",sans-serif;width:1160px}}
.grid{{display:grid;grid-template-columns:repeat(6,1fr);gap:18px 12px}}
.cell{{display:grid;grid-template-columns:112px 64px;gap:6px;align-content:start}}
.card{{width:104px;padding:4px;border-radius:14px;background:{card}}}
.art{{width:104px;height:104px;border-radius:10px;overflow:hidden}}
svg{{display:block;width:100%;height:100%}}
b{{display:block;font-size:13px;line-height:17px;padding:5px 6px 0;max-height:34px;overflow:hidden}}
i{{display:block;font-size:11px;padding:0 6px 4px;color:{sub};font-style:normal}}
.t64{{width:64px;height:64px;border-radius:10px;overflow:hidden}}
.t44{{width:44px;height:44px;border-radius:8px;overflow:hidden;margin-top:8px}}
p{{grid-column:1/3;margin:0;font-size:10px;line-height:14px;color:{sub}}}
</style><div class="grid">{cells}</div>"""


def shoot(html, png, w, h, scale=2):
    tmp = HERE / "_tmp.html"
    tmp.write_text(html, "utf8")
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--force-device-scale-factor={scale}",
                    f"--window-size={w},{h}", f"--screenshot={HERE / png}", tmp.as_uri()], check=True, capture_output=True)
    tmp.unlink()


def preview():
    shoot(page(False), "預覽-淺色.png", 1200, 1200)
    shoot(page(True), "預覽-深色.png", 1200, 1200)


# ---------- 對 app ----------

def check():
    """首爾 76 站的對照表齊不齊，再看 app 裡的資料檔是不是最新的（座標、顏色、比對字）"""
    names()
    main = (ROOT / "ios/Radish/Components/SceneArt.swift").read_text("utf8")
    inks = {n: "#" + a for n, a, b in re.findall(
        r"case \.(\w+): return Color\(domyLight: 0x(\w{6}), domyDark: 0x(\w{6})\)", main) if a == b}
    assert inks == INK, "SceneArt.swift 的顏色跟 scenes.py 不一樣"
    subprocess.run([sys.executable, str(HERE / "export_app.py"), "--check"], check=True)
    print(f"[check] 首爾 {sum(map(len, names()[0].values()))} 站用 {len(names()[0])} 張圖，跟 app 的資料一致")


if __name__ == "__main__":
    if "--check" not in sys.argv:
        preview()
    if "--check" not in sys.argv and "--preview" not in sys.argv:
        subprocess.run([sys.executable, str(HERE / "export_app.py")], check=True)
    if "--preview" not in sys.argv:
        check()
