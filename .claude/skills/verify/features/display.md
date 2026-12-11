# Display options

Settings > General: the icon on or off, the prayer's name in full, as one letter or hidden, and the countdown or the time.

## Sub-features

- `{"display":{"name":"letter","value":"time"}}` shows e.g. `A 15.12`, drawn once and not again until the prayer changes.
- `{"display":{"name":"hidden"}}` shows only `-1:02:03`.

## How to get to it (user POV)

Menu > Settings… > General.

## Driving it with scripts/drive

`scripts/drive '{"display":{"name":"letter","value":"time"}}' 4` prints one line. With no countdown on screen the app has nothing to redraw until the next prayer.

## Gotchas

The icon is not in the trace. A screenshot proves it.
