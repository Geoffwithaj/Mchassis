# Concept test: a Mini tire built from strips

December 31, 2026. Stage A, scripts only. Not in any release. Nobody has driven it, and no menu exists for it.

**Verdict: stopped. It doesn't beat the simpler edge-fold trial (`docs/tire-edge-roll.md`, commit 5f54207).** With believable centre of gravity heights the M-05 rolls and the M-07 and M-08 don't, and glue does what the owner says it does. But the M-06 never rolls, rolling on the club track is rarer than in 2.2, and the wall has to fold further than a real one can.

## How it works

`src/physics/strip_tire.gd`, used only by the 60D and 55D tires on carpet and asphalt.

- **Five strips across the tire:** three wide ones and a 1.5 mm band at each corner. Load squashes the tire, lean tips it, and each strip carries load and grips on its own. Sauce, dry edges, load and lean all come out of that sum.
- **Support** is even across the width (the insert), with more in the corner bands (the walls) and more again in the outer one (glue).
- **The wall bends, then folds.** Up to a certain side force it only bends. Past that it folds under over a short range, letting the wheel down and moving the support in under the car. It stands up again when the force goes. Glue raises the force it takes.
- **A bare corner digs into carpet** and grips more than the tread.
- It replaces the tuck-under effect, the camber factor and the flat 6% grip loss for glue. The tire's delay from sideways bending works out at about 2 ms at speed, so it was left out.

**Every number is a judgement. None was measured, and no measured figures for these tires were found or searched for beyond earlier work.**

## Two versions tried

| | A: strong corner | B: far fold (left in the code) |
|---|---|---|
| Corner grip against tread | 1.65 | 1.3 |
| Fold moves the support in | 12 mm | 24 mm |
| Overall grip | 0.97 | 0.94 |
| M-05 / M-06 / M-07 and M-08 centre of gravity | 29 / 28 / 24 mm | 30 / 28 / 24 mm |

A 60D wall is about 10 mm tall, so 12 mm is about the most it could do. **24 mm is not physical.** It stands in for something still missing.

## Results against version 2.2

50% / 100% sauce, own setup, 20T.

| | | 2.2 | A | B |
|---|---|---|---|---|
| Turn in and hold, rolls of 80 | M-05 | 15 / 25 | 21 / 22 | 20 / 17 |
| | M-06 | 11 / 23 | 10 / 8 | 0 / 0 |
| | M-07, M-08 | 0 | 0 | 0 |
| The same with sauce not working (0%) | M-05 | 0 | 26 | 4 |
| Hold, easing 0.15 s after the mark | M-05 | 2 / 21 | 5 / 6 | 0 / 3 |
| | M-06 | 1 / 5 | 6 / 7 | 0 / 0 |
| Hold, easing 0.3 s after the mark | M-05 | 3 / 23 | 16 / 15 | 9 / 8 |
| | M-06 | 2 / 13 | 10 / 8 | 0 / 0 |
| One mistake on CARCAR A, rolls of 480, 50% | M-05 | 9 | not tested | 1 |
| | M-06 | 7 | not tested | 0 |
| Quickest clean lap, s | M-05 | 13.56 / 13.50 | 11.96 / 11.90 | 13.24 / 13.00 |
| | M-06 | 14.26 / 13.97 | 13.08 / 12.88 | 13.87 / 13.85 |
| | M-07 | 13.64 / 13.45 | 12.77 / 12.33 | 13.44 / 13.21 |
| | M-08 | 13.88 / 13.70 | 13.37 / 13.07 | 13.72 / 13.70 |
| Half turn from 4.5 m/s, half / full throttle, 50% sauce, m | M-05 | 4.1 / 5.8 | rolled / 4.3 | 3.9 / 5.7 |
| | M-06 | 6.2 / 6.5 | 3.7 / 7.4 | 5.7 / 8.8 |
| | M-07 | 3.5 / 4.5 | 2.9 / 3.9 | 3.6 / 4.9 |
| | M-08 | 4.6 / 5.6 | 4.4 / 7.0 | 4.8 / 7.3 |
| Tilt test, goes over | M-05 / M-06 / M-07 / M-08 | 55 / 54 / 59 / 59° | not tested | 67 / 68 / 72 / 71° |

- **A fails on pace.** A folded tire that grips 65% harder is a fast tire: laps come down by 4 to 12%, and it rolls more with no sauce than with it.
- **B's laps** are 1 to 4% quicker than 2.2. At pace 1.15 the M-08 now hits a wall at 50% sauce.
- No version rolled in a clean lap at 50% or 100% sauce, where 2.2 rolls the M-05 and M-06 at 100% and pace 1.15.
- Hard braking in a corner still spins the M-06 and M-08 in A, as in 2.2. Not checked in B.

## Glue, front tires, version B, 50% sauce

| Glue reaches | M-05 rolls, hold of 80 | eased after 0.15 / 0.3 s | M-05 half turn, half / full throttle | M-05 lap | M-07 half turn | M-07 lap |
|---|---|---|---|---|---|---|
| None | 21 | 6 / 13 | 3.7 / 5.6 m | 13.18 s | 3.6 / 4.9 m | 13.42 s |
| Part way | 20 | 3 / 11 | 3.8 / 5.7 | 13.21 | 3.6 / 4.9 | 13.45 |
| Just short of the tread | 20 | 0 / 9 | 3.9 / 5.7 | 13.24 | 3.6 / 4.9 | 13.44 |
| To the edge | 0 | - | 3.9 / 5.7 | 13.24 | not rerun | not rerun |

"To the edge" is the stiffest wall. An "over the edge" step with a slippery corner was tried and taken out at the owner's request. More glue rolls less and hardly changes laps. The last step is abrupt.

## What it shows

1. **A slow tilt test won't show a roll.** The walls don't fold at the side force of a standing car, so a real tilt test measures the centre of gravity, not how easily the car rolls while driving.
2. **The sums don't close at the estimated heights.** At 30 mm, with a wall that folds 12 mm, an M-05 needs about 1.9 g to go over. The sim's tires hold about 1.6 g before the fold. So either the real car grips harder just before it rolls, or its centre of gravity is higher than 30 mm, or something else is missing.
3. Rear-drive cars fold their rear tires, which carry no glue. The M-06 therefore depends on the rear corner, and one set of numbers for both ends hasn't suited both cars.

**What would settle it:** a tilt test of the owner's M-05, or finding its balance point on edge.

## A higher centre of gravity doesn't rescue it

The estimated heights aren't a target, so the M-05 was tried higher, with the wall folding a believable 12 mm: 34 mm with corner grip 1.3, 35 and 37 mm with 1.15, and 38 mm with 1.0. **None of the four rolled once**, at 0, 50 or 100% sauce. The older tires roll because their tuck-under effect is as strong as moving the support in by more than 20 mm. That is a stand-in too, but it's one number, and it works for both cars.

## The grip trade-off, in the edge-fold trial

The owner: "You try to chase grip on an m chassis, but too much and the car flips." Quickest clean lap (s), then rolls in turn in and hold (80), flick (80) and floor it (20) on flat carpet:

| | M-05 | M-06 | M-07 | M-08 | X4 |
|---|---|---|---|---|---|
| Sauce 0%, own width | 13.67, 0/3/0 | 14.39, 0/3/0 | 13.87, 0 | 14.07, 0 | 11.96, 0 |
| 25% | 13.56, 7/15/0 | 14.33, 1/13/1 | 13.75, 0 | 13.97, 0 | 11.81, 0 |
| 50% | 13.45, 12/20/0 | 14.29, 3/13/6 | 13.64, 0 | 13.88, 0 | 11.63, 0 |
| 75% | 13.43, 20/28/3 | 14.16, 9/13/7 | 13.55, 0 | 13.79, 0 | 11.49, 0 |
| 100% | 13.39, 26/30/4 | 14.09, 13/12/8 | 13.45, 0 | 13.70, 0 | 11.36, 0 |
| 50%, front width 1/4 | 13.56, 4/11/0 | 14.36, 0/6/1 | 13.76, 0 | 13.99, 0 | 11.88, 0 |
| 50%, 3/4 | **13.42**, 26/31/6 | 14.09, 17/20/8 | 13.53, 0 | 13.74, 0 | 11.63, 0 |
| 50%, full | 13.60, 38/44/12 | 13.75, 40/31/14 | 13.42, 0 | 13.62, 2/10/3 | 11.49, 0 |

- The M-05 has the edge the owner describes: quickest at 3/4 width, slower and far more likely to roll past it. The M-06 rolls more and more, but a careful scripted driver never pays for it in lap time.
- The M-07 only gains. The M-08 starts to roll at full width.
- The X4 never rolls glued. Unglued, at full width and 100% sauce it still does: 40/40/8.

## Cost and other cars

The solver takes about 1.5 times as long per step on the M-07 (51 to 75 microseconds in a debug build, one rough measurement), right at the limit set, before any tidying. `TIRE=off` brings back the old tire. In the 38 reference laps only the Minis changed.
