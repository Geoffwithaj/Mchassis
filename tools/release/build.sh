#!/bin/bash
# build.sh <tools folder> <key zip> <commit> <version name> <version code> <output folder>
# Builds both Android apps and the Windows app from a commit. The key zip is the owner's backup:
# ask them for it, never make a new one, and never put it or its password in the repository.
set -euo pipefail
T=$(cd "$1" && pwd); ZIP=$(realpath "$2"); C=$3; V=$4; CODE=$5; mkdir -p "$6"; OUT=$(cd "$6" && pwd)
REPO=$(cd "$(dirname "$0")/../.." && pwd); HERE=$REPO/tools/release
G=$T/Godot_v4.3-stable_linux.x86_64; G46=$T/Godot_v4.6.3-stable_linux.x86_64
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
mkdir -p "$W"/{a,key,win}; git -C "$REPO" archive "$C" | tar x -C "$W/a"
sed -i "s#^version/code=.*#version/code=$CODE#;s#^version/name=.*#version/name=\"$V\"#" "$W/a/export_presets.cfg"
grep -q "config/version=\"$V\"" "$W/a/project.godot" || { echo "config/version in project.godot is not $V: lap records would be filed wrong"; exit 1; }
cp -r "$W/a/." "$W/win/"
unzip -q "$ZIP" mrc.keystore README.txt -d "$W/key"; chmod 600 "$W"/key/*
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$W/key/mrc.keystore GODOT_ANDROID_KEYSTORE_RELEASE_USER=mrc
GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=$(sed -n 's/^Password: *//p' "$W/key/README.txt" | tr -d '\r'); export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
"$G" --headless --path "$W/a" --import >/dev/null 2>&1 || true
cp -r "$W/a" "$W/b"
apk() { XDG_CACHE_HOME=$W/cache-$1 timeout 400 "$G" --headless --path "$W/$1" --export-release "$2" "$OUT/$3" > "$OUT/$1.log" 2>&1; }
mkdir -p "$W/cache-a/godot" "$W/cache-b/godot"
apk a Android "MRC-$V.apk" & apk b "Android (simple graphics)" "MRC-$V-simple-graphics.apk" & wait
unset GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
# Windows: Godot 4.6.3, because 4.3 does not see some Bluetooth controllers
sed "s#@TEMPLATE@#$T/tpl46/windows_release_x86_64.exe#" "$HERE/windows_preset.cfg" > "$W/win/export_presets.cfg"
sed -i '/^\[rendering\]/a rendering_device/driver.windows="vulkan"' "$W/win/project.godot"
"$G46" --headless --path "$W/win" --import >/dev/null 2>&1 || true
mkdir -p "$W/MRC"; timeout 400 "$G46" --headless --path "$W/win" --export-release Windows "$W/MRC/MRC.exe" > "$OUT/win.log" 2>&1
(cd "$W" && rm -f "$OUT/MRC-$V-Windows.zip" && zip -q -6 "$OUT/MRC-$V-Windows.zip" MRC/MRC.exe)
# Checks: signed with the owner's key, right version, and the game starts and loads two tracks
B=$T/sdk/build-tools/34.0.0
for a in "$OUT/MRC-$V.apk" "$OUT/MRC-$V-simple-graphics.apk"; do
  "$B/apksigner" verify --print-certs "$a" 2>/dev/null | grep -q "SHA-256.*683915dd590b49e9" || { echo "WRONG SIGNING KEY: $a"; exit 1; }
  info=$("$B/aapt" dump badging "$a" 2>/dev/null || true) # aapt prints the version, then fails on a newer manifest line
  grep -q "versionCode='$CODE' versionName='$V'" <<<"$info" || { echo "WRONG VERSION: $a"; exit 1; }
done
mkdir -p "$W/run"; unzip -q "$OUT/MRC-$V.apk" 'assets/*' -d "$W/run"; cp "$HERE/check_shot.gd" "$W/run/assets/"
OUT=$OUT/check timeout 150 xvfb-run -a "$G" --path "$W/run/assets" --rendering-method mobile --rendering-driver vulkan --resolution 1600x720 -s res://check_shot.gd > "$OUT/check.log" 2>&1 || true
grep -E "SHOT|SCRIPT ERROR" "$OUT/check.log" | cut -c1-120 || echo "no check pictures: see $OUT/check.log"
ls -la "$OUT"/MRC-*
