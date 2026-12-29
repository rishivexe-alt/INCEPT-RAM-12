#!/bin/bash
# 12KB assembly from a finished block: run_top.sh <top tag> <block tag> [flow.py options]
R=$(cd "$(dirname "$0")/.." && pwd); W=${WORK:-$HOME/ram_12kb_build}; tag=$1; F=$W/openlane/block/runs/$2; shift 2
M=$W/openlane/top/macro; python3 "$R/scripts/collect_views.py" "$F" "$M" || exit 1
bash "$R/scripts/openlane.sh" top "$tag" "$@" > "$W/top_$tag.log" 2>&1
rc=$?; echo "FLOW EXIT $rc"; [ $rc = 0 ] || grep -v '^\s*$' "$W/top_$tag.log" | tail -12 | cut -c1-200
grep -h -A9 'Final congestion' "$W/openlane/top/runs/$tag"/*-openroad-globalrouting/*.log 2>/dev/null
python3 "$R/scripts/report.py" "$W/openlane/top/runs/$tag"; exit $rc
