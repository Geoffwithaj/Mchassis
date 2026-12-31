# Making the M-05 and M-06 able to traction roll

**Trial:** `docs/tire-edge-roll.md` replaces most of the raised centre of gravity below with a tire that folds over its outer edge.

December 31, 2026, version 2.2. The owner had yet to roll a car in the game. Of the real M-05: "Once the setup was a little more refined on my m-05 it didn't roll unless I got reckless, but it was almost always possible."

**The change: the centre of gravity of the M-05 goes from 30 to 36 mm, and of the M-06 from 29 to 35 mm.** Nothing else. No tire, glue, sauce or solver number changed, so every other car is exactly as before.

## Why this number

- With the old heights a Mini needed about 2.2 g to tip on its shape alone, and held about 1.5 g. The tires digging in made up the difference only with the full front width sauced.
- Half-width front sauce, the starting value, is what ended the rolling: it takes away front grip. The drier outer edge digging in less hardly matters (`docs/sauce-width.md`), so that part of the model was left alone.
- The heights were estimates from where the parts sit. No measurement was found. 36 mm is **a judgement**, chosen for how the car behaves. It is at the high end of what the parts suggest, and probably also stands in for things the sim leaves out, such as the tall sidewalls bending and letting the car lean over them.
- 35 mm for the M-05 was tried. Single mistakes on CARCAR then rolled it only 2 times in 480. At 37 mm they rolled it about as often as at 36.

**A tilt test on a real car would settle it.** Stand the race-ready car on a board, sideways, with something thin to stop the tires sliding, and tip the board until the upper wheels lift. In the sim (`tools/tilt_test.gd`) the upper wheels of this version's M-05 lift at 52 degrees and it goes over at 55, the M-06 at 52 and 54, and the M-07 at 56 and 59. Without any give in the car or tires it would be 61, 62 and 68.

## What rolls them

`tools/roll_test.gd`: flat black carpet, own front sauce width (1/2), glued. Moves that rolled, out of moves made at 4 to 8.5 m/s and 30 to 100% steering.

| Car | Sauce | Turn in and hold, before | now | Left-right flick, before | now | Floor it mid-corner, before | now | Hold, but ease off when the mark shows, now |
|---|---|---|---|---|---|---|---|---|
| M-05 | 0% | | 0/80 | | 0/80 | | 0/20 | 0/80 |
| | 25% | | 3 | | 7 | | 0 | 0 |
| | **50%** | 0 | 15 | 0 | 20 | 0 | 1 | 2 |
| | 75% | 0 | 21 | 0 | 27 | 0 | 3 | 11 |
| | 100% | 0 | 25 | 0 | 27 | 0 | 5 | 21 |
| M-06 | 0% | | 0 | | 0 | | 0 | 0 |
| | 25% | | 3 | | 9 | | 1 | 0 |
| | **50%** | 0 | 11 | 0 | 12 | 0 | 5 | 1 |
| | 75% | 0 | 17 | 0 | 16 | 0 | 7 | 2 |
| | 100% | 0 | 23 | 0 | 25 | 0 | 9 | 5 |

- At 50% sauce the mark in the lap panel comes on 0.4 to 0.5 s before a roll at the least, and usually 0.7 to 0.9 s. "Ease off" halves the steering 0.15 s after the mark.
- About 45% steering is the risky amount for the M-05. At full steering the front tires slide and the car pushes instead, like the owner's: "either pushed a lot in corners or rolled".
- **Setup, M-05 at 50% sauce** (hold, flick): 1 mm lower 6 and 8; 1 mm lower and 1/4 front width 0 and 1; full width 42 and 43; no glue 53 and 50.

## Laps on CARCAR A

`tools/lap_test.gd`, 50% sauce. `yank` is a driver who steers more than needed. No car rolled at 50% sauce at any pace, before or now.

| Car | Pace | Before | Now | Share of the time on two wheels, now |
|---|---|---|---|---|
| M-05 | 1.0, normal | 15.87 s | 15.88 s | 0% |
| | 1.1, brisk | 14.62 | 14.62 | 3% |
| | 1.15, hard | 14.20 | 14.26 | 7% |
| | 1.2, over-driven | 14.15 | 14.16 | 1% |
| | 1.3, far over-driven | 14.83 | 14.69 | 2% |
| M-06 | 0.9, normal | 17.64 | 17.64 | 0% |
| | 1.0, brisk | 15.96 | 15.96 | 0% |
| | 1.1, hard | 14.84 | 14.88 | 1% |

At 100% sauce the hard lap rolls both cars at 1.15 (neither rolled before). At 1.1 both still lap cleanly.

Quickest clean lap (`tools/pace_test.gd`): M-05 13.44 to 13.56 s, M-06 14.18 to 14.26 s at 50% sauce; M-05 13.23 to 13.50 s, M-06 14.07 to 13.97 s at 100%.

One mistake of up to 1.2 s made during a lap, at 32 places, three kinds and five amounts of steering (480 in all), 50% sauce: the M-05 at 1.2 rolled 0 times before and 9 now, the M-06 at 1.05 0 and 7. Most mistakes end in a pipe first. That test was a throwaway script.

## Below the limit

Half turns from 4.5 m/s at 0, 50 and 100% throttle: M-05 stopped, 4.0 and 5.8 m before, stopped, 4.1 and 5.8 m now; M-06 1.8, 6.1 and 8.5 m before, 1.9, 6.2 and 6.5 m now. The M-06 turns tighter at full throttle. On hard turn-in the tail steps out within about 1 degree of before.

## Limits

Only the 60D S-Grip tire on black carpet was tested. Nobody has driven it by hand.
