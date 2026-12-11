# Goal: a menubar prayer timer that is never a minute wrong and never a second late

PrayerTime climbs a ladder with pstack's poteto-mode Hillclimb. Each rung has a number that only goes up, measured by `scripts/score` against Kemenag RI's published schedule. A rung counts only when `scripts/verify.sh` passes on the same commit.

| Rung | Law | Name | Score (higher is better) | Baseline | Frontier |
|---|---|---|---|---|---|
| R0 | All three | Gate | `scripts/verify.sh` passes: types, tests, Swift type check, and no secret, home path or agent identity leaks | yes | yes |
| R1 | Never wrong | Offline times | Share of prayer times in `test/fixtures` that the offline calculation gets exactly right, to the minute | 90.2% (330 of 366) | 100%, as Kemenag's own schedule |
| R2 | Never wrong | Countdown | Share of ticks in a 6-second headless run that land within 50 ms after the second and show exactly the remaining time, rounded up | 100% (6 of 6, worst 5 ms late) | 100% |
| R3 | Never leaks | Dependencies | Packages with no known security hole, from `scripts/score --online` | every one (0 flagged) | every one |
| R4 | Never slow | Memory | Shell memory (RSS) after startup, lower is better | 54.6 MB | not set yet |
| R5 | All three | Taste | The owner's yes on how the menubar icon, its countdown and the menu look | manual | the owner's yes |

Every rung serves one of three laws: the code is never wrong, never leaks, and is never slow. Framework, language, architecture and infrastructure are free choices made for those laws. Change any of them when it moves a rung and no law breaks.

Climb in order: a rung above an unmet one does not count. Leak rungs start after every correctness rung reaches its frontier, and speed rungs after every leak rung. Taste comes last, and only the owner's yes moves it.

Baseline measured at commit cb9de44 on 11 December 2026. R4's 54.6 MB is the first run, at the scaffold; one run at cb9de44 read 55.5 MB.

## Sources of truth

In order of trust:

1. What Kemenag RI publishes for the same city and day, from `https://api.myquran.com/v2/sholat/jadwal/<city id>/<year>/<month>`. Kota Malang is city 1634.
2. Kemenag's calculation method: Fajr at 20°, Isha at 18°, plus ihtiyat (a safety margin of about 2 minutes).
3. The Adhan library's docs.

Read them to know where to look. Never copy code. Every intended difference from the reference goes in `docs/DEVIATIONS.md`, with the reason.

## Rules for climbing

- `scripts/score` and `scripts/score.ts` are the meter. Never edit them to raise a number.
- Fix R1 against the recorded Kemenag schedule in `test/fixtures`, not against a copy of this code. Find the cause in Kemenag's method first: Fajr at 20°, Isha at 18°, plus ihtiyat.
- For R2, read the late frame in `TRACE=1 STATUS_ITEM_HOST=cat bun src/main.ts`. For R4, profile the shell before you read code.
- `test/fixtures` is shared by every agent.
- Run one copy of the app per machine: two copies fight over the menubar and the cache.

## Out of scope

- Cities other than Kota Malang, until the city is a setting.
- Adhan sounds, notifications and settings windows.
- A port to Effect UI with a Qt or Porffor host. No public host can show text in the macOS menubar yet.
