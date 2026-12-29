#!/bin/bash
# 12KB chip's routed netlist on Sky130 cell models, 4-state: chip_sim.sh <chip netlist>
# The 12 blocks use the block RTL; gate_sim.sh checks the block's own routed netlist.
R=$(cd "$(dirname "$0")/.." && pwd); B=${BUILD:-$HOME/ram_12kb_build/chip_sim}; mkdir -p "$B"; cd "$B" || exit 1; rm -f c_*.log
V=$(ls -d $HOME/.volare/volare/sky130/versions/*/sky130A/libs.ref/sky130_fd_sc_hd/verilog | head -1)
iverilog -g2005-sv -DFUNCTIONAL -DUNIT_DELAY='#0.1' -s tb_ram_12kb -o c.vvp $R/tb/tb_ram_12kb.v "$1" $R/rtl/ram_block_1kb.v $R/rtl/array_cells.v $V/primitives.v $V/sky130_fd_sc_hd.v > compile.log 2>&1 || { tail -5 compile.log; exit 1; }
printf '%s\n' "0 1" "6 1" "7 1" "7 2" | xargs -P2 -L1 sh -c 'timeout ${T:-80} vvp c.vvp +test=$0 +seed=$1 +ops=3000 > c_$0_$1.log 2>&1 || echo "NO RESULT test=$0 seed=$1" >> c_$0_$1.log'
grep -hE '^test|FAIL|NO RES' c_*.log; n=$(grep -l PASSED c_*.log | wc -l); echo "$n of 4 chip netlist runs passed"; [ $n = 4 ]
