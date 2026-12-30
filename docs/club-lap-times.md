# Club lap times

Real CARCAR results to check the sim against. Source: the club's public results at https://carcarcalgary.liverc.com/events/, A-mains from 18 events, October 9 to December 27, 2026. No driver names are kept here.

## All classes on one track

ATS Calgary, December 11, 2026. Every class ran the same layout that weekend, so this is the best comparison between classes.

| Class | Winner, average lap | Winner, best 10 laps | Middle of the field, best 10 laps |
|---|---|---|---|
| Touring Stock | 9.63 s | 9.48 s | 9.74 s |
| Scale Spec | 10.31 s | 10.18 s | 10.18 s |
| Formula 1 | 10.77 s | 10.64 s | 10.97 s |
| Touring FWD | 10.90 s | 10.59 s | 10.75 s |
| Mini | 11.88 s | 11.74 s | 12.01 s |

## Pace compared with Touring Stock

From the winner's best 10 laps, averaged over events where both classes ran.

| Class | Slower than Touring Stock by | Events |
|---|---|---|
| Scale Spec | 8% | 2 |
| Formula 1 | 11% | 4 |
| Touring FWD | 12% | 2 |
| Mini | 24% | 1 |

Mini against Scale Spec is better covered: 15% slower over 8 events, which also works out at about 24% behind Touring Stock.

## Reading these

- **Use the gaps, not the seconds.** The layout changes during the season (Touring Stock winners averaged from 9.5 to 10.9 s), and it isn't known whether any event used the layout in the sim.
- **Ignore single fastest laps.** A few are impossible, such as 6.08 s for a Euro Truck, and are probably timing errors. The best 10 laps are steadier.
- The results mostly say "Mini" without separating Modern from Vintage, and don't say which chassis anyone ran.
- The gaps include driver skill, since different people race each class.

## The sim beside the real gaps

Each car's own fastest clean lap from `tools/pace_test.gd` (sauce 50%, best gearing tried, 84 x 36 ft layout). Measured before any tuning to these results. Differences under about 1% mean nothing.

| Car | Sim lap | Behind Touring Stock, sim | Behind Touring Stock, real |
|---|---|---|---|
| Touring Stock, X4 | 13.27 s | | |
| Scale Spec, X4 | 13.91 s | 5% | 8% |
| Formula 1, X1 | 13.35 s | 1% | 11% |
| Touring FWD | 13.78 s | 4% | 12% |
| Modern Mini, M-07, 24T | 13.08 s | **1% ahead** | 24% |
| Vintage Mini, M-05, 20T | 13.24 s | level | 24% |

The real results don't separate the two Mini classes, so both are set beside the same 24%.

The cars cause this, not the test driver. In a steady 5 m/s corner with no driver involved, the M-07 holds 1.55 g and the X4 1.33 g.

- The touring tire's grip number (1.02) is an estimate, and almost the same as the Mini tire's (1.04).
- The touring car's locked front axle (spool) costs it about 8% in that corner. Glued front sidewalls cost it about 10%, but the Minis have those too.
- Gearing makes almost no difference to touring lap times here.

What if: with 15% more tire grip the X4 laps in 12.31 s, and with 30% more, 11.46 s. With 25% less, the M-07 laps in 14.97 s.

The other Minis' own fastest laps, on 20T or the MG EVO's 28/80: Modern: M-07 and Yeah Racing conversion 13.25 s, MG EVO 13.24 s, M-08 13.86 s. Vintage: MG EVO 13.12 s, Yeah Racing conversion 13.13 s, M-05 13.24 s, M-03 13.35 s, M-06 13.77 s, M-04 13.80 s. The rear-drive Minis come out 4-5% slower than the front-drive ones. That may partly be the test driver, which steers every car the same way.
