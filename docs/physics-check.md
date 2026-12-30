# Physics check: matching tire forces

December 30, 2026. **On a trial copy only** (`claude/awesome-albattani-g6wexd-forces`). No tire or car numbers were changed.

## What was wrong

- **The car and its wheels felt different tire forces.** The car was pushed with one force and its wheels were slowed by another. The difference was a push from nowhere: up to 0.5 N in a steady corner with the throttle shut. It was worst where wheels are tied together by belts or a spool.
- **At walking pace the tire force overshot within one 2 ms step.** Cars buzzed. On carpet the X4 and the F1 cars never coasted to a stop, and an F1 car crept away from a standstill by itself.

## The fix

- Wheels, diffs, belts, motor and the tires' push are solved together for the end of each step, and the car is pushed with exactly the force its wheels felt.
- Below about walking pace, tire force builds up over a few millimetres of rolling.
- Cost: 2-3% more time per frame.

## How it was checked

| Check | Before | After |
|---|---|---|
| Unexplained push in a corner, M-07 / M-05 / X4 / X1 | 0.24 / 0.16 / -0.49 / 0.07 N | 0.000 N for all |
| Coast, brake, stay parked, reverse (72 car and surface pairs) | 40 wrong | 0 wrong |
| Cars driven into every wall, 6 tracks x 4 cars | 0 stayed caught | 0 stayed caught in about 12,850 tries |

Speed after 3 s of half steering from 5 m/s, in m/s. "Fine step" is the old method at a 20 times smaller step.

| Car | Quarter throttle: before | after | fine step | Throttle shut: before | after | fine step |
|---|---|---|---|---|---|---|
| M-07 | 5.17 | 5.03 | 5.01 | 1.41 | 1.89 | 1.83 |
| M-05 | 5.54 | 5.31 | 5.29 | 1.82 | 2.18 | 2.13 |
| X4 | 3.96 | 4.73 | 4.62 | 2.56 | 0.10 | 1.22 |
| X1 | 4.82 | 4.82 | 4.79 | 2.57 | 2.73 | 2.68 |

For the X4 with the throttle shut the old method is still wrong at the fine step. The new one gives 0.10 at the normal step and 0.09 at the fine step, and the separate model below agrees.

**A separate model** (`tools/check_model.py`): a simpler car in Python with an off-the-shelf solver, sharing no code with the sim.

| | Separate model | Sim before | Sim after |
|---|---|---|---|
| X4, quarter throttle in a corner, 3 s | 4.52 m/s | 3.87 | 4.72 |
| X4, throttle shut in a corner, 3 s | 0.08 m/s | 2.42 | 0.08 |
| X4, full throttle from rest, 0.5 s | 4.35 m/s | 5.14 | 4.20 |
| X4, full steering at 4 m/s | 1.83 g | 1.81 | 1.77 |
| M-07, quarter throttle in a corner, 3 s | 4.75 m/s | 5.13 | 4.94 |
| M-07, throttle shut in a corner, 3 s | 1.77 m/s | 1.37 | 1.90 |
| M-07, full throttle from rest, 0.5 s | 3.04 m/s | 2.98 | 3.06 |
| M-07, full steering at 4 m/s | 1.52 g | 1.46 | 1.45 |

It uses the sim's tire curve and car data, so it checks the solving and not whether those numbers are right. The 1-7% that is left is expected: it has no springs moving, body roll or sidewall effects. No other solving fault showed up.

## Each class, before and after

Fastest clean lap (`tools/pace_test.gd`), and steady corner (`tools/character_test.gd`). Sauce 50%. Lap differences under about 1% mean nothing.

| Class, car | Lap | Held g | Push | Slower than Touring Stock | Club |
|---|---|---|---|---|---|
| Touring Stock, X4 | 10.84 → 10.75 s | 2.05 → 2.03 | 3.6 → 3.3° | | |
| Touring Stock, BD12 | 10.84 → 10.74 s | 2.05 → 2.04 | 3.6 → 3.3° | | |
| Scale Spec (USGT), X4 | 11.68 → 11.63 s | 1.76 → 1.77 | 4.2 → 4.0° | 8% → 8% | 8% |
| Scale Spec (USGT), TT-02SR | 11.79 → 11.82 s | 1.78 → 1.78 | 4.1 → 4.0° | 9% → 10% | 8% |
| Formula 1, X1 | 12.05 → 12.06 s | 1.85 → 1.86 | 0.9 → 0.8° | 11% → 12% | 11% |
| Formula 1, F104 | 12.15 → 12.14 s | 1.84 → 1.85 | 1.0 → 0.8° | 12% → 13% | 11% |
| Touring FWD | 11.46 → 11.46 s | 1.97 → 1.96 | 4.6 → 4.2° | 6% → 7% | 12% |
| Modern Mini, M-07, 24T | 13.33 → 13.34 s | 1.49 → 1.48 | 3.7 → 3.6° | 23% → 24% | 24% |
| Modern Mini, M-08 | 14.22 → 14.25 s | 1.30 → 1.30 | 1.6 → 1.6° | 31% → 33% | 24% |
| Vintage Mini, M-05, 20T | 13.42 → 13.44 s | 1.47 → 1.46 | 3.9 → 3.9° | 24% → 25% | 24% |
| Vintage Mini, M-06 | 14.14 → 14.18 s | 1.30 → 1.30 | 1.6 → 1.6° | 30% → 32% | 24% |

- **Where Minis roll:** unchanged. With the full front width sauced, the M-05 rolls from 60% sauce and the M-07 from 80%.
- **Formula 1 spin:** unchanged. Holds at half throttle in a corner, spins at 60%.
- **What a driver should notice:** touring cars leave the line about 18% slower in the first half second, pull harder through corners on part throttle, scrub off much more speed with the throttle shut, and need reverse more often after hitting a wall nose first (47% of hits on the CARCAR layouts, from 26%). Front-wheel-drive Minis almost never need reverse now (2%, from 18%), and carry a little more speed into corners.

## Two reports from the driver: "doesn't want to turn" and "easy to make trade ends"

Both measured with `tools/turn_test.gd` on flat carpet, sauce 50% unless noted. Neither is caused by the force mismatch, so the fix does not cure them.

**The M-07 pushing.** Width of a half turn entered at 4.5 m/s with 70% steering:

| Car (front sauce width) | Throttle 0: before → after | 25% | 50% | 100% |
|---|---|---|---|---|
| M-07 (half) | 1.5 m → stops first | 2.8 → 2.7 m | 3.7 → 3.6 m | 5.0 → 5.0 m |
| M-07 (full) | 1.5 m → stops first | 2.6 → 2.6 m | 3.4 → 3.3 m | 4.7 → 4.7 m |
| M-05 (half) | 1.6 m → stops first | 3.0 → 3.0 m | 4.1 → 4.0 m | 5.8 → 5.8 m |
| M-05 (full) | 1.5 m → stops first | 3.1 → 2.9 m | 3.8 → 3.7 m | 5.3 → 5.3 m |
| X4 (3/4) | 2.0 → 1.9 m | 2.1 → 2.2 m | 2.3 → 2.4 m | 3.0 → 3.1 m |

- The mismatch was worth 0.2 m at most. The separate model gives the same widths within 0.3 m under power (M-07, full width: 2.4 / 3.2 / 4.6 m), so the push comes from the car and tire numbers.
- Front grip decides it. With 20% more front grip, the half-width M-07 turns in 2.1 / 2.0 / 3.4 m. With 20% less rear grip: 2.5 / 3.2 / 4.8 m.
- Front-wheel drive alone is not the reason: the same M-07 with all four wheels driven needs 3.0 / 4.1 / 5.9 m.

**The M-05 swapping ends.** Steering thrown on at 6 and 8.5 m/s (its top speed is 8.9), at 40 to 100%, with the throttle shut, at half, half then lifted, half brake, and a flick. Sauce 0, 50 and 100%, full width.

| Car | Before | After |
|---|---|---|
| M-05 | never spins | never spins |
| M-07 | never spins | never spins |

At 80 to 100% steering the rear tires reach 4° of slide or less, and they grip most at about 9.5°. The one exception is the M-05 at full sauce, 80% steering, 6 m/s and a lift: 39° before, 15° after. With more sauce or less steering the cars roll instead. The separate model stays under 6° too. It cannot roll.

What holds the M-05's rear, biggest first (each changed alone, 50% sauce, 80 to 100% steering):

| Change | Effect |
|---|---|
| Rear grip 10% / 20% / 25% lower | 6° / 9 to 81° / spins at half throttle at every steering amount |
| Front grip 10% to 30% higher | Rolls, does not spin |
| Grip falling off less past the peak | 11° at most, or rolls |
| No rear toe-in | 6° at most |
| Weight balance 50 to 60% front, rear anti-roll, drag brake, yaw inertia 30% either way, servo twice as fast, taller car | 1° or less |

**It also has the steering the wrong way round.** The real M-05 swapped ends at full steering and stopped when the steering was turned down a little. In the sim, less steering makes the tail slide *more*: at 28° of lock the front tires are far past the angle where they grip best, so full steering gives up front grip. No single change tried here, nor any mix of less rear grip with less lock or a front tire that peaks later, gave the real car's pattern.

**What would need work, for the cars thread:** rear grip against front grip on the Minis first, then how much grip the front tires keep at large steering angles. More front grip alone cures the M-07's push but makes the M-05 roll. The car's real steering lock and tires would help: the lock used here is a guess.

## Retuning

Nothing needs it because of this change. The Minis need it for the two reports above. Touring FWD (7% against the club's 12%) was already too quick.

## Other open-source models

No code was copied.

- **Project Chrono, TMeasy tire** (BSD 3-clause): at low speed it switches from its normal tire to a springy-bristle friction model. Ours does the same job by letting force build up as the tire rolls, and needs no extra stored values per tire.
- **f1tenth_gym** (MIT): below 0.5 m/s it switches to a car with no tire slip at all. That is simpler, but a car with wheelspin or on a kerb would behave wrongly.
- **Zhan et al., arXiv 2411.17334**: treats the low-speed problem as one of numerical stability too, for a simpler model without separate wheels. Only the summary was read.
- TUM Open-Car-Dynamics and the ETH paper were not looked at.
- PyChrono was not installed: it is a 469 MB package that also needs NVIDIA graphics libraries.
