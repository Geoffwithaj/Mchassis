# Driver AI thread notes

Covers computer drivers and racing lines: `src/race/`, `data/race_lines.json`, `tools/make_race_lines.gd`, `tools/race_test.gd`. All of it is on `claude/awesome-albattani-g6wexd-race`, not on the main branch.

## Now (January 1, 2027)

- **Races can be run from the menu** (version 2.5-trial, on `-race`, not merged or released): car contact, grid, countdown, race clock, positions, pause, results, five levels of driver. The owner raced it on Windows: knocks "decent", frame rate flawless, fun and close. Round 2 adds sound for the other cars, a bump sound, easier levels below the top one, saved cars on the Race page and prompt starts. Waiting for their next drive.
- **A race meeting can be run** ("Race Meeting" on the home page): 12 drivers, three rounds of 3 minutes in two heats, A and B mains of 5 minutes, overall results. Nobody has played it yet. Single races stay as they were.
- The owner resumed races: "Let's build contact first. I'm more interested in running it on PC then optimizing it for mobile if needed [...] we don't need to worry so much about driver AI avoiding collisions because they do that anyway." So no avoidance work and no phone measurement for now.
- To save usage, the owner wants only Minis tested for now.
- **For the owner to judge:** loudness of the other cars and the bumps (nobody has heard them yet), the easier levels, the starts.
- **Not built:** dirt spray for the other cars, false starts, driving styles, ghost lap, a choice of level for a meeting, keeping a meeting after the game is closed. The owner wants no penalty for Reset (it puts the car back on the line, standing still).
- Physics changes alter these results. Run the tests below again after one.

## Setup

- Godot 4.3, imported once after cloning. No display needed.
- `godot --headless --path . -s tools/race_test.gd -- class=modern_mini chassis=m07 track=carcar_a skill=1,0.5,0`. Five minutes of driving takes about 15 to 30 s for each car. `together=5` puts five on track at once, `lost=40` drops a car anywhere 40 times, `where=1` lists where boards were hit.
- On `-race`, `tools/race_levels.sh <godot>` runs 17 car and track pairs at five levels plus six five-car runs, about 5 minutes, for the tables in `docs/computer-drivers.md`.
- `tools/make_race_lines.gd` after any layout change (a minute or two; `track=<id>` for one).
- `tools/contact_test.gd` (crashes with rules, `fps=`), `tools/race_rules_test.gd` (a whole race without a screen) and `tools/race_screen_check.gd` (a race through the real menus; `shots=<folder>` with `xvfb-run` and `--rendering-driver opengl3` saves pictures). Each ends with "all rules kept" or FAILED.
- `tools/meeting_test.gd` runs a meeting without a screen (`share=0.25` for short races, as a full one takes minutes; `drive=0` for an instant check of the rules), and `tools/meeting_screen_check.gd` one through the menus.
- `tools/menu_check.gd` walks the main menu with a simulated pad.

## How a driver works

- `RaceLine` holds the line, its bends and the room to each side. Lines are shaped for the gentlest bends with clearance to the walls, offline.
- `ComputerDriver.drive(car, others, dt)` gives steering, throttle, brake and reverse, as a player's controls. It plans speeds from the car's own grip, downforce, weight and motor, so any car and setup works without tuning.
- It steers for a point further along the line, lifts when the tail slides, backs out when stuck, and moves sideways or waits for a slower car.
- `skill` 1 to 0 mainly sets roughness: time between looks at the car, misjudged braking and turn-in for each corner, and turning the wheel too far. In rear-drive cars it also sets the limit on throttle and brake in corners, loosest for the best drivers (1.6 times at skill 1, 1.0 at 0). Only beginners, below 0, have a lower speed target. After a spin or roll a driver takes it easier for a while (`_trust`).
- `RaceCar` adds the car, lap clock and marshal. All cars share one track; `RaceCar.step` saves and puts back the track's `_lane_at`, and the solver works out the other per-car values (nearby walls, discs, edges, grip) again in each step. So each car's step must finish before the next begins: no threads, and no mixing cars inside the solver. Each car moves a whole frame, about 8 solver steps at 60 FPS, before the next one.
- `boldness` only shifts where a driver brakes. Its comment also says passing, but that was never written: fix the comment or use it in `_watch_others`.
- The car behind does all the avoiding. One being passed only holds its side once they overlap. Room is judged about 1.5 m ahead, and a car on its roof is treated as a slow one.
- The menu's background car uses the player's own setup at skill 0.85, and is dropped when the setup changes. A new one is made when the main menu opens again.

## How races and contact work

- `Race` is the grid, clock, order and results. `RaceField` moves all the cars, `CarContact` settles each touch. The player's car is a `RaceCar` without a driver; in `main.gd`, `_state`, `_solver` and `_lap_timer` are then that car's.
- Club rules: when the time is up, each car finishes its lap. Most laps wins, then the shortest time. Results freeze at the finish, though the cars drive on.
- Contact: boxes seen from above, with tilt, pushed by impulses at the height of the cars' centres. Cars more than 8.5 cm apart in height miss each other. The solver is untouched.
- Cars near each other move in 4 ms slices with a check after each. The rest take the whole frame.
- Rivals drive the class's other chassis with kit setups, in paints unlike the player's. A lap with a knock can't be a record.
- Two cars waiting for each other count as stuck after 1.7 s, and the marshal looks for a free spot.
- `RivalSound` is another car's motor, gears, tires and knocks; `CarSound` stays the player's. A bump with the player is played once, by `CarSound`.
- `SavedCars` (`src/car/`) holds any number of named setups in `user://saved_cars.json`. The single setup of earlier versions is taken over as "My saved car". The Race page offers the car as it is, saved cars of the class, and new ones.
- Skill below 0 is for beginners: nearly as rough as 0, at 72% of the planned speed at -1 and still less below that (to -2). Their pace also drifts from corner to corner, and below -0.4 they now and then stop looking for 0.5 to 1.3 s, which costs seconds. Levels are in `MainMenu.LEVELS`. At -1 they lap 15 to 25% slower than skill 0, except in F1, where they are level or quicker because they don't spin.

## How a meeting works

- `Meeting` (`src/race/meeting.gd`) holds the drivers, heats, ranking and mains. It makes a `Race` for each of the player's races. `main.gd` starts them and `MainMenu` shows the standings.
- The field is fixed, so the menu has no level for it: two at the front, four about 7 to 12% slower a lap, then 25% to about 65%. Heats are drawn so that both have quick and slow drivers. Grids go by the draw, then by the ranking.
- The race the player isn't in is worked out at once, lap by lap, from each car's planned lap, `PACE` (measured share of it for each skill, and the spread), and how the drivers in the player's race did against that. The same finishes the others off if the player goes on or retires early.
- Between heats the player can practice and change the setup. Another class is swapped back for the car last raced; track and surface are the meeting's.
- After a change to the drivers or the physics, measure `PACE` again: mean lap over the planned lap (`gaps / plan`), averaged over the M-05 on C, M-07 on A and M-06 on B.

## Decisions and dead ends

- 2027-01-01: The owner: "smoother is always faster, board bashers are almost always slower." So skill and smoothness are one thing, and rough drivers lose time through their mistakes.
- 2027-01-01: **Privacy:** nothing from real people. No names, no one's lap times, no figures copied from one person's results. Levels may follow general patterns only.
- 2027-01-01: Jams in real races are traffic, not mistakes. Let them happen by themselves once cars can touch.
- 2027-01-01: A first version of skill fell off a cliff near 0: drivers looked away too long and crashed. Roughness is now even from 1 to 0, with shorter gaps and less snatching.
- 2027-01-01: Rear-drive cars needed a limit on throttle and brake while cornering, because they spin under power. It is loosened for the best drivers, not the rough ones (an earlier note had this backwards).
- 2027-01-01: The line maker was too slow at first because it tested every wall at every point. It now tests only those nearby.
- 2027-01-01: Simpler physics for the other cars isn't built. Five full cars cost about 3 ms a frame on the test machine. Decide after measuring a phone.
- **Known weak:** the car being passed makes no room; rough F1 drivers are 30 to 45% off the pace, partly from spins and partly from their tighter throttle and brake limit (the split isn't measured); the M-05 and M-06 middle levels are nearly tied because a few rolls decide it, and the tables come from one driver a level, so close levels can swap with another seed (`seeds=`); the best drivers still brush boards in touring cars.
- The owner hasn't raced or watched them, and only still pictures of the menu have been checked. All of this is from scripts.
- Step 2 was guessed at 3 to 5 points of the weekly usage limit; contact is the uncertain part. Step 1 took about 2.
- 2027-01-01: Contact in twelve five-car races of 5 minutes, all classes: 6 to 41 knocks, no jams. About 3.6 ms a frame for five cars on the test machine, 99% under 8.
- 2027-01-01: The first results counted laps driven after the finish, and places flickered side by side. Both fixed; `race_rules_test.gd` checks them.
- 2027-01-01: The others seemed slow off the line. Their driving wasn't the cause: they had 0.17 to 0.53 s of reaction time, while a player can hold the throttle before GO. Now about 0.03 to 0.25 s by skill; they move 0.05 to 0.2 s after a car at full throttle.
- 2027-01-01: Levels below Front runners moved down at the owner's wish, about 3 to 7% in lap time for the M-05 and M-07, less for the middle levels of the M-06.
- 2027-01-01: Running the other heat for real is out. It takes minutes, and two races can't run in parallel threads: results differ, even after giving `drivetrain.gd`'s shared scratch arrays to each car in a throwaway copy.
- 2027-01-01: Beginners lapped too evenly (0.2 to 0.5 s). Being late on the brakes now and then hardly changed that; not looking for a moment did (about 0.6 to 3 s, uneven between tracks). The M-06 suffers most. The easiest levels moved up from -1.15 to -1.0 to keep their lap times.
