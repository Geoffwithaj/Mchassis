# Formula 1 rear end

How the pan-car rear works in the sim, where its numbers come from, and what it changes. The code is `_pod_loads()` in `src/physics/rc_physics_solver.gd`; the numbers are in `data/rear_pods.json`.

## What it models

A solid axle that stays square to the ground, in a pod that pitches and rolls against the chassis.

- **Link pod** (X1 '25, Icon 2): centre spring and shock for pitch; side springs and damper tubes for roll.
- **T-bar** (F104 Pro II): the plate bends for pitch and twists for roll, with friction plates and one centre shock. No side springs or tubes.

Not modelled: axle steer as the pod moves, caster jacking (caster only changes camber), and the pod moving separately from the ground (tires are treated as stiff vertically).

## Where the numbers come from

| Figure | Value | Source |
|---|---|---|
| X1 front, centre, side spring | C3.0, C2.5, C0.9 | **Reported** kit setup (centre given as 2.3 to 2.6), from a search summary; page not opened |
| Centre shock, side tubes | 550 and 15,000 cSt | As above |
| 1 C = 1 N/mm | | **Assumption**, in `SPRING_C_TO_N_PER_MM` |
| F104 track | 150 front, 145 rear | Reported |
| Pod pivot, heights, arms, mass, centre of gravity | see file | **Estimates** |
| T-bar stiffness | 1.7 twist, 1.9 bend N·m/rad | **Worked out** for an assumed 20 x 60 mm plate, 1.5 mm thick |
| F104 springs, oil and friction | see file | **Estimates** |
| Icon 2 | X1 values | **Assumed** |

## Results of the rear end alone

These are with the old tires.

Own fastest clean lap (`pace_test`) and steady 5 m/s corner at 60% steering, then opening the throttle (`spin_test`), sauce 50%.

| Car | Lap before | Lap after | Spins from, before | Spins from, after |
|---|---|---|---|---|
| X1 '25 | 13.35 s | 13.25 s | 100% throttle | 80% throttle |
| Icon 2 | 13.42 s | 13.26 s | 100% | 90% |
| F104 Pro II | 13.43 s | 13.30 s | never (5 degrees) | 80% |

- None rolls, even with sauce at 100%.
- At a time step ten times finer the slides match within 1 degree.
- With the sidewall effect off, the tires' load transfer matches the car's weight within about 3%.

## The guesses barely matter, except one

Changing any one pod estimate by roughly 20 to 100%, including the softer Xray springs (centre C1.7, side C0.5), moved cornering grip by under 2%, from 1.44 g. The car's own centre of gravity height moved it by up to 3.5%, and 9 degrees of caster by 3%.

What decides the spin is the **rear sidewall effect** (`sidewall_bite_factor`), which rolls a car as its sidewalls dig into the carpet. It was tuned to the Minis' tall tires, and nobody has checked it for F1 rubber. X1, largest slide:

| Rear sidewall effect | 60% | 70% | 80% | 90% | 100% throttle |
|---|---|---|---|---|---|
| Full (now) | 1° | 2° | spins | spins | spins |
| Half | 1° | 1° | 2° | spins | spins |
| None | 1° | 1° | 2° | 2° | spins |

## Grip trial (December 30, 2026)

**These tires are now in the car** (`data/tire_presets.json`: rear 1.12, front 1.18, sidewall effect 0). Later, with 3/4 of the front width sauced by default, both front compounds went up 2% (1.204 and 1.122) to keep the same spin throttle; the results here are from before that. The owner approved them. Balance and grip are chosen to match the owner's description and the club's lap times, not measured. The target is the owner's description: fast and grippy, but twitchy and easy to spin.

**The early spin above comes from the sidewall effect, not from anything sound.** With the effect off and enough grip to be quick (x1.35 or more, both ends), the X1 never spins on throttle: the front tires have 9% less grip than the rears (0.93 against 1.02), so the car always pushes first.

**Front-to-rear balance does it properly.** Slightly more grip at the front than the rear makes a light rear-drive car turn in sharply and spin on throttle, with no sidewall effect at all.

Final results, all three cars at every sauce level. None rolls.

| Car | Sauce | Holds at 5 m/s | Lap | Spins from (throttle, 2% steps) |
|---|---|---|---|---|
| X1 '25 | 0 / 50 / 100% | 1.70 / 1.85 / 1.99 g | 12.57 / 12.05 / 11.67 s | 54 / 58 / 64% |
| Icon 2 | 0 / 50 / 100% | 1.69 / 1.84 / 1.99 g | 12.56 / 12.01 / 11.61 s | 58 / 64 / 70% |
| F104 Pro II | 0 / 50 / 100% | 1.69 / 1.83 / 1.97 g | 12.62 / 12.15 / 11.68 s | 58 / 62 / 68% |

- The first notes said 70% at 50% sauce because only every 10% was tried.
- 12.05 s is 12% behind the X4's 10.72 s with the current touring tire. The club's gap is 11%.
- The F104 figures are with its 104T kit spur.
- Full or nearly full brake in a corner also spins the cars at 0% sauce, and the X1 at 50%.

Tire choices, X1 at 50% sauce, every 10% tried. Harder fronts or softer rears calm the car, as you would expect:

| Front | Rear | Holds | Spins from |
|---|---|---|---|
| Medium | Medium | 1.85 g | 60% |
| Hard (1.10) | Medium | 1.70 g | 90% |
| Medium | Soft (1.19) | 1.83 g | 90% |
| Hard | Soft | 1.69 g | never |

From the sweep: 20% more grip at the front spins from a half-lock flick at 7 m/s, which is probably too much. Thick diff oil (300,000 cSt) costs grip (1.65 against 1.84 g) and doesn't stop the spin.
