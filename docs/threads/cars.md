# Cars thread notes

Area: bodies, car data, classes. Background: `docs/car-data.md`.

## Now

- 911 and Karmann Ghia reshaped to the owner's photos of the real shells; Fiat 131 and Escort moved to Rally; Mini RS200 without lamp pods; Beetle and T1 bus added for the Minis; Miata roof up. On the branch, not merged. The owner has accepted the 911, Karmann Ghia, bus, Miata and (for now) the Beetle. Merging is the coordinator's, on the owner's yes.
- Branches: `claude/dreamy-babbage-wsjdow` is the cars branch. Everything on it is in the main branch apart from these notes and two tools (`tools/car_bake/bake.sh`, `tools/car_check.gd`). No other cars branch holds unmerged work.
- Publishes no pages or apps.

Open questions for the owner:

1. Do any other shapes look wrong? The Mustang, GT-R and Escort were shaped without reference photos.
2. WRX: keep the new leaned-back nose, or go back to the old one?
3. Are the cars now big and distinct enough on a phone screen?

Open, not approved (ask before starting): M-06 being less forgiving than the M-08, the touring character trial, front-drive touring pace (about 7% behind Touring Stock, club figure 12%; Physics lists it as open). Grip, tyre shape, `cg_height_mm` and `steering_throw` are Physics'; weight split, springs and kit settings are ours, so the M-06 item and the touring character trial (`docs/character-trial.md`) may need both: coordinate through the coordinator.

Known limits: not tried on a phone by this thread. Body files are about 29 MB in the build (aim was about 25; the owner's view was that even a 120 MB app is fine if it runs well). Changing body takes about 75 to 140 ms. F1 costs about the same to draw as the closed cars (it used to be much cheaper).

Since other work (2.1 to 2.4) landed after the bodies, `docs/next-steps.md` section 7 still calls `docs/mini-tire-balance.md` unmerged. It is merged. That file is the coordinator's.

## Setup

- Godot 4.3 stable (`Godot_v4.3-stable_linux.x86_64`, from the godotengine/godot GitHub releases). Export templates 4.3 only if testing a web or Android build.
- Baking: a Python venv with `numpy scipy scikit-image embreex fast-simplification pillow` from PyPI (used: numpy 2.6, scipy 1.18, scikit-image 0.26, embreex 4.4, fast-simplification 0.2, pillow 13). Fonts: DejaVu Sans Bold, for race numbers.
- Pictures need `xvfb-run` (no GPU: software OpenGL, or Vulkan for the `mobile` renderer).

Commands:

    GODOT=... PYTHON=.../bin/python tools/car_bake/bake.sh honda_crx rally_wrx    # 5 or 6 at a time
    godot --headless --path . -s tools/car_check.gd                               # expect BAD=0
    xvfb-run -a godot --path . --resolution 900x560 --rendering-driver opengl3 -s tools/car_shots.gd -- out=/tmp/c.png cars=m07:honda_crx:rally_red,xv02:rally_wrx
    xvfb-run -a godot --path . --resolution 900x560 --rendering-method mobile --rendering-driver vulkan -s tools/car_shots.gd -- out=/tmp/c.png cars=x1:f1_modern

`car_shots.gd` also prints triangles and draw calls (about 21,000 to 28,000 and 7 per car). Physics and lap tests are listed in `docs/car-data.md`.

How a body is made: shape numbers in `src/car/body_specs.gd` or a catalog beside it, finer curves, lamps and livery in `tools/car_bake/` (`bodies.py`, `minis.py`, `race.py`, `formula.py`). The top of `bake.py` explains the files. After any change to a shape, bake it again and look at it from front and rear.

Reference photos: Wikimedia Commons category pages and 500 px previews (the originals refuse automated fetches). Not kept in the repo.

## Car data and classes

Full detail and sources: `docs/car-data.md`. Read it before changing a number.

**Who changes which numbers** (full table in `docs/threads/physics.md`): Physics decides how a car grips, rolls and steers; Cars decides what a car is.
- Physics: all grip and shape figures in `tire_presets.json`, `surface_presets.json`, `cg_height_mm` and `steering_throw` in the chassis files, `rear_pods.json`, glue and insert scales. It tells the coordinator, so Cars can keep `car-data.md` right.
- Cars: bodies, paint, tire sizes, names and fitment, motors, race classes, everything from a kit (gears, sizes, weight and split, springs, kit settings) and starting setups, including `max_steer_deg`.
- A new kit takes the tires and `cg_height_mm` of its nearest relative. Never both threads in one data file at once: the coordinator says whose turn it is.

**Files**
- Chassis: `data/chassis_presets.json` (Minis and the front-drive touring car), `chassis_touring.json`, `chassis_formula.json`, `chassis_rally.json`. A kit names a `base` and lists only what differs.
- `data/motor_presets.json`, `tire_presets.json`, `race_classes.json`, `rear_pods.json`. Loading and rule enforcement: `src/physics/chassis_config.gd`.

**Where figures came from** (table in `car-data.md`)
- Published or from the makers: Mini track width (138 mm tread; 165 mm overall is not track), M-06 and M-08 gearing, touring spurs and ratios where a kit's `notes` say so, some kit oils, wheelbase and width of the Tamiyas, X1 and Icon 2.
- From owners: M-05 front weight 57%, M-07 55%, M-08 42%.
- Estimates or judgement: M-06 front weight, every centre of gravity (Minis too), spring rates, steering angle, roll centres, touring and F1 balance and suspension (so similar kits drive almost alike), touring, USGT and F1 tyre grip, sauce strength, most rally numbers. Never checked: `fwd_tc`, 17.5T, silver can.
- "Reported" means from the owner's research document, original page not opened.

**Class weights and rules** (the club's rules, as the owner supplied them)
- Minis 1200 g: Vintage 2200 Kv, 20T max; Modern 21.5T, 24T max. Tamiya gears only (MG EVO 28/80), no direct drive, 55 or 60 series tyres, no touring bodies.
- Touring Stock 1300 g and USGT 1350 g (both confirmed by the owner), front-drive touring 1200 g, all 21.5T and 5 mm ride height. F1 25.5T, 1050 g, 4 mm.
- Rally (1400 g, 6 mm) is our own class, not the club's.

**Left out or trimmed, and why**
- M-03 and M-04: club legal, but the owner says M-05 and M-06 are the oldest anyone runs, and data is thin (git 5792093).
- Touring Modified and 1/12: the owner wants Touring Stock, USGT, M-chassis and F1 (Modified is in git history).
- 21 touring and 8 formula kits removed at the owner's request: estimates that drove almost alike (git 056b462). `REPLACED_CHASSIS` maps their setups.

**Owner corrections and feel that the data must keep**
- M-05 and M-06 are "far more likely to roll" than M-07 and M-08. Their raised centre of gravity is judgement set to get this (`docs/m05-m06-roll.md`, `docs/tire-combo.md`); it is Physics' number now. Touring and F1 should rarely roll.
- The M-07 and M-08 are "very closely matched" in good hands; the rear-motor M-06 should be much less forgiving than the mid-motor M-08.
- Steering throw 70% on the M-05 (80% other Minis) is the owner's baseline. The number is Physics' now.

**Add a chassis:** add it to the right chassis file with a `base` and only the differences, note sources and guesses in `notes`, list it in its classes and `open` in `race_classes.json`, and give it a default body and paint that exist. Keep existing ids; when removing one, add its nearest relative to `REPLACED_CHASSIS`.

**Add a class:** add an entry to `race_classes.json` with the same fields as the others (`chassis`, `motors`, `tires`, `max_pinion`, `min_weight_g`, optional `min_ride_height_mm`, `body_kinds`, `banned_bodies`, `car_setups`).

**Test:** `car_check.gd` (BAD=0), then `tools/lap_test.gd -- class=... chassis=...` for a clean lap, `tools/pace_test.gd` and `tools/spin_test.gd` for behaviour, `tools/roll_test.gd` if weight or height changed. Tell the coordinator when a change affects handling, so lap times get re-tested.

## Decisions and dead ends

- 2026-12: Added Touring Stock, USGT and Formula 1 classes with their chassis, from the club's rules.
- 2026-12: Handling targets in the owner's words are in `docs/car-data.md`. M-chassis can traction roll (M-05 and M-06 most); touring is fast, stable and should rarely roll; F1 is grippy and easy to spin.
- 2026-12-31: Owner: the mechanics are good, but the cars looked "distinctly low Poly and plastic", small and hard to see on a phone, and bodies hard to tell apart. Fewer bodies was acceptable.
- 2026-12-31: Bodies are now baked offline (smooth shell plus colour, finish and relief textures). The old shader-drawn shell was removed.
- 2026-12-31: Owner on the first three new cars: "They look incredible", with a slightly milky look. Deeper paint, darker clear glass and calmer reflections fixed it.
- 2026-12-31: Liveries are made up. No real logos, sponsors, team colour schemes or driver names.
- 2026-12-31: Cut to 34 bodies (17 Mini, 7 rally, 2 touring, 1 front-drive touring, 4 USGT, 3 F1). The owner asked to keep the Karmann Ghia and had corrected the first Stratos and WRX shapes by eye: compare shapes with real dimensions and features before calling them done.
- 2026-12-31: A saved setup naming a removed body gets the chassis's usual body, or one that fits its wheelbase. Picking a body also picks its own paint, unless the driver chose one.
- 2026-12-31: Dead end: painting headlamps as pieces in the top view left broken pale patches. Lamps belong to the front view; sunken ones need the `hollow` setting in the body's entry.
- 2026-12-31: Dead end: a roof colour split between two texture views gave ragged edges. Use `two_tone`.
- 2026-12-31: Baker traps: surfaces under a spoiler must not be textured from the top view; vertex normals must not be clamped in z (noses came out speckled).
- 2026-12-31: Mini tyre study (`docs/mini-tire-balance.md`) was not adopted by this thread; tyres moved to the physics work that followed.
- 2027-01-02: Owner on the old 911: headlights float, wedge shaped, skinny butt; the Karmann Ghia "totally wrong". A first redo from real-car dimensions was still "goofy". What worked: copying photos of the actual RC shells (ask for them). RC shells have bigger lamps, a taller cabin and fuller arches than the real car's drawings suggest.
- 2027-01-02: Moved Fiat 131 and Escort to Rally (same ids). A saved Mini setup naming one gets a body that fits its wheelbase.
- 2027-01-02: Wikimedia refuses preview fetches from cloud sessions (robot policy, HTTP 429). Category pages still load.
- 2027-01-02: Dead end: a lamp as a separate "lamp" part floats. Build a bucket into the shell (`pod()` in `minis.py`) and paint the lens in the front view. A solid reaching past the nose by more than 20 mm leaves a hole.
- 2027-01-02: Owner asked for a VW Beetle and Type 2 T1 bus after the Tamiya kits, and the Miata with its roof up. Both new shells are 239 mm (from shop listings; Tamiya's own pages aren't reachable here), shaped from real dimensions without shell photos.
- 2027-01-02: Owner: "the bus and Miata are fine, the beetle is terrible". The redo traced its outline from their side photo and is a shape of its own (`Beetle` in `minis.py`: narrow body, four wings, boards, bumpers; `pad` lets the bake reach bumpers past the nose). A side-on photo of the shell is the most useful thing to ask for.
- 2027-01-02: Traps: a `mirrors` part is [z, y], and its distance out comes from the catalog `width`. A custom solid must keep rising away from the car, or the bake hangs while shading.
- 2027-01-02: Owner on the redone Beetle: "good enough for now". If it is picked up again, the weak parts are the creasing where the nose meets the wings and the block mirrors.
- 2027-01-02: Owner accepted the 911 and Karmann Ghia redone from shell photos.
