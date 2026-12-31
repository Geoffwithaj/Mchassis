# Trial: Mini tires fold over their outer edge

**Superseded and no longer in the code** (it is in commit 5f54207). See `docs/strip-tire.md`.

December 31, 2026. A trial against version 2.2. The owner: "the tire edge is going to have more rollover, the tire is on its edge, so it has less contact and more weight."

## The change

- As a car leans, its outside tires ride on their outer edge and fold further. The tuck torque the solver already had for each tire now grows with that lean: by 30% per degree for 60D tires and 20% for 55D, up to 3 degrees (`edge_fold` in `data/tire_presets.json`, `EDGE_FOLD_MOST_DEG` in `src/physics/tire_model.gd`). It is part of the existing effect, not a second one. Glue still cuts it to 42%.
- With that, the centre of gravity comes down from 36 to 32 mm for the M-05 and from 35 to 31 mm for the M-06.
- Only Mini tires have the value, so only cars on those tires can change.

**All of these numbers are judgements**, picked for how the car behaves. None is measured. The grip of the outside tire was not changed for the smaller patch: the model already takes grip off for lean and for load.

## Compared with 2.2

Flat black carpet, own setup, moves that rolled (`tools/roll_test.gd`):

| Car | Sauce | Turn in and hold, of 80: 2.2 | trial | Flick, of 80: 2.2 | trial | Floor it, of 20: 2.2 | trial | Hold but ease off at the mark, of 80: 2.2 | trial |
|---|---|---|---|---|---|---|---|---|---|
| M-05 | 50% | 15 | 12 | 20 | 20 | 1 | 0 | 2 | 5 |
| | 75% | 21 | 20 | 27 | 28 | 3 | 3 | 11 | 11 |
| | 100% | 25 | 26 | 27 | 30 | 5 | 4 | 21 | 18 |
| M-06 | 50% | 11 | 3 | 12 | 13 | 5 | 6 | 1 | 1 |
| | 75% | 17 | 9 | 16 | 13 | 7 | 7 | 2 | 1 |
| | 100% | 23 | 13 | 25 | 12 | 9 | 8 | 5 | 6 |

- The M-07 and M-08 still never roll on their own setup. With the full front width sauced at 100%, the M-07 goes from 29, 30 and 11 to 33, 33 and 14. The M-08 goes from 34, 26 and 12 to 40, 38 and 15, and starts to roll at 50% sauce too: 2, 10 and 3, from none.
- **Less warning.** At 50% sauce the mark comes on at least 0.28 s before a roll, 0.57 s typically (2.2: 0.47 and 0.93 for the M-05). Once the tire starts to fold it goes quicker.

CARCAR A:

| | 2.2 | Trial |
|---|---|---|
| M-05, one mistake during a lap at pace 1.2, rolls of 480 | 9 | 13 |
| M-06, the same at 1.05 | 7 | 14 |
| M-05 lap at 1.1 / 1.15 / 1.2 | 14.62 / 14.26 / 14.16 s | 14.62 / 14.21 / 14.14 s |
| M-05 time steps on two wheels in those runs | 113 / 285 / 55 | 0 / 21 / 0 |
| M-06 lap at 1.0 / 1.1 | 15.96 / 14.88 s | 15.96 / 14.87 s |
| M-05 quickest clean lap, 50% / 100% sauce | 13.56 / 13.50 s | 13.45 / 13.39 s |
| M-06 quickest clean lap, 50% | 14.26 s | 14.29 s |

- Nothing rolled in the 50% sauce laps. At 100% a hard M-05 lap (1.15) rolls, as in 2.2.
- Every M-07 and M-08 lap tested was identical, and so were the reference laps of all other classes.

## Tilt test in the sim

`tools/tilt_test.gd` stands the car sideways on a board, held from sliding, and raises it. The ranges are estimates the owner got from an AI assistant, without sources.

| Car | Upper wheels lift | Goes over | 2.2 went over | Estimate |
|---|---|---|---|---|
| M-05 | 54° | 56° | 55° | 57-61° |
| M-06 | 55° | 56° | 54° | 59-62° |
| M-07 | 56° | 62° | 59° | 63-66° |
| M-08 | 57° | 59° | 59° | 62-65° |

All four go a little sooner than those estimates. The angle at which a car goes over varies by a degree or two with small changes; the lift angle is steadier.
