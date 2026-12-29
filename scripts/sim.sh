#!/bin/bash
# Lint; full regression in Verilator (compiled, 2-state, random init); test 0 in
# Icarus as the 4-state X check. Each test/seed is its own process.
R=$(cd "$(dirname "$0")/.." && pwd); B=${BUILD:-$HOME/ram_12kb_build/sim}; mkdir -p "$B"; cd "$B" || exit 1; rm -f rtl_*.log x_*.log
# Ubuntu's package puts verilator_bin where --hierarchical does not look; use a linked root
if [ -d /usr/share/verilator ] && [ ! -e /usr/share/verilator/verilator_bin ]; then
    mkdir -p vroot; ln -sfn /usr/share/verilator/* vroot/; ln -sfn "$(command -v verilator_bin)" vroot/verilator_bin
    export VERILATOR_ROOT="$PWD/vroot"
fi
( timeout 30 verilator --lint-only -Wall -Wno-DECLFILENAME --top-module ram_12kb_top $R/rtl/*.v > lint.log 2>&1; echo "lint exit $?" >> lint.log
  iverilog -g2005-sv -s tb_ram_12kb -o rtl.vvp $R/tb/tb_ram_12kb.v $R/rtl/*.v && timeout 40 vvp rtl.vvp +test=0 > x_0.log 2>&1 ) &
timeout ${TC:-90} verilator --cc --exe --build --timing --hierarchical -j 3 --x-initial unique -Wno-fatal -Wno-lint --top-module tb_ram_12kb \
    --Mdir obj $R/tb/sim_main.cpp $R/tb/tb_ram_12kb.v $R/rtl/*.v > compile.log 2>&1 || { echo "compile failed at ${SECONDS}s"; grep -E '%Error|error:' compile.log | head; tail -3 compile.log | cut -c1-200; wait; exit 1; }
echo "compiled at ${SECONDS}s"
{ for t in 0 1 2 3 4 5 6; do echo "$t 1"; done; for s in $(seq 12); do echo "7 $s"; done; } |
  xargs -P3 -L1 sh -c 'timeout ${T:-30} obj/Vtb_ram_12kb +verilator+rand+reset+2 +verilator+seed+$(($1+1)) +test=$0 +seed=$1 > rtl_$0_$1.log 2>&1 || echo "NO RESULT test=$0 seed=$1 (timeout or crash)" >> rtl_$0_$1.log'
wait; grep -hE '^test|FAIL|NO RESULT|rror' rtl_*.log; echo "4-state:"; grep -hE '^test|FAIL' x_0.log; grep '^%' lint.log | cut -c1-200 | head; tail -1 lint.log
n=$(grep -l PASSED rtl_*.log x_0.log | wc -l); echo "$n of 20 runs passed, ${SECONDS}s"; [ $n = 20 ]
