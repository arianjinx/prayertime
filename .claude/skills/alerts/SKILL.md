---
name: alerts
description: Model-check when PrayerTime's adhan, notifications and reminders sound, with TLA+ and TLC. Use before and after any change to apps/app/Sources/PrayerCore/Alerts.swift, or to the tick, sleep, wake, clock-change or settings paths in apps/app/Sources/PrayerTime/App.swift.
---

# Alerts model

An adhan that plays twice, late, or out of nowhere wakes a family at night. Tests cover the clock traces someone thought to write. This model checks every order of ticks, sleeps, clock changes, settings toggles, screen changes, quits and launches within its bounds.

## Run

```sh
verification/alerts/check
```

It takes about 6 seconds and needs Java 17. It downloads TLC 1.7.4 to `~/.cache/tlaplus/v1.7.4/` on its first run. It passes only when both of these are true:

- `MCAlerts.cfg`, the rules the code uses, finds no error.
- `MCAlertsNoArming.cfg`, the old rule without arming, still breaks `NoSurprise`. This shows the check can still fail.

`scripts/verify.sh` runs it on every push.

## What it proves

In every reachable state with two alerts, a window of 2 steps, a retention of 5, a clock of up to 10 steps, sleeps of up to 4 and clock changes back of up to 3:

- **AtMostOnce.** An alert sounds at most once in one run of the app. The exception is a clock set back before an alert after `AlertBook` forgot it, more than `retention` (2 days) after it sounded. Then that prayer comes around again.
- **NeverLate.** An alert sounds at its time or up to `window` (10 minutes) after it, never before and never later.
- **NoSurprise.** Switching an alert on after its time, or starting the app after it, never sets it off.
- **NoMiss.** An alert that was on before its time sounds by the end of its window. The exceptions are a Mac that slept through the whole window, an app that was not running, and an alert switched off.

## Coverage

| Model | Code |
| --- | --- |
| `Tick` | `AlertBook.take` and `nextWake` in `apps/app/Sources/PrayerCore/Alerts.swift`; `Controller.tick()` in `apps/app/Sources/PrayerTime/App.swift` |
| `armed` | `AlertBook.armed` |
| `fired`, `Retention` | `AlertBook.fired`, `AlertBook.retention` |
| `Window` | `AlertBook.window` |
| `Sleep` | `Controller.woke()` after `NSWorkspace.didWakeNotification` |
| `SetBack` | `Controller.clockChanged()` after `NSSystemClockDidChange` |
| `Toggle` | `Controller.save()` from the Settings window and the Silent Mode item |
| `Screens` | `Controller.screensSlept()` and `screensWoke()`, and a change of `Display.value` |
| `Quit`, `Launch` | A new `Controller` starts with an empty `AlertBook` |
| `Settled` | Every handler above calls `tick()` synchronously on the main thread |

Last confirmed against the code at commit: see `git log -1 --format=%h -- verification/alerts`. When a change touches a file in this table, check that the model still describes it. Then commit the model and the code together, so that commit is the new sync point.

## Read a failure

Read the trace with the pstack `/statechart` skill. It tells the shortest path to the broken rule in plain words. Then decide which one it is:

- **A real bug.** The trace is a sequence a user can cause: a sleep, a clock change, a toggle. Fix the code. Do not weaken the property.
- **A modelling error.** The trace has a step the code cannot take. An example is a sleep while a tick is due, which `Settled` rules out because every handler ticks synchronously. Fix the model, and say in the commit which code fact the fix encodes.

## Out of scope

The model does not check:

- Prayer times themselves. `apps/app/Tests/PrayerCoreTests` checks those against Kemenag.
- Audio playback and music pausing in `Sounds.swift`.
- The notification centre's delivery.
- More than two alerts, or bounds larger than those above.
