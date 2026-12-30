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

## Results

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
