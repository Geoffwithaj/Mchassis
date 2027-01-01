# Tracks and look thread notes

Covers layouts, venues, sound, menus, cameras, controls on screen and frame rate. Car bodies belong to the Cars thread.

## Now (January 1, 2027, version 2.4)

- No job running. The look was approved in use ("Otherwise it's quite good"), and Stand wide at 55 degrees ("Looks ok to me").
- **The main menu** (Practice, Race, Lap Records, Settings) is finished but only on the `-race` branch, together with the parked race work (`docs/computer-drivers.md` there). If the owner wants the menu without races, take `src/ui/main_menu.gd` and its parts of `src/main.gd` and `src/ui/setup_sheet_ui.gd`; its background car needs `src/race/` and `data/race_lines.json`.
- **Browser pages:** two private pages of the owner's, the normal one and a rally trial, both from before the new look. Updating them needs the data file split first and the owner's yes: `docs/releasing.md`.
- **Open:** do the dirt and asphalt views hold 60 FPS in Chase on the owner's phone? Is the car big enough in Stand wide? Has anyone listened to the sound on good speakers?

## Setup

- Godot 4.3, and Python 3 with Pillow, numpy and scipy for the picture and sound makers. `xvfb-run` for pictures: `--rendering-driver opengl3 --rendering-method gl_compatibility` for simple graphics, `--rendering-method mobile` with Mesa's software Vulkan for the normal app. Look at both: colours differ when a shader gets it wrong.
- Pictures made by our tools: `bake_carpet.py` (after `dump_track.gd`), `make_track_textures.py`, `make_outdoor_photos.py` with `render_trees.gd`, `make_sounds.py`. Photographic sources are CC0 from Poly Haven and Freesound, listed in `SOURCES.md` beside the files. `api.polyhaven.com` and `dl.polyhaven.org` are allowed here; `cdn.polyhaven.com` isn't.
- **After any layout change:** `hangup_test.gd` on that track (nothing may stay caught), `dirt_test.gd` for dirt, `ref_laps.sh`, bake the carpet again. On `-race` also `make_race_lines.gd`.
- New textures need mipmaps switched on in their `.import` file, or the floor speckles.
- Turned-in windings show as black or missing faces; check every new mesh in a picture.

## Limits to keep

- "A fast framerate is pretty critical." The owner saw a steady 60 FPS on their phone at 1.5. Keep within about 60,000 triangles in view and the cost of 1.6.
- App up to about 120 MB. Load time about half a second.
- Own or CC0 assets only, with the source written down. No brand logos, no real people. **The owner's club photos never go in the repository.**
- Simple graphics must keep working.
- Looks never change physics: walls, heights and surfaces stay as they were unless the job is a layout.

## Rules for tracks

- No place a car gets hung up: no bare pipe ends, no notches, no pockets behind corners.
- Flowing, not a maze. Legs run left-right or up-down as seen from the stand: "it's hard to keep the car on the track when it's not a fairly up/down or left/right direction."
- The carpet is 84 x 36 ft, black CRC, with Clik-Trak style barriers. Layout A is traced from club photos; B to D are partly made up, and their `notes` say where.

## Decisions and dead ends

- 2026-12-30: The first carpet size (28 m) came from an old listing. The owner's spec replaced it.
- 2026-12-30: Two maze-like tracks replaced by Flowing Carpet and Flowing Asphalt, from real track outlines in OpenStreetMap. Keep the credit on the setup sheet.
- 2026-12-31: Dirt: a lumpy circuit, then real crests, then ramped jumps, then a longer stage. The owner found the big ones "a little dull". Rallycross (part asphalt) "doesn't really add anything". All replaced by three small walled Dirt Lots: "It actually feels fantastic."
- 2026-12-31: Staggered walls instead of slalom posts, on one layout only, at the owner's suggestion.
- 2026-12-31: Jumps: landings must be longer than a flat-out jump. About 0.25 to 0.35 s of air is right; the first ones were overshot.
- 2026-12-31: "Distinctly low poly and plastic" was answered with baked shade, photographic ground and trees, and light, not more triangles. Too many triangles in the pit gear (104,500 in view) had to come back out.
- 2026-12-31: Materials that went wrong first: pipes like birch bark, tarps like water, carpet like worn concrete. Carpet must read black.
- 2026-12-31: Five views on `Y`. Stand and Stand close keep the car the same size. Stand wide is "a turn of the head at a normal pov": no zoom, slow head movement. Chase has inertia because it "whips around a lot".
- 2026-12-31: `X` reverses, right trigger is throttle. Reverse must answer even with throttle or brake held; it was "intermittent" before 1.7. The phone's Back button does nothing on purpose.
- 2026-12-31: Gamepads on Android and in the browser need our own trigger mapping. Godot 4.3 reads unknown pads' resting triggers as half pressed. Don't remove `radio_input.gd`'s mappings.
- 2026-12-31: The tip warning became a small mark shown only on two wheels: the banner "fires a lot, which is distracting".
- 2026-12-31: Merging ground cells to save triangles saved almost nothing; splitting meshes into tiles so unseen ones are skipped did.
- 2027-01-01: Stand wide set to 55 degrees upright. Lap records are kept per game version, on the device. Custom paint got a trim colour.
