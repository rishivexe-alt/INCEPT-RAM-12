"""Print the signoff metrics of an OpenLane run: report.py <run dir>"""
import json, pathlib, sys
run = pathlib.Path(sys.argv[1])
steps = sorted(run.glob("*/state_out.json"), key=lambda p: int(p.parent.name.split("-")[0]))
m = json.loads(steps[-1].read_text())["metrics"]
print("last completed step:", steps[-1].parent.name, "| final views:", (run / "final").is_dir())
keys = ("drc", "lvs", "antenna", "wns", "tns", "__ws", "vio", "power__total", "instance__count",
        "instance__area", "die__", "utilization", "wirelength", "ir__", "xor", "illegal", "disconnected")
for k in sorted(m):
    if "corner:" not in k and "iter:" not in k and "__class" not in k and any(s in k for s in keys):
        print(f"{k:58} {m[k]}")
