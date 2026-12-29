"""Write openlane/top/config.json: three banks as columns, four 1KB blocks each."""
import json, pathlib
BLOCK_W, BLOCK_H, GAP_X, GAP_Y = 784, 382, 60, 80          # um; block pins face south into GAP_Y
root = pathlib.Path(__file__).resolve().parent.parent
inst = {f"u_bank{b}.u_blk{k}": {"location": [GAP_X + b * (BLOCK_W + GAP_X), GAP_Y + k * (BLOCK_H + GAP_Y)],
                                "orientation": "N"}
        for b in range(3) for k in range(4)}
m = "dir::macro"
CORNERS = [f"{rc}_{pvt}" for rc in ("nom", "min", "max") for pvt in ("tt_025C_1v80", "ss_100C_1v60", "ff_n40C_1v95")]
cfg = {
    "DESIGN_NAME": "ram_12kb_top",
    "VERILOG_FILES": ["dir::../../rtl/ram_12kb_top.v", "dir::../../rtl/ram_bank_4kb.v"],
    "CLOCK_PORT": "clk",
    "CLOCK_PERIOD": 20.0,
    "FP_SIZING": "absolute",
    "DIE_AREA": [0, 0, 3 * BLOCK_W + 4 * GAP_X, 4 * BLOCK_H + 5 * GAP_Y],
    "PL_TARGET_DENSITY_PCT": 30,
    "MACROS": {"ram_block_1kb": {
        "instances": inst,
        "gds": [f"{m}/gds/ram_block_1kb.gds"],
        "lef": [f"{m}/lef/ram_block_1kb.lef"],
        "vh": [f"{m}/vh/ram_block_1kb.vh"],
        "lib": {c: [f"{m}/lib/{c}.lib"] for c in CORNERS},
        "nl": [f"{m}/nl/ram_block_1kb.nl.v"],
        "pnl": [f"{m}/pnl/ram_block_1kb.pnl.v"],
        "spice": [f"{m}/spice/ram_block_1kb.spice"],
        "spef": {f"{c}_*": [f"{m}/spef/{c}/ram_block_1kb.{c}.spef"] for c in ("min", "nom", "max")},
    }},
    "PDN_MACRO_CONNECTIONS": [f"{i} VPWR VGND VPWR VGND" for i in inst],
    "STA_MACRO_PRIORITIZE_NL": False,   # block timing models: 12 full netlists need too much memory
    # Long clock routes between blocks: more, shorter, lightly loaded stages
    "CTS_DISTANCE_BETWEEN_BUFFERS": 300,
    "CTS_CLK_MAX_WIRE_LENGTH": 400,
    "CTS_MAX_CAP": 0.25,
    "CTS_MAX_SLEW": 0.5,
    # Repair works on estimated wires; the routed clock arrives up to 1.3 ns later in the slow corner
    "PL_RESIZER_HOLD_SLACK_MARGIN": 1.4,
    "PL_RESIZER_HOLD_MAX_BUFFER_PCT": 100,
    "RSZ_CORNERS": ["nom_tt_025C_1v80", "nom_ss_100C_1v60", "nom_ff_n40C_1v95"],
    "RUN_HEURISTIC_DIODE_INSERTION": True,
    "DRT_THREADS": 4,
}
(root / "openlane/top/config.json").write_text(json.dumps(cfg, indent=4) + "\n", newline="\n")
print("die", cfg["DIE_AREA"], "um;", len(inst), "blocks")
