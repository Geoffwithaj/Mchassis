# The Android app, MRC

The app is the same game as the browser and PC versions, exported from this project with Godot 4.3. It is installed from an APK file, not from the Play Store.

- `export_presets.cfg` has two Android presets. **Android** uses the Vulkan "mobile" renderer. **Android (simple graphics)** starts the same game with the OpenGL renderer the browser uses, for phones where Vulkan shows a black screen or stutters.
- Only 64-bit ARM phones are supported (`arm64-v8a`).
- The logo is `icon.svg`. The launcher pictures made from it are in `assets/android/`.
- Raise `version/code` by one in both presets for every new release.

## Building
1. Godot 4.3 with its export templates, JDK 17 or later, and the Android SDK's `platform-tools` and `build-tools;34.0.0`.
2. Set the SDK and Java paths in Godot's editor settings.
3. Set `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER` and `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`.
4. `godot --headless --path . --import`, then `godot --headless --path . --export-release "Android" build/android/MRC.apk`

**The signing key is not in this repository, and must never be: it is public.** The owner has it. An update signed with another key won't install over the app until the old one is removed, which also clears its saved setups.
