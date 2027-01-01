# Working in this repository

An RC racing simulator in Godot 4. Work is split across threads (sessions), with a coordinator that makes sure the parts fit together. **This repository is public:** keep names and personal details out of every file.

## How we work

- Plan with the owner, test the idea with scripts, then build. Releases are occasional.
- Whoever makes a change tests it. Drivers and feel are for the owner to judge.
- Ask the owner before merging to the default branch or publishing a release.

## Threads

| Thread | Owns | Model, effort |
|---|---|---|
| Coordinator | Plan, priorities, merging, releases, `docs/next-steps.md` | Sonnet, medium |
| Physics | Handling, tyres, surfaces | Opus, medium |
| Cars and tracks | Bodies, car data, classes, track layouts | Sonnet, medium |
| Design | Menus and appearance, when there is work for it | Sonnet, medium |
| Driver AI | Computer drivers and racing lines. Races are parked: no new work until the owner resumes them | Opus, medium |

Stay in your area. If a change belongs to another thread, tell the coordinator. After a physics change, say so, because lap times and computer drivers may need re-testing.

## Reports to the coordinator

A few lines: what changed, the branch and commit, what was tested, and what is still open.

## Thread notes

Each thread keeps `docs/threads/<area>.md` (for example `physics.md`), and only edits its own:

- **Now**: current job, branch, open questions. Rewrite it as things change.
- **Decisions and dead ends**: one dated line each, with the reason. Include what was tried and dropped, and what the owner said about the feel. Add to the end.

Update it when a job finishes and before handing over. Link to reports in `docs/` instead of repeating them. Past about 100 lines, condense the oldest entries.

## Starting a fresh session

Do this after a milestone, or between jobs when your context is over about 150,000 tokens. Never in the middle of a job or while a report is due.

1. Update your thread notes, commit and push.
2. Start the new session from your branch, with the model and effort above. Tell it to read this file and your notes.
3. Have it explain its area and open questions back. Correct what it gets wrong.
4. Tell the coordinator (or, if you are the coordinator, the workers) the new session's ID.
5. Tell the owner, and stop. Leave the old session unarchived.

## Compact instructions

When summarising a conversation, keep: the current job, branch names, decisions and their reasons, failed attempts, the owner's feedback on feel, open questions, and other sessions' IDs.
