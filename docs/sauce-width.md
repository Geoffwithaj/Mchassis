# Sauce on part of the front tires (trial, December 30, 2026)

Starting widths per car: `docs/sauce-width-cars.md`.

**Main finding: trimming the front sauce stops the Minis rolling in a steady corner, and that fits the owner's experience.** With the full front width sauced, the sim's M-05 rolls from 60% sauce. At 1/4 to 1/2 it pushes instead, even at 100%. Asked how the front was sauced when their real M-05 rolled, the owner said "I think it was full sauce".

So the rolling gives no reason to raise the Mini tires' grip. An earlier version of this page said the tires were too weak; that assumed the real car had rolled with trimmed sauce.

Still open: how much a trimmed M-05 should push, the lap time gaps between classes, and the M-06's loose tail, which the sim doesn't show.

`sauce_front_width` is the share of the front tires sauced, from the inside edge: 0 to 1. Rears are always full width. The default is 1, which reproduces the main version exactly (38 reference laps identical), as do setups saved without the field.

## The model
- Load is spread across the tire in a straight line, tilted toward one edge. The extra grip is in proportion to the load on the sauced part.
- Cornering tilts the load toward the outside of the turn: the outer edge of the outside tire, the inner edge of the inside tire. Positive camber tilts it to the outer edge.
- How far it tilts (0.40 per unit of side force over load, 0.15 per degree of camber) is **an estimate, not measured**.
- The sidewall digs in according to the grip of the edge doing the digging, so a dry outer edge digs in less. This is a judgement; see below.

Example: with half the width sauced, an outside front tire cornering hard gets a bit over a third of the full benefit, not half.

## Results
"Holds" is the most grip at 5 m/s. "Push" is front slip angle minus rear at 4.5 m/s: more means more push, and no car became loose. "Rolls from" is the least sauce that rolls it in a slow, steady turn at 5 m/s. "Spins" is the least throttle that spins it at 60% lock.

50% sauce:

| Car | Front width | Holds | Push | Rolls from | Spins | Lap |
|---|---|---|---|---|---|---|
| M-05 | 0 | 1.38 g | 5.9° | never | never | 13.64 s |
| | **1/4** | 1.40 | 5.8 | never | never | 13.54 |
| | **1/2** | 1.43 | 5.6 | never | never | 13.42 |
| | 3/4 | 1.47 | 5.4 | never | never | 13.29 |
| | full | 1.48 | 1.0 | 60% | rolls at 30% throttle | 13.24 |
| M-06 | 0 | 1.23 | 6.5 | never | never | 14.35 |
| | 1/4 | 1.24 | 6.4 | never | never | 14.30 |
| | **1/2** | 1.27 | 5.8 | never | never | 14.14 |
| | **3/4** | 1.30 | 4.4 | never | never | 13.98 |
| | full | 1.36 | 2.4 | 60% | 96% | 13.77 |
| M-07 | 0 | 1.41 | 6.7 | never | never | 13.56 |
| | **1/4** | 1.44 | 6.5 | never | never | 13.47 |
| | **1/2** | 1.47 | 6.4 | never | never | 13.33 |
| | 3/4 | 1.50 | 6.2 | never | never | 13.21 |
| | full | 1.54 | 6.0 | 80% | never | 13.08 |
| M-08 | **0** | 1.26 | 7.3 | never | never | 14.30 |
| | **1/4** | 1.27 | 7.2 | never | never | 14.22 |
| | **1/2** | 1.30 | 7.0 | never | never | 14.10 |
| | 3/4 | 1.32 | 6.3 | never | never | 13.99 |
| | full | 1.36 | 3.2 | 80% | never | 13.86 |
| X4 | 0 | 1.92 | 4.1 | never | never | 11.05 |
| | 1/4 | 1.96 | 4.0 | never | never | 10.98 |
| | **1/2** | 1.99 | 3.9 | never | never | 10.92 |
| | **3/4** | 2.03 | 3.8 | never | never | 10.84 |
| | full | 2.08 | 3.7 | never | never | 10.72 |
| X1 | 0 | 1.68 | 1.5 | never | 90% | 12.46 |
| | 1/4 | 1.72 | 1.3 | never | 82% | 12.28 |
| | **1/2** | 1.77 | 1.2 | never | 76% | 12.12 |
| | **3/4** | 1.81 | 1.0 | never | 68% | 12.03 |
| | full | 1.85 | 0.9 | never | 58% | 12.05 |

**Bold** widths are the ones the owner gave for that car.

100% sauce, at each car's own widths:

| Car | Front width | Holds | Push | Spins | Lap |
|---|---|---|---|---|---|
| M-05 | 1/4, 1/2 | 1.42, 1.48 g | 5.8, 5.5° | never | 13.43, 13.20 s |
| M-06 | 1/2, 3/4 | 1.30, 1.38 | 4.2, 3.0 | never, rolls at 54% throttle | 14.00, 13.66 |
| M-07 | 1/4, 1/2 | 1.46, 1.52 | 6.6, 6.3 | never | 13.33, 13.11 |
| M-08 | 0, 1/4, 1/2 | 1.25, 1.28, 1.33 | 7.4, 7.1, 5.4 | never | 14.39, 14.20, 14.00 |
| X4 | 1/2, 3/4 | 2.05, 2.12 | 3.7, 3.5 | never | 10.77, 10.60 |
| X1 | 1/2, 3/4 | 1.83, 1.91 | 1.2, 1.0 | 94%, 82% | 11.92, 11.73 |

## What it means
- **Minis:** much more push, and laps 0.2 to 0.4 s slower at 50% sauce. Only the M-06 at 3/4 and full sauce still goes over, on throttle.
- **M-06 tail:** the owner trims to 1/2 when the tail gets loose. The direction is right, but the sim's M-06 pushes at every width, so there is no loose tail to cure.
- **F1:** 3/4 is as quick as full width and needs more throttle to spin (68% against 58%).
- **X4:** a little slower and pushier; never rolls.

**With and without the dry-edge effect** (50% sauce, owner's widths): the M-05, M-07, M-08 and X4 never roll either way, with grip within 0.01 g. Only the M-06 at 3/4 changes: without it, it rolls from 100% sauce and pushes 3.2° instead of 4.4°. So lost front grip stops the rolling, not this judgement. F1 tires have no sidewall effect.

## Checks
At a time step four times finer, grip is within 0.011 g and push within 0.15° (M-05, M-07, X4 and X1, at 50 and 100% sauce). Part-width costs about 1.5 to 2 microseconds more on a 49 to 50 microsecond step; full width costs nothing extra. Nobody has driven it by hand.

To repeat: `tools/sauce_test.gd -- vintage_mini m05 0.5 0.25,0.5`, and `width=0.5` in `tools/pace_test.gd`.

## Rear tires too

December 31, 2026. Pit Setup has the same setting for the rears. It starts at full width, so nothing changes until it's used (38 reference laps identical). Compared with full width, on the M-05 with the raised centre of gravity of version 2.2:

| | Rear at 3/4 | 1/2 | 1/4 |
|---|---|---|---|
| M-05 largest tail angle, 40% steering at 6 m/s, 50% sauce (rolls at full width) | 5° | 7° | 10° |
| M-07, the same (3° at full width) | 3° | 4° | 4° |
| M-08, the same (2° at full width) | 3° | 4° | 4° |
| M-08 half turn at full throttle, 50% / 100% sauce (5.6 / 5.3 m at full width) | 5.8 / 5.7 | 5.5 / 5.2 | 4.9 / 3.7 |
| M-05 rolls, turn in and hold, of 80, at 50% / 100% sauce (15 / 25 at full width) | 0 / 5 | 0 / 10 | 0 / 5 |
| Quickest lap, M-05 / M-07 / M-08, 50% sauce (13.56 / 13.64 / 13.88 s) | 13.49 / 13.63 / 13.85 | 13.52 / 13.64 / 13.86 | 13.55 / 13.64 / 13.87 |

- The tail loosens steadily, with no jump and no spins at 50% sauce, apart from braking hard in a corner in the M-08, which spins at any width.
- **At 50% sauce it's a small effect**, 1 to 2 degrees of tail on the M-07 and M-08, and hardly any lap time. It's clearer at 100%, where the M-08 at 1/4 spins from 92% throttle.
- **One step is abrupt: rolling.** The outer quarter is what digs in, and it goes from sauced to dry between full and 3/4, so the M-05 nearly stops rolling there.
