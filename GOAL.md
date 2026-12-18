# Goal: a menubar prayer timer that is never a minute wrong and never a second late

PrayerTime climbs a ladder with pstack's poteto-mode Hillclimb. Each rung has a number that only goes up, measured by `scripts/score` against Kemenag RI's published schedule. A rung counts only when `scripts/verify.sh` passes on the same commit.

| Rung | Law | Name | Score | Baseline | Frontier |
|---|---|---|---|---|---|
| R0 | All three | Gate | `scripts/verify.sh` passes: Swift tests, the release build, the alerts model, and no secret, home path or agent identity leaks | yes | yes |
| R1 | Never wrong | Offline times | Share of prayer times in `apps/app/Tests/PrayerCoreTests/fixtures` that the offline calculation gets exactly right, to the minute | 90.2% (330 of 366) | 100%, as Kemenag's own schedule |
| R2 | Never wrong | Countdown | Share of ticks in a 6-second run of the real app that land within 50 ms after the second and show exactly the remaining time, rounded up | 100% (6 of 6, worst 5 ms late) | 100% |
| R3 | Never leaks | Dependencies | Third-party packages with a known security hole | 0 flagged | 0 flagged |
| R4 | Never slow | Memory | Physical footprint of the whole app, every process, by `scripts/bench`; lower is better | 26.7 MB in two processes | 12.3 MB, an empty status item |
| R6 | Never slow | Idle cost | CPU and wakeups per second by `scripts/bench`, with the countdown on screen and with the time shown | 12.3 ms/s and 16.7 wakeups/s | countdown: 6.2 ms/s and 6.1/s, a status item that only redraws a countdown; time: 0.15 ms/s and 0.38/s, an empty status item |
| R7 | Never slow | Floor | Physical footprint in MB of the launch `scripts/score` measures for R4; it passes under 20 MB | 13.3 MB at ff2aafb | under 20 MB, the floor every menu bar app holds |
| R5 | All three | Taste | The owner's yes on how the menubar icon, its countdown, the menu and the Settings window look | manual | the owner's yes |

Every rung serves one of three laws: the code is never wrong, never leaks, and is never slow. Framework, language, architecture and infrastructure are free choices made for those laws. Change any of them when it moves a rung and no law breaks.

Climb in order: a rung above an unmet one does not count. Leak rungs start after every correctness rung reaches its frontier, and speed rungs after every leak rung. Taste comes last, after R7, and only the owner's yes moves it.

Baseline measured at commit cb9de44 on 11 December 2026. R4's 54.6 MB is the first run, at the scaffold; one run at cb9de44 read 55.5 MB. R4 and R6 were measured at 2473b85 by `scripts/bench`, 6 interleaved fresh launches on an Apple M4 on AC power.

## Sources of truth

In order of trust:

1. What Kemenag RI publishes for the same city and day, from `https://api.myquran.com/v2/sholat/jadwal/<city id>/<year>/<month>`. Kota Malang is city 1634.
2. Kemenag's calculation method: Fajr at 20°, Isha at 18°, plus ihtiyat (a safety margin of about 2 minutes).
3. Meeus, Astronomical Algorithms, chapters 25 and 28, for the sun.

Read them to know where to look. Never copy code. Every intended difference from the reference goes in `docs/DEVIATIONS.md`, with the reason.

## Rules for climbing

- `scripts/score`, `apps/app/Sources/Meter/` and `scripts/bench` are the meter. Never edit them to raise a number.
- Fix R1 against the recorded Kemenag schedule in `apps/app/Tests/PrayerCoreTests/fixtures`, not against a copy of this code. Find the cause in Kemenag's method first: Fajr at 20°, Isha at 18°, plus ihtiyat.
- For R2, read the late line in `scripts/drive '{}' 6`. For R4 and R6, run `scripts/bench`, interleaved against the commit before, and profile with Instruments before you read code.
- A change to `AlertBook`, `nextWake` or the tick paths runs `verification/alerts/check`, which the gate does.
- `apps/app/Tests/PrayerCoreTests/fixtures` is shared by every agent.
- Run one copy of the installed app per machine: two copies fight over the cache. `scripts/drive` and `scripts/bench` are safe beside it.

## Out of scope

- A port to another UI toolkit. AppKit is the floor for a menubar item.

## Direction for the maker's menu bar apps

This app is one of the maker's menu bar apps, which share a signature, a brand and a Swift guideline. The owner set their direction on 17 December 2026:

- The next apps, in this order: a menu bar organizer, a window manager, a keep-awake app, and an audio device switcher that keeps the preferred microphone, speakers and alert-sound device selected when another device connects or takes over. Never name or hint at an app any of them was inspired by.
- Agents study a closed app with REA (morluto/rea) and may decompile it to learn how a feature works. They write every line themselves, copy no code or assets, and stop when the app's licence forbids looking inside it. An open-source app is read from its source instead.
- Every app, this one included, aims at two speed bars: it beats the app it replaces, side by side on the same Mac, and it starts in under 100 ms and idles under 20 MB with 0% CPU. A benchmark run stays quick.
- Every app ships free, signed and notarized, on GitHub Releases.
