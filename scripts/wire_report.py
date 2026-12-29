"""Wirelength by net class from a placed DEF: wire_report.py <def>"""
import re, sys, collections
txt = open(sys.argv[1]).read()
dbu = int(re.search(r"UNITS DISTANCE MICRONS (\d+)", txt).group(1))
pos, cell = {}, {}
for n, c, x, y in re.findall(r"^\s*- (\S+) (\S+)[^;]*?(?:PLACED|FIXED) \( (-?\d+) (-?\d+) \)", txt[txt.index("\nCOMPONENTS"):txt.index("END COMPONENTS")], re.M):
    pos[n], cell[n] = (int(x) / dbu, int(y) / dbu), c
nets = txt[txt.index("\nNETS"):txt.index("END NETS")].split("\n    - ")[1:]
tot = collections.defaultdict(lambda: [0, 0.0, 0])
for t in nets:
    pins = [(i.replace("\\", ""), i, p) for i, p in re.findall(r"\( (\S+) (\S+) \)", t.split("+")[0]) if i != "PIN"]
    xy = [pos[i] for _, i, _ in pins if i in pos]
    if len(xy) < 2: continue
    h = max(a for a, _ in xy) - min(a for a, _ in xy) + max(b for _, b in xy) - min(b for _, b in xy)
    cs = [(cell.get(i, ""), p) for _, i, p in pins]
    nclk = sum(p in ("CLK", "GATE") and "df" in c for c, p in cs)
    if nclk or any("clkbuf" in c or "clkinv" in c or p == "GCLK" for c, p in cs): k = "clock"
    elif any("df" in c and p == "D" for c, p in cs): k = "write data"
    elif any("df" in c and p == "Q" for c, p in cs): k = "flop output"
    elif any(p == "GATE" for _, p in cs) or len(xy) > 8: k = "selects / high fanout"
    else: k = "read tree and rest"
    tot[k][0] += 1; tot[k][1] += h; tot[k][2] += len(xy)
s = sum(v[1] for v in tot.values())
for k, v in sorted(tot.items(), key=lambda kv: -kv[1][1]):
    print(f"{k:24}{v[0]:7} nets {v[1]:11.0f} um {100*v[1]/s:5.1f}%  avg {v[1]/v[0]:6.0f} um, {v[2]/v[0]:.1f} pins")
