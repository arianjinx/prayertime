---
name: verify
description: Drive the real PrayerTime menubar app on this Mac and prove what its status item shows for given settings, from the app's own trace of every title it draws. Use to prove a change to the countdown, the display options, the place, the method or the language.
---

# Verify PrayerTime

PrayerTime is a macOS status item. On every redraw, `-trace YES` makes it write one line to stderr: `<unix time> <title as drawn> <next prayer unix time>`, and `notify <title>: <text>` for each notification. Settings go in as the `settings` default, a JSON value, passed as a launch argument. A launch argument overrides the saved default without writing to it, so a drive never touches the installed app's settings.

## Launch

```sh
scripts/drive '<settings json>' [seconds] [evidence file]
```

It builds the release binary if it is missing, starts it, waits, stops it and prints the trace. The app is ready when its first trace line appears, about 0.1 s after launch. Only one copy should run: the installed app and a drive draw two icons, but each keeps its own timer, so a drive is still valid. To quit the installed app first, run `osascript -e 'quit app "PrayerTime"'`.

## Doctor

```sh
swift build --package-path apps/app -c release --arch arm64 --product PrayerTime && scripts/drive '{}' 2
```

Healthy output is two or more lines, each a second apart, with a title such as `Fajr -8:10:46`. No lines at all means the app crashed before drawing. Run the binary bare to see why.

## Drive

Settings fields, from `apps/app/Sources/PrayerCore/Display.swift`, `Method.swift` and `Alerts.swift`:

- `display`: `{"showIcon": bool, "name": "full|letter|hidden", "value": "countdown|time"}`
- `place`: `{"name", "latitude", "longitude", "elevation", "timeZoneID", "countryCode", "kemenagID"}`. Leave it out for Kota Malang.
- `calculation`: `{"method": "kemenag|muslimWorldLeague|…", "madhab": "shafii|hanafi", "highLatitude", "fajrAngle", "ishaAngle", "adjustments": {"<prayer index 0-5>": minutes}, "hijriOffset"}`
- `alerts`: `{"adhan": [prayer indexes], "notify": [...], "reminderBeforeFajr": minutes, "silent": bool}`
- `forceArabic`: bool

The features in `features/` say what to set and what the trace must show.

## Evidence

The trace file is the evidence. By default it goes to `.amp/in/evidence/`, which git ignores and cleanup leaves in place. A proof states the settings, the trace lines, and the value they should equal: the published Kemenag time, or a countdown computed from the trace's own two timestamps. The menu's contents and the Settings window are not in the trace. Prove those with a screenshot on a Mac that allows screen recording, and say so when you cannot.

## Cleanup

`scripts/drive` kills only the process it started. Kill nothing by name. Evidence files stay.
