# Car character trial (unfinished)

December 30, 2026. Paused partway. **No car numbers have been changed.** The owner wants each car to have the character its owners describe, without one car becoming clearly the best (lap times within about 1%, and no rolling for the five main touring cars). `tools/character_test.gd` explains each column.

## Today, 50% sauce

| Car | Held g | Push | Tail swing on turn-in | Tightens on lift-off | Runs wide on power | Roll |
|---|---|---|---|---|---|---|
| A800R | 2.11 | 3.6 | 5.3 | 6.7% | 3.1% | 0.71 |
| X4 | 2.10 | 3.7 | 5.4 | 7.1% | 2.4% | 0.71 |
| MTC3 | 2.10 | 3.7 | 5.4 | 7.1% | 2.4% | 0.71 |
| Mi9 | 2.11 | 3.6 | 5.3 | 6.8% | 3.1% | 0.72 |
| BD12 | 2.10 | 3.7 | 5.4 | 7.1% | 2.3% | 0.71 |
| TT-02 | 2.24 | 4.4 | 5.8 | 8.0% | 2.2% | 1.41 |

The five main cars are almost the same car.

## Second set tried

| Car | Changes from today | Held g | Tail swing | Lift-off | On power | Lap |
|---|---|---|---|---|---|---|
| A800R | front weight 51.5%, CG 16.5 mm, inertia 0.78/0.80/0.82, rear motion ratio 0.74, bars 0.5/0.8 | 2.12 | 5.8 | 7.1% | 2.4% | 10.71 s |
| X4 | front weight 48.5%, front bar 0.35 | 2.09 | 5.2 | 6.8% | 2.7% | 10.75 s |
| MTC3 | front weight 49%, rear motion ratio 0.69, bars 0.4/0.45, inertia 0.90/0.95/0.94 | 2.06 | 5.2 | 6.5% | 2.7% | 10.82 s |
| Mi9 | front weight 48.5%, front motion ratio 0.69, front bar 0.2 | 2.14 | 5.4 | 6.9% | 3.2% | 10.62 s |
| BD12 | front weight 50%, Ackermann 0.65, inertia 0.82/0.82/0.85, rear motion ratio 0.74, rear bar 0.65 | 2.16 | 5.9 | 7.9% | 1.9% | 10.63 s |

The directions suit the owners' words (calm MTC3, lively BD12 and A800R), but the laps spread by 1.9%, so this isn't ready. Rolling was checked only on an earlier, stronger set, where none of the five rolled at 50 or 100% sauce.

## What was learned

- What changes the feel: weight split, front-to-rear roll stiffness (bars, motion ratios), centre of gravity and rear toe-in. Roll centres, camber gain, steering lock and shock oil hardly matter.
- A softer front gives more grip, not just more push, so it also makes a car quicker.
- The setup window (how much a small change matters) is about 0.3% for all five, so a wide or narrow window doesn't show yet. The physics thread suggests weaker or stronger bars per car.
- Minis and formula cars were only measured with an earlier version of the test, so measure them again.
