# Coordinator notes

Covers the plan, priorities, `docs/next-steps.md`, merging to the main branch and releases. Release steps: `docs/releasing.md`.

## Now (January 1, 2027)

- **MRC 2.4** is out (Android and Windows) and merged into the main branch. The owner is happy with it: 70% steering throw with 100% dual rate "should be the new baseline", which 2.4 already has.
- **No job is running.** Races are parked after step 1 (`-race` branch). The plan and open questions are in `docs/next-steps.md`, section 0. Nothing is planned for the release after 2.4.
- The threads were just reorganised to use less of the owner's weekly usage limit. All are handed over and waiting.

### Threads

| Thread | Session | Model, effort | Branch | Notes |
|---|---|---|---|---|
| Physics | `session_019w23Y68us7yCrYSKUwup6H` | Opus, medium | `claude/awesome-albattani-g6wexd-polish` | `physics.md` |
| Driver AI | `session_019w23Y99xCb4cWXvL1rvG8A` | Opus, medium | `claude/awesome-albattani-g6wexd-race` | `driver-ai.md` on `-race` |
| Cars | `session_019w23YA4bmdvmHB2myCud8T` | Sonnet, medium | `claude/dreamy-babbage-wsjdow` | `cars.md` |
| Tracks and look | none until there is work | Sonnet, medium | start from the main branch | `tracks-and-look.md` on `-polish` |
| Coordinator | see the last handover message | Sonnet, medium | `claude/blissful-hawking-cvx10b` | this file |

Old sessions, left unarchived and not to be given new work: Mechanics `session_019w23Y8zyTkEheEiu5cD7ZS`, Classes and models `session_019w23Y6PSyWqD7trFipbHAT`, first coordinator `session_019w23Y6hWg6FrWxZxLhUESF`.

### Waiting on the owner

1. Merge the thread notes, `docs/releasing.md`, `tools/release/` and the new test scripts into the main branch. Not yet approved.
2. An old copy of `docs/next-steps.md` with a figure that shouldn't be public is still in the history of `claude/blissful-hawking-cvx10b` (added in 2eb7d05, removed in 1b3569f). Removing it needs a force push. Not approved.
3. Feel: M-06 rolling from mistakes more than the M-05; car shapes; WRX nose; car size on a phone.
4. Later: the browser version (needs its data file split), a web host, making the repository private.

## Setup

- Builds: `tools/release/setup.sh`, then `build.sh`. It needs the signing key zip, which the owner holds: ask them to attach it. It checks signature, version and that the main app loads two tracks. It does not check the simple graphics app or run the Windows build: load those by hand if rendering or input changed.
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
- 2027-01-01: The owner added extra usage credits.
- 2027-01-01: Threads split into Physics, Driver AI, Cars, and Tracks and look; Physics and Driver AI on Opus, the rest on Sonnet.
- 2027-01-01: Merging to the main branch works by pushing from the coordinator's session.
- Lesson: ask the owner for the goal in their words and test the way they drive; scripted passes missed that the M-05 never rolled at full stick.
