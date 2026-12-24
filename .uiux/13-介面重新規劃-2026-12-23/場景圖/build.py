# 讀 scenes.py，產生預覽（預覽-淺色.png、預覽-深色.png）和 ios 的 SceneArt+*.swift。
# 跑法：python build.py（要有 Chrome）；只要預覽加 --preview；只對 Swift 跟來源一不一樣加 --check
import json, re, subprocess, sys
from pathlib import Path
from scenes import FILES, INK, LABELS, SCENES

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
CORE = ROOT / "ios/RadishCore/Sources/RadishCore/Resources"
OUT = ROOT / "ios/Radish/Components"
CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"
TITLES = {
    "Old": "老房子與古蹟", "Landmark": "高的地方、大建築、表演", "Food": "吃的喝的", "Fun": "逛街、體驗、晚上", "Outdoor": "戶外",
}


def num(v):
    return str(int(v)) if float(v).is_integer() else str(v)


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
    assert set(table) == set(SCENES), set(table) ^ set(SCENES)
    return table, found


def page(dark):
    table, found = names()
    cells = ""
    for key in SCENES:
        ids = table[key]
        who = "、".join(found[i] for i in ids)
        # 真的牌：iPhone 393 寬、左右各 20、間距 8，一張 112；內距 4，圖 104。大字的橫牌圖是 64
        cells += (f'<div class="cell"><div class="card"><div class="art">{svg(key)}</div>'
                  f'<b>{found[ids[0]]}</b><i>{key}</i></div>'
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


# ---------- Swift ----------

def swift_path(kind, a):
    if kind in ("rect", "oval"):
        name = "sceneRect" if kind == "rect" else "sceneOval"
        return f"{name}({', '.join(num(v) for v in a)})"
    if kind == "roof":
        x, y, w, rise, inset = (num(v) for v in a)
        return f"sceneRoof({x}, {y}, {w}, rise: {rise}, inset: {inset})"
    if kind == "ring":
        return f"sceneRing({', '.join(num(v) for v in a[:4])}, {num(a[4])})"
    if kind == "shape":
        return f'svgPath("{a[0]}")'
    return f'sceneLine("{a[0]}", {num(a[1])})'


def swift_files():
    out = {}
    for file, title in TITLES.items():
        keys = [k for k in SCENES if FILES[k] == file]
        s = (f"// 牌面場景圖的座標：{title}。用腳本產生，不要手改：\n"
             "// 改 .uiux/13-介面重新規劃-2026-12-23/場景圖/scenes.py，再跑同資料夾的 build.py（預覽圖和這份一起重出）。\n"
             "import SwiftUI\n\nextension SceneKind {\n")
        funcs = []
        for k in keys:
            rows = "\n".join(f"            ScenePiece(path: {swift_path(kind, a)}, color: SceneInk.{ink})," for kind, a, ink in SCENES[k])
            funcs.append(f"    /// {LABELS[k]}\n    static func {k}Pieces() -> [ScenePiece] {{\n        return [\n{rows}\n        ]\n    }}\n")
        out[f"SceneArt+{file}.swift"] = s + "\n".join(funcs) + "}\n"
    return out


def check():
    """把 Swift 檔讀回來，一塊一塊跟 scenes.py 對；順便對 SceneArt.swift 的 case、說明、顏色"""
    row = re.compile(r"ScenePiece\(path: (.+), color: SceneInk\.(\w+)\),$")
    seen = {}
    for f in OUT.glob("SceneArt+*.swift"):
        key = None
        for ln in f.read_text("utf8").splitlines():
            m = re.search(r"static func (\w+)Pieces\(\)", ln)
            if m:
                key = m[1]
                seen[key] = []
            m = row.search(ln)
            if m:
                seen[key].append((m[1], m[2]))
    want = {k: [(swift_path(kind, a), ink) for kind, a, ink in v] for k, v in SCENES.items()}
    assert seen == want, "Swift 的座標跟 scenes.py 不一樣，重跑 build.py"
    main = (OUT / "SceneArt.swift").read_text("utf8")
    assert re.findall(r"^    case (\w+)$", main, re.M) == list(SCENES), "SceneKind 的 case 跟 scenes.py 不一樣"
    assert dict(re.findall(r'case \.(\w+): return "(.+)"', main)) == LABELS, "label 跟 scenes.py 不一樣"
    assert dict(re.findall(r"case \.(\w+): return SceneKind\.(\w+)Pieces\(\)", main)) == {k: k for k in SCENES}
    inks = {n: "#" + a for n, a, b in re.findall(r"static let (\w+) = Color\(domyLight: 0x(\w{6}), domyDark: 0x(\w{6})\)", main) if a == b}
    assert inks == INK, "SceneInk 的顏色跟 scenes.py 不一樣"
    names()
    print(f"[check] {len(SCENES)} 張、{sum(map(len, SCENES.values()))} 塊，Swift 和 scenes.py 一致")


if __name__ == "__main__":
    if "--check" not in sys.argv:
        preview()
    if "--check" not in sys.argv and "--preview" not in sys.argv:
        for name, text in swift_files().items():
            (OUT / name).write_text(text, "utf8", newline="\n")
    if "--preview" not in sys.argv:
        check()
