# Deviations from the references

GOAL.md names three sources of truth: Kemenag's published schedule, Kemenag's method, and Meeus. Each place where PrayerCore does something none of them states is listed here, with the reason.

## Kemenag's method, and what the schedule shows on top of it

PrayerCore computes Kemenag's schedule by Kemenag's own rules. Fajr is at 20° and Isha at 18°. Sunrise and Maghrib are at −1°, whatever the height of the place. Asr's noon shadow uses the sun's declination at 00:00 UT. The ihtiyat is +2 minutes, +3 on Dhuhr and −3 on sunrise, and every time is rounded up. Kota Malang sits at the point Kemenag's own site gives for it: 7° 58′ 56.64″ S, 112° 37′ 46.99″ E.

The sun is Meeus's higher-accuracy sun from chapter 25, built on VSOP87. Its Earth terms are the ones Meeus keeps in appendix III, as published by IMCCE (Bretagnon and Francou, VSOP87D). Kemenag's program reads the clock's time as the ephemeris' time, with no ΔT, so PrayerCore does too.

Two deviations are left:

- **Every time is 0.04 s earlier than the method gives.** Kemenag's sun leads this one by a few hundredths of a second, and the source of that lead is unknown. One constant for every prayer covers it. It is the only fitted number. With it, every time in the fixtures matches. Held-out data that the fit never saw also gets better. Against Kota Malang for all of 2025 and 2027, 11 of 4,380 times miss, down from 220 on the old model. Against Jakarta, Banda Aceh, Jayapura and Kupang for all of 2026, at each city's Kemenag point, 18 of 8,760 times miss, down from 389. A constant between −0.030 and −0.040 s does equally well on the held-out data. −0.040 s is the one that also holds every fixture.
- **20 to 22 March does not match.** On those days, Kemenag's schedule is up to a minute later than its own method, for every city and every year checked (2025 to 2027). The published minute goes up and then back down, for example Asr 14:52, 14:53, 14:53, 14:52 in Kota Malang. No ephemeris and no handling of the declination's sign reproduced it, and the September equinox shows nothing like it. It looks like a fault in Kemenag's program, so PrayerCore keeps the astronomy. No March month is in the fixtures.

Outside those days, two held-out times still miss, each within 0.05 s of a minute's edge: Dhuhr on 24 December 2025 in Kota Malang, and Dhuhr on 30 December 2026 in Kupang. Sunrise on 14 October 2026 in Kota Malang also misses, by 0.02 s. That is the limit of what one sun model fits.
