#!/bin/bash
# ref_laps.sh <Godot 4.3>   Drives the 38 reference laps and compares them with tools/ref_laps.txt. About 15 seconds on 4 cores.
# A change that shouldn't touch the handling must leave all 38 identical. After one that should, read the differences,
# then run "ref_laps.sh <Godot> keep" to store the new figures in the same commit.
export G=$(realpath "$1"); cd "$(dirname "$0")/.." || exit 1
out=$(mktemp)
lap() { timeout 200 "$G" --headless --path . -s tools/lap_test.gd -- "$@" 2>&1 | grep "laps=\|SCRIPT"; }; export -f lap
xargs -P4 -L1 bash -c 'lap "$@"' _ < tools/ref_laps.list | sort > "$out"
n=$(wc -l < "$out"); [ "$n" = 38 ] || { echo "only $n of 38 laps ran: import the project first, and check the Godot path"; exit 1; }
if [ "$2" = keep ]; then cp "$out" tools/ref_laps.txt; echo "stored"; else diff tools/ref_laps.txt "$out" && echo "38 laps identical"; fi
