#!/bin/bash
# Block layout. run_block.sh <tag> [flow.py options]
R=$(cd "$(dirname "$0")/.." && pwd); W=${WORK:-$HOME/ram_12kb_build}; runs=$W/openlane/block/runs; tag=$1; shift
bash "$R/scripts/openlane.sh" block "$tag" "$@" > "$W/block_$tag.log" 2>&1
rc=$?; echo "FLOW EXIT $rc"; [ $rc = 0 ] || grep -v '^\s*$' "$W/block_$tag.log" | tail -12 | cut -c1-200
grep -h -A9 'Final congestion' "$runs/$tag"/*-openroad-globalrouting/*.log 2>/dev/null
python3 "$R/scripts/report.py" "$runs/$tag"; exit $rc
