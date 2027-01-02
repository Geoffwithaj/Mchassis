# M-Chassis RC Simulator

A simulator of indoor RC racing at one club, **CARCAR in Calgary**, on its black carpet and to its class rules, with a dirt lot for rally cars on the side. It started with the Tamiya M-chassis Minis and now has 16 cars in six classes: two Mini classes, front-wheel-drive touring, touring stock, Scale Spec GT and Formula 1. Two 4WD rally cars for dirt come on top, in a Rally class that is not a CARCAR one. The aim is that each car drives like the real one.

It's made in **Godot 4**, and runs on a Windows PC, as an Android app, or in a browser on a phone, tablet or computer. This is version 2.5. The car physics run 500 times a second.

**How accurate is it?** Sizes and gear ratios come from kit manuals where they could be found. Tire grip is chosen to match the club's lap times and how owners describe their cars, not measured. See `docs/`.

## Run It on a Windows PC
You don't need to know any programming, and Godot is free.

1. **Get Godot.** Go to [godotengine.org/download](https://godotengine.org/download/windows/) and download the standard version, not the ".NET" one. Any version from 4.3 to 4.8 should work; 4.3 and 4.8 have been tested. If 4.3 doesn't see your Bluetooth Xbox controller, use 4.6.3, which does. Unzip it. There is nothing to install.
2. **Get the simulator.** On this project's GitHub page, click the green **Code** button, then **Download ZIP**. Right-click the downloaded file, choose **Extract All**, and remember where the folder went.
3. **Open it.** Start Godot and click **Import**. Find the folder you extracted, choose `project.godot` inside it, and confirm. If a newer Godot asks to convert or update the project, say yes. The first time takes a minute or so.
4. **Drive.** Press **F5**. Press **Tab** in the simulator to choose a class and car.

To use a radio, plug in its USB adapter and click **Radio Cal** at the top right.

**To get the latest version:** repeat steps 2 to 4, extracting into a new folder. Your saved setup and radio settings are kept, because Windows stores them somewhere else.

## What's in It
- **500 Hz Custom Physics Solver (`dt = 0.002 s`)** for front, rear and four-wheel drive:
  - Real static front/rear weight bias, dynamic pitch/roll weight transfer, droop/downstops, ride height, anti-roll bars, and camber gain.
  - Combined-slip Pacejka Magic Formula tires with load sensitivity, **60D** (S-Grip / M-Grip / Hard) and **55D** low-profile slicks (plus 63 mm touring slicks). Glue on the front sidewalls in four steps (none to the edge), soft, medium or hard inserts, and sauce by width at each end change how easily a car rolls (`docs/tire-combo.md`).
  - Unconditionally-stable viscous + preload front differential (`1k` → `1M cSt` putty / `Spool`) + 2S LiPo motor curve + ESC punch & drag brake.
- **Traction Rolling & Tire Sauce**: with glued sidewalls (the default) an M-05 pushes when the sauce isn't working and rolls when it is; the M-07 is more tolerant. Wheel positions use Tamiya's published 138 mm tread; centre-of-gravity heights are estimates.
- **Weight & Balance**: ready-to-race weight and front weight % sliders. Defaults (M-05 57%, M-07 55%) follow owner-measured figures; the M-06 (42%) is an estimate.
- **Racing Classes**: CARCAR **Modern Mini**, **Vintage Mini** and **Touring Front Wheel Drive**, **Touring Stock**, **Scale Spec GT (USGT)** and **Formula 1** limit chassis, motor, pinion, tires, bodies, weight and ride height to the club rules; **Open** allows every car with any motor, gearing, weight and ride height, and any tires and bodies that fit it. The setup sheet starts with the class, then its cars; changing class keeps your setup and fixes only what the new class doesn't allow. Rules live in `data/race_classes.json`.
- **Chassis Presets**:
  - **Tamiya M-05 v2 Pro** (`S 210 / M 225 / L 239 mm`, default `M 225 mm` & `60D S-Grip`, `16T/18T/20T` pinions)
  - **Tamiya M-06 Pro** (rear motor, **rear-wheel drive**, `S 210 / M 225 / L 239 mm`, `16T/18T/20T` pinions)
  - **Tamiya M-07 Concept / R** (`M 225 / L 239 mm`, default `M 225 mm` & `60D S-Grip`, `16T–24T` pinions)
  - **Tamiya M-08 Concept** (rear-midship motor, **rear-wheel drive**, `S 210 / M 225 / L 239 mm`, `17T–24T` pinions)
  - **3Racing Sakura MG EVO** (`S 210 / M 225 / L 239 mm`, the club's `28/80` gears) and **Yeah Racing CK-M07R** M-07 conversion (an M-07 that also takes `S 210 mm`), legal in both Mini classes
  - **1:10 FWD Touring ("Frontie")** (`257 mm` wheelbase, `188 mm` track, `63 mm` slicks)
  - **4WD touring** (Awesomatix A800R, Xray X4 '25, Mugen MTC3, Schumacher Mi9, Yokomo BD12, Tamiya TT-02 Type-SR) in `data/chassis_touring.json`, with coupled axles and separate front and rear diffs
  - **Formula 1** (Xray X1 '25, Schumacher Icon 2, Tamiya F104 Pro II) in `data/chassis_formula.json`: rear-wheel drive pan cars with a solid rear axle on its own sprung pod (`data/rear_pods.json`, explained in `docs/f1-rear.md`)
  - **Rally** (Tamiya XV-02 Pro, Tamiya TT-02 Rally) in `data/chassis_rally.json`: shaft-drive 4WD with long travel, block tires and seven rally bodies
  - Kits share a `base` preset and list only what differs. Wheelbase, width, spur and internal ratio are published figures where each kit's `notes` say so; centre of gravity, inertia and suspension figures are estimates, so expect similar kits to drive alike.
- **Motors**: Silver Can / Torque-Tuned, 2200Kv Sensorless (Vintage Mini), 21.5T Blinky (TCS), 17.5T Blinky, and 25.5T Blinky (Formula 1). Touring and formula cars are re-geared to suit when you change motor.
- **Body Shells & Paints**: 17 M-chassis bodies, from the Classic Mini (210 mm) through the Ford RS200, Honda CR-X and Mazda roadster (225 mm) to the VW Beetle and Type 2 bus, Golf GTI, Karmann Ghia and Porsche 911 (239 mm), plus a 1:10 touring hatch, 2 touring race shells, 4 scale GT bodies for USGT, 9 rally bodies and 3 formula cars. The setup sheet lists the bodies that fit the chassis; picking one sets its wheelbase and, unless you chose your own, its paint. 12 paints, or any custom colour with its own trim colour. Shapes are in real-car millimetres in `src/car/body_specs.gd` and the catalogs beside it. `tools/car_bake` turns each into a mesh and textures in `src/car/baked`; the notes at the top of `bake.py` say how.
- **9 Tracks & 4 Surfaces**:
  - **CARCAR Calgary (84×36 ft / 25.6×11 m indoor CRC black carpet)** inside the Calgary Horseshoe Club hall, with four layouts (A to D) traced from club photos. Parts the photos don't show are made up; each layout's `notes` in `data/carcar_layouts.json` say which.
  - **Flowing Carpet** (120×70 ft hall, about 98 m a lap) and **Flowing Asphalt** (about 270 m a lap, with kerbs to drive over and grass instead of walls). Their lines follow real RC tracks mapped in OpenStreetMap (© OpenStreetMap contributors, [ODbL](https://www.openstreetmap.org/copyright)); the notes in `data/circuits.json` say what was changed or guessed.
  - **Dirt Lot A, B and C** (24×18 m walled squares of open dirt, for the rally cars): A has three staggered walls, B has hairpins and C has linked S-bends, and each has a small jump. Picking one puts you in a rally car on **Loose Dirt**. The layouts in `data/rally_tracks.json` are made up, and so are the dirt's grip figures.
  - Switchable surfaces for the other tracks: **CRC Black Carpet (High Bite)**, **Grey Carpet (Med)**, **Outdoor Asphalt (Low–Med)**.
- **Controls & Cameras**:
  - Built-in **USB RC Transmitter Calibration Wizard** (VRC-3NT, RadioMaster/FlySky USB HID, Arduino/ATmega32U4 dongles on Windows & Android USB-OTG), plus Dual Rate, Expo (separate for a gamepad and a radio), Trim, Keyboard (`WASD` / Arrows), and two-thumb on-screen controls.
  - Five views, stepped through with `Y`, `C` or the View button: **Stand** and **Stand close** from the driver's stand, zoomed so the car keeps its size anywhere on the track, **Stand wide** from the same place with a fixed, wider view, only your head turning, then **Chase** and **Overhead**. The last one is remembered.
  - **Main Menu** at the start: Practice, Race (up to five computer drivers, with car contact), Race Meeting (qualifying heats and A and B mains for 12 drivers), Lap Records and Settings. Pit Setup has a button back to it. See `docs/computer-drivers.md`.
  - **Steering Throw** in Pit Setup, saved with the car: the M-05 starts at 70% of its steering lock, the other Minis at 80%, every other car at 100% (`docs/full-stick-rolling.md`).
  - **Lap Records** in Pit Setup: the best clean lap for each car on each track, kept on the device, with the setup behind it. Laps with a reset, a marshal, a setup change or a cut across the grass don't count. Each game version (`config/version` in `project.godot`, to be raised along with `export_presets.cfg`) keeps its own times.

## Shortcuts & Controls
- **Xbox / PlayStation / Bluetooth Gamepad (Windows & Android, plug-and-play):**
  - `Left Stick`: Steering (Dual Rate, Expo & Trim in **Radio Cal**, each car's Steering Throw in **Pit Setup**)
  - `RT` (Right Trigger): Proportional Throttle
  - `LT` (Left Trigger): Proportional Brake (Race Mode: Forward / Brake only by default; optional Reverse toggle in Pit Setup)
  - `X` (hold): Reverse, to back out when you get stuck. It brakes first if the car is rolling and works with the brake held; between it and the throttle, the last one pressed wins. **Radio Cal** can move it to another button, or swap the triggers
  - `Y`: Next view · `B`: Reset car to grid · `Start / Menu`: Pit Setup Sheet
  - In the menus: D-pad or left stick moves, `A` selects, `B` goes back, `LB` / `RB` jump between sections, left / right change a slider or option
- **USB RC Transmitter:** Plug in your USB adapter, open **Radio Cal**, and map wheel & trigger endpoints.
- **Keyboard:** `W/A/S/D` or Arrow Keys + `Space` · `X` (hold): Reverse · `Tab` / `Esc`: Pit Setup · `C`: Next view · `R`: Reset · `M`: Sound

## The Android App
The app is called MRC. `docs/android.md` says how to build it.

## Running in a Browser
1. Install the Godot 4.3 export templates (`Editor > Manage Export Templates`).
2. Run `web/build.sh path/to/godot`. The finished site is in `build/web`. Its data file is now over 32 MB, more than some hosts allow. The browser version hasn't been built since 2.0.
3. Put that folder on any web host, or try it locally with `python3 -m http.server -d build/web`.

On a phone or tablet, slide the left thumb to steer and the right thumb up for throttle or down for brake. The throttle has the longer travel, so part throttle is easier to hold. Each stick starts wherever the thumb lands. Hold **Reverse**, beside the throttle, to back up. A connected gamepad or USB radio takes over from the on-screen controls. The start page is `web/shell.html`.

## Adding a CARCAR Layout
Club layouts live in `data/carcar_layouts.json`. Copy an entry, give it a new id and name, and it appears in the Pit Setup sheet. Coordinates are metres from the carpet centre: `+x` is right and `+z` is toward you, as seen from the driver's stand.

Most pictures in `assets/track` (carpet pile, pipes, walls, mural, pit gear) are our own, painted by `python3 tools/make_track_textures.py` (needs numpy and Pillow; add names to repaint only those). The carpets of the CARCAR layouts and the plain hall (`floor_carcar_*.png`: rubbered line, seams, dust, and the light with the shade along the walls) come from `python3 tools/bake_carpet.py <godot> carcar_a ...` (also needs scipy); run it again after changing a layout or its driving line.

`ground.png`, `sky.png`, `trees.png`, `asphalt.png`, `kerb.png` and `floor.png` are made from CC0 scans and photos by [Poly Haven](https://polyhaven.com), listed with their authors in `assets/track/SOURCES.md`. `tools/render_trees.gd` and `tools/make_outdoor_photos.py` make them again from the downloads.

The sounds in `assets/sound` are made by `tools/make_sounds.py`; the two backgrounds use CC0 recordings, listed in `assets/sound/SOURCES.md`. `src/audio/car_sound.gd` plays them from the car's real motor speed, throttle, tire slip and knocks. Car and surroundings have their own volume at the end of the Pit Setup sheet, where the telemetry details can also be switched on or off (off to begin with on phones).

Outdoor surroundings are built in `src/track/outdoor_scene.gd` and pit tables in `src/track/pit_props.gd`; all of it is still scenery and cannot be hit. The menus and on-screen display take their colours from `src/ui/ui_theme.gd`. Hall lighting and contact shadows are worked out once when the track loads (`src/render/venue_mesh.gd`), so they cost nothing while driving.
- `pipes`: straight white barriers. `curbs`: curved red/white barriers, smoothed through their points.
- `tarps`: covered infield (visual only), outlined by points and/or curb names.
- Leave no pipe end bare: finish it with a closed curb, and block off corners that lead nowhere, so cars don't get caught.
- `driving_line`: a rough centre line round the lap, for the test tools only.
- `gates`: `[end, end, travel direction]`. The first is start/finish; the rest must be crossed in order for a lap to count.

Then check it, using your Godot program in place of `godot`:
- `godot --headless --path . -s tools/hangup_test.gd -- track=carcar_b` drives into every barrier and lists places a car can't get out of.
- `godot --headless --path . -s tools/dirt_test.gd -- track=dirt_lot_a` drives a dirt lot at rising pace and takes its jump.
- `godot --headless --path . -s tools/lap_test.gd -- track=carcar_b time=50` drives laps and prints the times.
