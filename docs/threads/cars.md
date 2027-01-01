# Cars thread notes

Area: bodies, car data, classes. Background: `docs/car-data.md`.

## Now

- No job running. Waiting on the owner's drive of the new bodies.
- Branches: `claude/dreamy-babbage-wsjdow` is the cars branch. Everything on it is in the main branch apart from these notes and two tools (`tools/car_bake/bake.sh`, `tools/car_check.gd`). No other cars branch holds unmerged work.
- Publishes no pages or apps.

Open questions for the owner:

1. Do any body shapes look wrong? The Mustang, GT-R, Escort and Porsche 911 were shaped without reference photos, so check those first.
2. WRX: keep the new leaned-back nose, or go back to the old one?
3. Are the cars now big and distinct enough on a phone screen?

Open, not approved (ask before starting): M-06 being less forgiving than the M-08, the touring character trial, front-drive touring pace (5% behind Touring Stock, club figure 12%). Tyre behaviour now belongs to the physics thread.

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
