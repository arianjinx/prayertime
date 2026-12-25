<p><img src="docs/icon.png" width="96" height="96" alt="PrayerTime icon"></p>

# PrayerTime

macOS menu bar app that counts down to the next prayer and plays the adhan. One native Swift binary.

![PrayerTime's menu bar countdown, with its Notifications and Sounds settings](docs/screenshot.png)

PrayerTime shows the next prayer and the time left until it in your menu bar. Click it to see the day's times, from Fajr to Isha, and the Hijri date.

For a city in Indonesia, the times come from the official schedule of Kemenag RI, the Ministry of Religious Affairs. Anywhere else, PrayerTime works them out with a method you choose, such as Muslim World League, Umm al-Qura, ISNA, Egypt or Karachi, with Shafi'i or Hanafi Asr.

## Install

1. Download `PrayerTime-<version>.dmg` from the [latest release](https://github.com/arianjinx/prayertime/releases/latest).
2. Open the DMG and drag PrayerTime onto the Applications folder.
3. Open PrayerTime from Applications. The countdown appears in the menu bar.
4. Open Settings… from its menu and set your location, by your current location or by typing a city.

PrayerTime needs macOS 14 or later on a Mac with Apple silicon. Each release is signed and notarized by Apple, so it opens with no warning. On its first run it adds itself to System Settings › General › Login Items & Extensions (Login Items on macOS 14), so it starts each time you log in. Turn that off with Start at Login in its menu.

## Use

At each prayer PrayerTime can show a notification, play the adhan, or both. You pick the adhan for each prayer: Makkah, Madinah, a Fajr adhan, or your own sound file. It can play a dua after the adhan, remind you before Fajr or sunrise, and pause Music or Spotify while the adhan plays.

Change all of this in Settings…, from the menu bar. PrayerTime is in English, French and Arabic.

## Permissions

PrayerTime asks for each permission only when a setting needs it. Everything else works if you say no.

| Permission | When it asks | Why |
| --- | --- | --- |
| Location Services | When you choose Current location | To find your city and work out its prayer times. You can type a city instead. |
| Notifications | On launch, while any prayer alert or reminder is on | To show a notification at each prayer and each reminder. |
| Automation, for Music or Spotify | The first time the adhan plays while Music or Spotify is open | To pause the music during the adhan and start it again after. Turn off "Pause music during the adhan" to skip this. |

PrayerTime connects to the internet for two things only. It turns a city name or your location into a place, through Apple's location service. For a place in Indonesia, it looks up the city's Kemenag id and fetches its monthly schedule from [api.myquran.com](https://api.myquran.com). It keeps each month in `~/Library/Caches/prayertime` and sends nothing else.

## Uninstall

1. Open the PrayerTime menu and turn off Start at Login.
2. Choose Quit from the same menu.
3. Drag PrayerTime from Applications to the Trash.
4. To remove its settings and saved schedules too, run:

   ```sh
   defaults delete me.arianpradana.prayertime
   rm -rf ~/Library/Caches/prayertime
   ```

## Build from source

You need a Mac with Apple silicon, Xcode with Swift 6.2 or later, and [Bun](https://bun.sh).

```sh
bash .agents/setup
bun run install:app
```

`bun run install:app` builds `dist/PrayerTime.app`, copies it to Applications and opens it. It needs a Developer ID or Apple Development certificate. Without one, run `scripts/bundle.sh` and open the app in `dist/`. `scripts/release.sh` builds the DMG for a release. [AGENTS.md](AGENTS.md) lists every command and how the code is laid out, and [GOAL.md](GOAL.md) holds the goals the project measures itself against.

## Contributing

This is a personal project. Open an issue before you send a pull request.

## Credits

- The Makkah and Madinah adhans come from Wikimedia Commons, and the Fajr adhan and the dua from the Internet Archive. Each is in the public domain or under CC0 1.0. [The sound credits](apps/app/assets/sounds/CREDITS.md) name each recording and its source.
- Indonesian prayer times are Kemenag RI's published schedule, served by the [myQuran API](https://api.myquran.com).

## License

The code is under the [MIT License](LICENSE), © 2026 Arian Pradana. The sound files keep the terms in [their credits](apps/app/assets/sounds/CREDITS.md).

Made by [arianjinx](https://arianpradana.me).
