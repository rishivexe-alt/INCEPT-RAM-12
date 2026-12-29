#!/bin/bash
# usage: openlane.sh <block|top> <run-tag> [--from S] [--to S] [--state F]
# Works on a copy in the WSL filesystem: /mnt/c is slow for layout databases.
R=$(cd "$(dirname "$0")/.." && pwd); W=${WORK:-$HOME/ram_12kb_build}; d=$1; tag=$2; shift 2
mkdir -p "$W/openlane/$d" && cp -r "$R/rtl" "$R/scripts" "$W/" && cp "$R/openlane/$d/"* "$W/openlane/$d/" || exit 1
docker rm -f ram12_$tag >/dev/null 2>&1
exec docker run --rm --name ram12_$tag --memory ${MEM:-3g} --cpus 4 -u $(id -u):$(id -g) -e HOME=/tmp \
    -v "$W:$W" -v "$HOME/.volare:/pdk:ro" -w "$W/openlane/$d" ghcr.io/efabless/openlane2:2.3.10 \
    python3 "$W/scripts/flow.py" config.json "$tag" "$@"
