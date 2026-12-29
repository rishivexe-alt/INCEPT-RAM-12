#!/bin/bash
# shot.sh <gds> <output prefix> [x1,y1,x2,y2]   (env LAYERS=68/20,69/20  LEVELS=n)
R=$(cd "$(dirname "$0")" && pwd); L=$(ls $HOME/.volare/volare/sky130/versions/*/sky130A/libs.tech/klayout/tech/sky130A.lyp | head -1)
klayout -z -r "$R/shot.py" -rd gds="$1" -rd lyp="$L" -rd out="$2" ${3:+-rd zoom=$3} ${LAYERS:+-rd layers=$LAYERS} ${LEVELS:+-rd levels=$LEVELS}
