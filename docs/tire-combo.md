# Tire combination test

December 31, 2026. In version 2.3. Nobody had driven it when this was written. **Every number is a judgement; none is measured.**

## What's in it

- **Edge fold.** A Mini's outside tires fold further as they lean on their outer edge: 30% more tuck per degree for 60D, 20% for 55D, up to 3 degrees. The centre of gravity comes down to 32 mm (M-05) and 31 mm (M-06), from 36 and 35 in version 2.2.
- **Rear sauce width.** The rear edge now dries out gradually instead of all at once between full and 3/4.
- **Front glue in four steps:** none, part way, just short of the tread, to the edge. Each step cuts tuck by 29% of the unglued amount, sharpness by 6% and side grip by 3%. "Just short" is exactly the old glue.
- **Insert, front and rear:** soft, medium, hard. Hard folds 6% less, is 2% sharper and has 1% less grip; soft is the reverse. A scale, not a model of foam.
- Old saves: glue on = just short, off = none, inserts medium.

A tire built from strips was tried first and dropped: see `docs/strip-tire.md` on the `tireroll` branch.

## The grip trade-off

Quickest clean lap (s), then rolls in turn in and hold (of 80), flick (80) and floor it (20), flat carpet:

| | M-05 | M-06 | M-07 | M-08 |
|---|---|---|---|---|
| Starting setup, 50% sauce, half width | 13.45, 12/20/0 | 14.29, 3/13/6 | 13.64, 0 | 13.88, 0 |
| 100% sauce, front width 1/4 | 13.46, 9/15/2 | 14.32, 1/5/2 | 13.67, 0 | 13.93, 0 |
| 1/2 | **13.39**, 26/30/4 | 14.09, 13/12/8 | 13.45, 0 | 13.70, 0 |
| 3/4 | 13.40, 37/43/12 | **13.65**, 34/34/12 | **13.25**, 0 | 13.45, 0/0/1 |
| Full | 13.68, 64/62/20 | 14.29, 59/56/18 | 13.32, 33/33/14 | **13.30**, 40/38/15 |

Grip pays until it flips the car, and the M-05 gets there first.

## The settings, 50% sauce

| | M-05 rolls | M-05 lap | M-05 half turn, half / full throttle | M-06 rolls | M-07 rolls, lap |
|---|---|---|---|---|---|
| Glue: none | 51/54/12 | 14.28 | rolled / 5.7 m | 58/57/18 | 36/35/12, 14.10 |
| Part way | 37/39/11 | 13.88 | rolled / 5.6 | 43/36/14 | 3/9/0, 13.56 |
| Just short | 12/20/0 | 13.45 | 4.0 / 5.8 | 3/13/6 | 0, 13.64 |
| To the edge | 0 | 13.54 | 4.2 / 5.9 | 0 | 0, 13.74 |
| Inserts: soft both ends | 27/30/6 | 13.50 | 4.0 / 5.6 | 16/22/9 | 0, 13.61 |
| Hard both ends | 1/8/0 | 13.49 | 4.1 / 5.9 | 0/4/0 | 0, 13.69 |

M-08, rolls and lap: glue none 43/40/15, 14.38; part way 12/17/6, 13.74; just short 0, 13.88; to the edge 0, 14.02. Inserts soft 0, 13.84; hard 0, 13.92.

Rear sauce width, M-05, hold and flick, full to 1/4: 12/20, 11/16, 12/15, 10/13 at 50% sauce; 26/30, 26/30, 23/30, 22/24 at 100%.

**Saving it,** M-05, turn in and hold: of the 12 that roll at 50% sauce, easing 0.15 s after the mark leaves 5 and 0.3 s leaves 8. At 100%, 26, 18 and 21.

## Against drivers' advice

| Advice | Sim |
|---|---|
| Harder front tires stop the rolling | Right, M-05 and M-06: none with 60D M-Grip or Hard fronts |
| Stiff rear bar, soft front, for the M-05 | Right: 12/20 to 8/15. The M-06, which the advice wasn't about, gets worse: 3/13/6 to 18/20/7 |
| Wider track | Right, slightly, with both ends 4 mm wider: 9/16 and 2/10/5 |
| Limited front droop | **Wrong:** 0.5 mm at the front gives 20/31/2 and 13/16/7 |

## Checks and gaps

- Of 38 reference laps only the M-05 and M-06 differ from 2.2, and all 38 match the earlier edge-fold trial exactly.
- One mistake on a lap of the CARCAR track, starting setup, rolls of 480 (hold, flick and floor it, 160 each):

| | 2.2 | 2.3 |
|---|---|---|
| M-05, normal pace | 3 | 3 |
| M-05, driver 20% quicker | 9 | 13 |
| M-06, normal pace | 5 | 20 |
| M-06, driver 5% quicker | 7 | 14 |
| M-07, M-08, normal pace | not run | 0 |

  So on track the M-06 now rolls more often than the M-05, mostly when the throttle is floored in a corner. On open carpet it's the M-05.
- Spins: a steady corner, then lift off or full throttle, at 60 and 100% steering, on black carpet and outdoor asphalt. All four Minis slide within a few degrees of 2.2, and none rolls. The M-06 and M-08 spin out on asphalt before the throttle even changes, exactly as they did in 2.2.
- Menus: glue shows on every carpet car; inserts show only for the Mini tires and do nothing elsewhere. Rally and dirt show neither. Pad, save, load and old saves checked in script.

**For later:** limited front droop makes the Minis roll more in the sim, against drivers' advice.

Not checked: browser, phone, driving by hand.
