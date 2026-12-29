#!/bin/bash
# Live demo: demo.sh sim | wave | chip | block
R=$(cd "$(dirname "$0")/.." && pwd); W=$HOME/ram_12kb_build; export GDK_BACKEND=x11
L=$(ls $HOME/.volare/volare/sky130/versions/*/sky130A/libs.tech/klayout/tech/sky130A.lyp | head -1)
case "$1" in
  sim)   bash "$R/scripts/chip_sim.sh" "$R/results/chip_12kb/ram_12kb_top.nl.v" ;;
  wave)  mkdir -p "$W/demo" && cd "$W/demo" && iverilog -g2005-sv -s tb_demo -o d.vvp "$R"/tb/tb_demo.v "$R"/rtl/*.v && vvp d.vvp || exit 1
         cat > w.tcl <<'TCL'
gtkwave::addSignalsFromList [list tb_demo.clk tb_demo.rst_n tb_demo.en tb_demo.we tb_demo.addr tb_demo.wdata tb_demo.rdata tb_demo.rvalid tb_demo.err]
gtkwave::/Time/Zoom/Zoom_Full
TCL
         gtkwave -S w.tcl demo.vcd ;;
  chip)  klayout "$R/results/chip_12kb/ram_12kb_top.gds.gz" -l "$L" ;;
  block) klayout "$R/results/block_1kb/ram_block_1kb.gds.gz" -l "$L" ;;
  *)     echo "usage: demo.sh sim | wave | chip | block"; exit 1 ;;
esac
