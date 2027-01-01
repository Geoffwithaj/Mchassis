# Rolling when pushed hard: steering throw

January 1, 2027. **Trial, not in a release.** The owner, after driving 2.3: "The m05 won't traction roll even when I push it really really hard", and later: "dialing back the dr and saucing made it flip easily."

**Cause:** past its best slip angle a Mini tire loses grip. In 2.3 full steering turned the front wheels so far that the front washed out and nothing could tip the car. It rolled at 40 to 60% steering, not at 100%.

**Change:** each car has a **Steering Throw** in Pit Setup, a share of its full steering lock, saved with the setup. The M-05 starts at 70%; the M-06, M-07, M-08, MG Evo and M-07 on vintage tires at 80%. Every other car, and every setup saved before, stays at 100%. **The tires are as in 2.3.**

Dual Rate in Radio Cal still works on top of it. The setup screen shows the two combined, and the game says so at the start if together they leave less than 60%.

Steering expo in Radio Cal is now separate for a gamepad and for an RC radio. New players start at 40% and 20%. Saved calibrations keep their value for both.

## Full stick

`tools/roll_test.gd` moves the steering like a thumb on a pad: full throttle, 0.1 s from centre to where it's going, 40% expo. Rolls out of 6 speeds from 4 to 9 m/s in turn in and hold, at 40, 50, 60, 70, 80, 90 and 100% stick. 2.3 was measured with 20% expo, its starting value.

| | 2.3 | Trial |
|---|---|---|
| M-05, 50% sauce | 4 5 2 0 0 0 0 | 0 0 3 6 3 0 0 |
| M-05, 100% sauce | 6 6 6 3 0 0 0 | 0 0 6 6 6 6 0 |
| M-05, 100%, 3/4 width | not run | 0 0 6 6 6 6 6 |
| M-06, 50% sauce | 1 2 1 0 0 0 0 | 0 0 1 2 0 0 0 |
| M-06, 100% sauce | not run | 0 0 1 6 2 0 0 |
| M-06, 100%, 3/4 width | not run | 0 0 6 6 6 3 0 |
| M-07, M-08, 50 and 100%, 1/2 width | none | none |
| M-07, 100%, full width | not run | 0 0 6 6 6 6 1 |
| M-08, 100%, full width | not run | 0 2 6 6 6 6 0 |

So the M-05 now rolls at full stick with a grippy setup. At the starting setup it still washes out at 90 and 100%.

## On track

- One mistake on a CARCAR lap at normal pace, rolls of 480, 2.3 to trial: M-05 3 to 5, M-06 20 to 12, M-07 and M-08 0.
- Quickest clean lap at the starting setup, 2.3 to trial (s): M-05 13.45 to 13.40, M-06 14.29 to 14.19, M-07 13.64 to 13.61, M-08 13.88 to 13.79.
- Tight corners: all four Minis get round CARCAR layouts A to D at 60, 70, 80 and 100% throw, within 0.1 s of full throw from 70% up. At 60% there is lock to spare: at a careful pace the M-05 and M-07 touched nothing. From 70% up the test driver brushes the inside barrier on B, C and D, as it does at full throw, where it mostly does so more. At 60% and a quicker pace the M-05 and M-06 run 0.3 m off the line on C.
- Half turn at full lock, slow: about 0.5 m wider for the M-05 at 70% (2.9 to 3.4 m), 0.3 m for the M-07 at 80%.
- 38 reference laps: only Minis changed.

## Tried and left out: a tire that holds on better in a slide

`pacejka_c` lower and `pacejka_b` higher by the same factor. M-05 at its starting setup, 50% expo. The roll columns are at 70, 80, 90 and 100% stick, of 6; the M column is rolls of 480 from one mistake on a CARCAR lap; the lap is the quickest clean one.

| Tire | Throw | Hold, 50% sauce | Hold, 100% | M | Lap, s |
|---|---|---|---|---|---|
| 2.3 | 100% | 2 0 0 0 | 6 1 0 0 | 3 | 13.45 |
| **2.3** | **70%** | **6 4 0 0** | **6 6 6 0** | **5** | **13.40** |
| 2.3 | 60% | 2 6 3 0 | 6 6 6 5 | 7 | 13.44 |
| x0.85 | 100% | 4 3 0 0 | 6 6 5 1 | 13 | 13.41 |
| x0.85 | 70% | 2 4 3 3 | 6 6 6 6 | 21 | 13.43 |
| x0.85 | 60% | 0 3 3 3 | 0 6 6 6 | 25 | 13.49 |
| x0.75 | 100% | 3 3 3 0 | 6 6 6 5 | 22 | 13.46 |
| x0.75 | 70% | 0 2 3 3 | 2 6 6 6 | 10 | 13.54 |
| x0.75 | 60% | 0 0 2 3 | 0 2 6 6 | 11 | 13.61 |

The 2.3 tire at 70% is the calmest at the starting setup, rolls easily with more sauce, and is the quickest. If full stick at 50% sauce should roll too, x0.75 at 70% is the next one to try: half or more of the full-stick moves, for twice the rolls from mistakes and 0.14 s a lap.

Nobody has driven it.
