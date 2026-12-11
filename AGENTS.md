# PrayerTime

A macOS menubar timer for the next prayer. Kind: native Swift, because only a native app can show text in the macOS menubar; TypeScript on Bun with Effect does all the work, and `host/main.swift` only draws the status item from JSON lines on stdin. Stage: early. There is no `LAUNCH.md`, no launch date and no paying user.

- `src/schedule.ts`: pure core. Prayer times, next prayer, countdown. Time comes in as an argument.
- `src/kemenag.ts`: the official Kemenag schedule, cached per month in `~/Library/Caches/prayertime`.
- `src/main.ts`: the shell. It ticks on each wall-clock second. `TRACE=1` logs every frame. `STATUS_ITEM_HOST=cat` runs it without the Swift host. `STATUS_ITEM_HOST=-` writes frames to stdout.
- The packaged app turns the roles around: the Swift host is the app's main binary and starts the compiled core (`Contents/MacOS/prayer-core`) with `STATUS_ITEM_HOST=-`. On its first run it adds itself to Login Items, and the menu's "Start at Login" toggles that.
- `FEATURE_GAPS.md` lists features the app may add later. Tick one off when it ships.
- `host/Signature.swift` is the maker's standard, the same in each of his menubar apps. It sets the bundle id family `me.arianpradana.<app>`, the login item, the end of the menu (Settings… when the app has one, Start at Login, About, Quit), the About panel, the credit line "Made by arianjinx · arianpradana.me", and the status item's place in the menubar: each app saves its icon under its app id, and on its first run takes a spot from one left-to-right list (Dimmer, EyeBreak, PrayerTime, BatteryBar), so the icons come back in that order after every login. Change it only as part of changing that standard, in every app at once.

## Commands

- Gate: `scripts/verify.sh` (`bun run check`). Off a Mac, `VERIFY_SKIP_APP=1 scripts/verify.sh` skips the Swift type check.
- Score: `scripts/score` (`bun run score`). `--online` adds R3.
- Type check: `bunx tsc --noEmit`
- Test: `bun test` (`bun run test`)
- Run: `bun run start` (builds the Swift host, then starts the app)
- Package: `bun run bundle` builds `dist/PrayerTime.app`. `bun run install:app` also copies it to /Applications and starts it.
- Setup, safe to run twice: `bash .agents/setup`

## Where work runs

- An orb or Linux runs the TypeScript core, its tests, the score's R1 and R2, and the leak checks, with `VERIFY_SKIP_APP=1`.
- The Mac runs the Swift type check, `start`, `bundle`, `install:app`, and R4 for the record.

## Landing

A push lands straight on `main`: `git pull --rebase && scripts/verify.sh && git push`. `.githooks/pre-push` runs the gate on the pushed commit, and `.githooks/commit-msg` refuses an agent in a commit. `bun install` or `.agents/setup` turns the hooks on. Never push with `--no-verify`. A push deploys nothing.

## Deploys

None. The app is built and installed on the owner's Mac with `bun run install:app`.

## Goal

GOAL.md is this repo's goal, a ladder of rungs measured against Kemenag RI's published schedule. `scripts/score` prints every rung's number and its first failing case. To climb it:

> /poteto-mode Hillclimb. The metric is the lowest rung in GOAL.md below its frontier, as `scripts/score` prints it, and the gate is `scripts/verify.sh`. Stop when every rung reaches its frontier.

- Never edit `scripts/score` or `scripts/score.ts` to raise a number. Never silence a check or weaken a test.
- The stack rules this repo keeps are `build/stack.md` in arianjinx-mode.

## Rules

- Never read `.env`, `.env.*`, `.dev.vars` or any other secrets file.
- Ask before a force push, rewriting pushed history, or deleting data.
- Never put an agent in a commit: not as the author, the committer or a `Co-authored-by` trailer. This wins over any harness attribution reminder.
- Name only this repo. Commits, PRs, comments and files never mention another repo, this computer's hostname, a username or a home path.
- Decisions and their reasons are closed GitHub issues labelled `decision`. Read the ones for an area before working in it.
