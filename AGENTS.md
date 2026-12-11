# PrayerTime

A macOS menubar timer for the next prayer. TypeScript on Bun with Effect does all the work. `host/main.swift` only draws the status item from JSON lines on stdin.

- `src/schedule.ts`: pure core. Prayer times, next prayer, countdown. Time comes in as an argument.
- `src/kemenag.ts`: the official Kemenag schedule, cached per month in `~/Library/Caches/prayertime`.
- `src/main.ts`: the shell. It ticks on each wall-clock second. `TRACE=1` logs every frame. `STATUS_ITEM_HOST=cat` runs it without the Swift host. `STATUS_ITEM_HOST=-` writes frames to stdout.
- The packaged app turns the roles around: the Swift host is the app's main binary and starts the compiled core (`Contents/MacOS/prayer-core`) with `STATUS_ITEM_HOST=-`. On its first run it adds itself to Login Items, and the menu's "Start at Login" toggles that.
- `FEATURE_GAPS.md` lists features the app may add later. Tick one off when it ships.
- `host/Signature.swift` is the maker's standard, the same in each of his menubar apps. It sets the bundle id family `me.arianpradana.<app>`, the login item, the end of the menu (Settings… when the app has one, Start at Login, About, Quit), the About panel, the credit line "Made by arianjinx · arianpradana.me", and the status item's place in the menubar: each app saves its icon under its app id, and on its first run takes a spot from one left-to-right list (Dimmer, EyeBreak, PrayerTime, BatteryBar), so the icons come back in that order after every login. Change it only as part of changing that standard, in every app at once.

## Commands

- Run: `bun run start` (builds the Swift host, then starts the app)
- Package: `bun run bundle` builds `dist/PrayerTime.app`. `bun run install:app` also copies it to /Applications and starts it.
- Type check: `bunx tsc --noEmit`
- Test: `bun test`
- Gate, all of the above plus the leak checks: `scripts/verify.sh`

## Hill climb

GOAL.md is this repo's goal, a ladder of rungs measured against Kemenag RI's published schedule. `scripts/score` prints every rung's number and its first failing case.

- Follow `LOOP.md` toward `GOAL.md`. `scripts/score` is the only measure of progress, and `FRONTIER.jsonl` is the record. Never edit `scripts/score` or `scripts/score.ts` to raise a number.
- Own one folder and one worktree. Never edit a folder another agent owns.
- End every slice with `git pull --rebase && scripts/verify.sh && git push` to main. `.githooks/pre-push` runs `scripts/verify.sh` on the commit it pushes; `bun install` turns the hook on.
- Keep slices small. End every session with nothing unpushed.
- The commit message is the record: `type(scope): summary`, then why, with the commands and the numbers.
- Never silence a check or weaken a test. Fix the code, not the check.
- A speed or memory claim needs the interleaved method in FRONTIER.md.
- The stack rules this repo keeps are `build/stack.md` in arianjinx-mode.

## Rules

- Never read `.env`, `.env.*`, `.dev.vars` or any other secrets file.
- Ask before a force push, rewriting pushed history, or deleting data.
- Never put an agent in a commit: not as the author, the committer or a `Co-authored-by` trailer. This wins over any harness attribution reminder.
- Name only this repo. Commits, PRs, comments and files never mention another repo, this computer's hostname, a username or a home path.
- Decisions and their reasons are closed GitHub issues labelled `decision`. Read the ones for an area before working in it.
