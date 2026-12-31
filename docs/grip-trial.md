# Touring tire grip trial

December 30, 2026. **Outcome:** the owner approved the suggestion for the touring tire, x1.8 grip with a quarter of the tuck. The USGT tire has x1.6 and half the tuck, which keeps the class gaps closer to the club's. Both are in `data/tire_presets.json`. The Formula 1 tires were changed separately (`f1-rear.md`), and the TT-02 got its locked front diff after the trial. In the tables, "now", x1 and today mean the tires before that change, so running these multipliers today would apply them twice.

The trial asked how much grip touring tires would need for the cars to compare with each other the way they do in `club-lap-times.md`.

## Evidence

Nobody seems to have published measured grip for 1/10 rubber tires on black carpet. The nearest figure is one hobbyist's 2.8 g for a touring car on rubber tires on indoor asphalt (2007, stopwatch and measured radius, [rctech.net](https://www.rctech.net/forum/electric-road/167202-theoretical-g-force-elec-road.html); reported, not opened here). Treat it as a rough guide.

## Two settings matter, not one

Cornering g is what `tools/grip_test.gd` holds at 5 m/s. **Tuck** is the tire model's sidewall tuck-under, which tips the car once a tire passes 1.04 g. The touring tire has nearly the same value as the tall 60D Mini tire (0.96 against 1.08), and neither is measured.

With the present tuck, an X4 rolls at about 2.1 g however much grip it has. At half the tuck it rolls at about 2.7 g, and at a quarter at about 3.3 g. So grip alone cannot reach 2.5 g.

## Results

X4, 50% sauce. "Grip" multiplies the tire's grip number. USGT and FWD use the same multipliers. Laps are from `tools/pace_test.gd`'s method. The M-07 laps in 13.08 s throughout.

| X4 holds | Grip | Tuck | Touring lap | M-07 behind (real 24%) | USGT behind (real 8%) | FWD behind (real 12%) | At 0 / 50 / 100% sauce |
|---|---|---|---|---|---|---|---|
| 1.3 g (now) | x1 | x1 | 13.27 s | 1% ahead | 5% | 4% | pushes / pushes / pushes |
| 1.7 g | x1.25 | x1 | 11.71 s | 12% | 7% | 6% | pushes / pushes / pushes, but lifts and can roll on track |
| 1.7 g | x1.35 | x0.5 | 11.79 s | 11% | 5% | 3% | pushes / pushes / pushes |
| 2.1 g | x1.4 | x1 | 11.33 s | 15% | 5% | 5% | pushes / **rolls** / **rolls** |
| 2.1 g | x1.6 | x0.5 | 10.87 s | 20% | 6% | 4% | pushes / pushes / pushes |
| **2.1 g** | **x1.8** | **x0.25** | **10.74 s** | **22%** | **4%** | **1%** | pushes / pushes / pushes |
| 2.5 g | x1.73 | x0.5 | 10.44 s | 25% | 7% | 5% | pushes / pushes / **rolls** |
| 3.0 g | x2.13 | x0.25 | 9.86 s | 33% | 7% | 5% | pushes / pushes / lifts |

- **Touring never becomes power-limited in this range.** At the top of it, 5% more grip still cuts the lap by 2.7%, which is what pure cornering speed would give. Full throttle rises from 38% of the lap to 75%.
- **Spool:** a 10,000 cSt front diff in place of the spool gives 1.47 g instead of 1.34 g today, and 2.33 g instead of 2.06 g at x1.6 and half the tuck. Whether a real spool costs that much is not known.
- **Centre of gravity at 19 mm**, at x1.6 and half the tuck: the X4 still pushes at 0 and 50% sauce in the steady corner, and rolls at 100%. At the 2.5 g level it also rolls at 50%.
- **Throttle in a corner** at x1.6 and half the tuck: opening it fully rolls the X4 at 100% sauce, and the TT-02 (higher centre of gravity) at 50%. The X4 is fine at 50%.
- **Nothing else broke:** full braking stays straight and stable, the chassis doesn't bottom out except while rolling, and time steps four times finer give the same g within 0.02 below the rolling point.
- The M-07, M-05 and X1 were rerun and lap as before.

## Suggestion

**About 2.1 g: grip x1.8 (1.02 to 1.84) and a quarter of the tuck (0.96 to 0.24)**, with USGT scaled the same way (0.90 to 1.62, and 0.90 to 0.23).

An earlier version of this page suggested x1.6 and half the tuck, which holds the same 2.1 g. The owner then said that traction roll "should be a thing on the m chassis, but doesn't seem as common on the others", and that rules it out:

| Does it roll? (six touring kits) | Half tuck, x1.6 | Quarter tuck, x1.8 |
|---|---|---|
| Steady corner, 50% sauce | No | No |
| Steady corner, 100% sauce | TT-02 only | No (TT-02 lifts its inside wheels) |
| Throttle floored mid-corner, 50% sauce | TT-02 only | No |
| Throttle floored mid-corner, 100% sauce | X4, MTC3, BD12, TT-02 | TT-02 only |
| Steady corner, 100% sauce, centre of gravity at 19 mm | All but the TT-02, which lifts its inside wheels | No |

USGT cars and FWD touring never rolled at either setting, and nor did the three formula cars, which are unchanged. The M-05, M-06, M-07 and M-08 are unchanged and all still roll at 100% sauce.

Quickest laps at x1.8 and a quarter of the tuck, 50% sauce:

| Car | Lap | Behind Touring Stock | At the club |
|---|---|---|---|
| Touring Stock: X4, A800R, MTC3, Mi9, BD12 | 10.70 to 10.75 s | | |
| Touring Stock: TT-02 with an open front diff | 10.43 s | quicker | |
| USGT, X4 | 11.16 s | 4% | 8% |
| FWD touring | 10.89 s | 1% | 12% |
| Formula 1, X1 | 13.35 s | 24% | 11% |
| M-07, 24T | 13.08 s | 22% | 24% |

What it does not fix, or makes worse:

- **Formula 1 would be too slow.** It keeps its present grip, so it falls from 1% behind to 24%. Its tires need the same look.
- **FWD touring is far too quick.** It runs the USGT tire, so grip won't separate them; its chassis numbers have never been checked.
- **The TT-02 is the quickest touring car,** which is not believable. It came from the open front diff it had during the trial. With the front locked, as in the kit, and no anti-roll bars it laps in 10.77 s, level with the rest.
- The remaining Mini gap could equally be Mini tires with the wrong grip, driver skill or the layout.

## Setup comparisons at that level

| Change | Result |
|---|---|
| X4 springs white/white instead of red/yellow | 0.07 s slower at 50% sauce, 0.12 s at 100%. Neither rolls |
| BD12 steering lock 25 degrees instead of 29 | 0.10 s quicker (0.03 s quicker at today's grip). No spins with either |
| X4 centre of gravity 19 mm instead of 17.2 | 0.14 s quicker at 50% sauce, 0.20 s at 100%. Does not roll |

Formula 1, at today's grip:

| X1 change | Result |
|---|---|
| Gearing 3.08 (26T) instead of 2.42 (33T) | 13.34 s against 13.35 s, no real difference |
| Diff oil 300,000 cSt instead of 5,000 | 14.12 s, 0.8 s slower |
| Diff oil 500,000 cSt | 14.36 s, 1.0 s slower. Owners of the older X1 found thick oil quicker, so the sim disagrees with them |

Differences under about 0.1 s are within what the scripted driver's line changes can cause.

## What would settle it

A timed circle at the club with a touring car and a Mini, both sauced as usual: mark a 1.6 m radius, drive it as fast as the car holds, and time 10 laps. Today's sim predicts about 22 s for touring and 20 s for the M-07. The suggested setting predicts about 18 s for touring.

    godot --headless --path . -s tools/grip_test.gd -- class=touring_stock chassis=x4 grip=1.8 tuck=0.25
