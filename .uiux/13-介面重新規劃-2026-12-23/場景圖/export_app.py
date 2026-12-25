# 把全部的場景圖匯出成 app 讀的資料：scene-art.json（座標）、scene-words.json（站名比對字）、測試題 scene-cases.json。
# 跑法：python export_app.py（在哪個資料夾跑都行，可以重跑，輸出順序固定）。只檢查 app 裡的檔是不是最新的加 --check。
# 圖改 scenes.py 和「其他國家/scenes_*.py」；哪些字配哪張改 pick_rules.py；測試題改 pick_cases.py。
import importlib
import json
import math
import re
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.stdout.reconfigure(encoding="utf8")
HERE = Path(__file__).resolve().parent
WORLD = HERE / "其他國家"
ROOT = HERE.parents[2]
sys.path[:0] = [str(HERE), str(WORLD)]
import pick_rules as R  # noqa: E402
from pick_cases import CASES  # noqa: E402

RES = ROOT / "ios/RadishCore/Sources/RadishCore/Resources"
ART, WORDS_OUT = RES / "scene-art.json", RES / "scene-words.json"
CASES_OUT = ROOT / "ios/RadishCore/Tests/RadishCoreTests/scene-cases.json"
LIMIT = 1_500_000
LANDMARK = r"l\d\d_\d\d|s_\w+"  # 真的地點的圖，字從 城市與地標.json 接；其他是種類圖


def load():
    """→ (INK, 圖, 說明, 比對字, 共用)。首爾的先，其他照檔名"""
    base = importlib.import_module("scenes")
    scenes, labels, words, alias = dict(base.SCENES), dict(base.LABELS), {}, {}
    for f in sorted(WORLD.glob("scenes_*.py")):
        m = importlib.import_module(f.stem)
        same = set(scenes) & set(m.SCENES)
        assert not same, f"{f.name} 的代號跟別的檔重複：{sorted(same)}"
        assert set(m.SCENES) <= set(m.LABELS) and set(m.SCENES) <= set(m.WORDS), f"{f.name} 有圖沒寫說明或比對字"
        scenes.update(m.SCENES)
        labels.update({k: m.LABELS[k] for k in m.SCENES})
        words.update(m.WORDS)
        alias.update(getattr(m, "ALIAS", {}))
    for a, b in alias.items():
        assert b in scenes, f"ALIAS {a} 指到沒有的圖 {b}"
    return base.INK, scenes, labels, words, alias


# ---------- 座標 ----------

def num(v):
    v = round(float(v), 2)
    s = f"{v:.2f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


ARGS = {"M": 2, "L": 2, "H": 1, "V": 1, "Q": 4, "T": 2, "C": 6, "A": 7, "Z": 0}


def arc(x0, y0, rx, ry, rot, large, sweep, x1, y1):
    """圓弧換成三次貝茲曲線，每段不超過四分之一圈（跟 app 的 svgPath 同一個算法）"""
    if (x0, y0) == (x1, y1):
        return []
    rx, ry, phi = abs(rx), abs(ry), math.radians(rot)
    c, s = math.cos(phi), math.sin(phi)
    dx, dy = (x0 - x1) / 2, (y0 - y1) / 2
    xp, yp = c * dx + s * dy, -s * dx + c * dy
    lam = (xp / rx) ** 2 + (yp / ry) ** 2
    if lam > 1:
        rx, ry = rx * math.sqrt(lam), ry * math.sqrt(lam)
    den = (rx * yp) ** 2 + (ry * xp) ** 2
    co = math.sqrt(max(0, ((rx * ry) ** 2 - den) / den)) * (-1 if large == sweep else 1)
    cxp, cyp = co * rx * yp / ry, -co * ry * xp / rx
    cx, cy = c * cxp - s * cyp + (x0 + x1) / 2, s * cxp + c * cyp + (y0 + y1) / 2
    a = math.atan2((yp - cyp) / ry, (xp - cxp) / rx)
    d = math.atan2((-yp - cyp) / ry, (-xp - cxp) / rx) - a
    if not sweep and d > 0:
        d -= 2 * math.pi
    if sweep and d < 0:
        d += 2 * math.pi
    n = max(1, math.ceil(abs(d) / (math.pi / 2) - 1e-9))
    step, out = d / n, []
    t = 4 / 3 * math.tan(step / 4)

    def at(u, v): return cx + rx * u * c - ry * v * s, cy + rx * u * s + ry * v * c
    def slope(u, v): return -rx * v * c - ry * u * s, -rx * v * s + ry * u * c
    for i in range(n):
        u, w = a + i * step, a + (i + 1) * step
        p, q = at(math.cos(u), math.sin(u)), at(math.cos(w), math.sin(w))
        e, f = slope(math.cos(u), math.sin(u)), slope(math.cos(w), math.sin(w))
        end = (x1, y1) if i == n - 1 else q
        out.append(("C", [p[0] + t * e[0], p[1] + t * e[1], q[0] - t * f[0], q[1] - t * f[1], *end]))
    return out


def path(d, who):
    """SVG 路徑 → 只剩大寫 M L H V Q C Z，數字最多兩位小數。看不懂的直接停，不要默默畫錯"""
    toks = re.findall(r"[A-Za-z]|[-+]?(?:\d+\.?\d*|\.\d+)(?:e[-+]?\d+)?", d)
    assert not re.sub(r"[\s,]|" + r"[A-Za-z]|[-+]?(?:\d+\.?\d*|\.\d+)(?:e[-+]?\d+)?", "", d), f"{who} 路徑有看不懂的字：{d[:60]}"
    out, i, cmd = [], 0, None
    x = y = sx = sy = 0.0
    ctrl = None
    while i < len(toks):
        if toks[i].isalpha():
            cmd = toks[i]
            i += 1
            assert cmd.upper() in ARGS, f"{who} 用了不支援的路徑指令 {cmd}"
        else:
            assert cmd and cmd.upper() not in "Z", f"{who} 的 Z 後面直接接數字"
            cmd = {"M": "L", "m": "l"}.get(cmd, cmd)
        up = cmd.upper()
        n = ARGS[up]
        a = [float(v) for v in toks[i:i + n]]
        assert len(a) == n, f"{who} 路徑的數字不夠：{d[:60]}"
        i += n
        assert out or up == "M", f"{who} 路徑沒有從 M 開始"
        if cmd.islower():
            if up in "MLQTC":
                a = [v + (x if j % 2 == 0 else y) for j, v in enumerate(a)]
            elif up == "H":
                a = [a[0] + x]
            elif up == "V":
                a = [a[0] + y]
            elif up == "A":
                a = a[:5] + [a[5] + x, a[6] + y]
        if up == "T":
            c = (2 * x - ctrl[0], 2 * y - ctrl[1]) if ctrl else (x, y)
            up, a = "Q", [*c, *a]
        ctrl = (a[0], a[1]) if up == "Q" else None
        steps = arc(x, y, *a) if up == "A" else [(up, a)]
        for u, b in steps:
            out.append(u + " ".join(num(v) for v in b).replace(" -", "-"))
        if up == "Z":
            x, y = sx, sy
        elif up == "H":
            x = a[0]
        elif up == "V":
            y = a[0]
        else:
            x, y = a[-2], a[-1]
        if up == "M":
            sx, sy = x, y
    return "".join(out)


def piece(p, inks, who):
    kind, a, ink = p
    assert ink in inks, f"{who} 用了色票沒有的顏色 {ink}"
    nums = lambda v: " ".join(num(x) for x in v)  # noqa: E731
    if kind in ("rect", "oval", "ring"):
        return f"{ink} {'g' if kind == 'ring' else kind[0]}{nums(a)}"
    if kind == "roof":
        x, y, w, rise, inset = a
        return f"{ink} p" + path(f"M{x} {y}L{x + inset} {y - rise}H{x + w - inset}L{x + w} {y}Z", who)
    if kind == "shape":
        return f"{ink} p" + path(a[0], who)
    assert kind == "line", f"{who} 有不認得的畫法 {kind}"
    return f"{ink} s{num(a[1])}{path(a[0], who)}"


# ---------- 比對字 ----------

def split(text):
    return [w.strip() for w in text.replace("\n", "/").split("/") if w.strip()]


def with_plain(words):
    """有重音符號的，沒打符號也要認得；太短的不行（見 FOLD_MIN）"""
    out = []
    for w in words:
        f = R.key(R.fold(R.flat(w)))
        for k in (R.key(w), f if len(f) >= R.FOLD_MIN else ""):
            if k and k not in out:
                out.append(k)
    return out


def rules(words, default):
    """→ {all/near/only: [字]}"""
    out = {}
    for w in words:
        rule = {"=": "only", "+": "all"}.get(w[0], default)
        out.setdefault(rule, []).extend(with_plain([w.lstrip("=+") if len(w) > 1 else w]))
    return out


def tidy(d):
    seen, out = set(), {}
    for rule in ("all", "near", "only", "eat", "notEat"):
        got = [w for w in d.get(rule, []) if not (w in seen or seen.add(w))]
        if got:
            out[rule] = got
    return out


def words_json(scenes, words, alias):
    book = json.loads((WORLD / "城市與地標.json").read_text("utf8"))["cities"]
    assert len(book) == len(R.CITIES)
    near_only = {R.key(w) for w in split(R.NEAR_ONLY)}
    cities, marks, used = [], [], set()
    for i, (c, (cc, at, more)) in enumerate(zip(book, R.CITIES)):
        names = with_plain([w for w in re.split("[（）含、・，()]", c["name"]) if w] + more.split("/"))
        cities.append({"names": names, "cc": cc, "at": [list(p) for p in at]})
        for m in c["landmarks"]:
            own = "l" + m["id"].replace("-", "_")
            art = own if own in scenes else alias.get(own) or R.SHARED.get(m["id"]) or (m["existing"] or {}).get("key")
            if art not in scenes:
                assert m["id"] in R.NO_ART, f"{m['id']} {m['zh']} 沒有圖"
                continue
            row = {}
            # 首爾單一地點的專屬圖（s_）：字寫在圖那邊，清單的 existing 指過去。字很普通（中央博物館），只有首爾附近才算
            mine = words.get(own, []) if not art.startswith("s_") else words[art]
            for w in mine:
                # 括號裡是給人看的說明（「日本橋（會安）」），拿掉以後就是普通的名字，只有當地才算
                bare = re.sub("[（(].*", "", w).strip()
                got = with_plain([bare or w])
                rule = "near" if bare != w or got[0] in near_only or art.startswith("s_") else "all"
                row.setdefault(rule, []).extend(got)
            # 清單上的中文、當地文字、英文整串都認得，只在當地算；括號裡的別名不放（常常是城市名）
            for name in (m["zh"], m["local"], m["en"]):
                for part in re.split("[、/]", re.sub("[（(].*?[）)]", "", name or "")):
                    if part.strip():
                        row.setdefault("near", []).extend(with_plain([part]))
            for rule, got in rules(split(R.MORE.get(m["id"], "")), "near").items():
                row.setdefault(rule, []).extend(got)
            # 太大的地名只認整個站名
            only = set(row.get("only", []))
            row["near"] = [w for w in row.get("near", []) if w not in only]
            row["all"] = [w for w in row.get("all", []) if w not in only]
            marks.append({"s": art, "id": m["id"], "c": i, **tidy(row)})
            used |= {own, art}
    missing = [k for k in words if re.fullmatch(LANDMARK, k) and k not in used]
    assert not missing, f"這些地標圖沒有對到清單：{missing}"
    # 同一個字配到兩張不同的地標圖：哪個城市都算的不成立，退成只有當地算
    owner = {}
    for m in marks:
        for w in m.get("all", []):
            owner.setdefault(w, set()).add(m["s"])
    twice = {w for w, s in owner.items() if len(s) > 1}
    for m in marks:
        if twice & set(m.get("all", [])):
            m["near"] = [w for w in m["all"] if w in twice] + m.get("near", [])
            m["all"] = [w for w in m["all"] if w not in twice]
    marks = [{"s": m["s"], "id": m["id"], "c": m["c"], **tidy(m)} for m in marks]

    drop, whole = {R.key(w) for w in split(R.KIND_DROP)}, {R.key(w) for w in split(R.KIND_WHOLE)}
    kinds = []
    for k in scenes:
        if re.fullmatch(LANDMARK, k):
            continue
        row = {}
        for w in with_plain(words.get(k, [])):
            if w not in drop:
                row.setdefault("only" if w in whole else "all", []).append(w)
        for rule, got in rules(split(R.MORE_KIND.get(k, "")), "all").items():
            row.setdefault(rule, []).extend(got)
        row["eat"] = with_plain(split(R.KIND_EAT.get(k, "")))
        row["notEat"] = with_plain(split(R.KIND_NOT_EAT.get(k, "")))
        row = tidy(row)
        if row:
            kinds.append({"s": k, **({"food": True} if k in R.FOOD or k.startswith("f_") else {}), **row})
    out = {
        "about": "站名配場景圖的比對字。腳本產生的，不要手改：場景圖/export_app.py。字都整理過（小寫、簡體、沒有空白標點）",
        "same": "", "homeKm": R.HOME_KM, "nearKm": R.NEAR_KM, "foldMin": R.FOLD_MIN,
        "mask": with_plain(split(R.MASK)), "aside": with_plain(split(R.ASIDE)), "asideEnd": with_plain(split(R.ASIDE_END)),
        "cities": cities, "marks": marks, "kinds": kinds,
    }
    # 只帶用得到的字：整理完會變成比對字裡有的字的那些
    letters = {c for part in (cities, marks, kinds, out["mask"], out["aside"], out["asideEnd"]) for c in json.dumps(part, ensure_ascii=False)}
    out["same"] = "".join(a + b for a, b in sorted(R.SAME.items()) if b in letters)
    return out, book


# ---------- 測試題 ----------

def cases(data, book):
    """清單上的地標各查中文和當地文字，加上 pick_cases.py 手寫的"""
    art = {m["id"]: m["s"] for m in data["marks"]}
    out = []
    for i, c in enumerate(book):
        cc, at, _ = R.CITIES[i]
        city = {"name": re.split("[（・]", c["name"])[0], "cc": cc, "lat": at[0][0], "lng": at[0][1]}
        for m in c["landmarks"]:
            for name in dict.fromkeys((m["zh"], m["local"])):
                if m["id"] in art and name:
                    out.append({"names": [name], "city": city, "want": art[m["id"]], "group": "landmark"})
    for names, cat, place, want in CASES:
        row = {"names": names if isinstance(names, list) else [names], "want": want, "group": "hand"}
        if cat:
            row["cat"] = cat
        if place:
            name, cc, lat, lng = place
            row["city"] = {"name": name, "cc": cc, "lat": lat, "lng": lng}
        out.append(row)
    return out


def dump_rows(head, name, rows):
    """一筆一行，改圖時看得出差在哪"""
    line = lambda v: json.dumps(v, ensure_ascii=False, separators=(",", ":"))  # noqa: E731
    top = line(head)[:-1]
    return f'{top}{"," if head else ""}"{name}":[\n' + ",\n".join(line(r) for r in rows) + "\n]}\n"


def main():
    inks, scenes, labels, words, alias = load()
    art = dump_rows(
        {"about": "場景圖的座標。腳本產生的，不要手改：場景圖/export_app.py", "inks": {k: v.lstrip("#") for k, v in inks.items()}},
        "scenes", [[k, labels[k], ";".join(piece(p, inks, k) for p in v)] for k, v in scenes.items()])
    data, book = words_json(scenes, words, alias)
    kinds = data.pop("kinds")
    text = dump_rows({k: v for k, v in data.items()}, "kinds", kinds)
    text = text.replace('"marks":[{', '"marks":[\n{').replace('},{"s":"', '},\n{"s":"')
    data["kinds"] = kinds
    assert json.loads(text) == data
    size = len(art.encode()) + len(text.encode())
    print(f"{len(scenes)} 張圖、{sum(map(len, scenes.values()))} 塊；地標 {len(data['marks'])} 個、種類 {len(kinds)} 種")
    print(f"scene-art.json {len(art.encode()):,} bytes，scene-words.json {len(text.encode()):,} bytes，合計 {size:,}")
    assert size <= LIMIT, "超過 1.5MB，要再縮"

    tests = cases(data, book)
    pick = R.Picker(data)
    bad = {"landmark": [], "hand": []}
    for t in tests:
        got = pick.pick(t["names"], t.get("cat"), t.get("city"))
        if got != t["want"]:
            bad[t["group"]].append((t, got))
    for g, rows in bad.items():
        n = sum(t["group"] == g for t in tests)
        print(f"{'地標' if g == 'landmark' else '手寫'}測試題 {n - len(rows)}/{n} 對")
        for t, got in rows:
            print("  ✗", "／".join(t["names"]), t.get("cat", ""), t.get("city", {}).get("name", ""), "→", got, "，要", t["want"])
    files = {ART: art, WORDS_OUT: text, CASES_OUT: dump_rows({}, "cases", tests)}
    if "--check" in sys.argv:
        old = [f.name for f, s in files.items() if not f.exists() or f.read_text("utf8") != s]
        sys.exit(f"這幾個檔不是最新的，重跑 export_app.py：{old}" if old else 0)
    for f, s in files.items():
        f.write_text(s, "utf8", newline="\n")
    sys.exit(1 if any(bad.values()) else 0)


if __name__ == "__main__":
    main()
