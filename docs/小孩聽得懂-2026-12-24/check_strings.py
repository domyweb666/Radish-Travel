# 檢查改字有沒有動到程式：把引號裡的字拿掉後，新舊程式要一模一樣；插值和數字要一樣多。
# 用法：python check_strings.py [基準提交] [檔案...]
import re
import subprocess
import sys
from collections import Counter


def split(src):
    """回傳 (拿掉字串的程式, [(行號, 字串, [插值])])。看得懂 \\(…) 裡再包字串、三引號、#\"…\"#。"""
    code, lits = [], []
    i, n = 0, len(src)

    def read_string(i):
        h = 0
        while src[i] == "#":
            h += 1
            i += 1
        q = '"""' if src.startswith('"""', i) else '"'
        i += len(q)
        end, esc = q + "#" * h, "\\" + "#" * h
        text, interps = [], []
        while not src.startswith(end, i):
            if src.startswith(esc + "(", i):
                j = i + len(esc) + 1
                depth, start = 1, j
                while depth:
                    if src[j] == '"' or (src[j] == "#" and re.match(r'#+"', src[j:])):
                        j, _, _ = read_string(j)
                        continue
                    depth += {"(": 1, ")": -1}.get(src[j], 0)
                    j += 1
                interps.append(src[start:j - 1])
                text.append(src[i:j])
                i = j
            elif src.startswith(esc, i):
                text.append(src[i:i + len(esc) + 1])
                i += len(esc) + 1
            else:
                text.append(src[i])
                i += 1
        return i + len(end), "".join(text), interps

    while i < n:
        if src.startswith("//", i):
            j = src.find("\n", i)
            i = n if j < 0 else j
        elif src.startswith("/*", i):
            i = src.index("*/", i) + 2
        elif src[i] == '"' or (src[i] == "#" and re.match(r'#+"', src[i:])):
            line = src.count("\n", 0, i) + 1
            i, t, ins = read_string(i)
            code.append('""')
            lits.append((line, t, ins))
        else:
            code.append(src[i])
            i += 1
    return re.sub(r"\s+", " ", "".join(code)), lits


def interp_key(ins):
    # 插值裡面的字也可能改過，只比程式的部分
    return Counter(re.sub(r"\s+", "", split(x)[0]) for x in ins)


def main():
    base = sys.argv[1] if len(sys.argv) > 1 else "work/any-city-1223"
    files = sys.argv[2:]
    if not files:
        out = subprocess.run(["git", "diff", "--name-only", "-z", base, "--", "ios"], capture_output=True).stdout
        files = [f for f in out.decode("utf-8").split("\0") if f.endswith(".swift") and "Tests" not in f]
    bad = 0
    for f in files:
        old = subprocess.run(["git", "show", f"{base}:{f}"], capture_output=True).stdout.decode("utf-8").replace("\r\n", "\n")
        new = open(f, encoding="utf-8", newline="").read().replace("\r\n", "\n")
        try:
            (c0, l0), (c1, l1) = split(old), split(new)
        except Exception as e:
            print("讀不懂", f, repr(e))
            bad += 1
            continue
        if c0 != c1:
            k = next((k for k, (a, b) in enumerate(zip(c0, c1)) if a != b), min(len(c0), len(c1)))
            print(f"程式變了 {f}\n   舊 …{c0[max(0, k-40):k+60]}\n   新 …{c1[max(0, k-40):k+60]}")
            bad += 1
        if len(l0) != len(l1):
            continue
        for (_, a, ia), (ln, b, ib) in zip(l0, l1):
            if a == b:
                continue
            if interp_key(ia) != interp_key(ib):
                print(f"插值不同 {f}:{ln}\n   舊 {a}\n   新 {b}")
                bad += 1
            na, nb = (Counter(re.findall(r"\d+", re.sub(r"\\\(.*?\)", "", x))) for x in (a, b))
            if na != nb:
                print(f"數字不同 {f}:{ln}\n   舊 {a}\n   新 {b}")
                bad += 1
            if len(b) > len(a) * 1.25 + 4:
                print(f"變長了 {f}:{ln}\n   舊 {a}\n   新 {b}")
    print("檔案", len(files), "要看的", bad)


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    main()
