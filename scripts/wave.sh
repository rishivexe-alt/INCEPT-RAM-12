#!/bin/bash
# GTKWave screenshot of the demo waveform (needs a display; WSLg provides one)
R=$(cd "$(dirname "$0")/.." && pwd); B=${BUILD:-$HOME/ram_12kb_build/wave}; mkdir -p "$B"; cd "$B" || exit 1
iverilog -g2005-sv -s tb_demo -o d.vvp $R/tb/tb_demo.v $R/rtl/*.v && timeout 20 vvp d.vvp || exit 1
cat > w.tcl <<'TCL'
gtkwave::addSignalsFromList [list tb_demo.clk tb_demo.rst_n tb_demo.en tb_demo.we tb_demo.addr tb_demo.wdata tb_demo.rdata tb_demo.rvalid tb_demo.err]
gtkwave::/Time/Zoom/Zoom_Full
for {set i 0} {$i < 20} {incr i} { update; after 50 }
gtkwave::/File/Grab_To_File $env(PWD)/demo.png
TCL
printf 'initial_window_x 1500\ninitial_window_y 420\nhide_sst 1\n' > rc
rm -f demo.png; GDK_BACKEND=x11 timeout 12 gtkwave -r rc -S w.tcl demo.vcd > gtk.log 2>&1; ls -la demo.png && cp demo.png $R/results/screenshots/01_waveform_gtkwave.png || tail -5 gtk.log
