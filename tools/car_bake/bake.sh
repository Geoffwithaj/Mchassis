#!/bin/sh
# Bakes the named bodies and imports the result: tools/car_bake/bake.sh honda_crx rally_wrx
# GODOT and PYTHON name the programs. Bodies bake side by side, so give 5 or 6 at a time.
set -e
cd "$(dirname "$0")/../.."
GODOT=${GODOT:-godot}
PYTHON=${PYTHON:-python3}
work=$(mktemp -d)
"$GODOT" --headless --path . -s tools/car_bake/export_specs.gd -- "$work/specs.json" >/dev/null 2>&1
for id in "$@"; do "$PYTHON" tools/car_bake/bake.py "$work/specs.json" "$id" & done
wait
for f in src/car/baked/*.png; do
	[ -f "$f.import" ] || printf '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=0\nmipmaps/generate=true\nprocess/fix_alpha_border=false\ndetect_3d/compress_to=0\n' > "$f.import"
done
"$GODOT" --headless --path . --import >/dev/null 2>&1
"$GODOT" --headless --path . -s tools/car_bake/save_meshes.gd -- "$work" >/dev/null 2>&1
rm -r "$work"
