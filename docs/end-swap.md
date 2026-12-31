# Why the sim's M-05 doesn't swap ends

December 30, 2026. Diagnosis only, on a trial branch. No car or tire numbers were changed.

**What the real M-05 did, in the owner's words:** "easy to make trade ends until I dialed back the steering", "on fast corners turning in hard", and sauce affected it.

**Target:** at top speed, full steering spins it, 80% mostly doesn't, and slow corners don't. It must still push when the sauce isn't working and roll from about 60% sauce with the full front width sauced.

**Result: no change tried does all of that.** The sim needs much too big a loss of rear grip before it spins, and it has the effect of steering backwards.

## What holds the rear, biggest first

How much rear grip the M-05 must lose before it spins at 8.5 m/s, full steering, 50% sauce on half the front width. A smaller number means it spins more easily. One change at a time:

| Change | Rear grip lost before a spin |
|---|---|
| Today | 28% |
| Front tires keep more grip at big angles (drop past the peak starts later and is smaller, curve shape x0.8) | 18% |
| Less steering lock, 16° instead of 28° | 22% |
| Front sauced full width | 24% |
| Sauce not working at all | 24% |
| Stiffer rear anti-roll bar | 24% |
| Front tires peak at a 50% larger angle | 24% |
| No rear toe-in | 26% |
| 53% front weight instead of 57% (owners' builds are 55 to 58%) | 26% |
| Rear side force that takes 10 cm of rolling to build up | 26% |
| Yaw inertia 30% either way, faster servo, center of gravity 6 mm either way, drag brake, build-up over 3 cm | 28%, no change |

Every one of these spins came at half throttle held. Lifting off or shutting the throttle was never worse, so load leaving the rear on a lift isn't the missing piece.

**Can sauce alone do it?** No. Sauce adds up to 19% grip in the sim. If it works on the fronts but not at all on the rears, the rears are 9% down at the usual 50%, and 16% down at 100%. That is short of 28%, or 24% with the full front width sauced. If the front tires also kept more grip at big angles, 14% would be enough at full width, which worn-off rear sauce could explain.

## Can it spin at full steering only?

1,280 mixes were tried: overall grip, rear against front grip, steering lock, front peak angle and front fade. **12 gave the pattern.** All needed 12 to 24% less rear grip than front, front tires that hold on at big angles, and nearly all needed 16 to 20° of lock.

All 12 fail elsewhere:

- The M-05 no longer rolls at full width, even at 100% sauce.
- The M-07 pushes more. Its half-throttle U-turn grows from 3.6 m to between 5.2 and 7.9 m, partly because of the smaller lock.

## The closest believable change

Rear grip 10% lower, and front tires that lose less grip at big angles (curve shape x0.8), on both cars:

| | Today | With it |
|---|---|---|
| M-07 U-turn, half width, throttle 25 / 50 / 100% | 2.7 / 3.6 / 5.0 m | 2.7 / 3.2 / 4.3 m |
| M-07 U-turn, full width | 2.6 / 3.3 / 4.7 m | 2.5 / 1.9 / 2.1 m |
| M-05, sauce not working | never spins | spins at 60% steering, and in slow corners |
| M-05, half width, 50% sauce | never spins | never spins |
| M-05, full width, 50% sauce | never spins | spins at 60 to 80% steering, and in slow corners |
| M-05 rolls at full width from | 60% sauce | 100% sauce |

It makes the M-05 able to spin, makes sauce matter, and helps the M-07 turn. It gets the steering effect and the slow corners wrong, and mostly loses the traction roll. **Not recommended as it stands.** Laps were not run.

The front part alone, with rear grip unchanged, is the gentlest step: the M-07's half-width U-turn becomes 2.8 / 3.5 / 4.5 m, and the M-05 rolls from 70% instead of 60%. It doesn't let the M-05 spin.

## What would settle it

Everything here rests on the tire curve and the 28° lock, which have no source. From the real M-05, most useful first:

1. Which way sauce changed it: did it swap ends more with fresh sauce, or as it wore off? Were front and rear sauced alike?
2. The tires front and rear.
3. Throttle on, off or just lifted when it swapped.
4. The front wheels' angle at full steering, before and after it was dialed back.

To repeat: `tools/turn_test.gd -- class=vintage_mini chassis=m05 width=1 sauce=0.5 rear=0.9 fronthold=0.8`. The wider search used throwaway scripts.
