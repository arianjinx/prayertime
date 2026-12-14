import Foundation
import Testing

@testable import PrayerCore

let jakarta = TimeZone(identifier: "Asia/Jakarta")!

func published(_ month: String) throws -> [DaySchedule] {
  let url = try #require(Bundle.module.url(forResource: "kota-malang-\(month)", withExtension: "json", subdirectory: "fixtures"))
  return try #require(Kemenag.parseMonth(Data(contentsOf: url), in: jakarta))
}

func at(_ iso: String) -> Date { ISO8601DateFormatter().date(from: iso)! }

@Suite struct AgainstKemenag {
  @Test func calculationMatchesThePublishedScheduleToTheMinute() throws {
    var calc = Calculation()
    calc.method = .kemenag
    var misses: [String] = []
    for day in try published("2026-06") + published("2026-12") {
      let ours = calculate(day.day, at: .malang, calc)
      for p in Prayer.allCases {
        let diff = ours.times[p].timeIntervalSince(day.times[p]) / 60
        #expect(abs(diff) <= 1, "\(day.day) \(p) is \(diff) min off")
        if diff != 0 { misses.append("\(day.day) \(p) \(diff)") }
      }
    }
    #expect(misses.count <= 2, "\(misses)")
  }

  @Test func automaticMethodInIndonesiaIsKemenagAndUsesThePublishedSchedule() {
    let calc = Calculation()
    #expect(calc.method(for: .malang) == .kemenag)
    #expect(calc.usesPublishedSchedule(at: .malang))
    var hanafi = calc
    hanafi.madhab = .hanafi
    #expect(!hanafi.usesPublishedSchedule(at: .malang))
    var mwl = calc
    mwl.method = .muslimWorldLeague
    #expect(!mwl.usesPublishedSchedule(at: .malang))
  }

  @Test func perPrayerMinutesMoveThePublishedTimes() throws {
    let day = try published("2026-12")[10]
    var calc = Calculation()
    calc.adjustments = [.sunrise: -3, .isha: 5]
    let moved = adjusted(day, calc)
    #expect(moved.times[.sunrise] == day.times[.sunrise].addingTimeInterval(-180))
    #expect(moved.times[.isha] == day.times[.isha].addingTimeInterval(300))
    #expect(moved.times[.asr] == day.times[.asr])
  }

  @Test func aBrokenOrOutOfOrderMonthIsRefused() throws {
    #expect(Kemenag.parseMonth(Data("{\"status\":false,\"data\":{\"jadwal\":[]}}".utf8), in: jakarta) == nil)
    #expect(Kemenag.parseMonth(Data("<html>".utf8), in: jakarta) == nil)
    let swapped = """
      {"status":true,"data":{"jadwal":[{"date":"2026-12-01","subuh":"03:50","terbit":"05:05","dzuhur":"11:30","ashar":"11:10","maghrib":"17:55","isya":"19:08"}]}}
      """
    #expect(Kemenag.parseMonth(Data(swapped.utf8), in: jakarta) == nil)
    let ok = swapped.replacingOccurrences(of: "11:10", with: "14:52")
    #expect(Kemenag.parseMonth(Data(ok.utf8), in: jakarta)?.first?.times[.asr] == at("2026-12-01T14:52:00+07:00"))
  }

  @Test func theSearchPicksTheCityOverTheRegency() {
    let body = Data(#"{"status":true,"data":[{"id":"1419","lokasi":"KAB. PEMALANG"},{"id":"1614","lokasi":"KAB. MALANG"},{"id":"1634","lokasi":"KOTA MALANG"}]}"#.utf8)
    #expect(Kemenag.parseSearch(body, for: "Malang") == "1634")
    #expect(Kemenag.parseSearch(body, for: "Pemalang") == "1419")
  }

  /// The id becomes a URL path and a cache file name, so only a plain number from the server is kept.
  @Test func aCityIDThatIsNotANumberIsNeverUsed() {
    let body = Data(#"{"status":true,"data":[{"id":"../../../Desktop/x","lokasi":"KOTA MALANG"},{"id":"1614","lokasi":"KAB. MALANG"}]}"#.utf8)
    #expect(Kemenag.parseSearch(body, for: "Malang") == "1614")
    var saved = Place.malang
    saved.kemenagID = "../../../Desktop/x"
    #expect(!Calculation().usesPublishedSchedule(at: saved))
    #expect(Calculation().usesPublishedSchedule(at: .malang))
    #expect(Kemenag.searchURL("..").standardized.absoluteString.hasSuffix("/sholat/kota/cari/%2E%2E"))
    #expect(Kemenag.searchURL("St. John's").absoluteString.hasSuffix("/cari/St%2E%20John's"))
  }
}

@Suite struct Calculating {
  static let places: [Place] = [
    .malang,
    Place(name: "Makkah", latitude: 21.4225, longitude: 39.8262, timeZoneID: "Asia/Riyadh", countryCode: "SA"),
    Place(name: "Oslo", latitude: 59.91, longitude: 10.75, timeZoneID: "Europe/Oslo", countryCode: "NO"),
    Place(name: "Tromsø", latitude: 69.65, longitude: 18.96, timeZoneID: "Europe/Oslo", countryCode: "NO"),
    Place(name: "Ushuaia", latitude: -54.8, longitude: -68.3, timeZoneID: "America/Argentina/Ushuaia", countryCode: "AR"),
    Place(name: "Kiritimati", latitude: 1.87, longitude: -157.4, timeZoneID: "Pacific/Kiritimati", countryCode: "KI"),
    Place(name: "Honolulu", latitude: 21.3, longitude: -157.86, timeZoneID: "Pacific/Honolulu", countryCode: "US"),
  ]

  @Test func everyTimeExistsInOrderOnItsOwnDayAtEveryPlaceMethodAndSeason() {
    var calc = Calculation()
    for place in Self.places {
      for method in Method.allCases {
        calc.method = method
        for madhab in Madhab.allCases {
          calc.madhab = madhab
          for day in stride(from: 0, to: 365, by: 7).map({ LocalDay(year: 2026, month: 1, day: 1).adding(days: $0) }) {
            let s = calculate(day, at: place, calc)
            for p in Prayer.allCases.dropFirst() {
              #expect(s.times[p] > s.times[Prayer(rawValue: p.rawValue - 1)!], "\(place.name) \(method) \(day) \(p)")
            }
            let start = day.start(in: place.timeZone).addingTimeInterval(-3 * 3600)
            #expect(s.times[.dhuhr] > start && s.times[.dhuhr] < start.addingTimeInterval(30 * 3600), "\(place.name) \(day)")
          }
        }
      }
    }
  }

  @Test func midsummerInTromsøStillHasSixTimes() {
    let s = calculate(LocalDay(year: 2026, month: 6, day: 21), at: Self.places[3], Calculation())
    #expect(Prayer.allCases.dropFirst().allSatisfy { s.times[$0] > s.times[Prayer(rawValue: $0.rawValue - 1)!] })
  }

  @Test func hanafiAsrIsLaterThanShafii() {
    var calc = Calculation()
    let shafii = calculate(LocalDay(year: 2026, month: 3, day: 1), at: Self.places[1], calc).times[.asr]
    calc.madhab = .hanafi
    let hanafi = calculate(LocalDay(year: 2026, month: 3, day: 1), at: Self.places[1], calc).times[.asr]
    #expect(hanafi.timeIntervalSince(shafii) > 30 * 60)
  }

  @Test func ummAlQuraIshaIs90MinutesAfterMaghribAnd120InRamadan() {
    var calc = Calculation()
    calc.method = .ummAlQura
    let day = LocalDay(year: 2026, month: 3, day: 1)
    let normal = calculate(day, at: Self.places[1], calc)
    let ramadan = calculate(day, at: Self.places[1], calc, ramadan: true)
    #expect(normal.times[.isha].timeIntervalSince(normal.times[.maghrib]) == 90 * 60)
    #expect(ramadan.times[.isha].timeIntervalSince(ramadan.times[.maghrib]) == 120 * 60)
  }

  @Test func customAnglesAndAdjustmentsMoveOnlyTheirTimes() {
    var calc = Calculation()
    calc.method = .muslimWorldLeague
    let day = LocalDay(year: 2026, month: 9, day: 1)
    let base = calculate(day, at: Self.places[1], calc)
    calc.fajrAngle = 12
    calc.adjustments = [.maghrib: 4]
    let moved = calculate(day, at: Self.places[1], calc)
    #expect(moved.times[.fajr] > base.times[.fajr])
    #expect(moved.times[.maghrib].timeIntervalSince(base.times[.maghrib]) == 240)
    #expect(moved.times[.isha] == base.times[.isha])
  }

  @Test func theMethodFollowsTheCountry() {
    #expect(Method.detect(countryCode: "id") == .kemenag)
    #expect(Method.detect(countryCode: "SA") == .ummAlQura)
    #expect(Method.detect(countryCode: "TR") == .turkey)
    #expect(Method.detect(countryCode: "NO") == .muslimWorldLeague)
  }

  @Test func theHighLatitudeRuleIsPickedByLatitude() {
    #expect(HighLatitudeRule.automatic.resolved(latitude: 59.9) == .seventhOfTheNight)
    #expect(HighLatitudeRule.automatic.resolved(latitude: -7.9) == .middleOfTheNight)
    #expect(HighLatitudeRule.twilightAngle.resolved(latitude: 59.9) == .twilightAngle)
  }
}

@Suite struct Countdown {
  let prayer = at("2026-12-11T11:26:00+07:00")

  @Test func hitsZeroExactlyAtThePrayerTime() {
    #expect(countdown(from: prayer, to: prayer) == "-0:00:00")
    #expect(countdown(from: prayer.addingTimeInterval(-0.001), to: prayer) == "-0:00:01")
    #expect(countdown(from: prayer.addingTimeInterval(-1), to: prayer) == "-0:00:01")
    #expect(countdown(from: prayer.addingTimeInterval(-1.001), to: prayer) == "-0:00:02")
    #expect(countdown(from: at("2026-12-11T08:22:57+07:00"), to: prayer) == "-3:03:03")
  }

  @Test func afterIshaTheNextIsTomorrowsFajr() {
    let today = calculate(LocalDay(year: 2026, month: 12, day: 11), at: .malang, Calculation())
    let tomorrow = calculate(LocalDay(year: 2026, month: 12, day: 12), at: .malang, Calculation())
    #expect(nextPrayer([today, tomorrow], after: today.times[.isha]) == Upcoming(prayer: .fajr, at: tomorrow.times[.fajr]))
    #expect(nextPrayer([today, tomorrow], after: today.times[.asr])?.prayer == .maghrib)
  }

  @Test func dhuhrIsJumuahOnFridayAtThePlaceNotInUTC() {
    let kiritimati = TimeZone(identifier: "Pacific/Kiritimati")!
    let s = Strings(.english)
    #expect(s.name(.dhuhr, on: LocalDay(year: 2026, month: 12, day: 11), weekdayIn: kiritimati) == "Jumuah")
    #expect(s.name(.dhuhr, on: LocalDay(year: 2026, month: 12, day: 12), weekdayIn: kiritimati) == "Dhuhr")
    #expect(s.name(.asr, on: LocalDay(year: 2026, month: 12, day: 11), weekdayIn: kiritimati) == "Asr")
  }

  @Test func theTitleFollowsTheDisplaySettings() {
    let next = Upcoming(prayer: .asr, at: at("2026-12-10T08:12:00Z"))
    let now = next.at.addingTimeInterval(-3723)
    var d = Display()
    #expect(title(next, now: now, display: d, strings: Strings(.english), zone: jakarta) == "Asr -1:02:03")
    d.name = .letter
    d.value = .time
    #expect(title(next, now: now, display: d, strings: Strings(.english), zone: jakarta) == "A 15.12")
    #expect(title(next, now: now, display: d, strings: Strings(.arabic), zone: jakarta) == "ع 15.12")
    d.name = .hidden
    #expect(title(next, now: now, display: d, strings: Strings(.arabic), zone: jakarta) == "15.12")
    d.name = .full
    #expect(title(next, now: now, display: d, strings: Strings(.arabic), zone: jakarta) == "العصر 15.12")
  }
}

@Suite struct HijriAndText {
  @Test func ramadan1447StartsOn18February2026AndTheOffsetMovesIt() {
    let first = Hijri(LocalDay(year: 2026, month: 2, day: 18), offset: 0)
    #expect((first.day, first.month, first.year) == (1, 9, 1447))
    #expect(first.isRamadan)
    #expect(!Hijri(LocalDay(year: 2026, month: 2, day: 18), offset: -1).isRamadan)
    #expect(Hijri(LocalDay(year: 2026, month: 2, day: 17), offset: 1).isRamadan)
  }

  @Test func everyStringExistsInEveryLanguageWithTheSamePlaceholders() {
    for key in Strings.Key.allCases {
      let english = Strings(.english)[key]
      for lang in Language.allCases {
        let text = Strings(lang)[key]
        #expect(!text.isEmpty, "\(key) \(lang)")
        #expect(text.components(separatedBy: "%").count == english.components(separatedBy: "%").count, "\(key) \(lang)")
      }
    }
    #expect(Strings(.french).timeFor("15.12") == "Commence maintenant, à 15.12.")
    #expect(Strings(.arabic).reminder(minutes: 5) == "بعد 5 دقائق.")
    #expect(Strings(.arabic).reminder(minutes: 15) == "بعد 15 دقيقة.")
  }

  @Test func theLanguageFollowsTheUserUnlessArabicIsForced() {
    #expect(Language.preferred(["fr-FR", "en"], forceArabic: false) == .french)
    #expect(Language.preferred(["id-ID", "ar"], forceArabic: false) == .arabic)
    #expect(Language.preferred(["id-ID"], forceArabic: false) == .english)
    #expect(Language.preferred(["fr"], forceArabic: true) == .arabic)
  }

  @Test func settingsSavedByAnOlderVersionStillLoad() throws {
    #expect(Settings.decode(Data("{}".utf8)) == Settings())
    #expect(Settings.decode(Data("not json".utf8)) == Settings())
    let old = Settings.decode(Data(#"{"forceArabic":true,"display":{"showIcon":false},"alerts":{"adhan":[0],"volume":0.3}}"#.utf8))
    #expect(old.forceArabic && !old.display.showIcon && old.display.value == .countdown)
    #expect(old.alerts.adhan == [.fajr] && old.alerts.volume == 0.3 && old.alerts.notify == AlertSettings().notify)
    var s = Settings()
    s.place = .malang
    s.calculation.adjustments = [.isha: 2]
    s.alerts.adhan = [.fajr, .maghrib]
    #expect(Settings.decode(try JSONEncoder().encode(s)) == s)
  }
}
