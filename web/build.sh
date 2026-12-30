#!/bin/sh
# Builds the browser version into build/web. Usage: web/build.sh [path to Godot 4.3]
# Needs the Godot 4.3 export templates installed (Editor > Manage Export Templates).
set -e
cd "$(dirname "$0")/.."
godot=${1:-godot}
rm -rf build/web
mkdir -p build/web
"$godot" --headless --import
"$godot" --headless --export-release Web build/web/index.html
packed=index.wasm.gz
gzip -9 -c build/web/index.wasm > "build/web/$packed"
rm build/web/index.wasm
sed "s/\$GODOT_WASM_PACKED/$packed/" build/web/index.html > build/web/index.tmp
mv build/web/index.tmp build/web/index.html
ls -l build/web
