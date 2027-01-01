# Working in this repository

An RC racing simulator in Godot 4. Work is split across threads (sessions), with a coordinator that makes sure the parts fit together. **This repository is public:** keep names, personal details and the owner's own lap times out of every file.

## How we work

- Plan with the owner, test the idea with scripts, then build. Releases are occasional.
- Whoever makes a change tests it. How the cars feel is for the owner to judge.
- The main branch is `claude/awesome-albattani-g6wexd`. There is no `main`. Nothing merges into it, and nothing is released, without the owner's yes for that merge or release.
- The plan and open questions are in `docs/next-steps.md`.

## Threads

| Thread | Owns | Model, effort |
|---|---|---|
| Coordinator | Plan, priorities, `docs/next-steps.md`, merging to the main branch, releases | Sonnet, medium |
| Physics | Handling, tyres, surface grip, physics tests | Opus, medium |
| Driver AI | Computer drivers and racing lines. Races are parked: no new work until the owner resumes them | Opus, medium |
| Cars | Bodies, car data, classes | Sonnet, medium |
| Tracks and look | Layouts, venue, sound, menus, cameras. Started when there is work for it | Sonnet, medium |

Stay in your area. If a change belongs to another thread, tell the coordinator. After a physics change, say so, because lap times and computer drivers may need re-testing.

## Merging and releases

The coordinator does these, or starts a short-lived Sonnet session for one, following `docs/releasing.md`. The owner's yes to a merge or release is also the permission to push it to the main branch.

The Android signing key is never committed and never described in a file beyond who holds it. An app signed with a different key won't install over the owner's, so never create a new key: ask the owner.

## Reports to the coordinator

A few lines: what changed, the branch and commit, what was tested, and what is still open.

## Thread notes

Each thread keeps `docs/threads/<area>.md` (for example `physics.md`), and only edits its own:

- **Now**: current job, branches and what each holds, unmerged work, pages or apps it publishes, open questions. Rewrite it as things change.
- **Setup**: tools it needs, where it got them, and the test commands it relies on.
- **Decisions and dead ends**: one dated line each, with the reason. Include what was tried and dropped, and what the owner said about the feel. Add to the end.

Update it when a job finishes and before handing over. Link to reports in `docs/` instead of repeating them. Past about 100 lines, condense the oldest entries.

## Starting a fresh session

Do this after a milestone, or between jobs when your context is over about 150,000 tokens. Never in the middle of a job or while a report is due.

1. Update your thread notes, commit and push. Push or hand over anything that exists only in your container.
2. Start the new session from your branch, with the model and effort above. Tell it to read this file and your notes. If you can't start it, ask the owner to.
3. Have it explain its area and open questions back. Correct what it gets wrong.
4. Tell the coordinator (or, if you are the coordinator, the workers) the new session's ID.
5. Tell the owner, and stop. Leave the old session unarchived.

## Compact instructions

When summarising a conversation, keep: the current job, branch names, decisions and their reasons, failed attempts, the owner's feedback on feel, open questions, and other sessions' IDs.
