#!/bin/bash
# race_levels.sh <Godot 4.3> <output file>   Runs the computer drivers for the tables in docs/computer-drivers.md:
# 17 car and track pairs alone at five levels, then five cars at once six times. About 5 minutes on 4 cores.
export G=$(realpath "$1"); out=$(realpath -m "$2"); cd "$(dirname "$0")/.." || exit 1
run() { timeout 560 "$G" --headless --path . -s tools/race_test.gd -- "$@" 2>&1 | grep "|\|SCRIPT ERROR"; }; export -f run
alone="modern_mini:m07:carcar_a modern_mini:m08:carcar_c vintage_mini:m05:carcar_c vintage_mini:m06:carcar_b touring_stock:a800r:carcar_b
touring_stock:tt02sr:carcar_d usgt:x4:carcar_d front_wheel_drive:fwd_tc:flowing_carpet formula1:x1:flowing_carpet formula1:f104:flowing_asphalt
formula1:x1:carcar_a usgt:x4:flowing_asphalt modern_mini:m07:flowing_asphalt touring_stock:mi9:flowing_asphalt
rally:xv02:dirt_lot_a rally:tt02_rally:dirt_lot_b rally:xv02:dirt_lot_c"
five="modern_mini:m07:carcar_a vintage_mini:m05:carcar_c touring_stock:a800r:carcar_b usgt:x4:flowing_asphalt formula1:x1:flowing_carpet rally:xv02:dirt_lot_a"
( for c in $alone; do IFS=: read -r a b t <<<"$c"; echo "class=$a chassis=$b track=$t"; done
  for c in $five; do IFS=: read -r a b t <<<"$c"; echo "together=5 skill=1,0.75,0.5,0.25,0 class=$a chassis=$b track=$t"; done
) | xargs -P4 -L1 bash -c 'run "$@"' _ > "$out"
grep -c "|" "$out"
