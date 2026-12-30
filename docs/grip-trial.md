# Touring tire grip trial

December 30, 2026. A trial only: **no car or tire numbers have been changed.** It asks how much grip touring tires would need for the cars to compare with each other the way they do in `club-lap-times.md`.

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
| **2.1 g** | **x1.6** | **x0.5** | **10.87 s** | **20%** | **6%** | **4%** | pushes / pushes / pushes |
| 2.5 g | x1.73 | x0.5 | 10.44 s | 25% | 7% | 5% | pushes / pushes / **rolls** |
| 3.0 g | x2.13 | x0.25 | 9.86 s | 33% | 7% | 5% | pushes / pushes / lifts |

- **Touring never becomes power-limited in this range.** At the top of it, 5% more grip still cuts the lap by 2.7%, which is what pure cornering speed would give. Full throttle rises from 38% of the lap to 75%.
- **Spool:** a 10,000 cSt front diff in place of the spool gives 1.47 g instead of 1.34 g today, and 2.33 g instead of 2.06 g at the 2.1 g level. Whether a real spool costs that much is not known.
- **Centre of gravity at 19 mm**, at the 2.1 g level: the X4 still pushes at 0 and 50% sauce in the steady corner, and rolls at 100%. At the 2.5 g level it also rolls at 50%.
- **Throttle in a corner** at the 2.1 g level: opening it fully rolls the X4 at 100% sauce, and the TT-02 (higher centre of gravity) at 50%. The X4 is fine at 50%.
- **Nothing else broke:** full braking stays straight and stable, the chassis doesn't bottom out except while rolling, and time steps four times finer give the same g within 0.02 below the rolling point.
- The M-07, M-05 and X1 were rerun and lap as before.

## Suggestion

**2.1 g: grip x1.6 (1.02 to 1.63) and half the tuck (0.96 to 0.48)**, with USGT scaled the same way. It is well under the 2.8 g asphalt figure, stays controllable at normal sauce, and closes most of the Mini gap. 2.5 g fits the Mini gap better but sits close to rolling.

It doesn't explain everything. The FWD car stays about 4% behind against a real 12%. It runs the USGT tire, so tire grip won't separate them; its chassis numbers have never been checked. The remaining Mini gap could equally be Mini tires with too much or too little grip, driver skill, or the layout.

## What would settle it

A timed circle at the club with a touring car and a Mini, both sauced as usual: mark a 1.6 m radius, drive it as fast as the car holds, and time 10 laps. Today's sim predicts about 22 s for touring and 20 s for the M-07. The suggested setting predicts about 18 s for touring.

    godot --headless --path . -s tools/grip_test.gd -- class=touring_stock chassis=x4 grip=1.6 tuck=0.5
