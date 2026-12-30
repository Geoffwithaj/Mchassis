# M-Chassis & FWD RC Simulator (Godot 4)

A custom **500 Hz** front-wheel-drive RC racing simulator built in **Godot 4 (GDScript)** for **Windows** and **Android**, engineered around the **Tamiya M-05**, **Tamiya M-07**, and **1:10 FWD Touring ("Frontie")**.

## Included in Phase 1
- **500 Hz Custom FWD Physics Solver (`dt = 0.002 s`)**:
  - Real static front/rear weight bias, dynamic pitch/roll weight transfer, droop/downstops, ride height, anti-roll bars, and camber gain.
  - Combined-slip Pacejka Magic Formula tires with load sensitivity, **60D** (S-Grip / M-Grip / Hard) and **55D** low-profile slicks (plus 63 mm touring slicks), and **Front Sidewall CA Glue** toggle to tame black-carpet traction roll.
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
  - **Formula 1** (Xray X1 '25, Schumacher Icon 2, Tamiya F104 Pro II) in `data/chassis_formula.json`: rear-wheel drive pan cars with a rigid rear axle
  - Kits share a `base` preset and list only what differs. Wheelbase, width, spur and internal ratio are published figures where each kit's `notes` say so; centre of gravity, inertia and suspension figures are estimates, so expect similar kits to drive alike.
- **Motors**: Silver Can / Torque-Tuned, 2200Kv Sensorless (Vintage Mini), 21.5T Blinky (TCS), 17.5T Blinky, and 25.5T Blinky (Formula 1). Touring and formula cars are re-geared to suit when you change motor.
- **Body Shells & Paints**: 37 M-chassis bodies, from the Classic Mini (210 mm) through the Ford RS200, Honda CR-X and Mazda roadsters (225 mm) to the VW Golf GTI, Escort Mk.II and Porsche 911 (239 mm), plus a 1:10 touring hatch, 3 touring race shells, 7 scale GT bodies for USGT (`src/car/touring_bodies.gd`) and 3 formula cars (`src/car/formula_body.gd`). The setup sheet lists the bodies that fit the chassis, and picking one sets its wheelbase. 8 paints or any custom colour. Shapes are in real-car millimetres in `src/car/body_specs.gd` and `src/car/body_catalog.gd`; add a car by adding an entry to the catalog.
- **3 Circuits & 3 Surfaces**:
  - **CARCAR Calgary (84×36 ft / 25.6×11 m indoor CRC black carpet, default)** inside the Calgary Horseshoe Club hall, with a layout traced from a driver's-stand photo, plus **Technical Indoor CRC Carpet (24×14 m)** and **Flowing Club Circuit (32×18 m)**.
  - Switchable surfaces: **CRC Black Carpet (High Bite)**, **Grey Carpet (Med)**, **Outdoor Asphalt (Low–Med)**.
- **Controls & Cameras**:
  - Built-in **USB RC Transmitter Calibration Wizard** (VRC-3NT, RadioMaster/FlySky USB HID, Arduino/ATmega32U4 dongles on Windows & Android USB-OTG), plus Dual Rate, Expo, Trim, Keyboard (`WASD` / Arrows), and two-thumb on-screen controls.
  - **Driver's Stand (Rostrum)** with auto-zoom tracking, **Chase Cam**, and **Overhead Cam**.

## How to Run (Windows)
1. Download **Godot 4.3+ Standard** (non-.NET, free & open source) from [godotengine.org](https://godotengine.org/download).
2. Open Godot → click **Import** → select `project.godot` in this folder.
3. Press **F5** (Play) to drive immediately.
4. Plug in your USB RC radio adapter and click **Radio Cal** in the top-right bar to map steering & throttle.

## Shortcuts & Controls
- **Xbox / PlayStation / Bluetooth Gamepad (Windows & Android, plug-and-play):**
  - `Left Stick`: Steering (supports Dual Rate, Expo & Trim in **Radio Cal**)
  - `RT` (Right Trigger): Proportional Throttle
  - `LT` (Left Trigger): Proportional Brake (Race Mode: Forward / Brake only by default; optional Reverse toggle in Pit Setup)
  - `Y`: Cycle camera · `B`: Reset car to grid · `Start / Menu`: Pit Setup Sheet
- **USB RC Transmitter:** Plug in your USB adapter, open **Radio Cal**, and map wheel & trigger endpoints.
- **Keyboard:** `W/A/S/D` or Arrow Keys + `Space` · `Tab` / `Esc`: Pit Setup · `C`: Camera · `R`: Reset · `M`: Sound

## Exporting to Android
1. In Godot: **Editor → Manage Export Templates → Download and Install**.
2. Install **JDK 17** and **Android SDK Command-Line Tools** (or Android Studio), and set their paths in **Editor → Editor Settings → Export → Android**.
3. Go to **Project → Export → Add → Android** (enable `arm64-v8a`), then click **Export Project** to build an `.apk` for your Android device.
4. Connect your RC USB adapter via a USB-C OTG dongle (or use the on-screen controls).

## Running in a Browser
1. Install the Godot 4.3 export templates (`Editor > Manage Export Templates`).
2. Run `web/build.sh path/to/godot`. The finished site is in `build/web` (about 8 MB).
3. Put that folder on any web host, or try it locally with `python3 -m http.server -d build/web`.

On a phone or tablet, slide the left thumb to steer and the right thumb up for throttle or down for brake. Each stick starts wherever the thumb lands. A connected gamepad or USB radio takes over from the on-screen controls. The start page is `web/shell.html`.

## Adding a CARCAR Layout
Club layouts live in `data/carcar_layouts.json`. Copy an entry, give it a new id and name, and it appears in the Pit Setup sheet. Coordinates are metres from the carpet centre: `+x` is right and `+z` is toward you, as seen from the driver's stand.

The carpet, pipes, walls and mural are textures in `assets/track`, painted by `python3 tools/make_track_textures.py` (needs numpy and Pillow). Hall lighting and contact shadows are worked out once when the track loads (`src/render/venue_mesh.gd`), so they cost nothing while driving.
- `pipes`: straight white barriers. `curbs`: curved red/white barriers, smoothed through their points.
- `tarps`: covered infield (visual only), outlined by points and/or curb names.
- `gates`: `[end, end, travel direction]`. The first is start/finish; the rest must be crossed in order for a lap to count.
