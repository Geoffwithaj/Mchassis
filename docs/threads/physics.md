# Physics thread notes

Covers the solver (`src/physics/`), tire model, surface grip and physics tests. Car figures live in `data/` and are explained in `docs/car-data.md`. Who may change which is below.

## Now (January 1, 2027, version 2.4)

- No job running. The owner drove 2.4 and is happy: "dual rates to 100, steering throw to 70 worked very well. That should be the new baseline." 2.4 already starts the M-05 there.
- **Open:** the M-06 rolls from mistakes more than the M-05 (2.4: 12 against 5 of 480 on CARCAR, normal pace, 50% sauce). Flooring it mid-corner causes 9 of the M-06's 12, flicks all of the M-05's. The owner hasn't said if that's right.
- **Open:** limited front droop makes Minis roll more in the sim. Drivers say less. Never diagnosed, and measured only on open carpet in 2.3 (`docs/tire-combo.md`). Untested guess: the inside front runs out of travel, so the outside front takes the load sooner. Start by logging the four wheel loads through one roll, with and without.
- **If asked for more rolling at full stick** at the M-05's starting setup: Mini `pacejka_c` x0.75 and `pacejka_b` raised by the same factor, at 70% throw. 0.14 s a lap slower, twice the rolls from mistakes (`docs/full-stick-rolling.md`). Measured only, no branch to merge: change each Mini tire in `tire_presets.json`, then recheck everything.
- The edge fold and inserts are Mini only. Glue steps work on every carpet car, so a change to the `GLUE_*` scales changes every class except rally. Extending fold and inserts isn't wanted so far.
- Front-wheel-drive touring is known to be too quick: about 7% behind touring stock in 2.4, the club shows 12% from only 2 events. The 4% and 5% in other documents are older.
- Nothing unmerged is wanted. Two branches hold dropped trials, kept for their write-ups: `-tireroll` (strip tire) and `-flex` (twisting chassis). The Mini tire study (`docs/mini-tire-balance.md`) is an idea, not a pending decision, and its figures predate 2.2 to 2.4. Its one untried part: glue's flat grip loss may be counted twice with the dry outer edge.

## Setup

- Godot 4.3 from its GitHub releases (`tools/release/setup.sh` fetches it, or take just the Linux editor zip). Run once with `--headless --path . --import` after a fresh clone, or tests fail on missing classes.
- Every test is `godot --headless --path . -s tools/<name>.gd -- key=value ...`; the notes at the top of each file list its options. "Parameter m is null" lines are harmless in headless runs. Look for `SCRIPT ERROR`.
- **Always:** `tools/ref_laps.sh <godot>`, 38 laps against stored figures, 15 s. Identical unless the change is meant to alter handling.
- **Rolling:** `roll_test.gd` (moves on open carpet), `mistake_test.gd` (single mistakes on a CARCAR lap, 3 min), `tilt_test.gd`. Use all: open carpet alone misleads, because on track a pipe ends most mistakes before the car tips.
- **Pace:** `pace_test.gd` (quickest clean lap). `lap_test.gd` is a fixed driver at a fixed pace.
- **Balance:** `turn_test.gd`, `spin_test.gd`, `character_test.gd`, `sauce_test.gd`, `grip_test.gd`. **Dirt:** `dirt_test.gd`. **Walls:** `hangup_test.gd`.
- `check_model.py` with `export_check.gd` is a separately written car model to compare with. Chrono needs a 469 MB package and a graphics library, so it wasn't used.
- Cost is about 50 microseconds a step on carpet, 10 to 20% more on dirt. Compare old and new in the same run; the machine varies.

## How it works, in short

- 500 steps a second: +X right, +Y up, -Z forward; wheels 0 to 3 are front left, front right, rear left, rear right. `RCPhysicsSolver.step(state, cfg, track, steer, throttle, brake, dt)`, negative throttle is reverse.
- Wheel spin and low-speed grip are solved implicitly, so results hold at any frame rate. Judge a solver change by: body force equals tire force, agreement with 10 to 20 times finer steps, cars coasting to a stop, and walls letting go.
- Steering = stick x dual rate x `get_steer_lock_deg()`, which includes the car's Steering Throw.
- Sauce strength, and its width at each end, change grip and tuck per tire. The edge fold adds tuck as an outside Mini tire leans on its corner.
- The F1 rear is a separately sprung pod with its own tuck (`docs/f1-rear.md`).

## Who changes which numbers

The rule: **Physics decides how a car grips, rolls and steers; Cars decides what a car is.** Where both could apply, Physics changes the number and tells the coordinator, so Cars can keep `docs/car-data.md` right. This split is a proposal: Cars tuned the grip figures in `tire_presets.json`, so check with the coordinator that Cars has agreed before changing them.

| Physics changes | Cars changes |
|---|---|
| All grip and shape figures in `tire_presets.json` (`pacejka_*`, tuck, `edge_fold`, load and loose-dirt figures), for every class | Tire sizes, names, which cars may fit them |
| `surface_presets.json` | `motor_presets.json`, `race_classes.json` |
| In the chassis files: `cg_height_mm`, `steering_throw` | In the chassis files: everything from a kit: gears, sizes, weight and its split, springs on offer, kit settings |
| `rear_pods.json` | Bodies, paint |
| Glue and insert scales (`GLUE_*`, `INSERT_*` in `tire_model.gd`) | |

- Starting setups (diff oil, bars, sauce and its width, `max_steer_deg`) come from kits and the owner, so Cars keeps them. If a handling job needs one changed, ask through the coordinator first.
- Cars adds a new kit with the tires and `cg_height_mm` of its nearest relative. Physics adjusts them if the car feels wrong.
- Never both in the same data file at once: the coordinator says whose turn it is.

## What the owner says about the feel

- M-05: "either pushed a lot in corners or rolled". "When the sauce worked well it would roll, if it wasn't, it would slide." That was with full-width sauce. Refined, it "didn't roll unless I got reckless, but it was almost always possible". It "had serious consistency problems" and was "easy to make trade ends" until steering was dialed back a little.
- M-07: "much much more drivable" than the M-05. The M-05 is "more slip, more traction rolling. More everything."
- Minis: "You try to chase grip on an m chassis, but too much and the car flips." Saving a car on two wheels is "possible, not something you can do reliably".
- Touring and F1: they don't recall ever seeing an F1 roll, "and probably not a touring car either". F1 is grippy and quick, but easy to spin on the throttle.
- Glue: to the edge, not beyond. Everyone glues. Sauce: full rear; part of the front from the inside edge, by car (`docs/next-steps.md`, section 1).
- After 2.3: "The m05 won't traction roll even when I push it really really hard". Less throw and more sauce "made it flip easily". That became Steering Throw in 2.4.
- Dirt: first "slippery and spinny", then "very smooth and the handling feels good", finally "it actually feels fantastic". **Leave dirt grip and handling alone.**

## Easy to get wrong

- **Kits inherit.** A chassis with a `base` takes every figure it doesn't list, so changing the M-07 also changes the M-07 conversions. The MG EVO and CK-M07R are in both Mini classes: check both.
- **Saved setups keep old values.** A new starting value reaches only new or reset setups. Centre of gravity and tire figures aren't saved, so changing those alters everyone's car at once. The owner gets a new starting setup with Pit Setup's "Reset to class setup".
- **A new setting needs all of these:** a variable and its starting value in `chassis_config.gd` (`apply_chassis_preset`), `to_setup_dict`, `from_setup_dict` with a default that leaves old setups driving as before, and a row in the setup sheet. `steering_throw` is the pattern to copy: old setups get 100%, not the new 70%.
- **`cg_height_mm` isn't the height above the ground.** `get_cg_height_m()` corrects it for ride height and tire size. Compare real cars with that.
- **One cause at a time.** Front grip, tuck, edge fold, glue, sauce width, centre of gravity and steering throw all move the rolling point. More front grip gives both pace and rolls. One good-looking figure has misled us before: look at pace, rolling, push and the 38 laps together.
- **Steering past the best slip angle is less grip, not more.** "It doesn't roll when I push harder" can be the front washing out. Sweep the stick from 40 to 100%.
- **Setups used in tests matter.** Say the sauce, its width, the steering throw, the pace and the surface. Comparisons made at different front widths once led to a wrong tire change.
- **The reference laps are at a fixed pace,** so they show that something changed, not whether it's better. They cover no dirt: use `dirt_test.gd` there.
- **Start cars on dirt with `track.place_car()`.** Set down by position alone, a wheel starts inside a hill and the car is thrown in the air.
- **The track object remembers where the car is** (walls nearby, lane). One solver, one state and one track per car, as the tests do; `-race` shows how to share a track.
- **Loose dirt uses a separate path** in the tire model (`_configure_loose`). Carpet changes don't reach it, and shouldn't.
- **Small oscillations hide in averages.** A car that creeps or a fold that flickers between steps looks fine in lap times. Run the same case at 10 times finer steps.
- Everything was judged against the owner's words, club class gaps and drivers' advice. Almost no tire figure is measured: don't present any as if it were.
- Say what a change does to the other Minis, touring, F1 and dirt, even when only one car was asked about.

## Decisions and dead ends

- 2026-12-30: All Minis start with glued front sidewalls. Sauce decides between pushing and rolling.
- 2026-12-30: No hidden factor tuned to a lap time. Change something physical, then see where the lap lands.
- 2026-12-30: F1 rear pod added. F1's easy spin comes from slightly more front grip than rear, not from tire tuck, which gave it for the wrong reason.
- 2026-12-30: Chassis flex dropped: a small roll stiffness change does nearly the same (`-flex`, `docs/chassis-flex.md`).
- 2026-12-30: Force fix merged: the body now gets the same tire force that turns the wheels. It ended creeping when coasting and too-quick touring launches (`docs/physics-check.md`). Two smaller fixes tried first failed: a side-force lag made cars stick to walls.
- 2026-12-30: A Mini grip rise of 6% was proposed and withdrawn. I had assumed half-width sauce on the owner's real car; it was full width.
- 2026-12-31: The M-05 swapping ends on corner entry wasn't chased. It needed 28% less rear grip, which broke everything else (`docs/end-swap.md`).
- 2026-12-31: Rolling first came back by raising the M-05 and M-06 centre of gravity to 36 and 35 mm (2.2). 2.3 replaced most of that with the edge fold, at 32 and 31 mm.
- 2026-12-31: Centre of gravity heights and tip angles are sanity checks, not targets. A real M-07 tipped at about what the sim's 27 mm gives.
- 2026-12-31: Strip tire dropped. It only rolled the right cars with a sidewall folding 24 mm; the real wall is about 10 mm. A plausible 12 mm never rolled the M-05 even at a 38 mm centre of gravity (`-tireroll`, `docs/strip-tire.md`).
- 2026-12-31: No tire wear, ever: "wear isn't interesting."
- 2026-12-31: Glue in four steps, three inserts and rear sauce width added. Inserts are a mild scale, not a foam model; no measurements exist (`docs/tire-combo.md`, `docs/tire-research.md`).
- 2027-01-01: Full stick didn't roll the M-05 because the front washed out past its best slip. Fixed with Steering Throw per car, tires untouched.
- Lesson: quote rolls from mistakes with the pace they were driven at. I once reported quicker-pace figures without saying so.
- Lesson: pages of passing tests didn't show that the M-05 never rolled at full stick. Test with a thumb-like stick move at 100%, as `roll_test.gd` now can.
- No code is copied from other simulators. Ideas came from Chrono and f1tenth_gym; avoid GPL and unlicensed code.
