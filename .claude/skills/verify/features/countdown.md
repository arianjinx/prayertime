# Countdown

The menubar shows the next prayer and the time left, rounded up to the whole second, redrawn just after each wall-clock second.

## Sub-features

- After Isha, the next prayer is tomorrow's Fajr.
- Dhuhr shows as Jumuah on a Friday at the place.

## How to get to it (user POV)

Start the app. The title is in the menubar.

## Driving it with scripts/drive

`scripts/drive '{}' 6`. Each line's first number has a fraction under 0.050, so the redraw is less than 50 ms after the second. The title's time equals the ceiling of the last number minus the first. `scripts/score` checks this as R2.

## Gotchas

The first line is the launch draw, which can fall at any fraction of a second. Skip it.
