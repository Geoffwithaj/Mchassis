# Tracks and look thread notes

Covers layouts, venues, sound, menus, cameras, controls on screen and frame rate. Car bodies belong to the Cars thread.

## Now (January 2, 2027)

- **Buggy Lot** (new rally dirt track, branch `claude/tracks-buggy-lot`, not merged; picture `docs/buggy-lot.jpg`). The owner hasn't driven it. Apps wait for it.
- Waiting on the owner's feel: is the gap jump fun or too punishing (clears from about 4.5 m/s at the lip, stumbles into the far face around 3.5), are the two table-tops enough air (about 0.25 to 0.3 s flat out), and are the three whoops too small to notice.
- **The main menu** (Practice, Race, Lap Records, Settings) is finished but only on the `-race` branch, together with the parked race work (`docs/computer-drivers.md` there). If the owner wants the menu without races, take `src/ui/main_menu.gd` and its parts of `src/main.gd` and `src/ui/setup_sheet_ui.gd`; its background car needs `src/race/` and `data/race_lines.json`.
- **Browser pages:** two private pages of the owner's, the normal one and a rally trial, both from before the new look. Updating them needs the data file split first and the owner's yes: `docs/releasing.md`.
- **Open:** do the dirt and asphalt views hold 60 FPS in Chase on the owner's phone? Is the car big enough in Stand wide? Has anyone listened to the sound on good speakers?

## Setup

- Godot 4.3, and Python 3 with Pillow, numpy and scipy for the picture and sound makers. `xvfb-run` for pictures: `--rendering-driver opengl3 --rendering-method gl_compatibility` for simple graphics, `--rendering-method mobile` with Mesa's software Vulkan for the normal app. Look at both: colours differ when a shader gets it wrong.
- Pictures made by our tools: `bake_carpet.py` (after `dump_track.gd`), `make_track_textures.py`, `make_outdoor_photos.py` with `render_trees.gd`, `make_sounds.py`. Photographic sources are CC0 from Poly Haven and Freesound, listed in `SOURCES.md` beside the files. `api.polyhaven.com` and `dl.polyhaven.org` are allowed here; `cdn.polyhaven.com` isn't.
- Buggy Lot is written by `tools/make_buggy_lot.py` (edit that, not the JSON); `tools/gap_probe.gd` checks its jumps at a range of speeds.
- Dirt lots take one `jump` (toward -x) or a list of `mounds`, each with `jump`, `lane` and `way` (+1 or -1).
- **After any layout change:** `hangup_test.gd` on that track (nothing may stay caught), `dirt_test.gd` for dirt, `ref_laps.sh`, bake the carpet again. On `-race` also `make_race_lines.gd`.
- New textures need mipmaps switched on in their `.import` file, or the floor speckles.
- Turned-in windings show as black or missing faces; check every new mesh in a picture.

## Where things are

This thread owns everything here unless it says otherwise.

| Part | File | Breaks easily |
|---|---|---|
| Start-up and wiring | `src/main.gd` | See below |
| Pit Setup | `src/ui/setup_sheet_ui.gd`. `_rebuild_controls()` builds the whole list; `_mark()` and a row name let it return to the same place | The list is built anew on most changes, so never keep a reference to a control. A new row needs a row name or the pad highlight gets lost. Long labels clip on narrow phones |
| On-screen display | `src/ui/main_hud.gd`, `input_bars.gd`. Colours and boxes from `ui_theme.gd` | It has a wide and an upright arrangement: check both |
| Radio Cal | `src/ui/calibration_ui.gd` | Dual rate, trim and throttle expo work for pad and radio; steering expo is separate for each |
| Controls | `src/input/radio_input.gd` (radio, pad, keys, touch into steering, throttle, brake, reverse); `menu_pad.gd` (pad in menus) | The trigger mappings for Android and browsers. A pad listed twice by the phone. Resting triggers read as half pressed until first moved |
| Touch sticks | `src/ui/touch_controls.gd` | Each stick starts where the thumb lands. They hide when a pad is used and return on a touch. Menus must release held sticks |
| Cameras | `src/car/camera_rig.gd`, table `VIEWS` | The saved view is found by name. Test that the car stays on screen in every view, wide and upright, on all nine tracks |
| Sound | `src/audio/car_sound.gd`, files from `tools/make_sounds.py` | It only reads the car's state; it must never change it. Browsers stay silent until the first tap |
| Lap clock and records | `src/track/lap_timer.gd`, `lap_records.gd` | A lap is clean only without reset, marshal, setup change or cut corner. Records are kept per track, class, car, motor and game version |
| Tracks | `src/track/track_data.gd` (shape, walls, timing), `track_builder.gd` and `outdoor_scene.gd` (looks), `pit_gear.gd`, `pit_props.gd`. Layouts in `data/carcar_layouts.json`, `circuits.json`, `rally_tracks.json` | Shape and looks are separate: a drawn wall isn't a real one, and the other way round |
| Light and materials | `src/render/` | Simple graphics treats unlit colours differently (`OUTPUT_IS_SRGB`) |

**`src/main.gd`** is this thread's, but everyone's work meets there, so others ask through the coordinator. It loads the track, steps the solver each frame, hands the state to car, camera, sound and display, and opens the menus. Order matters: controls, physics, lap clock, then drawing. `-race` changes it a lot, so keep other changes to it small.

**Saved setups:** what a setup holds is in `chassis_config.gd` (`to_setup_dict`, `from_setup_dict`), which belongs to Physics. Cars looks after ids of cars, tires and bodies (`REPLACED_CHASSIS`). This thread owns only the buttons. One setup is kept, with Save and Load in Pit Setup; it isn't loaded by itself at the start. Never remove an id or a field without a replacement, and try a setup from the previous version before a release.

**Files on the player's device** (`user://`), all JSON, all must still open after an update:

| File | Holds | Written by |
|---|---|---|
| `m_chassis_setup.json` | The one saved setup | `setup_sheet_ui.gd` |
| `radio_calibration.json` | Radio Cal: endpoints, trim, dual rate, expo, buttons | `radio_input.gd` |
| `lap_records.json` | Best laps with their setups. An unreadable file is put aside as `.bad` | `lap_records.gd` |
| `view.json`, `sound.json`, `screen.json` | Last view, volumes, telemetry on or off | `camera_rig.gd`, `car_sound.gd`, `main_hud.gd` |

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
- 2027-01-02: Buggy Lot crossover is a gap jump, not a bridge: walls have no height, so a car in the air hits any wall under it. The cross lane has sloped faces and no walls in the flight path, so no physics change. A far face steeper or further than now flipped the car or couldn't be cleared.
- 2027-01-02: A corner gate beside a wall tip was cut by the computer drivers' line and doubled a lap. Put gates across the gap between the wall tip and the boundary.
