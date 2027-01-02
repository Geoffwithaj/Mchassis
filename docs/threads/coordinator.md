# Coordinator notes

Covers the plan, priorities, `docs/next-steps.md`, merging to the main branch and releases. Release steps: `docs/releasing.md`.

## Now (January 2, 2027)

- **2.5 is merged into the main branch** (racing, meetings, saved cars, new bodies). **Apps not built yet:** the owner wants the jumps track in the release. Building needs the signing key; merging the track needs a new yes.
- **Next job:** a jumpy dirt lot track with a crossover (`docs/next-steps.md`, section 0), by a new Tracks and look thread.
- The owner asked how hard Quest 2 support would be. Answered, nothing approved.
- Usage was 89% of the week just before the release; it resets Monday 03:00 UTC. Keep work small until then.

### Threads

| Thread | Session | Model, effort | Branch | Notes |
|---|---|---|---|---|
| Physics | `session_019w23Y68us7yCrYSKUwup6H` | Opus, medium | `claude/awesome-albattani-g6wexd-polish` | `physics.md` |
| Driver AI | `session_019w23Y99xCb4cWXvL1rvG8A` | Opus, medium | `claude/awesome-albattani-g6wexd-race` | `driver-ai.md` on `-race` |
| Cars | `session_019w23YA4bmdvmHB2myCud8T` | Sonnet, medium | `claude/dreamy-babbage-wsjdow` | `cars.md` |
| Tracks and look | `session_019w23Y9zB75ZMHjcHVR4hCq` | Sonnet, medium | `claude/tracks-buggy-lot` | `tracks-and-look.md` on `-polish` |
| Coordinator | `session_019w23Y79LSBioiwHgWkWNeN` | Sonnet, medium | `claude/blissful-hawking-cvx10b` | this file |

Old sessions, left unarchived and not to be given new work: Mechanics `session_019w23Y8zyTkEheEiu5cD7ZS`, Classes and models `session_019w23Y6PSyWqD7trFipbHAT`, previous coordinator `session_019w23Y6hWg6FrWxZxLhUESF`.

### Scope and rules

- Classes: Minis, stock touring, USGT, front-drive touring, F1 and rally. Apps for Android and Windows.
- The two private browser pages are old and stay as they are.
- M-06 forgiveness, touring character and front-drive touring pace may need Physics and Cars together: the coordinator sets turns. None is approved.
- Physics owns the grip figures in `tire_presets.json` (both threads' notes agree).
- No real driver names, logos or game names in the repository; the owner's club photos never go in it.
- No pull request unless the owner asks. No model names in anything pushed except the commit trailer.

### Waiting on the owner

1. Rewriting the history of the old coordinator branch (`claude/blissful-hawking-cvx10b`) with a force push. Not approved; the owner decides whenever they like. **Never merge that branch's history into the main branch**; copy files across instead.
2. Feel: M-06 rolling from mistakes more than the M-05; car shapes; WRX nose; car size on a phone.
3. Later: the browser version (needs its data file split), a web host, making the repository private.

## Setup

- Builds: `tools/release/setup.sh`, then `build.sh`. It needs the signing key zip, which the owner holds (confirmed January 1, 2027) and this session has no copy of: ask them to attach it. It checks signature, version and that the main app loads two tracks. It does not check the simple graphics app or run the Windows build: load those by hand if rendering or input changed.
- Check a thread's push yourself (`git fetch`, diff, look at pictures, rerun a test) before building or telling the owner it works.
- Usage: `list_events` on your own session with kinds `["rate_limit_event"]`, `seven_day.utilization`. The week resets Monday 03:00 UTC.
- Threads: `send_message` to write, `ReadNotifications` to read replies, `get_session` for context size and model.
- One data file, one thread at a time (`physics.md`, "Who changes which numbers"); the coordinator says whose turn.

## How the owner likes it

- Short, plain language, tables and bold where they help. No jargon.
- Releases less often: plan, test the idea, then build. Keep work proportional to the usage left.
- One report with the result and what wasn't checked. Builds are attached in chat.

## Decisions and dead ends

- 2026-12-31: Windows is built with Godot 4.6.3 for the owner's controller; the repository stays on 4.3.
- 2027-01-01: Races parked after computer drivers and the main menu; car contact comes before smarter drivers.
- 2027-01-01: Threads split into Physics, Driver AI, Cars, and Tracks and look; Physics and Driver AI on Opus, the rest on Sonnet.
- 2027-01-01: Merging to the main branch works by pushing from the coordinator's session.
- Lesson: ask the owner for the goal in their words and test the way they drive; scripted passes missed that the M-05 never rolled at full stick.
