# Place

Settings > Location: Location Services, or a city typed in. The times follow the city's own time zone, and the method follows its country unless one is picked.

## Sub-features

- In Indonesia, with the Kemenag method and Shafi'i Asr, the times come from Kemenag's published schedule for the city, cached per month.
- Elsewhere, or with any other method, they are calculated.

## How to get to it (user POV)

Menu > Settings… > Location, then type a city and press Search.

## Driving it with scripts/drive

`scripts/drive '{"place":{"name":"Makkah","latitude":21.4225,"longitude":39.8262,"elevation":0,"timeZoneID":"Asia/Riyadh","countryCode":"SA"}}' 3`. The last number on each line is the next prayer as a Unix time. Its wall-clock time in Asia/Riyadh must match Umm al-Qura's published time for that day to the minute.

## Gotchas

The geocoder and Location Services need the network and the user's permission, so a drive sets the place directly. The search itself is proved by hand.
