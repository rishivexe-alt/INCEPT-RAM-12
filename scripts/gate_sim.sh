#!/bin/bash
# 1KB block on Sky130 cell models, 4-state: gate_sim.sh [layout netlist]
R=$(cd "$(dirname "$0")/.." && pwd); B=${BUILD:-$HOME/ram_12kb_build/gate}; mkdir -p "$B"; cd "$B" || exit 1; rm -f g_*.log
V=$(ls -d $HOME/.volare/volare/sky130/versions/*/sky130A/libs.ref/sky130_fd_sc_hd/verilog | head -1)
iverilog -g2005-sv -DSKY130 -DFUNCTIONAL -DUNIT_DELAY='#0.1' -s tb_block -o g.vvp $R/tb/tb_block.v ${1:-$R/rtl/ram_block_1kb.v $R/rtl/array_cells.v} $V/primitives.v $V/sky130_fd_sc_hd.v > c.log 2>&1 || { tail -5 c.log; exit 1; }
seq 3 | xargs -P3 -I{} sh -c 'timeout ${T:-50} vvp g.vvp +seed={} > g_{}.log 2>&1 || echo "NO RESULT seed={}" >> g_{}.log'
grep -hE 'block|FAIL|NO RES' g_*.log; [ $(grep -l PASSED g_*.log | wc -l) = 3 ]
