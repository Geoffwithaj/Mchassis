# Next steps

## 0. Release plan (from December 31, 2026)

The owner: "Let's push releases less often. I'd prefer to plan updates, test concepts, then build."

1. **Plan:** agree with the owner what an update is for and what goes in it.
2. **Test concepts** with scripts first. A trial app only when the owner needs to feel the difference.
3. **Build** one release from what worked, with every check run on the finished version.

**2.5** (races against computer drivers, race meetings, saved cars, new bodies) is merged into the main branch with the owner's yes: "It's so good. Racing is tight and fun. The m chassis is pretty accurate, and the rally is fun as heck." **The apps are not built yet:** the owner wants the new track in them first. The last released app is MRC 2.4.

**Next (asked for January 2, 2027):** a dirt lot track with more jumps, perhaps one that crosses over another part of the track. "Something much more like a scaled back buggy course. A little more bonkers." 

**Future: Quest 2 headset version**, not scheduled. PC link first (headset view, menus and lap times on panels in the room), then on the Quest itself. Godot has VR support built in; nothing has been tried.

**2.3, Tires:** Mini tires that fold more as the car leans, front glue in four steps, soft, medium and hard inserts, rear sauce width. The full tire simulation in strips was tried and dropped (`docs/strip-tire.md` on `-tireroll`): it only rolled with a sidewall folding further than a real one can.

**To settle after the owner drives 2.3**

- At CARCAR the M-06 rolls more than the M-05: 12 against 5 of 480 single mistakes at normal pace (2.4). Right or too much?
- Limited front droop makes rolling worse in the sim. Drivers say it helps.
- Touring, USGT, FWD and F1 still have the old tires.
- Windows works, controller included, when built with Godot 4.6.3. Godot 4.3 didn't see the owner's Bluetooth Xbox controller. Keep building Windows with the newer one.

**2.4:** steering throw per car (M-05 70%, other Minis 80%, the rest 100%), separate expo for gamepads and RC radios, lap records on the device, Stand wide at 55 degrees, custom trim color.

The M-05 wouldn't roll at full stick in 2.3 because the front slid first. The owner found that less throw and more sauce made it "flip easily", and that 70% throw with 50% expo was well mannered, so the tires stayed as they were. Stronger tires that hold on in a slide are measured and ready if the owner wants it livelier (`docs/full-stick-rolling.md`).

The owner on 2.4: "dual rates to 100, steering throw to 70 worked very well. That should be the new baseline."

**Races against computer drivers: resumed by the owner (January 1, 2027), PC first.** Released in 2.5. See `docs/computer-drivers.md`.

The owner: "Let's build contact first. I'm more interested in running it on PC then optimizing it for mobile if needed. Ideally I'd like to have contact and the ability to race on PC." The drivers already avoid each other well enough.

1. Car to car contact, tested with scripts.
2. The race: grid start, race clock, positions, results. Five cars, five minutes.
3. A Windows trial app with contact and today's drivers, for the owner to race.
4. An easier level. Phones later, if wanted.

**After the first trial** (January 1, 2027): the owner found it fun and close, knocks decent, frame rate flawless, and wants no penalty for Reset. Next, in order:

- Sound for the other cars, with a bump sound.
- Keep the top level; make the others a little easier.
- Pick a saved car before a race.
- The other cars are slow to get going at the start.

**Race meeting, released in 2.5.** The owner: "It's really good", with bumps and crashes that cause "realistic but recoverable chaos." 12 drivers including the player: three 3 minute qualifying rounds in two heats of six, ranked by best round, then an A and a B main of 5 minutes.

Level patterns for Minis, from one club day, as time per lap behind the A winner: front of A within 1%, rest of A 8 to 10%, front of B about 12%, middle of B 25 to 40%, back of B 45 to 75%. Laps vary 0.25 to 1 s at the front and 2 to 5 s at the back. The owner allows real times for tuning; only patterns like these go in the repository.

Notes from before:
- Add car to car contact before refining how the drivers think: "it's a whole other behavior to consider."
- The drivers need an easier level.
- Phones: measured on the owner's phone with the 2.5 trial, a steady 60 frames a second. No optimizing needed.

Five cars' physics took 2.3 to 2.9 ms per frame on the test machine, of 16.7 available. Walls, contact and the driving come on top, and a phone is slower.

Other sims with tires split across the width: [Speed](https://github.com/philippkaser/Speed) (3 ribs, load shifts with camber and cornering; no license shown) and [LibreCorsa](https://github.com/librecorsa/librecorsa) (3 strips; AGPL 3.0). Learn from the ideas, don't copy code. None found models inserts or sidewall glue.

Decided: no tire wear. "Yeah, wear isn't interesting."

Real measurements that would help: how far a mounted tire squashes at 330 g and 660 g on a kitchen scale, and the angle at which a race-ready M-05 tips on a board.

Also waiting on the owner's drive: reverse on X, FPS in Chase on asphalt and dirt, car size in Stand wide, the WRX's nose, and how readily the M-05 and M-06 roll.

The browser version needs its data split before it can be updated: the game is now larger than the page's 32 MB limit per file.

Saved December 30, 2026, for the next work session. Nothing here has been started unless it says so.

## 1. Sauce per axle and by width

Today one slider (`tire_sauce`) gives all four tires the same extra grip, up to 19%, across their full width. The owner says that isn't how cars are sauced:

| Car | Rear | Front (from the inside edge) | Notes |
|---|---|---|---|
| M-05, M-07 (FWD) | Full width | 1/4 to 1/2 | |
| AWD touring | Full width | 1/2 to 3/4 | "Similar" to the M-05 and M-07, so full rear is assumed |
| M-06 (rear motor RWD) | Full width | 1/2 to 3/4 | Trim to 1/2 if the tail gets loose |
| M-08 (mid motor RWD) | Full width | 1/4 to 1/2 | Or rear only. Keep the front sidewalls glued |
| F1 (pan car) | Full width | 1/2 to 3/4 | |

Not given: MG EVO, CK-M07R, FWD touring. Ask, or treat them like the M-07.

Idea: keep "how well it works" as one slider, and add a front width choice (none, 1/4, 1/2, 3/4, full) with these as starting values. Check first:

- Less front grip makes every car push more. The approved touring and F1 tires, and the sauce levels where the Minis roll, were all set with full-width sauce, so they need checking again.
- F1's easy spin comes from slightly more front grip than rear (1.18 against 1.12). Part-width front sauce would reduce that.
- An unsauced outer edge should matter most on the loaded outside front tire, so it may also cut traction roll. The size of that is unknown.

## 2. Waiting from before

- Character trial: give each car the feel owners describe. Leave chassis flex out (trial on the `-flex` branch).
- M-05 and M-06 should be "far more likely to roll" than the M-07 and M-08. In a steady corner they now roll from 60% sauce, the others from 80%. The owner hasn't yet said whether to change this.
- The FWD touring car is about 7% behind Touring Stock; the club shows 12% (from only 2 events).
- Done in 2.1: the orange "Inside Wheel Lift" alert is now a small mark that shows only on two wheels.
- Tilt test and circle test at the club would replace the biggest guesses.

## 3. Rally (started December 31, 2026)

The owner's idea, for a later update: a rally style dirt track for AWD Tamiya rally cars. They asked to start: "Maybe 2 tracks and 2 cars, a few bodies. Dirt tracks without huge jumps?"

- Cars: Tamiya XV-02 Pro and a TT-02 in rally trim. Bodies chosen by the owner: 2002 WRX STI (first), Stratos, RS200, with original liveries.
- Tracks: a flowing club dirt circuit (20 to 25 s), then a longer, narrower loop like a stage (35 to 45 s). Gentle rises and banked turns, no big jumps, soft edges that don't catch cars.
- Order: first a small playable (track 1, XV-02, one body) on a separate private trial page. The rest follows once the owner likes the feel. Nothing merges before that.

**Round 1 verdict from the owner:** "pretty slippery and spinny. Probably too slippery", and "The ground is lumpy but there's no real Crests etc." Round 2, on the trial page: more grip, harder to spin, longer suspension travel, and real crests with small hops. Track 2 waits for this.

**Round 2 verdict from the owner:** "very smooth and the handling feels good, though I don't seem to get any air off those crests at all. Also, it's a bit hard to drive that track with the diagonals." So the handling is settled. Round 3: small ramped jumps with air you can see, and a layout of left to right legs without long diagonals, because the driver watches from a fixed stand. Track 2 follows the same two rules.

**Round 3 verdict from the owner:** "It's really fun." The 17.5 motor is "a little more challenging", the track "feels good, not very technical", and they overshoot the landings on the jumps. Round 4: longer landings and a rooster tail first, then a more technical Dirt Circuit and a rallycross track (part asphalt, part dirt). Still on the trial page; ask before it goes into the normal sim.

**Round 4 verdict from the owner:** "the rally tracks are pretty easy" and "The big tracks are a little dull so more challenge seems positive." Rallycross "doesn't really add anything", so it goes. Round 5: a small, tight, walled dirt track, "maybe a bit bigger than the carcar", with chicanes and a slalom. Still on the trial page. The owner hasn't yet said yes to putting rally in the normal sim.

**Round 5 verdict from the owner:** "It actually feels fantastic. I think we can just have the dirt lot in 2 or 3 variations. Once they're in, let's merge it to main." So: walled dirt lot layouts A (staggered walls), B (hairpins) and a new C (flowing), the Circuit and Stage come out, then rally merges to main. **Approved.**

**Done:** merged to main as 2631eb2 with Dirt Lot A, B and C, two cars and seven bodies.

What it would probably need:

- A loose surface. Today's tires are tuned for carpet and asphalt; on dirt, grip builds with more slip and the car slides far more.
- Bumps, and maybe crests and jumps. Tracks are flat apart from curbs, so this is likely the biggest job.
- AWD rally cars with longer suspension travel, more ride height and treaded tires. Tamiya's TT-02 (already in the sim as the Type-SR) and XV-02 are places to start; check both.
- Rally bodies at 1:10 touring size. The Mini bodies already include a few rally cars.
- A dirt look, and perhaps dust.

Existing projects to look at first (from search results on December 30, 2026; none opened yet, so check each license and how it handles loose surfaces):

- Stunt Rally 3, https://github.com/stuntrally/stuntrally3: full size rally on gravel and loose surfaces, built on VDrift. GPL 3.0, so learn from it rather than copying code, unless the owner is happy with GPL for this project.
- VDrift, https://github.com/vtereshkov/vdrift: GPL 3.0, same caution.
- Godot-AdvancedVehicle, https://github.com/Dechode/Godot-AdvancedVehicle: Godot, MIT, Pacejka and brush tires. Last updated in 2022.
- For feel only, not open source: RC Simulation 2.0 and RC:CM on Steam.

No open source RC sim with dirt turned up.

## 4. Other cars with computer drivers (started January 1, 2027, see section 0)

The owner's idea: race against other cars, with drivers based on the real timing of different club drivers but given different names.

- Drivers: built from patterns, not from anyone's own lap times (the owner's direction: "about who drives how"). Group results by level, such as A-main podium, A-main midfield, B-main and C-main, and find what is typical of each: gap to the winner, how much laps vary, how often a lap goes wrong and how much it costs, how the first laps compare with the last.
- Each computer driver is then a made-up person drawn from one of those levels, with a style on top: smooth, aggressive, slow starter, fades late. Lap times show pace and consistency, but not style such as lines or braking, so those are the owner's knowledge or invention.
- The owner's rule for style: "smoother is always faster, board bashers are almost always slower." So smoothness and speed are one skill, not separate traits. Slower drivers brake late, turn in roughly and hit the boards more.
- Much of the variation in results is traffic: "logjams etc". Don't count those laps as mistakes. Compare each driver's clean laps, look for several cars losing time together, and treat the first laps separately. Logjams should then happen by themselves once cars can touch.
- Privacy: this repository is public. Keep only the pattern for each level here, never names or one person's figures.
- Driving: the scripted test driver follows a line, but spins into walls and can't reverse. It needs a line for every track, passing, recovering when stuck, and avoiding others.
- Speed: one car costs about 50 microseconds per physics step at 500 steps a second on the test machine, so about 2.5% of one processor core each. A phone will be slower. Measure on one before choosing how many cars; others could use simpler physics.
- Also needed: car to car contact, a grid start, positions and a results screen.

Smaller first steps: a ghost of your own best lap, then one computer driver that you can't touch, then a full grid with contact.

## 5. Physics: outside sources

Checked December 30, 2026. Licenses were read from each project's own LICENSE file.

| Source | License | Use |
|---|---|---|
| [Project Chrono](https://github.com/projectchrono/chrono) | BSD 3-clause | Research-grade vehicle and tire models. A referee for our solver, and code we may adapt |
| [TUM Open-Car-Dynamics](https://github.com/TUMFTM/Open-Car-Dynamics) | Apache 2.0 | Full car model from a university racing team, full size |
| [f1tenth_gym](https://github.com/f1tenth/f1tenth_gym) | MIT | 1/10 scale, but simple: one front and one rear wheel |
| [ETH MAP-Controller](https://github.com/ETH-PBL/MAP-Controller) | GPL 3.0 | Read, don't copy |

Papers with 1/10 cars measured on real floors: [MAP](https://arxiv.org/pdf/2209.04346), [MAP2](https://arxiv.org/pdf/2610.12196) (peak grip factor set to 0.87 from a force gauge), [on-track identification](https://arxiv.org/pdf/2411.17508) (tire curve from 30 seconds of driving). Their cars are heavier robots on hard floors, not glued tires on sauced carpet, so their grip numbers don't carry over. Their method does.

**Measuring our own tires:** the steady version drives at a constant speed and slowly adds steering in a space about 6.5 x 6.5 m, while a small motion sensor on the car records how hard it corners and turns. That would replace our biggest guess, carpet grip.

## 6. M-05 against the real one

- The owner's real M-05 "was easy to make trade ends until I dialed back the steering". The sim's M-05 pushes and can't be made to spin by lifting off, braking or flicking at 4 to 6 m/s (tested on 6aaf96d). Look at this again after the force fix, and before any more Mini tuning.
- When: "it could just do it on fast corners turning in hard", and dialing steering back "a little" cured it. So the target is: full steering at fast-corner speed can spin it, slightly less mostly doesn't, and slow corners don't. Unknown: throttle at the time, and how the tires were sauced.
- Sauce affected it too ("seemed to be effected by sauce etc"), direction not yet known. The sim sauces the rears at the same strength as the fronts, so it can't show rears that have less bite than the fronts.
- The force fix doesn't cure it: retested on 6f01549, still no spin up to top speed.
- Later, the owner: "in the corner after the straight it more tended to push", they don't really remember the rest, and "the m05 had serious consistency problems". So pushing there is right, and the end swaps are not a firm target. Decision: no M-05 retune from this. `docs/end-swap.md` on the `-endswap` branch has the diagnosis if better evidence turns up.
- Idea, not started: make the M-05 inconsistent instead, with front and rear sauce that come in and fade at different rates over a run.
- The owner hasn't driven their M-07 on the track, so there is no real comparison for it yet.

## 7. M-07 and M-08 handling guide

The owner supplied a general handling guide (no sources listed). Checked against main at 0154cb9 on flat carpet, 50% sauce, corners entered at 3 and 4 m/s.

| Guide says | Sim |
|---|---|
| M-07 pushes on early throttle | Yes. Full throttle opens a 1.3 m corner to 2.2 m within a quarter second |
| M-07 tightens when you lift | Yes, gently: 1.5 to 1.4 m |
| M-07 rolls on power; a loose front diff and glued sidewalls help | Yes, at Full width and 100% sauce |
| M-07 diff: about 10k or kit oil, 30k to 60k is heavy | **No.** The sim starts at 300k. The spec document lists 100k as an owner's figure for the kit oil |
| M-07 can spin off the throttle on entry | **No.** The tail barely moves |
| M-08 is upset by braking while turning | Yes. It spins |
| M-08 snaps loose with too much throttle | **No** as set up. It pushes wide instead. It spins at 0% sauce, and slides about 25 degrees at Full front width |
| M-08 front sauce: 1/2, up to 3/4 for push, down to 1/4 if twitchy | Weak. Width hardly changes the corner |

With 10k oil the M-07's full-throttle corner is 1.6 m instead of 2.2 m at 3 m/s, and it stops rolling at half throttle on Full width and 100% sauce.

The owner has also heard that the M-07 and M-08 are "very closely matched if both driven by someone good". In the sim the M-08 is 7% slower (14.25 s against 13.34). A trial is under way with the cars thread: M-07 diff oil, and the M-08's pace, balance on power and response to front sauce. Nothing merges until the owner has seen the numbers.

The owner has heard that "the rear motor on the m06 makes it much less forgiving than the midmotor m08". The sim gives both the same 42% front weight, although the M-06's motor sits behind the rear axle. The trial now includes the M-06: weight placement estimated from where the parts sit, and a check of which car is harder to save.

**Status, December 31, 2026:** the new M-07 and M-08 setups are live (2feaa8c). The Mini tire study is done (`docs/mini-tire-balance.md`; not adopted, superseded by the later tire work). One change to front glue and how tires hold on in a slide helps the M-07 turn (half turn at full throttle 5.3 to 4.0 m) and lets the M-08 spin, but not the M-05 swapping ends or the M-06 being less forgiving.
