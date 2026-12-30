# Does chassis flex matter? (trial, December 30, 2026)

**Short answer: not enough to add now.** At kit settings a twisting chassis drives almost the same as a rigid one. On touring cars it takes away a little grip and makes them push slightly more, and a small change in front/rear roll stiffness does nearly the same. Its one separate effect is that springs and bars do less on a soft chassis.

This branch is a trial. With `torsion_nm_per_rad = 0`, the default, every reference lap is identical to the main version.

## The model
The front and rear ends can roll by different amounts, joined by one twist spring with 5% damping. The twist moves the wheels up and down and leans the tires. It is solved with implicit stepping, so any stiffness is stable: at 100,000 N·m/rad it matches the rigid car. It adds about 2 microseconds to a 48 to 50 microsecond step here (4%). Not timed on a phone.

It covers twist only. It leaves out the chassis bending along its length and the front end moving sideways, which owners may also call flex.

## How stiff is a real chassis?
Nobody publishes this, so these are rough calculations from thickness and shape, not measurements.

| Chassis | Estimate, N·m/rad | Why |
|---|---|---|
| 2.2 mm carbon lower deck alone | about 10 | flat plate, 90 mm wide, 180 mm free length |
| 2 mm aluminium lower deck alone | about 35 | same, stiffer material in twist |
| Either with a top deck | perhaps 30 to 200 | the two decks brace each other; screws and cuts decide how much |
| Plastic tub | 2 to 1,000 | open channel at one end, fully closed box at the other; real tubs are in between |

For scale, 20 N·m/rad means one degree of twist from about 0.35 N·m. Tested: rigid, 200, 60 and 20.

## Results (50% sauce)
"Matched" is a rigid car whose roll stiffness was moved front to rear until it had the same steady load split as the flexible one.

| | X4 rigid | X4 at 60 | X4 at 20 | Matched to 60 / 20 |
|---|---|---|---|---|
| Most grip, 5 m/s | 2.02 g | 1.94 g | 1.89 g | 1.91 / 1.86 g |
| Push at 4.5 m/s | 3.97° | 4.14° | 4.36° | 4.14 / 4.36° |
| Peak slide, quick left-right | 4.4° | 4.3° | 4.2° | 4.2 / 3.7° |
| Lap | 10.88 s | 10.91 s | 10.96 s | not run |

- **A800R, Mi9, BD12:** the same as the X4, because the sim's versions of these cars are nearly the same.
- **M-07 and M-05:** peak grip within 0.01 g and laps within 0.02 s, even at 20. They roll at the same sauce level as before (M-05 60%, M-07 80%, in 10% steps). Twist does not explain the M-05's rolling.
- **X1:** no difference, because the soft rear pod already separates front from rear.
- **Quick steering, lift-off and curbs:** after matching, the touring cars' turning rate differs from the rigid car by 0.1 to 1.6% on average, with moments up to about 8%. The M-05 near its rolling point can differ more for a moment.

**Setup changes** (bar 20% softer to 20% stiffer, change in push):

| | Rigid | 200 | 60 | 20 |
|---|---|---|---|---|
| X4 front bar | 0.24° | 0.24° | 0.24° | 0.22° |
| X4 rear bar | 0.17° | 0.16° | 0.14° | 0.10° |
| M-07 front bar | 0.33° | 0.31° | 0.27° | 0.21° |
| M-07 rear bar | 0.35° | 0.33° | 0.28° | 0.21° |

So at 20 most bar changes do about a third less, and at 60 up to a fifth less. That is the part a front/rear roll stiffness change cannot copy, though making each car's bars weaker in the data would.

## Recommendation
Leave it out. Give each car its character with front/rear roll stiffness, bars and tire balance. As a guide, 75 N/m moved from the rear bar to the front copies a 60 N·m/rad touring chassis, and 168 N/m copies 20. Come back to this if top deck screws or cuts are wanted as a setup choice.

No one has compared these by hand. "Too small to feel" is a judgement from the numbers.

To repeat: `tools/flex_test.gd -- touring_stock x4`, and `flex=60` in `tools/pace_test.gd`.
