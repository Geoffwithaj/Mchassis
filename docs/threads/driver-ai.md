# Driver AI thread notes

Covers computer drivers and racing lines: `src/race/`, `data/race_lines.json`, `tools/make_race_lines.gd`, `tools/race_test.gd`. All of it is on `claude/awesome-albattani-g6wexd-race`, not on the main branch.

## Now (January 1, 2027)

- **Parked by the owner.** No new work until they say so. Step 1 is done and pushed: drivers that lap all nine tracks by themselves, and a main menu whose Race page can't start a race yet. Figures and pictures: `docs/computer-drivers.md` on `-race`.
- **When it resumes, in this order:** measure five cars on the owner's phone; car contact as its own test, before refining how the drivers think ("it's a whole other behavior to consider"); then grid start, race clock, positions, results.
- **The goal:** five cars, five minutes. Later perhaps made-up drivers with a style each, and a ghost of your own best lap.
- **The drivers need an easier level.** Today's roughest is too quick for a beginner opponent. Don't just stretch the scale: at the rough end F1 cars already spin all the time. Likely better: let easy drivers also aim for less of the car's grip (`get_corner_g`) and brake earlier, and say so in the notes, since step 1 gave nobody a lower speed target. Untested. Suggested for after contact, with the grid and results: contact changes lap times and passing, so it would be tuned twice otherwise.
- **Phone measurement:** nothing exists yet. It needs a trial app (through the coordinator) with five cars going round and the physics time and frame rate on screen. Measure drawing too: five drawn cars have never been timed. Suggested limits for five cars' physics and driving, a judgement only: fine under 5 ms a frame, look for savings from 5 to 8, fewer cars or simpler physics above 8. Judge by the slow frames, not the average.
- Physics changes alter these results. Run the level tests again after one.

## Setup

- Godot 4.3, imported once after cloning. No display needed.
- `godot --headless --path . -s tools/race_test.gd -- class=modern_mini chassis=m07 track=carcar_a skill=1,0.5,0`. Five minutes of driving takes about 15 to 30 s for each car. `together=5` puts five on track at once, `lost=40` drops a car anywhere 40 times, `where=1` lists where boards were hit.
- On `-race`, `tools/race_levels.sh <godot>` runs 17 car and track pairs at five levels plus six five-car runs, about 5 minutes, for the tables in `docs/computer-drivers.md`.
- `tools/make_race_lines.gd` after any layout change (a minute or two; `track=<id>` for one).
- `tools/menu_check.gd` walks the main menu with a simulated pad.

## How a driver works

- `RaceLine` holds the line, its bends and the room to each side. Lines are shaped for the gentlest bends with clearance to the walls, offline.
- `ComputerDriver.drive(car, others, dt)` gives steering, throttle, brake and reverse, as a player's controls. It plans speeds from the car's own grip, downforce, weight and motor, so any car and setup works without tuning.
- It steers for a point further along the line, lifts when the tail slides, backs out when stuck, and moves sideways or waits for a slower car.
- `skill` 1 to 0 mainly sets roughness: time between looks at the car, misjudged braking and turn-in for each corner, and turning the wheel too far. In rear-drive cars it also sets the limit on throttle and brake in corners, loosest for the best drivers (1.6 times at skill 1, 1.0 at 0). No level has a lower speed target. After a spin or roll a driver takes it easier for a while (`_trust`).
- `RaceCar` adds the car, lap clock and marshal. All cars share one track; `RaceCar.step` saves and puts back the track's `_lane_at`, and the solver works out the other per-car values (nearby walls, discs, edges, grip) again in each step. So each car's step must finish before the next begins: no threads, and no mixing cars inside the solver. Each car moves a whole frame, about 8 solver steps at 60 FPS, before the next one.
- `boldness` only shifts where a driver brakes. Its comment also says passing, but that was never written: fix the comment or use it in `_watch_others`.
- The car behind does all the avoiding. One being passed only holds its side once they overlap. Room is judged about 1.5 m ahead, and a car on its roof is treated as a slow one.
- The menu's background car uses the player's own setup at skill 0.85, and is dropped when the setup changes. A new one is made when the main menu opens again.

## Car contact: starting points, nothing designed

- Try impulses between boxes, like `RCPhysicsSolver._hit_wall` (push-out, bounce, scrub with yaw), using both cars' mass and inertia and sharing the push.
- Main trap: with a whole frame per car, two cars closing at 5 m/s move about 8 cm between checks. Step all cars in slices of 2 to 4 ms and check between them, or test the swept path. Slices repeat each step's preparation and wall search, so measure the cost.
- Decide on height (a car on its roof or in the air), contact that tips a Mini over, and pile-ups where a wall and a car push against each other.
- `PASS_WIDTH` (0.30 m between centres) should probably depend on both cars' widths.
- The marshal puts a car on the line without checking that the spot is free.
- Keep it in its own file under `src/race/`. The solver belongs to Physics: ask through the coordinator if it must change.

## Decisions and dead ends

- 2027-01-01: The owner: "smoother is always faster, board bashers are almost always slower." So skill and smoothness are one thing, and rough drivers lose time through their mistakes.
- 2027-01-01: **Privacy:** nothing from real people. No names, no one's lap times, no figures copied from one person's results. Levels may follow general patterns only.
- 2027-01-01: Jams in real races are traffic, not mistakes. Let them happen by themselves once cars can touch.
- 2027-01-01: A first version of skill fell off a cliff near 0: drivers looked away too long and crashed. Roughness is now even from 1 to 0, with shorter gaps and less snatching.
- 2027-01-01: Rear-drive cars needed a limit on throttle and brake while cornering, because they spin under power. It is loosened for the best drivers, not the rough ones (an earlier note had this backwards).
- 2027-01-01: The line maker was too slow at first because it tested every wall at every point. It now tests only those nearby.
- 2027-01-01: Simpler physics for the other cars isn't built. Five full cars cost about 3 ms a frame on the test machine. Decide after measuring a phone.
- **Known weak:** without contact cars overlap for 2 to 15 s in five minutes; the car being passed makes no room; rough F1 drivers are 30 to 45% off the pace, partly from spins and partly from their tighter throttle and brake limit (the split isn't measured); the M-05 and M-06 middle levels are nearly tied because a few rolls decide it, and the tables come from one driver a level, so close levels can swap with another seed (`seeds=`); the best drivers still brush boards in touring cars.
- The owner hasn't raced or watched them, and only still pictures of the menu have been checked. All of this is from scripts.
- Step 2 was guessed at 3 to 5 points of the weekly usage limit; contact is the uncertain part. Step 1 took about 2.
