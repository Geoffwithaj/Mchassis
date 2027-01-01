# Releasing

For the coordinator, or a session it starts for one release. Nothing is merged, released or put on a page without the owner's yes for that one.

## 1. Finish the version

1. Work is on a topic branch. Bring the main branch `claude/awesome-albattani-g6wexd` into it and settle any conflicts there.
2. Raise the version, all together: `config/version` in `project.godot`, and `version/name` and `version/code` in **both** Android presets in `export_presets.cfg`. The code goes up by one every time an app is given out. **Last used: 2.4, code 15.** Lap records are filed by `config/version`, so a mismatch files them wrongly.
3. Update the README, and "Last used" above.

## 2. Check the commit

With Godot 4.3 (`G` below):

| Check | How | Pass |
|---|---|---|
| Fresh clone | `git clone` into an empty folder, `$G --headless --path . --import`, then `$G --headless --path . --quit-after 120` | no `SCRIPT ERROR` or `Parse Error`. "Parameter m is null" is harmless |
| Reference laps | `tools/ref_laps.sh $G` | 38 identical, or only the cars meant to change |
| Rolling, if tires or Minis changed | `tools/mistake_test.gd` and `tools/roll_test.gd` for the four Minis | compare with the last release, at the same pace |
| Layouts, if a track changed | `tools/hangup_test.gd -- track=<id>`, `tools/dirt_test.gd` for dirt | nothing stays caught |
| Menus, if they changed | a throwaway script that opens the scene and presses through them by touch, keys and pad | every new control works, old saves still load |
| Pictures | both graphics modes, wide and upright | look at them |
| The repository | `git diff` against the main branch | no key, password, name, personal detail or lap time of the owner |

## 3. Merge to the main branch

`git checkout` the main branch, `git merge --no-ff <topic branch>`, run the first two checks again on the result, push. Never force push. No pull request unless the owner asks.

## 4. Build the Android and Windows apps

On Linux, with Java 17 or later:

```
tools/release/setup.sh <tools folder>
tools/release/build.sh <tools folder> <key zip> <commit> <version name> <version code> <output folder>
```

- `setup.sh` fetches everything, in about 10 minutes: Godot 4.3 and 4.6.3 with their export templates from `github.com/godotengine/godot` releases, and the Android SDK (`platform-tools`, `build-tools;34.0.0`) from `dl.google.com`.
- `build.sh` makes two Android apps and the Windows zip, then checks that both apps are signed with the owner's key, that the version is right, and that two tracks load.
- **Android is built with 4.3.** Two presets: *Android* (Vulkan, the main one) and *Android (simple graphics)* (OpenGL, for phones where the first shows a black screen or stutters). Package `ca.mrcsim.app`, 64-bit ARM only.
- **Windows is built with 4.6.3,** because 4.3 didn't see the owner's Bluetooth Xbox controller. The project itself stays on 4.3: never commit files converted by a newer Godot. The script converts a copy.
- **Signing key:** the owner has it, as a backup zip. Ask them to attach it to the session doing the release. Never make a new one, and never commit it or its password. An app signed with another key won't install over the owner's.

## 5. Give the builds to the owner

Attach the main Android app and the Windows zip in the chat (`SendUserFile`). Mention the simple graphics app, and attach it if asked. Say in plain words what changed and what to try. They install over the old version; setups and radio settings are kept.

**Never checked by us:** a real phone, real Windows, a real gamepad or radio, and how it sounds. The owner does that. Say so.

## The browser version

**2.4 can't go on the owner's pages yet.** They take files up to 32 MB each and 64 MB in all. Built on January 1, 2027, 2.4 comes to 54 MB: `index.pck` 45.8 MB (car bodies are most of the growth) and `index.wasm.gz` 8.0 MB. So the data file has to be split. Two ways, neither tried:
- Cut `index.pck` into pieces and have `web/shell.html` join them before the game starts. Small job. The whole 54 MB is still downloaded at the start.
- Leave car bodies out of the first file and fetch each when chosen. More work, much quicker to start on a phone.

To build and check:

1. Godot 4.3 with its web templates (`web_nothreads_release.zip` and `web_nothreads_debug.zip` from the same templates file `setup.sh` downloads; it doesn't keep them). They go in `~/.local/share/godot/export_templates/4.3.stable/`.
2. `web/build.sh $G`, 15 seconds. The result is in `build/web`. Then `chmod 644 build/web/*`.
3. `ROOT=build/web node tools/web_check.js <picture folder> desk 1280 720 1`, and `phone 844 390 2 1` for touch. Look at the pictures. 2.4 starts here in 4 s with no errors.

To update a page, after the owner's yes:

- There are two private pages on the owner's Claude account, a normal one and a rally trial, both from before the new look. Find them with `list_artifacts`. Only the owner can open them.
- Read the page's live version and its file list, then send `index.html`, `index.pck` (or its pieces) and any other changed file with `publish_files`, giving that version as `base_version`. Update the same page so the link stays.
- Someone given a public link may not get the data files, so sharing needs an ordinary web host.
- Settings saved in the browser are separate from the app's.

## Branches (January 1, 2027)

All start with `claude/awesome-albattani-g6wexd`.

| Branch | State |
|---|---|
| (no ending) | The main branch, version 2.4 |
| `-polish` | The branch 2.4 was made on, now the newest notes and release tools. **Unmerged: notes and tools only** |
| `-race` | **Unmerged work, parked:** computer drivers and main menu, plus everything on `-polish` |
| `-flex`, `-tireroll` | Dropped trials, not merged. Kept for `docs/chassis-flex.md` and `docs/strip-tire.md` |
| `-circuits`, `-endswap`, `-f1-rear`, `-forces`, `-fullstick`, `-rally`, `-sauce`, `-tirecombo` | Finished, fully merged |
