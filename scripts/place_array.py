"""OpenROAD placement of the storage array (run by scripts/flow.py).

One word per row, one bit per 24-site slot. Groups 0-7 fill the left half and
8-15 the right; the channel between holds row drivers and clock gates, and
leaves space for everything the tools place themselves. Well taps in all
rows are moved onto the same grid (22 um pitch, staggered by row, plus one at the
left end; the default is 26 um), so no array cell has to shift around them.
"""
import re
import sys
import odb
from reader import click_odb, click

SLOT, CHANNEL, ROW0 = 24, 130, 2


@click.command()
@click_odb
def place(reader):
    block = reader.block
    rows = sorted(block.getRows(), key=lambda r: r.getBBox().yMin())
    ys = [r.getBBox().yMin() for r in rows]
    x0, x1 = rows[0].getBBox().xMin(), rows[0].getBBox().xMax()
    site = rows[0].getSite().getWidth()
    half = 32 * SLOT
    start = x0 + (((x1 - x0) // site - 2 * half - CHANNEL) // 2) * site
    if start < x0 or len(set(ys)) != len(ys) or len(rows) < 128 + ROW0:
        sys.exit(f"core too small or rows are cut: {len(rows)} rows, {(x1 - x0) // site} sites")
    used = {i: [] for i in range(len(rows))}
    row_of = {y: i for i, y in enumerate(ys)}
    taps = [i for i in block.getInsts() if "tapvpwrvgnd" in i.getMaster().getName()]
    master, spare = taps[0].getMaster(), []
    for t in taps:
        if t.getBBox().yMin() in row_of:
            spare.append(t)
    made = 0
    for r in range(len(rows)):
        odd = r % 2
        inside = ROW0 <= r < ROW0 + 128   # edge rows have no partner row: tap every slot
        cols = [b * SLOT + 23 for b in (range(1 - odd, 32, 2) if inside else range(32))]
        cols = [-1] + cols + [half + d for d in (36, 65, 93)] + [half + CHANNEL + c for c in cols]
        for c in cols:
            if spare:
                t = spare.pop()
                t.setPlacementStatus("PLACED")
            else:
                t = odb.dbInst_create(block, master, f"TAP_ARRAY_{made}")
                made += 1
            t.setOrient(rows[r].getOrient())
            t.setLocation(start + c * site, ys[r])
            t.setPlacementStatus("FIRM")
    for t in spare:
        odb.dbInst_destroy(t)
    block.globalConnect()
    todo = []
    for inst in block.getInsts():
        name, w = inst.getName().replace("\\", ""), inst.getMaster().getWidth()
        if inst.isFixed():
            b = inst.getBBox()
            if b.yMin() in row_of:
                used[row_of[b.yMin()]].append((b.xMin(), b.xMax()))
            continue
        m = re.fullmatch(r"g_grp\[(\d+)\]\.(?:g_(word|pair)\[(\d+)\]\.)?u_(ff|rd|nd0|nd1|sel|cg)\.(?:g\[(\d+)\]\.)?u(_icg|0|1)?", name)
        if not m or (m[4] == "cg" and m[2] is None):
            continue
        g, kind, b = int(m[1]), m[4], int(m[5] or 0)
        k = {"ff": int(m[3] or 0), "sel": int(m[3] or 0), "cg": int(m[3] or 0),
             "rd": 2 * int(m[3] or 0), "nd0": 3, "nd1": 11}[kind]
        left = g < 8
        base = start if left else start + (half + CHANNEL) * site
        if kind == "ff":
            x, order = base + b * SLOT * site, 0
        elif kind in ("rd", "nd0", "nd1"):
            x, order = base + (b * SLOT + 16) * site, 1
        else:   # channel cells hug their own half
            off = {"0": 1, "1": 6, "_icg": 15}[m[6]] * site
            x = start + half * site + off if left else start + (half + CHANNEL) * site - off - w
            order = 2 + off / 1e6   # driver first, clock gate last
        todo.append((ROW0 + (g % 8) * 16 + k, x, order, w, inst, kind, left))
    want = 256 * 32 + 128 * 32 + 32 * 32 + 768
    if len(todo) != want:
        sys.exit(f"matched {len(todo)} array cells, expected {want}")
    moved = 0
    for r, x, order, w, inst, kind, left in sorted(todo, key=lambda t: t[:3]):
        for d in range(0, 40):   # step past tap cells and neighbours
            step = -d if (order >= 2 and not left) else d
            a = x + step * site
            if a >= x0 and a + w <= x1 and all(a + w <= p or a >= q for p, q in used[r]):
                break
        else:
            sys.exit(f"no room for {inst.getName()} in row {r}")
        moved = max(moved, d)
        used[r].append((a, a + w))
        inst.setOrient(rows[r].getOrient())
        inst.setLocation(a, ys[r])
        inst.setPlacementStatus("FIRM")
    # Lock array cells and the nets that feed them until design repair is done.
    # Nets they drive into ordinary logic stay free to be buffered.
    for t in todo:
        for it in t[4].getITerms():
            net = it.getNet()
            if net and it.isInputSignal():
                net.setDoNotTouch(True)
    for t in todo:
        t[4].setDoNotTouch(True)
    print(f"[INFO] placed {len(todo)} array cells in {len(rows)} rows, {made} taps added; largest shift {moved} sites")


if __name__ == "__main__":
    place()
