# Physics thread notes

Covers the solver (`src/physics/`), tire model, surface grip and physics tests. Car and tire figures live in `data/` and are explained in `docs/car-data.md`; the Cars thread owns car data. `data/tire_presets.json` was tuned by the Cars thread, apart from the Mini tire work below.

## Now (January 1, 2027, version 2.4)

- No job running. The owner drove 2.4 and is happy: "dual rates to 100, steering throw to 70 worked very well. That should be the new baseline." 2.4 already starts the M-05 there.
- **Open:** the M-06 rolls from mistakes more than the M-05 (12 against 5 of 480 on CARCAR). The owner hasn't said if that's right.
- **Open:** limited front droop makes Minis roll more in the sim. Drivers say less.
- **If asked for more rolling at full stick** at the M-05's starting setup: Mini `pacejka_c` x0.75 and `pacejka_b` raised by the same factor, at 70% throw. 0.14 s a lap slower, twice the rolls from mistakes (`docs/full-stick-rolling.md`).
- Touring, USGT, FWD and F1 tires don't have the edge fold, glue steps or inserts. Front-wheel-drive touring is known to be too quick (about 7% behind touring stock, the club shows 12%).
- Nothing unmerged is wanted. Two branches hold dropped trials, kept for their write-ups: `-tireroll` (strip tire) and `-flex` (twisting chassis).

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

## What the owner says about the feel

- M-05: "either pushed a lot in corners or rolled". "When the sauce worked well it would roll, if it wasn't, it would slide." That was with full-width sauce. Refined, it "didn't roll unless I got reckless, but it was almost always possible". It "had serious consistency problems" and was "easy to make trade ends" until steering was dialed back a little.
- M-07: "much much more drivable" than the M-05. The M-05 is "more slip, more traction rolling. More everything."
- Minis: "You try to chase grip on an m chassis, but too much and the car flips." Saving a car on two wheels is "possible, not something you can do reliably".
- Touring and F1: they don't recall ever seeing an F1 roll, "and probably not a touring car either". F1 is grippy and quick, but easy to spin on the throttle.
- Glue: to the edge, not beyond. Everyone glues. Sauce: full rear; part of the front from the inside edge, by car (`docs/next-steps.md`, section 1).
- After 2.3: "The m05 won't traction roll even when I push it really really hard". Less throw and more sauce "made it flip easily". That became Steering Throw in 2.4.
- Dirt: first "slippery and spinny", then "very smooth and the handling feels good", finally "it actually feels fantastic". **Leave dirt grip and handling alone.**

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
