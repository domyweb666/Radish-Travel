#!/usr/bin/env python
"""SubwayNet.swift 的對照版，同一套算法用 Python 再寫一次。Windows 上沒有 Swift 編譯器，靠它確認數字。

    python -X utf8 ios/tools/subway/check_subway.py           # 檢查資料、印常走的路線
    python -X utf8 ios/tools/subway/check_subway.py --site    # 再跟首爾交通公社官網的路線查詢比（只查公開頁，一秒一次）

改了 SubwayNet.swift 的算法或參數，這裡要一起改。單元測試裡的數字就是這支印的。
"""
import argparse
import bisect
import collections
import heapq
import json
import math
import os
import re
import statistics
import time
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
PACK = os.path.normpath(os.path.join(HERE, "../../RadishCore/Sources/RadishCore/Resources/subway.json"))

ENTER, EXIT = 120, 60          # 進站走到月台、出站走到地面
PENALTY = 300                  # 挑路線時一次轉乘多算幾秒，不算進總時間
XFER_DEFAULT, XFER_SAME = 240, 60
REACH = 2.0                    # 走到站最多幾公里（直線加三成）
NEAR = 8                       # 起點、終點各看最近幾站
EVENING = 20 * 3600            # 收班之後改拿晚上 8 點的班算給人參考
XFER_SPARE = 300               # 算末班時每次轉乘多留幾秒，寧可報早不報晚
PIN_MAX = 5                    # 指定的下車站最多可以多花幾分鐘，再多就照最省的走
PIN_REACH = 2.5                # 指定的下車站離目的地最多幾公里（N 首爾塔到東大入口站 2.2）
# 出口那句寫的中文站名，班表檔沒有官方中文的
ALIAS = {"首爾林": "서울숲", "狎鷗亭羅德奧": "압구정로데오"}


def km(a, b):
    la, lo = math.radians(b[0] - a[0]), math.radians(b[1] - a[1])
    h = math.sin(la / 2) ** 2 + math.cos(math.radians(a[0])) * math.cos(math.radians(b[0])) * math.sin(lo / 2) ** 2
    return 2 * 6371 * math.asin(math.sqrt(h)) * 1.3


def digits(s, width):
    return [int(s[i:i + width], 36) for i in range(0, len(s), width)]


class Net:
    def __init__(self, path):
        d = json.load(open(path, encoding="utf-8"))
        self.d, self.lines, self.stops, self.hour0 = d, d["lines"], d["stops"], d["hour0"]
        self.node_stop, self.node_dir, self.node_pos, self.freq, self.base = [], [], [], [], []
        self.at = collections.defaultdict(list)
        self.edges = collections.defaultdict(list)
        for di, x in enumerate(d["dirs"]):
            self.base.append(len(self.node_stop))
            for i, s in enumerate(x["s"]):
                self.at[s].append(len(self.node_stop))
                self.node_stop.append(s)
                self.node_dir.append(di)
                self.node_pos.append(i)
                self.freq.append(digits(x["f"][i], 1))
            for a, b, h in x["e"]:
                self.edges[self.base[di] + a].append((self.base[di] + b, h * 30))
        self.pats = collections.defaultdict(list)
        for p in d["pats"]:
            self.pats[p["d"]].append((digits(p["s"], 2), [x * 30 for x in digits(p["o"], 2)],
                                      [[x * 30 for x in digits(t, 3)] for t in p["t"]]))
        self.xfer = {}
        for s, a, b, sec in d["xfer"]:
            self.xfer[s, a, b] = self.xfer[s, b, a] = sec
        self.thru = {tuple(x) for x in d["thru"]}

    def line(self, node):
        return self.d["dirs"][self.node_dir[node]]["l"]

    def wait(self, node, day, t):
        h = t // 3600 - self.hour0
        if h < 0 or h >= 24:
            return None
        c = self.freq[node][day * 24 + h]
        return 1800 // c if c else None

    def change(self, s, a, b):
        if self.lines[a]["kr"] == self.lines[b]["kr"]:
            return XFER_SAME
        return self.xfer.get((s, a, b), XFER_DEFAULT)

    def runs(self, di, b, e, day):
        """這個方向從 b 直達 e 的班：[(b 開, e 到, 終點站)]"""
        out = []
        for seq, off, starts in self.pats[di]:
            i = next((k for k, x in enumerate(seq) if x == b), None)
            if i is None:
                continue
            j = next((k for k in range(i + 1, len(seq)) if seq[k] == e), None)
            if j is None:
                continue
            end = self.d["dirs"][di]["s"][seq[-1]]
            out += [(t + off[i], t + off[j], end) for t in starts[day]]
        out.sort()
        return out

    def search(self, src, dst, day, dep):
        cost, clock, prev, done, pq = {}, {}, {}, set(), []

        def push(v, c, t, p):
            if c < cost.get(v, 1 << 60):
                cost[v], clock[v], prev[v] = c, t, p
                heapq.heappush(pq, (c, v))

        for s, walk in src:
            for v in self.at[s]:
                w = self.wait(v, day, dep + walk)
                if w is not None:
                    push(v, walk + w, dep + walk + w, None)
        best, goal = 1 << 60, None
        while pq:
            c, u = heapq.heappop(pq)
            if u in done:
                continue
            done.add(u)
            if c >= best:
                break
            s = self.node_stop[u]
            # 坐車到這裡的才能出站或轉車，剛走進站的不算
            rode = prev[u] is not None and self.node_dir[prev[u]] == self.node_dir[u]
            if rode and s in dst and c + dst[s] < best:
                best, goal = c + dst[s], u
            for v, sec in self.edges[u]:
                push(v, c + sec, clock[u] + sec, u)
            if not rode:
                continue
            lu = self.line(u)
            for v in self.at[s]:
                lv = self.line(v)
                if lv == lu:
                    continue
                walk = self.change(s, lu, lv)
                w = self.wait(v, day, clock[u] + walk)
                if w is not None:
                    push(v, c + walk + w + PENALTY, clock[u] + walk + w, u)
        if goal is None:
            return None
        path = [goal]
        while prev[path[-1]] is not None:
            path.append(prev[path[-1]])
        return path[::-1]

    def pieces(self, path, day):
        """路徑拆成一段一段坐得到的車：(方向, [節點], 轉過來走幾秒, 是不是坐著不用動)"""
        groups = []
        for v in path:
            if groups and self.node_dir[groups[-1][0]] == self.node_dir[v]:
                groups[-1].append(v)
            else:
                groups.append([v])
        out, before = [], None
        for g in groups:
            if len(g) < 2:
                return None
            walk, stay = (0 if before is None else self.change(self.node_stop[g[0]], self.line(before), self.line(g[0]))), False
            i, di = 0, self.node_dir[g[0]]
            while i < len(g) - 1:
                k = len(g) - 1
                while k > i and not self.runs(di, self.node_pos[g[i]], self.node_pos[g[k]], day):
                    k -= 1
                if k == i:
                    return None
                out.append((di, g[i:k + 1], walk, stay))
                i = k
                stay = (self.line(g[0]), self.node_stop[g[k]]) in self.thru
                walk = 0 if stay else XFER_SAME
            before = g[-1]
        return out

    def ride(self, nodes):
        return sum(next(sec for v, sec in self.edges[a] if v == b) for a, b in zip(nodes, nodes[1:]))

    def plan(self, src, dst, day, dep):
        path = self.search(src, dst, day, dep)
        cut = self.pieces(path, day) if path else None
        if not cut:
            return None
        walk_from = dict(src)[self.node_stop[path[0]]]
        t, legs, ok = dep + walk_from, [], True
        for di, nodes, walk, stay in cut:
            b, e = self.node_pos[nodes[0]], self.node_pos[nodes[-1]]
            runs = self.runs(di, b, e, day)
            t += walk
            sec = self.ride(nodes)
            if stay:
                legs[-1]["ride"] += sec
                legs[-1]["nodes"] += nodes[1:]
                t += sec
                continue
            deps = [x[0] for x in runs]
            i = bisect.bisect_left(deps, t)
            c = bisect.bisect_left(deps, t + 1800) - bisect.bisect_left(deps, t - 1800)
            if i == len(deps) or deps[i] - t > 3600:
                ok, w = False, 600
            else:
                w = 1800 // c if c >= 2 else deps[i] - t
            line = self.d["dirs"][di]["l"]
            if any(x[0] == line for x in self.thru):
                toward = self.node_stop[nodes[1]]
            else:
                n = collections.Counter(x[2] for x in runs)
                toward = min(n, key=lambda s: (-n[s], s))
            legs.append({"line": line, "toward": toward, "nodes": list(nodes), "ride": sec, "wait": w, "walk": walk})
            t += w + sec
        limit, last = 1 << 60, None
        for di, nodes, walk, stay in reversed(cut):
            runs = [x for x in self.runs(di, self.node_pos[nodes[0]], self.node_pos[nodes[-1]], day) if x[1] <= limit]
            if not runs:
                last = None
                break
            last = max(runs, key=lambda x: (x[0], -x[2]))
            limit = last[0] - walk - (0 if stay else XFER_SPARE)
        first = self.d["dirs"][cut[0][0]]["l"]
        return {
            "ok": ok, "from": walk_from, "to": dst[self.node_stop[path[-1]]], "legs": legs,
            "last": last and (last[0], first, last[2]),
        }

    def near(self, p, extra):
        rows = sorted((km(p, (s["lat"], s["lng"])), i) for i, s in enumerate(self.stops))
        return [(i, int(k * 780) + extra) for k, i in rows[:NEAR] if k <= REACH]

    def pin(self, p, exit_):
        """指定的下車站：出口那句裡的站名，找得到、走得到才有。同名的拿近的"""
        m = re.search(r"([^\s、線]+?)站", exit_ or "")
        if not m:
            return None
        rows = sorted((km(p, (s["lat"], s["lng"])), i) for i, s in enumerate(self.stops)
                      if s["zh"] == m[1] or s["kr"] == ALIAS.get(m[1]))
        return (rows[0][1], int(rows[0][0] * 780) + EXIT) if rows and rows[0][0] <= PIN_REACH else None

    def route(self, a, b, day, minute, exit_=None):
        """跟 SubwayNet.route 一樣的結果，分鐘都四捨五入過。exit_ 是核對過的出口那句"""
        src, dst = self.near(a, ENTER), dict(self.near(b, EXIT))
        if not src or not dst:
            return None
        on_foot = (int(km(a, b) * 780) + 30) // 60
        best = self.solve(src, dst, day, minute)
        if not best or on_foot < best["total"]:
            return None
        want = self.pin(b, exit_)
        if want and self.kr(want[0]) != best["legs"][-1][3]:
            other = self.solve(src, dict([want]), day, minute)
            if other and other["running"] == best["running"] and other["total"] <= on_foot \
                    and other["total"] <= best["total"] + PIN_MAX:
                return other
        return best

    def solve(self, src, dst, day, minute):
        dep = (minute + 1440 if minute < 180 else minute) * 60
        got = self.plan(src, dst, day, dep)
        ok = bool(got and got["ok"])
        if not ok:
            got = self.plan(src, dst, day, EVENING)
        if not got:
            return None
        r = lambda s: (s + 30) // 60
        out = {
            "running": ok, "walkFrom": r(got["from"]), "walkTo": r(got["to"]),
            "ride": r(sum(x["ride"] for x in got["legs"])), "wait": r(sum(x["wait"] for x in got["legs"])),
            "change": r(sum(x["walk"] for x in got["legs"])), "last": got["last"] and got["last"][0] // 60,
            "lastTo": got["last"] and self.stops[got["last"][2]]["kr"],
            "legs": [(self.lines[x["line"]]["zh"] + ("快車" if self.lines[x["line"]]["fast"] else ""), self.kr(x["toward"]),
                      self.kr(self.node_stop[x["nodes"][0]]), self.kr(self.node_stop[x["nodes"][-1]]), len(x["nodes"]) - 1)
                     for x in got["legs"]],
        }
        out["total"] = sum(out[k] for k in ("walkFrom", "walkTo", "ride", "wait", "change"))
        return out

    def kr(self, s):
        return self.stops[s]["kr"]

    def find(self, name):
        return max((i for i, s in enumerate(self.stops) if s["kr"] == name), key=lambda i: len(self.at[i]))


# 觀光常走的站到站，拿來跟官網比
PAIRS = [
    ("홍대입구", "명동"), ("명동", "경복궁"), ("명동", "성수"), ("성수", "안국"), ("홍대입구", "성수"), ("강남", "홍대입구"),
    ("강남", "명동"), ("잠실", "명동"), ("잠실", "홍대입구"), ("서울역", "홍대입구"), ("동대문", "잠실"), ("이태원", "성수"),
    ("이태원", "홍대입구"), ("여의도", "안국"), ("김포공항", "고속터미널"), ("혜화", "홍대입구"), ("동대문역사문화공원", "강남"),
    ("명동", "고속터미널"), ("홍대입구", "인천공항1터미널"), ("명동", "인천공항1터미널"), ("서울역", "수원"),
]


# 單元測試裡的那幾組。座標照 seoul.json
MYEONGDONG, HONGDAE, GANGNAM = (37.5636, 126.985), (37.5563, 126.9236), (37.498, 127.0276)
PALACE, SEONGSU, LOTTE, AIRPORT = (37.5796, 126.977), (37.5446, 127.056), (37.5111, 127.098), (37.4476, 126.4523)
POINTS = [
    ("明洞→景福宮 平日 10:00", MYEONGDONG, PALACE, 0, 600), ("弘大→明洞 平日 14:00", HONGDAE, MYEONGDONG, 0, 840),
    ("弘大→聖水 平日 14:00", HONGDAE, SEONGSU, 0, 840), ("江南→弘大 平日 14:00", GANGNAM, HONGDAE, 0, 840),
    ("明洞→樂天 平日 10:00", MYEONGDONG, LOTTE, 0, 600), ("弘大→機場 平日 10:00", HONGDAE, AIRPORT, 0, 600),
    ("聖水→明洞 平日 20:00", SEONGSU, MYEONGDONG, 0, 1200), ("聖水→明洞 週六 20:00", SEONGSU, MYEONGDONG, 1, 1200),
    ("聖水→明洞 假日 20:00", SEONGSU, MYEONGDONG, 2, 1200), ("聖水→明洞 平日 1:30", SEONGSU, MYEONGDONG, 0, 90),
    ("聖水→明洞 平日 4:00", SEONGSU, MYEONGDONG, 0, 240), ("明洞→明洞", MYEONGDONG, MYEONGDONG, 0, 600),
    ("明洞→明洞的名店", MYEONGDONG, (37.5645, 126.9835), 0, 600), ("明洞→南怡島", MYEONGDONG, (37.79, 127.525), 0, 600),
    ("明洞→水原華城", MYEONGDONG, (37.287, 127.012), 0, 600), ("明洞→N 塔", MYEONGDONG, (37.5512, 126.9882), 0, 600),
    ("明洞→北村", MYEONGDONG, (37.5826, 126.9836), 0, 600), ("明洞→愛寶樂園", MYEONGDONG, (37.294, 127.202), 0, 600),
    ("江南→汝矣島公園 平日 14:00", GANGNAM, (37.5285, 126.934), 0, 840),
]


def site(net, codes, a, b, clock):
    url = (f"http://www.seoulmetro.co.kr/kr/getRouteSearchResult.do?departureId={codes[a]}&arrivalId={codes[b]}"
           f"&sKind=1&weekTag=1&sTime={clock}")
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    s = urllib.request.urlopen(req, timeout=30).read().decode("utf-8", "replace")
    total, change = re.search(r"<totalTime>(\d+)<", s), re.search(r"<transferNum>(\d+)<", s)
    begin = re.search(r"<startTime>(\d{6})<", s)
    time.sleep(1)
    return (int(total[1]), int(change[1]), begin and begin[1]) if total else None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--pack", default=PACK)
    ap.add_argument("--site", action="store_true")
    ap.add_argument("--raw", help="tt.csv 在哪，--site 要用它的車站代號")
    a = ap.parse_args()
    net = Net(a.pack)
    seen, todo = set(), [0]
    while todo:
        s = todo.pop()
        if s in seen:
            continue
        seen.add(s)
        for u in net.at[s]:
            todo += [net.node_stop[v] for v, _ in net.edges[u]]
    lost = [net.kr(i) for i in range(len(net.stops)) if i not in seen]
    print(f"{len(net.stops)} 站，走不到的：{lost}")
    codes = {}
    if a.site:
        import csv
        for r in csv.DictReader(open(os.path.join(a.raw, "tt.csv"), encoding="cp949")):
            codes.setdefault(re.sub(r"\(.*?\)", "", r["역사명"]), r["역사코드"])
        codes.setdefault("인천공항1터미널", "4215")
    print("座標到座標（單元測試用的數字）：")
    for name, a_, b_, day, minute in POINTS:
        print(" ", name, net.route(a_, b_, day, minute))
    gaps = []
    for x, y in PAIRS:
        got = net.plan([(net.find(x), 0)], {net.find(y): 0}, 0, 14 * 3600)
        legs = got["legs"]
        mine = (sum(l["ride"] + l["wait"] + l["walk"] for l in legs) - legs[0]["wait"]) / 60
        text = " → ".join(net.lines[l["line"]]["zh"] + ("快" if net.lines[l["line"]]["fast"] else "") + str(len(l["nodes"]) - 1) for l in legs)
        row = f"{x}→{y}：{mine:.0f} 分，轉 {len(legs) - 1}（{text}）末班 {got['last'][0] // 3600}:{got['last'][0] % 3600 // 60:02d}"
        if a.site and x in codes and y in codes:
            v = [site(net, codes, x, y, t) for t in ("1400", "1407", "1414")]
            if all(v):
                m = statistics.mean(z[0] for z in v)
                gaps.append(mine - m)
                row += f" ｜官網 {[z[0] for z in v]} 平均 {m:.0f}，轉 {[z[1] for z in v]}，從 {v[0][2]} 開，差 {mine - m:+.1f}"
        print(row)
    if gaps:
        print(f"{len(gaps)} 條，平均差 {statistics.mean(gaps):+.1f}，中位數 {statistics.median(gaps):+.1f}，"
              f"絕對值平均 {statistics.mean(abs(g) for g in gaps):.1f}，最大 {max(gaps, key=abs):+.1f}")


if __name__ == "__main__":
    main()
