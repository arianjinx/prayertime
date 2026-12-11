# Language

The app speaks English, French or Arabic, following the user's languages, and Settings > Advanced can force Arabic.

## Sub-features

- Prayer names, the menu, the Settings window and notifications all follow the language.

## How to get to it (user POV)

System Settings > General > Language & Region, or PrayerTime Settings > Advanced > Always use Arabic.

## Driving it with scripts/drive

`scripts/drive '{"forceArabic":true}' 2` draws a title such as `الفجر -8:10:46`.

## Gotchas

The window's right-to-left layout is not in the trace.
