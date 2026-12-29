#!/bin/bash
# Copy final layouts, netlists and key reports to results/: export_results.sh <block run> <chip PnR run> <chip signoff run>
R=$(cd "$(dirname "$0")/.." && pwd); W=${WORK:-$HOME/ram_12kb_build}/openlane; B=$W/block/runs/$1; P=$W/top/runs/$2; S=$W/top/runs/$3
put() { d=$1; f=$2; o=$R/results/$d; mkdir -p "$o/reports" || exit 1
  for v in gds def nl pnl spice sdc; do cp $f/$v/* "$o/" || exit 1; done; cp $f/metrics.csv "$o/reports/"; }
put block_1kb "$B/final"; put chip_12kb "$S/final"
rep() { o=$R/results/$1/reports; shift; for f in "$@"; do [ -s "$f" ] && cp "$f" "$o/$(basename $(dirname $f) | sed 's/^[0-9]*-//')__$(basename $f)"; done; }
sta() { s=$(ls -d $2/*stapostpnr | tail -1); cp $s/summary.rpt $R/results/$1/reports/timing_summary.rpt; cp $s/nom_tt_025C_1v80/power.rpt $R/results/$1/reports/power_typical.rpt; }
sta block_1kb "$B"; sta chip_12kb "$P"
cp $B/*netgen-lvs/reports/lvs.netgen.rpt $R/results/block_1kb/reports/; cp $S/*netgen-lvs/reports/lvs.netgen.rpt $R/results/chip_12kb/reports/
cp $(ls $B/*checkantennas-1/reports/antenna_summary.rpt | tail -1) $R/results/block_1kb/reports/
cp $(ls $P/*checkantennas-1/reports/antenna_summary.rpt | tail -1) $R/results/chip_12kb/reports/
cmp $S/final/gds/ram_12kb_top.gds $R/results/chip_12kb/ram_12kb_top.gds && cmp $B/final/gds/ram_block_1kb.gds $R/results/block_1kb/ram_block_1kb.gds && echo "GDS copies identical"
find $R/results -type f -printf '%s %P\n' | sort -k2
