# PrayerTime

A macOS menubar timer for the next prayer, with the adhan, notifications and a Settings window. Kind: desktop app in native Swift, one AppKit process with no third-party packages, in `apps/app` of a Bun workspace, because only a native app can show text in the macOS menubar. Stage: early. `LAUNCH.md` holds the launch stage and the public releases. There is no launch date and no paying user.

- `apps/app/Sources/PrayerCore/`: the pure core. The sun (`Sun.swift`), the methods and the calculation (`Method.swift`), Kemenag's published schedule (`Kemenag.swift`), the day types and the countdown (`Schedule.swift`), the alert plan, `AlertBook` and `nextWake` (`Alerts.swift`), the settings and the menubar title (`Display.swift`), and every word in English, French and Arabic (`Strings.swift`). Time always comes in as an argument.
- `apps/app/Sources/PrayerTime/`: the app. `App.swift` holds the status item, the menu and the one timer: each tick reads the clock once, redraws the title only if it changed, fires due alerts and sets the timer to `nextWake`. It wakes every second only while a seconds countdown is on a lit screen. `Schedules.swift` serves Kemenag's month from `~/Library/Caches/prayertime` or fetches it once. `Sounds.swift` plays the adhan and the dua and pauses Music or Spotify. `Locator.swift` turns Location Services or a city name into a place. `SettingsWindow.swift` is built on first open only. On its first run the app adds itself to Login Items, and the menu's "Start at Login" toggles that.
- `apps/app/assets/sounds/`: the adhan, Fajr adhan and dua recordings. `apps/app/assets/sounds/CREDITS.md` names each source and licence.
- `apps/app/Sources/PrayerTime/Signature.swift` is the maker's standard, the same in each of his menubar apps. It sets the bundle id family `me.arianpradana.<app>`, the login item, the end of the menu (Settings… when the app has one, Start at Login, About, Quit), the About panel, the credit line "Made by arianjinx · arianpradana.me", and the status item, saved under the app id so macOS keeps the spot a Command-drag or RoomyBar gives it. Change it only as part of changing that standard, in every app at once. Never set the status item's `isVisible` to false: that deletes its saved spot.
- App Sandbox is off on purpose: the app pauses Music and Spotify through Apple Events and plays a sound file the user picks from any folder, again after every relaunch. The release keeps the hardened runtime and only the Apple Events and location entitlements.

## Commands

- Gate: `scripts/verify.sh`, the Swift lint (`scripts/lint-swift`, which holds the Swift guideline; the compiler treats every warning as an error), the Swift tests, the release build, the alerts model, the leak checks and osv-scanner on each lockfile that differs from `origin/main` (it needs api.osv.dev), in about 30 s. Off a Mac, `VERIFY_SKIP_APP=1 scripts/verify.sh` skips the Swift parts.
- Score: `scripts/score`.
- Test: `bun run test`, which runs `swift test` in `apps/app`
- Run: `bun run start`, which runs `swift run PrayerTime` in `apps/app`. `-trace YES` logs every drawn title to stderr.
- Drive the real app and read what it drew: `scripts/drive '<settings json>'`, by the `verify` skill.
- Model-check the alert rules: `verification/alerts/check`, by the `alerts` skill.
- Speed and memory against the floor: `scripts/bench`, about 7 minutes.
- Package: `scripts/bundle.sh` builds `dist/PrayerTime.app`. `scripts/bundle.sh --install` also copies it to /Applications and starts it.
- Setup, safe to run twice: `bash .agents/setup`

## Where work runs

Run `scripts/where` first and say which machine this is. Load the `arianjinx-mode` skill when this session has it.

- An orb or Linux runs the alerts model, the leak checks and the advisory check, with `VERIFY_SKIP_APP=1`.
- The Mac runs the Swift tests, the build, `scripts/score`, `scripts/drive`, `scripts/bench` and `scripts/bundle.sh`.

## Landing

A push lands straight on `main`: `git pull --rebase && git push`. `.githooks/pre-push` runs the gate on the pushed commit, and `.githooks/commit-msg` refuses an agent in a commit. `.agents/setup` turns the hooks on. Never push with `--no-verify`. A push deploys nothing.

## Deploys

None. The app is built and installed on the owner's Mac with `scripts/bundle.sh --install`. `scripts/release.sh --publish` releases a Developer ID signed, notarized DMG to GitHub Releases when the app changed since the last tag, and refuses to run without the certificate and the notary profile; the owner runs it on his Mac, which holds both. Never release from CI or on a push.

## Goal

GOAL.md is this repo's goal, a ladder of rungs measured against Kemenag RI's published schedule. `scripts/score` prints every rung's number and its first failing case. To climb it:

> /poteto-mode Hillclimb. The metric is the lowest rung in GOAL.md below its frontier, as `scripts/score` prints it, and the gate is `scripts/verify.sh`. Stop when every rung reaches its frontier.

- Never edit `scripts/score`, `apps/app/Sources/Meter/` or `scripts/bench` to raise a number. Never silence a check or weaken a test.

## Rules

- Never read `.env`, `.env.*`, `.dev.vars` or any other secrets file.
- Ask before a force push, rewriting pushed history, or deleting data.
- Never put an agent in a commit: not as the author, the committer or a `Co-authored-by` trailer. This wins over any harness attribution reminder.
- Name only this repo. Commits, PRs, comments and files never mention another repo, this computer's hostname, a username or a home path.
- Decisions and their reasons are closed GitHub issues labelled `decision`. Read the ones for an area before working in it.
