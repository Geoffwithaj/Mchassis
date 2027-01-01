#!/bin/bash
# setup.sh <tools folder>   Fetches what the builds need into an empty folder outside the repository. About 10 minutes.
set -euo pipefail
T=$(mkdir -p "$1" && cd "$1" && pwd); mkdir -p "$T"/{dl,sdk/cmdline-tools,tpl46}
# For the check pictures: a virtual screen and a software Vulkan driver
which xvfb-run >/dev/null && [ -d /usr/share/vulkan/icd.d ] || { apt-get update -q >/dev/null 2>&1 || true; apt-get install -y -q xvfb mesa-vulkan-drivers libvulkan1 >/dev/null; }
GH=https://github.com/godotengine/godot/releases/download
for v in 4.3 4.6.3; do
  curl -sSL --retry 3 -o "$T/dl/g$v.zip" $GH/$v-stable/Godot_v$v-stable_linux.x86_64.zip
  unzip -oq "$T/dl/g$v.zip" -d "$T"
done
# Export templates: 4.3 for Android, 4.6.3 for Windows
curl -sSL --retry 3 -o "$T/dl/t43.tpz" $GH/4.3-stable/Godot_v4.3-stable_export_templates.tpz
D=$HOME/.local/share/godot/export_templates/4.3.stable; mkdir -p "$D"
unzip -oqj "$T/dl/t43.tpz" templates/android_debug.apk templates/android_release.apk templates/version.txt -d "$D"; rm "$T/dl/t43.tpz"
curl -sSL --retry 3 -o "$T/dl/t46.tpz" $GH/4.6.3-stable/Godot_v4.6.3-stable_export_templates.tpz
unzip -oqj "$T/dl/t46.tpz" templates/windows_release_x86_64.exe templates/version.txt -d "$T/tpl46"; rm "$T/dl/t46.tpz"
# Android SDK (needs Java 17 or later)
curl -sSL --retry 3 -o "$T/dl/ct.zip" https://dl.google.com/android/repository/commandlinetools-linux-9862592_latest.zip
unzip -oq "$T/dl/ct.zip" -d "$T/dl/x"; rm -rf "$T/sdk/cmdline-tools/latest"; mv "$T/dl/x/cmdline-tools" "$T/sdk/cmdline-tools/latest"
P=$(echo "${HTTPS_PROXY:-}" | sed 's#.*://##;s#/##'); proxy=()
[ -n "$P" ] && proxy=(--proxy=http --proxy_host="${P%:*}" --proxy_port="${P##*:}")
(yes 2>/dev/null || true) | "$T/sdk/cmdline-tools/latest/bin/sdkmanager" --sdk_root="$T/sdk" "${proxy[@]}" "platform-tools" "build-tools;34.0.0" > "$T/dl/sdk.log" 2>&1
[ -x "$T/sdk/build-tools/34.0.0/apksigner" ]
# Godot writes its editor settings on first start; then point it at the SDK and Java
"$T/Godot_v4.3-stable_linux.x86_64" --headless --editor --quit >/dev/null 2>&1 || true
[ -f "$HOME/.android-debug.keystore" ] || keytool -genkeypair -keystore "$HOME/.android-debug.keystore" -storepass android -keypass android -alias androiddebugkey -keyalg RSA -validity 10000 -dname CN=debug >/dev/null 2>&1
E=$HOME/.config/godot/editor_settings-4.3.tres
[ -f "$E" ] || { mkdir -p "$(dirname "$E")"; printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n' > "$E"; }
sed -i '/^export\/android\/\(android_sdk_path\|java_sdk_path\|debug_keystore\)/d' "$E"
J=$(dirname "$(dirname "$(readlink -f "$(which java)")")")
sed -i "s#^\[resource\]#[resource]\nexport/android/android_sdk_path = \"$T/sdk\"\nexport/android/java_sdk_path = \"$J\"\nexport/android/debug_keystore = \"$HOME/.android-debug.keystore\"\nexport/android/debug_keystore_user = \"androiddebugkey\"\nexport/android/debug_keystore_pass = \"android\"#" "$E"
echo "Ready: $T"
