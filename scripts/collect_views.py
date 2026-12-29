"""Copy a block run's latest views into the top's macro folder: collect_views.py <run dir> <dest>"""
import json, pathlib, shutil, sys
run, dest = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
state = json.loads(max(run.glob("*/state_out.json"), key=lambda p: int(p.parent.name.split("-")[0])).read_text())
top = "ram_block_1kb"
names = {"gds": f"gds/{top}.gds", "lef": f"lef/{top}.lef", "nl": f"nl/{top}.nl.v", "pnl": f"pnl/{top}.pnl.v", "spice": f"spice/{top}.spice", "vh": f"vh/{top}.vh"}
for k, n in names.items():
    (dest / n).parent.mkdir(parents=True, exist_ok=True)
    shutil.copy(run.parent.parent / state[k] if not state[k].startswith("/") else state[k], dest / n)
for c, f in state["spef"].items():
    d = dest / "spef" / c.strip("_*"); d.mkdir(parents=True, exist_ok=True)
    shutil.copy(f if f.startswith("/") else run.parent.parent / f, d / f"{top}.{c.strip('_*')}.spef")
for c, f in state["lib"].items():
    (dest / "lib").mkdir(exist_ok=True)
    shutil.copy(f if f.startswith("/") else run.parent.parent / f, dest / "lib" / f"{c}.lib")
print("views from", run.name, "->", sorted(str(p.relative_to(dest)) for p in dest.rglob("*") if p.is_file()))
