# Mini tire balance study

December 31, 2026. **Trial only; no tire has been changed.** Follows `docs/end-swap.md`. The question: does one believable change to the Mini tires explain how the owner and others describe all four cars?

**Answer: partly.** One change makes the M-07 turn clearly better, helps the M-08 let go when you're greedy, and keeps the rolling order. It doesn't make the M-05 swap ends or the M-06 less forgiving than the M-08.

## The change

1. **Glue: stop taking 6% grip and 12% bite off the front tires all the time.** Glue stiffens the outer sidewall, so it should matter when the tire leans on that edge. The sim takes the loss everywhere, even going straight. A dry outer edge from part-width sauce then takes off more, so part of the loss is probably counted twice. Glue still cuts the sidewall digging in, as now.
2. **Front and rear tires lose less grip in a big slide** (curve shape x0.8, both ends, because it's the same rubber).
3. **3% less grip overall**, so lap times and rolling stay where they were.

None of the numbers is measured. Step 3 is only there to balance the first two.

## Results

50% sauce, M-07 and M-08 on 24T, with the new diff oil and anti-roll bar (2feaa8c). The trial laps, and the M-06's figures, include the M-06's estimated 38% front weight, which made no useful difference.

| | Today | Trial |
|---|---|---|
| M-07 U-turn from 4.5 m/s, 50% / 100% throttle | 3.8 / 5.3 m | 3.1 / 4.0 m |
| M-08 spins from, own width | never | 100% throttle |
| M-08 spins from, Full width | 100% | 30% |
| M-08 saved by lifting or steering, both widths | lifting only (Full) | yes |
| M-06 spins from, own width / Full | never / never | never / 30% |
| M-06 saved by lifting or steering, Full | no slide | yes |
| M-05 slide, 8.5 m/s, steering thrown on, half width | 2° | 7° |
| M-05 the same with sauce not working | 3° | 12° |
| Steady roll at Full width, M-05 / M-06 / M-07 / M-08 | 60 / 60 / 80 / 80% sauce | 60 / 70 / 70 / 80% |
| Laps, M-05 / M-06 / M-07 / M-08 | 13.44 / 14.18 / 13.43 / 13.66 s | 13.30 / 14.21 / 13.24 / 13.54 s |
| M-07 behind the X4 (10.75 s), club 24% | 25% | 23% |
| M-08 behind the M-07 | 1.7% | 2.3% |

## Against the descriptions

| Description | Trial |
|---|---|
| M-07 doesn't want to turn | **Better.** Its half turn is 18 to 25% tighter on throttle |
| M-08 lets go when you're greedy | **Better.** Spins at full throttle at its own width, and can be saved |
| M-05 pushes, sometimes swaps ends, sauce matters | **Partly.** The tail moves three to four times as far, more so without sauce, but never swaps ends |
| M-06 much less forgiving than the M-08 | **No.** Still the calmer of the two at normal width |
| M-05 and M-06 roll more easily than the M-07 and M-08 | **Weaker.** The M-06 and M-07 now tie at 70% |

**Watch for:** with the full front width sauced, throwing the steering on at 8.5 m/s now rolls the M-05 at 50% sauce. Today it doesn't at full steering.

## Also tried

| Change | Result |
|---|---|
| Glue loss removed alone | M-07 3.4 / 4.8 m; every Mini rolls 10 to 20% sooner |
| Front holds on in a slide, alone | M-07 3.6 / 4.6 m; otherwise little |
| Both, without the 3% | M-07 2.9 / 3.5 m, but rolls from 40 / 50 / 60 / 70% |
| Rear sauce works half as well | No help to the M-07. M-06 and M-08 let go sooner. With no working rear sauce the M-05 slides 58° at full sauce, but no Mini rolls |
| Tires lose more grip under load (0.2 or 0.3, from 0.1) | M-07 pushes more, and rolling nearly disappears |
| M-06 at 38% front weight | No less forgiving |
| Sidewall digs in 15 or 30% less | Delays rolling, but the M-07 turns less |

Front width and the sidewall digging in are not counted twice: width changes grip by the share of load on the sauced part, and digging in adds a rolling force without taking grip.

## Limits

About 25 mixes were tried, only on Minis, on flat carpet. Only the 60D S-Grip was used. Nobody has driven it. The glue change is in the shared tire model, so it must be limited to the Minis or the other classes rechecked.
