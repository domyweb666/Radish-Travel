#!/usr/bin/env python
"""把首爾地鐵的公開資料整理成 app 用的 subway.json。可以重跑：

    python -X utf8 ios/tools/subway/build_subway.py            # 用暫存的原始檔，沒有才下載
    python -X utf8 ios/tools/subway/build_subway.py --fresh    # 原始檔全部重抓

要 Python 3.9 以上和 openpyxl。原始檔約 50 MB，放系統暫存資料夾的 radish-subway/（或 --raw 指定的地方），不進 repo。
產出：ios/RadishCore/Sources/RadishCore/Resources/subway.json。改完跑 check_subway.py。

原始檔（都不用登入、不用金鑰）。授權查的日期 2026-12-23：
  tt     首爾交通公社 列車運行時刻表（1-9 號線，平日／週六／假日）  data.go.kr/data/15098251  無限制
  xfer   首爾交通公社 轉乘資訊（照方向、車門的步行時間）          data.go.kr/data/15098252  無限制
  dist   首爾交通公社 轉乘站距離與時間                              data.go.kr/data/15044419  無限制
  zh     國家鐵道公團 各線站名（官方繁體中文，一線一個檔）          data.go.kr/data/（代號見 ZH_FILES） 無限制
  names  首爾交通公社 站名多語標記（官方簡體，上面缺的才用）        data.go.kr/data/15044232  KOGL 第 1 型（要標出處）
  run    國家鐵道公團 都市廣域鐵道 運行資訊（其他線的班表）        data.go.kr/data/15093878  無限制
  stops  國家鐵道公團 都市鐵道 車站資訊（座標、漢字、英文）        data.go.kr/data/15013205  無限制
run、stops 的檔案實際放在 data.kric.go.kr（detail.do?id=900、id=32）。

沒放的：仁川 2 號線、愛寶線（檔裡只寫幾分鐘一班，沒有時刻）、議政府輕軌、GTX-A（沒有班表檔）、機場線直達車（要另外買票）。
"""
import argparse
import collections
import csv
import json
import math
import os
import re
import statistics
import sys
import tempfile
import unicodedata
import urllib.parse
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "../../RadishCore/Sources/RadishCore/Resources/subway.json"))
CHECKED = "2026-12-23"

PORTAL = {"tt": "15098251", "xfer": "15098252", "dist": "15044419", "names": "15044232"}
KRIC = {"run": "900", "stops": "32"}
# 各線站名。機場線放最前面：首爾站它寫「首爾站」，別的檔寫「首爾(驛)」
ZH_FILES = [
    "15064053", "15064037", "15064039", "15064040", "15064041", "15064043", "15064045", "15064046", "15064048", "15064049",
    "15064050", "15064051", "15064052", "15064054", "15064055", "15064679", "15064621", "15064624", "15064661", "15064683",
]
EXT = {"tt": "csv", "xfer": "csv", "dist": "csv", "names": "csv", "run": "xlsx", "stops": "xlsx"}

# 代號：(繁中, 韓文, 英文, 班表的資料日期)。
# 線名是照號碼、漢字寫的；日期 None 的從原始檔讀
LINES = {
    **{str(i): (f"{i} 號線", f"{i}호선", f"Line {i}") for i in range(1, 10)},
    "2S": ("2 號線聖水支線", "2호선 성수지선", "Line 2 Seongsu Branch"),
    "2J": ("2 號線新亭支線", "2호선 신정지선", "Line 2 Sinjeong Branch"),
    "AREX": ("機場線", "공항철도", "AREX"),
    "SB": ("新盆唐線", "신분당선", "Shinbundang Line"),
    "SU": ("水仁盆唐線", "수인분당선", "Suin-Bundang Line"),
    "GJ": ("京義中央線", "경의중앙선", "Gyeongui-Jungang Line"),
    "GC": ("京春線", "경춘선", "Gyeongchun Line"),
    "GG": ("京江線", "경강선", "Gyeonggang Line"),
    "SH": ("西海線", "서해선", "Seohae Line"),
    "I1": ("仁川 1 號線", "인천1호선", "Incheon Line 1"),
    "GP": ("金浦黃金線", "김포골드라인", "Gimpo Goldline"),
    "UI": ("牛耳新設線", "우이신설선", "Ui-Sinseol Line"),
    "SL": ("新林線", "신림선", "Sillim Line"),
}
# 運行資訊那份：原始線名 → 代號
RUN_LINES = {
    "경강선": "GG", "경의중앙선": "GJ", "경춘선": "GC", "서해선": "SH", "수인분당선": "SU",
    "인천국제공항선": "AREX", "신분당선": "SB", "수도권 경량도시철도 신림선": "SL",
    "수도권 경량도시철도 우이신설선": "UI", "인천지하철 1호선": "I1", "김포골드라인": "GP",
}
# 車站資訊那份：原始線名 → 代號（只拿來分同名不同站）
STOP_LINES = {
    "신분당선": "SB", "인천국제공항선": "AREX", "김포도시철도": "GP", "수도권 경량도시철도 신림선": "SL",
    "진접선": "4", "수도권 광역철도 8호선": "8", "수도권  도시철도 9호선": "9", "서울 도시철도 9호선": "9",
    "우이신설선": "UI", "인천지하철 1호선": "I1", "도시철도 7호선": "7", "경부선": "1", "경원선": "1", "경인선": "1",
    "장항선": "1", "분당선": "SU", "수인선": "SU", "경의중앙선": "GJ", "경춘선": "GC", "서해선": "SH",
    "안산과천선": "4", "경강선": "GG", "일산선": "3", **{f"{i}호선": str(i) for i in range(1, 9)},
}
DIST_LINES = {
    **{f"{i}호선": str(i) for i in range(1, 10)}, "경의중앙선": "GJ", "공항철도": "AREX", "신분당선": "SB",
    "경춘선": "GC", "수인분당선": "SU", "우이신설선": "UI", "신림선": "SL", "서해선": "SH", "김포골드라인": "GP",
}
XFER_LINES = {
    **{str(i): str(i) for i in range(1, 10)}, "경의선": "GJ", "공항철도": "AREX", "신분당선": "SB", "경춘선": "GC",
    "수인분당선": "SU", "우이신설경전철": "UI", "신림선": "SL", "서해선": "SH", "인천선": "I1", "경강선": "GG",
}
# 各檔寫法不同的同一站。後面幾行是韓鐵班表檔的縮寫
ALIAS = {
    "서울": "서울역", "이수": "총신대입구", "뚝섬유원지": "자양", "4·19민주묘지": "4.19민주묘지", "419민주묘지": "4.19민주묘지",
    "센럴파크": "센트럴파크", "신길온천": "능길", "신길온": "능길", "항공대": "한국항공대",
    "홍대입": "홍대입구", "디엠시": "디지털미디어시티", "효창공": "효창공원앞", "1양원": "양원", "1양정": "양정",
    "평내호": "평내호평", "경광주": "경기광주", "도예촌": "신둔도예촌", "세종릉": "세종대왕릉", "신이매": "이매", "신판교": "판교",
    "강남구": "강남구청", "로데오": "압구정로데오", "대모산": "대모산입구", "수원시": "수원시청", "매탄권": "매탄권선",
    "신수원": "수원", "신인천": "인천", "소래포": "소래포구", "인천논": "인천논현", "남동인": "남동인더스파크",
    "부천종": "부천종합운동장", "시흥능": "시흥능곡", "시흥대": "시흥대야", "시흥청": "시흥시청", "신김포": "김포공항",
    "신소사": "소사", "신신천": "신천", "신신현": "신현", "신초지": "초지",
}
SEONGSU = {"용답", "신답", "용두", "신설동"}
SINJEONG = {"도림천", "양천구청", "신정네거리", "까치산"}
HOUR0 = 4  # f 的第一格是 4 點，最後一格是 27 點（隔天 3 點）
HOURS = 24
B36 = "0123456789abcdefghijklmnopqrstuvwxyz"

# 官方中文只有簡體時逐字轉繁。只換字，不改寫；表裡沒有的字原樣留著
S2T = dict(zip(
    "尔圣东门庙钟阁阳岛狮岘罗贤乡场运动汉龙泻广乐云义学厅区务数码园远亲儿图书馆苏见间诊疗纪驿湾艺术览会议员险军体剧医"
    "国县华岩丰庄滨镇顺无树临风传统边从处实业团宝恩济护写关开农产卫绿马鹤鸭鹊惊喜树长设计发车头站贸兴宁杨丽权钓鱼龟龄蚕渡"
    "时线环灵启选战进达连宫号迈参训练讲滩岭弥桥赛养"
    "历鹭坟轮报勋韩创奥産"
    # 韓國漢字的異體，換成台灣常用的那個字
    "淸靑敎鎭郞鄕凉氷彦餠鍾",
    "爾聖東門廟鐘閣陽島獅峴羅賢鄉場運動漢龍瀉廣樂雲義學廳區務數碼園遠親兒圖書館蘇見間診療紀驛灣藝術覽會議員險軍體劇醫"
    "國縣華岩豐莊濱鎮順無樹臨風傳統邊從處實業團寶恩濟護寫關開農產衛綠馬鶴鴨鵲驚喜樹長設計發車頭站貿興寧楊麗權釣魚龜齡蠶渡"
    "時線環靈啟選戰進達連宮號邁參訓練講灘嶺彌橋賽養"
    "歷鷺墳輪報勳韓創奧產"
    "清青教鎮郎鄉涼冰彥餅鐘",
))


def b36(n, width):
    out = ""
    for _ in range(width):
        out = B36[n % 36] + out
        n //= 36
    assert n == 0
    return out


def fetch(url):
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(req, timeout=180) as r:
        return r.read()


def download(key, path):
    if key in KRIC:
        body = fetch(f"https://data.kric.go.kr/rips/dataset/download.file?type=filedata&id={KRIC[key]}&operation=1")
    else:
        pk = PORTAL.get(key, key)
        page = fetch(f"https://www.data.go.kr/data/{pk}/fileData.do").decode("utf-8", "replace")
        m = re.search(r"fn_fileDataDown\('(\d+)',\s*'([^']+)'", page)
        if not m:
            sys.exit(f"{key}：下載頁改版了，自己到 https://www.data.go.kr/data/{pk}/fileData.do 下載後存成 {path}")
        q = urllib.parse.urlencode({"publicDataPk": m[1], "publicDataDetailPk": m[2]})
        info = json.loads(fetch("https://www.data.go.kr/tcs/dss/selectFileDataDownload.do?" + q))
        q = urllib.parse.urlencode({"atchFileId": info["atchFileId"], "fileDetailSn": info.get("fileDetailSn", 1)})
        body = fetch("https://www.data.go.kr/cmm/cmm/fileDownload.do?" + q)
    if body.lstrip()[:1] == b"<" or len(body) < 1000:
        sys.exit(f"{key}：抓回來的不是資料檔")
    with open(path, "wb") as f:
        f.write(body)
    print(f"下載 {key}：{len(body):,} bytes")


def read_csv(path):
    raw = open(path, "rb").read()
    for enc in ("utf-8-sig", "cp949"):
        try:
            text = raw.decode(enc)
            break
        except UnicodeDecodeError:
            continue
    else:
        sys.exit(f"{path} 的編碼讀不出來")
    return list(csv.DictReader(text.splitlines()))


def read_xlsx(path):
    import openpyxl
    with open(path, "rb") as f:
        ws = openpyxl.load_workbook(f, read_only=True).worksheets[0]
        return [r for r in ws.iter_rows(values_only=True)][1:]


def station(raw):
    s = re.sub(r"\s", "", re.sub(r"\(.*?\)", "", str(raw)))
    if s != "서울역" and s.endswith("역") and len(s) > 2:
        s = s[:-1]
    return ALIAS.get(s, s)


def half(t):
    """時刻 → 從 0 點起的半分鐘數。凌晨 3 點前算前一天的班"""
    if t is None or t == "":
        return None
    if hasattr(t, "hour"):
        h, m, s = t.hour, t.minute, t.second
    else:
        p = [int(x) for x in re.findall(r"\d+", str(t))]
        if len(p) < 2:
            return None
        h, m, s = p[0], p[1], p[2] if len(p) > 2 else 0
    if h < 3:
        h += 24
    return (h * 3600 + m * 60 + s) // 30


def days_of(text):
    text = str(text)
    if "명절" in text:
        return []
    out = [0] if "평일" in text else []
    sat = "토" in text or "주말" in text
    off = any(k in text for k in ("휴일", "일요일", "주말", "공휴"))
    if off and not sat and text == "휴일":
        return out + [1, 2]  # 只分平日、休日的線，週六照休日
    return out + ([1] if sat else []) + ([2] if off else [])


def metres(a, b):
    la = math.radians((a[0] + b[0]) / 2)
    return math.hypot((a[0] - b[0]) * 111320, (a[1] - b[1]) * 111320 * math.cos(la))


def load_trips(raw):
    """(線, 快車, 方向, 日子) → [[(到, 開, 站名)…]…]"""
    trips = collections.defaultdict(lambda: collections.defaultdict(list))
    codes = {}
    for r in raw["tt"]:
        a, d = half(r["열차도착시간"]), half(r["열차출발시간"])
        name = station(r["역사명"])
        codes[r["역사코드"]] = (r["호선"], name)
        if a is None and d is None:
            continue
        day = {"DAY": 0, "SAT": 1, "END": 2}[r["주중주말"]]
        side = 0 if r["방향"] in ("UP", "IN") else 1
        key = (r["호선"], r["급행여부"] == "1", side, day)
        trips[key][r["열차코드"]].append((d if a is None else a, a if d is None else d, name))
    # 2 號線兩條支線自己算一條，不然會以為可以一路坐過去
    for side in (0, 1):
        for day in (0, 1, 2):
            for code, v in list(trips[("2", False, side, day)].items()):
                names = {x[2] for x in v}
                line = "2S" if names & SEONGSU else "2J" if names & SINJEONG else None
                if line:
                    trips[(line, False, side, day)][code] = v
                    del trips[("2", False, side, day)][code]
    loose = collections.defaultdict(list)
    dates = {}
    for r in raw["run"]:
        line = RUN_LINES.get(r[2])
        if not r[0] or not line or r[5] == "직통":
            continue
        dates[line] = max(dates.get(line, ""), str(r[12])[:10])
        if "+" in str(r[7]) or "," in str(r[7]):
            pick = lambda z: {c: half(f"{h}:{m}") for c, h, m in re.findall(r"([A-Z]{0,2}\d+)[-+]\s*(\d{1,2}):(\d{2})", str(z))}
            arr, dep, row = pick(r[8]), pick(r[9]), []
            for c, n in re.findall(r"([A-Z]{0,2}\d+)-([^+,]+)", str(r[7])):
                a, d = arr.get(c), dep.get(c)
                if a is not None or d is not None:
                    row.append((d if a is None else a, a if d is None else d, station(n)))
            for day in days_of(r[6]):
                loose[line, r[5] == "급행", day, r[0]] = list(row)
        else:
            a, d = half(r[8]), half(r[9])
            if a is None and d is None:
                continue
            for day in days_of(r[6]):
                loose[line, r[5] == "급행", day, r[0]].append((d if a is None else a, a if d is None else d, station(r[7])))
    # 這份沒寫方向：拿最長的一班當順序，走反的算另一邊
    order = {}
    for (line, _, _, _), v in loose.items():
        v.sort()
        if len(v) > len(order.get(line, [])):
            order[line] = [x[2] for x in v]
    for (line, fast, day, code), v in loose.items():
        idx = [order[line].index(x[2]) for x in v if x[2] in order[line]]
        up = sum(1 if q > p else -1 for p, q in zip(idx, idx[1:]))
        trips[(line, fast, 0 if up >= 0 else 1, day)][code] = v
    out = {}
    for key, group in trips.items():
        rows = []
        for v in group.values():
            v.sort()
            v = [x for i, x in enumerate(v) if i == 0 or x[2] != v[i - 1][2]]
            if len(v) >= 2 and all(0 <= q[0] - p[1] <= 80 for p, q in zip(v, v[1:])):
                rows.append(v)
        out[key] = rows
    return out, codes, dates


def tidy(name):
    """站名只留字：括號連裡面的拿掉（括號裡還有括號的也算）、空白拿掉，簡體和異體換成台灣用的字"""
    s = unicodedata.normalize("NFC", re.sub(r"[\s\u200b\ufeff]", "", str(name or "")))
    while re.search(r"[(（][^()（）]*[)）]", s):
        s = re.sub(r"[(（][^()（）]*[)）]", "", s)
    s = re.sub(r"[(（].*$|[)）].*$", "", s)  # 只剩一邊的括號：後面都不要
    return "".join(S2T.get(x, x) for x in s)


def zh_name(hanja, official):
    """繁體站名和它的來源：h 官方繁體、c 官方簡體逐字轉、空字串是沒有官方中文"""
    for h in hanja:
        h = tidy(h)
        if h and h != "None" and not re.search(r"[가-힣A-Za-z-]", h):
            return h, "h"
    c = tidy(official)
    if c and not re.search(r"[가-힣]", c):
        return c, "c"
    return "", ""


def build(raw):
    trips, codes, dates = load_trips(raw)
    # 每一站在哪、叫什麼
    place, hanja, eng = {}, collections.defaultdict(list), {}
    for rows in raw["zh"]:
        for r in rows:
            hanja[station(r[2])].append(r[7])
    for r in raw["stops"]:
        if not r[1] or not r[9]:
            continue
        line = STOP_LINES.get(str(r[3]).strip()) or STOP_LINES.get(str(r[3]))
        if not line:
            continue
        n = station(r[1])
        place[n, line] = (float(r[9]), float(r[10]))
        hanja[n].append(r[5])
        eng.setdefault(n, re.sub(r"\s*\(.*?\)", "", str(r[4] or "")).strip())
    official = {}
    for r in raw["names"]:
        n = station(r["한글"])
        official.setdefault(n, r["중국어"])
        if r["영문"]:
            eng[n] = re.sub(r"\s*\(.*?\)", "", re.sub(r"\((sam|sa|o)\)", "-", r["영문"])).strip()  # Jongno 3(sam)ga → 3-ga

    stops, at, unplaced = [], {}, set()
    for (line, _, _, _), rows in sorted(trips.items(), key=lambda x: (x[0][0], x[0][1], x[0][2], x[0][3])):
        base = line[0] if line in ("2S", "2J") else line
        for n in {x[2] for v in rows for x in v}:
            if (n, line) in at:
                continue
            pos = place.get((n, base)) or next((p for (m, _), p in sorted(place.items()) if m == n), None)
            if pos is None:
                unplaced.add((line, n))
                continue
            same = next((i for i, s in enumerate(stops) if s["kr"] == n and metres((s["lat"], s["lng"]), pos) < 500), None)
            if same is None:
                zh, src = zh_name(hanja[n], official.get(n))
                same = len(stops)
                stops.append({"kr": n, "zh": zh, "src": src, "en": eng.get(n, ""), "lat": round(pos[0], 5), "lng": round(pos[1], 5)})
            at[n, line] = same
    guess = sorted({(line, n) for n, line in at if (n, line[0] if line in ("2S", "2J") else line) not in place})
    print("座標借同名站的：", guess)
    if unplaced:
        print("沒有座標、整站略過：", sorted(unplaced))

    line_ids, lines = {}, []
    for (line, fast, _, _), rows in sorted(trips.items(), key=lambda x: (list(LINES).index(x[0][0]), x[0][1], x[0][2], x[0][3])):
        if rows and (line, fast) not in line_ids:
            line_ids[line, fast] = len(lines)
            zh, kr, en = LINES[line]
            lines.append({"zh": zh, "kr": kr, "en": en, "fast": fast, "asof": dates.get(line, raw["tt_date"])})

    dirs, pats = [], []
    for (line, fast), li in line_ids.items():
        for side in (0, 1):
            ride, count, groups, order = collections.defaultdict(list), {}, collections.defaultdict(list), []
            for day in (0, 1, 2):
                for v in trips.get((line, fast, side, day), []):
                    v = [(a, d, at[n, line]) for a, d, n in v if (n, line) in at]
                    if len(v) < 2:
                        continue
                    for p, q in zip(v, v[1:]):
                        ride[p[2], q[2]].append(q[0] - p[0])
                    for _, d, s in v:
                        if s not in count:
                            count[s] = [[0] * HOURS for _ in range(3)]
                            order.append(s)
                    for _, d, s in v[:-1]:
                        count[s][day][min(HOURS - 1, max(0, d // 120 - HOUR0))] += 1
                    t0 = v[0][1]
                    groups[tuple(x[2] for x in v)].append((t0, day, tuple(d - t0 for _, d, _ in v)))
            if not order:
                continue
            di = len(dirs)
            pos = {s: i for i, s in enumerate(order)}
            edges = sorted([pos[a], pos[b], int(statistics.median(x))] for (a, b), x in ride.items() if len(x) >= 2)
            dirs.append({
                "l": li, "s": order, "e": edges,
                "f": ["".join(B36[min(35, c)] for day in count[s] for c in day) for s in order],
            })
            for seq, runs in sorted(groups.items()):
                kinds = []  # [各站開車時間差, 三種日子的發車]。22 點後的班要完全一樣才併，末班才不會差
                for t0, day, off in sorted(runs):
                    tol = 0 if t0 + off[-1] >= 22 * 120 else 3
                    for k in kinds:
                        if max(abs(x - y) for x, y in zip(k[0], off)) <= min(tol, k[2]):
                            break
                    else:
                        k = [off, [[], [], []], tol]
                        kinds.append(k)
                    k[1][day].append(t0)
                for off, starts, _ in kinds:
                    pats.append({
                        "d": di, "s": "".join(b36(pos[x], 2) for x in seq), "o": "".join(b36(x, 2) for x in off),
                        "t": ["".join(b36(x, 3) for x in sorted(set(day))) for day in starts],
                    })

    # 轉乘步行（秒）。先用照車門量的那份，沒有才用照最短距離算的（偏短，補 120 秒），再沒有就留給 app 用預設值
    ends = {}
    for r in raw["xfer"]:
        line = XFER_LINES.get(r["환승시작 호선"])
        if line:
            ends[r["환승시작역 코드"]] = (line, station(r["환승시작역"]))
    walk = collections.defaultdict(list)
    for r in raw["xfer"]:
        a = XFER_LINES.get(r["환승시작 호선"])
        b = codes.get(r["환승종료역"]) or ends.get(r["환승종료역"])
        p = [int(x) for x in re.findall(r"\d+", r["소요시간"])]
        if a and b and b[0] != a and len(p) >= 2:
            walk[station(r["환승시작역"]), a, b[0]].append(p[-2] * 60 + p[-1])
    xfer = {}
    for (n, a, b), v in walk.items():
        if (n, a) in at and (n, b) in at and at[n, a] == at[n, b]:
            xfer.setdefault((at[n, a],) + tuple(sorted((a, b))), []).append(statistics.mean(v))
    xfer = {k: int(statistics.mean(v)) for k, v in xfer.items()}
    for r in raw["dist"]:
        n, a, b = station(r["환승역명"]), r["호선"].replace("호선", ""), DIST_LINES.get(r["환승노선"].replace(" ", ""))
        p = [int(x) for x in re.findall(r"\d+", r["환승소요시간"])]
        if b and a != b and (n, a) in at and at.get((n, b)) == at[n, a]:
            xfer.setdefault((at[n, a],) + tuple(sorted((a, b))), p[-2] * 60 + p[-1] + 120)
    bases = collections.defaultdict(list)
    for (line, _), li in line_ids.items():
        bases[line].append(li)
    table = sorted([s, x, y, sec] for (s, a, b), sec in xfer.items() for x in bases[a] for y in bases[b])

    return {
        "v": 1, "checked": CHECKED, "hour0": HOUR0,
        "sources": [
            "首爾交通公社：列車運行時刻表、轉乘資訊、轉乘站距離與時間、站名多語標記（KOGL 第 1 型）",
            "國家鐵道公團：都市廣域鐵道運行資訊、都市鐵道車站資訊、各線站名",
        ],
        "lines": lines, "stops": stops, "dirs": dirs, "pats": pats, "xfer": table,
        "thru": [[line_ids["2", False], at["성수", "2"]]],  # 環線的車在聖水換班號，人不用下車
    }


# 檔案格式（SubwayNet.swift 讀的）：
#   dirs[].s 這條線這個方向的站（stops 的索引），e 是 [從第幾站, 到第幾站, 半分鐘]，
#   f 每站一個字串：平日 24 格＋週六 24 格＋假日 24 格，一格是那個鐘頭開幾班（36 進位一位數），第一格是 hour0 點
#   pats[] 一種班：s 停哪幾站（dirs[d].s 的位置，36 進位兩位）、o 每站比起站晚幾個半分鐘（兩位）、t 三種日子的起站發車時刻（三位）
#   xfer 是 [站, 線, 線, 步行秒數]，thru 是 [線, 站]：車在這站換班號，人不用下車


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--raw", default=os.path.join(tempfile.gettempdir(), "radish-subway"))
    ap.add_argument("--fresh", action="store_true")
    ap.add_argument("--out", default=OUT)
    a = ap.parse_args()
    os.makedirs(a.raw, exist_ok=True)
    raw = {"tt_date": "2026-09-14"}  # 時刻表檔名上的日期，換新檔時跟著改
    for key, ext in EXT.items():
        path = os.path.join(a.raw, f"{key}.{ext}")
        if a.fresh or not os.path.exists(path):
            download(key, path)
        raw[key] = read_csv(path) if ext == "csv" else read_xlsx(path)
    raw["zh"] = []
    for pk in ZH_FILES:
        path = os.path.join(a.raw, f"zh-{pk}.xlsx")
        if a.fresh or not os.path.exists(path):
            download(pk, path)
        raw["zh"].append(read_xlsx(path))
    data = build(raw)
    text = json.dumps(data, ensure_ascii=False, separators=(",", ":"))
    with open(a.out, "w", encoding="utf-8", newline="\n") as f:
        f.write(text + "\n")
    src = collections.Counter(s["src"] or "無" for s in data["stops"])
    print(f"{len(data['stops'])} 站、{len(data['lines'])} 條線（快車另算）、{len(data['pats'])} 種班、"
          f"{sum(len(t) // 3 for p in data['pats'] for t in p['t'])} 班車、{len(data['xfer'])} 組轉乘、{len(text.encode()):,} bytes")
    print("站名來源 h 官方漢字／c 官方簡體轉／無：", dict(src))


if __name__ == "__main__":
    main()
