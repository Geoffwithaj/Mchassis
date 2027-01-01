# Driver AI thread notes

Covers computer drivers and racing lines: `src/race/`, `data/race_lines.json`, `tools/make_race_lines.gd`, `tools/race_test.gd`. All of it is on `claude/awesome-albattani-g6wexd-race`, not on the main branch.

## Now (January 1, 2027)

- **Parked by the owner.** No new work until they say so. Step 1 is done and pushed: drivers that lap all nine tracks by themselves, and a main menu whose Race page can't start a race yet. Figures and pictures: `docs/computer-drivers.md` on `-race`.
- **When it resumes, in this order:** measure five cars on the owner's phone; car contact as its own test, before refining how the drivers think ("it's a whole other behavior to consider"); then grid start, race clock, positions, results.
- **The goal:** five cars, five minutes. Later perhaps made-up drivers with a style each, and a ghost of your own best lap.
- **The drivers need an easier level.** Today's roughest is too quick for a beginner opponent. Don't just stretch the scale: at the rough end F1 cars already spin all the time. Likely better: let easy drivers also aim for less of the car's grip (`get_corner_g`) and brake earlier, and say so in the notes, since step 1 gave nobody a lower speed target.
- Physics changes alter these results. Run the level tests again after one.

## Setup

- Godot 4.3, imported once after cloning. No display needed.
- `godot --headless --path . -s tools/race_test.gd -- class=modern_mini chassis=m07 track=carcar_a skill=1,0.5,0`. Five minutes of driving takes about 15 to 30 s for each car. `together=5` puts five on track at once, `lost=40` drops a car anywhere 40 times, `where=1` lists where boards were hit.
- On `-race`, `tools/race_levels.sh <godot>` runs 17 car and track pairs at five levels plus six five-car runs, about 10 minutes, for the tables in `docs/computer-drivers.md`.
- `tools/make_race_lines.gd` after any layout change (a minute or two; `track=<id>` for one).
- `tools/menu_check.gd` walks the main menu with a simulated pad.

## How a driver works

- `RaceLine` holds the line, its bends and the room to each side. Lines are shaped for the gentlest bends with clearance to the walls, offline.
- `ComputerDriver.drive(car, others, dt)` gives steering, throttle, brake and reverse, as a player's controls. It plans speeds from the car's own grip, downforce, weight and motor, so any car and setup works without tuning.
- It steers for a point further along the line, lifts when the tail slides, backs out when stuck, and moves sideways or waits for a slower car.
- `skill` 1 to 0 sets one thing, roughness: time between looks at the car, misjudged braking and turn-in for each corner, and turning the wheel too far. After a spin or roll a driver takes it easier for a while (`_trust`).
- `RaceCar` adds the car, lap clock and marshal. All cars share one track; a few per-car values of the track are saved and put back around each step, so cars must be stepped one after another, not in threads.

## Decisions and dead ends

- 2027-01-01: The owner: "smoother is always faster, board bashers are almost always slower." So skill and smoothness are one thing, and rough drivers lose time through their mistakes.
- 2027-01-01: **Privacy:** nothing from real people. No names, no one's lap times, no figures copied from one person's results. Levels may follow general patterns only.
- 2027-01-01: Jams in real races are traffic, not mistakes. Let them happen by themselves once cars can touch.
- 2027-01-01: A first version of skill fell off a cliff near 0: drivers looked away too long and crashed. Roughness is now even from 1 to 0, with shorter gaps and less snatching.
- 2027-01-01: Rear-drive cars needed a limit on throttle and brake while cornering, loosened for rough drivers, because they spin under power.
- 2027-01-01: The line maker was too slow at first because it tested every wall at every point. It now tests only those nearby.
- 2027-01-01: Simpler physics for the other cars isn't built. Five full cars cost about 3 ms a frame on the test machine. Decide after measuring a phone.
- **Known weak:** without contact cars overlap for 2 to 15 s in five minutes; the car being passed makes no room; rough F1 drivers are 30 to 45% off the pace; the M-05 and M-06 middle levels are nearly tied because a few rolls decide it; the best drivers still brush boards in touring cars.
- Nobody has raced or watched them by hand. All of this is from scripts.
- Step 2 was guessed at 3 to 5 points of the weekly usage limit; contact is the uncertain part. Step 1 took about 2.
