#!/bin/bash
# Schematics from the RTL with Yosys + Graphviz: top (3 banks), bank (4 blocks), one 32-bit word slice.
R=$(cd "$(dirname "$0")/.." && pwd); B=${BUILD:-$HOME/ram_12kb_build/sch}; mkdir -p "$B"; cd "$B" || exit 1; O=$R/results/screenshots
draw() { # name module extra-yosys
  timeout 40 yosys -q -p "read_verilog $R/rtl/*.v; hierarchy -top $2; $3 proc; opt_clean; show -format dot -prefix $1 -width -colors 3 -notitle $2" > $1.log 2>&1 &&
  timeout 30 dot -Tpng -Gdpi=110 -Gbgcolor=white $1.dot -o $O/$1.png && ls -la $O/$1.png || tail -4 $1.log; }
draw 10_schematic_top_12kb ram_12kb_top "" &
draw 11_schematic_bank_4kb ram_bank_4kb "" & wait
