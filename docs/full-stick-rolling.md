# Rolling when pushed hard

January 1, 2027. **Trial, not in a release.** The owner, after driving 2.3: "The m05 won't traction roll even when I push it really really hard." They were right, and the tests had missed it: most of their moves used part steering.

**Cause:** past its best slip angle a Mini tire lost too much grip, so at full steering the front washed out and nothing could tip the car.

**Change:** Mini tires hold on better in a slide. `pacejka_c` x0.75 and `pacejka_b` /0.75, for all five Mini tires, front and rear. The response to small steering stays the same. A judgement, not a measurement; the idea is from `docs/mini-tire-balance.md`. x0.85 left the M-05 safe at full steering at 50% sauce, and x0.8 nearly so.

## The new test

`tools/roll_test.gd` now also moves the steering like a thumb on a pad: full throttle, 0.1 s from centre to where it's going, through the game's usual expo. Rolls out of 6 speeds from 4 to 9 m/s, at 40, 50, 60, 70, 80, 90 and 100% stick:

| | Version 2.3 | Trial |
|---|---|---|
| M-05, turn in and hold, 50% sauce | 4 5 2 0 0 0 0 | 0 2 3 3 3 2 1 |
| M-05, left then right, 50% | 6 6 5 0 0 0 0 | 0 5 6 6 6 6 5 |
| M-05, hold, 100% | 6 6 6 3 0 0 0 | 0 5 6 6 6 6 5 |
| M-05, left then right, 100% | 6 6 6 6 0 0 0 | 0 6 6 6 6 6 6 |
| M-06, hold, 50% | 1 2 1 0 0 0 0 | none |
| M-06, left then right, 50% | 3 3 2 0 0 0 0 | 0 1 1 0 0 0 0 |
| M-07 and M-08, 50 and 100%, own width | none | none |

Without working sauce the M-05 never rolls: it pushes.

## On track

One mistake on a CARCAR lap at normal pace, rolls of 480: **M-05 3 to 22, M-06 20 to 13,** M-07 and M-08 0. So the M-05 is the easiest to roll again. None of the four rolled at its starting setup in the reference laps. Steering halved 0.3 s after the mark still saves about a third of the M-05's holds (16 down to 11), as in 2.3.

## Grip trade-off, 100% sauce

Quickest clean lap (s), then rolls in turn in and hold, of 80:

| Front width | M-05 | M-06 | M-07 | M-08 |
|---|---|---|---|---|
| 1/4 | 13.52, 4 | 14.46, 0 | 13.67, 0 | 14.08, 0 |
| 1/2 | 13.39, 37 | 14.40, 1 | 13.46, 0 | 13.78, 0 |
| 3/4 | **13.36**, 50 | 13.89, 22 | **13.22**, 0 | 13.51, 0 |
| Full | 13.56, 61 | **13.82**, 74 | 13.23, 46 | **13.26**, 39 |

The M-06 no longer gets slower at full width.

## Starting setup, 2.3 to trial

| | M-05 | M-06 | M-07 | M-08 |
|---|---|---|---|---|
| Quickest clean lap, s | 13.45 to 13.46 | 14.29 to 14.37 | 13.64 to 13.65 | 13.88 to 13.94 |

The M-05 still pushes a little on throttle, but its full-throttle half turn is tighter: 5.8 to 5.0 m. Glue to the edge still stops it rolling at 50% sauce. On asphalt the M-06 and M-08 now hold a steady corner and spin only when floored; in 2.3 they spun in the steady corner too. Of 38 reference laps, only Minis changed.

Nobody has driven it.
