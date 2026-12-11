# PrayerTime

A macOS menubar timer for the next prayer. TypeScript on Bun with Effect does all the work. `host/main.swift` only draws the status item from JSON lines on stdin.

- `src/schedule.ts`: pure core. Prayer times, next prayer, countdown. Time comes in as an argument.
- `src/kemenag.ts`: the official Kemenag schedule, cached per month in `~/Library/Caches/prayertime`.
- `src/main.ts`: the shell. It ticks on each wall-clock second. `TRACE=1` logs every frame. `STATUS_ITEM_HOST=cat` runs it without the Swift host. `STATUS_ITEM_HOST=-` writes frames to stdout.
- The packaged app turns the roles around: the Swift host is the app's main binary and starts the compiled core (`Contents/MacOS/prayer-core`) with `STATUS_ITEM_HOST=-`. On its first run it adds itself to Login Items, and the menu's "Start at Login" toggles that.
- `host/Signature.swift` is the maker's standard, the same in each of his menubar apps. It sets the bundle id family `me.arianpradana.<app>`, the login item, the end of the menu (Settings… when the app has one, Start at Login, About, Quit), the About panel and the credit line "Made by arianjinx · arianpradana.me". Change it only as part of changing that standard.

## Commands

- Run: `bun run start` (builds the Swift host, then starts the app)
- Package: `bun run bundle` builds `dist/PrayerTime.app`. `bun run install:app` also copies it to /Applications and starts it.
- Type check: `bunx tsc --noEmit`
- Test: `bun test`
- Gate, all of the above plus the leak checks: `scripts/verify.sh`

## Goal

GOAL.md is this repo's goal, a ladder of rungs measured against Kemenag RI's published schedule. `scripts/score` prints every rung's number and its first failing case. To climb it:

> /poteto-mode Hillclimb. The metric is the lowest rung in GOAL.md below its frontier, as `scripts/score` prints it, and the gate is `scripts/verify.sh`. Stop when every rung reaches its frontier.

## Rules

- Never put an agent in a commit: not as the author, the committer or a `Co-authored-by` trailer.
- Name only this repo. Commits, PRs, comments and files never mention another repo, this computer's hostname, a username or a home path.
