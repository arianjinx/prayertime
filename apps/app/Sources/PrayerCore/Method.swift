import Foundation

/// A published convention for the twilight angles and fixed offsets behind the six times.
public enum Method: String, CaseIterable, Codable, Sendable {
  case kemenag, muslimWorldLeague, northAmerica, egypt, ummAlQura, karachi, dubai, qatar, kuwait, singapore, malaysia,
    turkey, tehran, france

  public struct Rules: Sendable {
    var fajrAngle: Double
    var ishaAngle: Double
    var ishaMinutesAfterMaghrib: Double? = nil
    var ramadanIshaMinutes: Double? = nil
    var maghribAngle: Double? = nil
    /// The sun's altitude at sunrise and sunset, when the method fixes it instead of taking the
    /// refraction, the sun's radius and the place's height.
    var horizon: Double? = nil
    /// Take Asr's noon shadow from the sun's declination at 00:00 UT of the day.
    var asrNoonShadowAtMidnightUTC = false
    var offsetSeconds: [Prayer: Double] = [:]
    var roundUp = false
  }

  /// Kemenag's method as its program computes the published schedule: sunrise and Maghrib at −1°,
  /// Asr's noon shadow at 00:00 UT, and its ihtiyat of +2 minutes (+3 on Dhuhr, −3 on sunrise),
  /// rounded up. Each offset is 0.04 s short of the ihtiyat: Kemenag's sun leads this one by that
  /// much (docs/DEVIATIONS.md).
  public var rules: Rules {
    switch self {
    case .kemenag:
      Rules(
        fajrAngle: 20, ishaAngle: 18, horizon: -1, asrNoonShadowAtMidnightUTC: true,
        offsetSeconds: [.fajr: 119.96, .sunrise: -180.04, .dhuhr: 179.96, .asr: 119.96, .maghrib: 119.96, .isha: 119.96],
        roundUp: true)
    case .muslimWorldLeague: Rules(fajrAngle: 18, ishaAngle: 17)
    case .northAmerica: Rules(fajrAngle: 15, ishaAngle: 15)
    case .egypt: Rules(fajrAngle: 19.5, ishaAngle: 17.5)
    case .ummAlQura: Rules(fajrAngle: 18.5, ishaAngle: 0, ishaMinutesAfterMaghrib: 90, ramadanIshaMinutes: 120)
    case .karachi: Rules(fajrAngle: 18, ishaAngle: 18)
    case .dubai: Rules(fajrAngle: 18.2, ishaAngle: 18.2, offsetSeconds: [.sunrise: -180, .dhuhr: 180, .asr: 180, .maghrib: 180])
    case .qatar: Rules(fajrAngle: 18, ishaAngle: 0, ishaMinutesAfterMaghrib: 90)
    case .kuwait: Rules(fajrAngle: 18, ishaAngle: 17.5)
    case .singapore: Rules(fajrAngle: 20, ishaAngle: 18, offsetSeconds: [.dhuhr: 60], roundUp: true)
    case .malaysia: Rules(fajrAngle: 20, ishaAngle: 18, offsetSeconds: [.dhuhr: 60], roundUp: true)
    case .turkey: Rules(fajrAngle: 18, ishaAngle: 17, offsetSeconds: [.sunrise: -420, .dhuhr: 300, .asr: 240, .maghrib: 420])
    case .tehran: Rules(fajrAngle: 17.7, ishaAngle: 14, maghribAngle: 4.5)
    case .france: Rules(fajrAngle: 12, ishaAngle: 12)
    }
  }

  /// The convention most mosques use in a country, by its ISO 3166 code.
  public static func detect(countryCode: String) -> Method {
    switch countryCode.uppercased() {
    case "ID": .kemenag
    case "MY": .malaysia
    case "SG", "BN": .singapore
    case "SA", "YE", "BH", "OM": .ummAlQura
    case "AE": .dubai
    case "QA": .qatar
    case "KW": .kuwait
    case "EG", "SD", "LY", "SY", "LB", "IQ", "JO", "PS", "DZ", "TN", "MA": .egypt
    case "PK", "IN", "BD", "AF", "LK": .karachi
    case "TR": .turkey
    case "IR": .tehran
    case "FR", "BE", "CH", "LU": .france
    case "US", "CA", "MX": .northAmerica
    default: .muslimWorldLeague
    }
  }
}

public enum Madhab: String, CaseIterable, Codable, Sendable {
  case shafii, hanafi
  var shadowFactor: Double { self == .shafii ? 1 : 2 }
}

/// How to bound Fajr and Isha where twilight lasts all night or the angle is never reached.
public enum HighLatitudeRule: String, CaseIterable, Codable, Sendable {
  case automatic, middleOfTheNight, seventhOfTheNight, twilightAngle

  func resolved(latitude: Double) -> HighLatitudeRule {
    guard self == .automatic else { return self }
    return abs(latitude) >= 48 ? .seventhOfTheNight : .middleOfTheNight
  }
}

public struct Calculation: Codable, Equatable, Sendable {
  /// Nil picks the method from the place's country.
  public var method: Method?
  public var madhab: Madhab = .shafii
  public var highLatitude: HighLatitudeRule = .automatic
  public var fajrAngle: Double?
  public var ishaAngle: Double?
  /// Minutes added to each time after the method, sunrise included.
  public var adjustments: [Prayer: Int] = [:]
  /// Days added to the Hijri date, from -2 to 2.
  public var hijriOffset = 0

  public init() {}

  public func method(for place: Place) -> Method { method ?? Method.detect(countryCode: place.countryCode) }

  /// Kemenag's own schedule is used as is only when nothing here asks for a different time, and only
  /// for a well-formed city id, since a version before ids were checked may have saved any string.
  public func usesPublishedSchedule(at place: Place) -> Bool {
    place.kemenagID.map(Kemenag.isCityID) == true && method(for: place) == .kemenag && madhab == .shafii && fajrAngle == nil && ishaAngle == nil
  }
}

/// The six times for one day at one place. Every time is always present and in order: where the
/// sun never reaches an angle, the high-latitude rule bounds it, and where it never rises or sets,
/// the times of the nearest latitude that has a sunrise, 65°, stand in.
public func calculate(_ day: LocalDay, at place: Place, _ calc: Calculation, ramadan: Bool = false) -> DaySchedule {
  let method = calc.method(for: place)
  let rules = method.rules
  let zone = place.timeZone
  let start = day.start(in: zone)
  let noon = start.addingTimeInterval(12 * 3600)
  let utcMidnight = LocalDay(noon, in: .gmt).start(in: .gmt)

  func solve(latitude: Double) -> [Prayer: Date]? {
    let sun = SolarDay(latitude: latitude, longitude: place.longitude, midnightUTC: utcMidnight)
    let horizon = rules.horizon ?? -0.8333 - 0.0347 * sqrt(max(0, place.elevation))
    guard let sunrise = sun.time(altitude: horizon, morning: true), let sunset = sun.time(altitude: horizon, morning: false)
    else { return nil }
    let dhuhr = sun.transit()
    let noonDeclination = rules.asrNoonShadowAtMidnightUTC ? Sun(at: utcMidnight).declination : nil
    let asr =
      sun.asr(shadowFactor: calc.madhab.shadowFactor, noonDeclination: noonDeclination)
      ?? Date(timeIntervalSince1970: (dhuhr.timeIntervalSince1970 + sunset.timeIntervalSince1970) / 2)
    let night = sunrise.addingTimeInterval(86400).timeIntervalSince(sunset)
    let fajrAngle = calc.fajrAngle ?? rules.fajrAngle
    let ishaAngle = calc.ishaAngle ?? rules.ishaAngle
    let rule = calc.highLatitude.resolved(latitude: latitude)
    func portion(_ angle: Double) -> Double {
      switch rule {
      case .middleOfTheNight, .automatic: 0.5
      case .seventhOfTheNight: 1.0 / 7
      case .twilightAngle: angle / 60
      }
    }
    let earliestFajr = sunrise.addingTimeInterval(-portion(fajrAngle) * night)
    let fajr = sun.time(altitude: -fajrAngle, morning: true).map { max($0, earliestFajr) } ?? earliestFajr
    let maghrib = rules.maghribAngle.map { angle in
      let latest = sunset.addingTimeInterval(angle / 60 * night)
      return sun.time(altitude: -angle, morning: false).map { min($0, latest) } ?? latest
    } ?? sunset
    let isha: Date
    if let minutes = (ramadan ? rules.ramadanIshaMinutes : nil) ?? rules.ishaMinutesAfterMaghrib, calc.ishaAngle == nil {
      isha = maghrib.addingTimeInterval(minutes * 60)
    } else {
      let latestIsha = sunset.addingTimeInterval(portion(ishaAngle) * night)
      isha = sun.time(altitude: -ishaAngle, morning: false).map { min($0, latestIsha) } ?? latestIsha
    }
    return [.fajr: fajr, .sunrise: sunrise, .dhuhr: dhuhr, .asr: asr, .maghrib: maghrib, .isha: isha]
  }

  let raw = solve(latitude: place.latitude) ?? solve(latitude: place.latitude < 0 ? -65 : 65)!
  var times: [Prayer: Date] = [:]
  for p in Prayer.allCases {
    let shifted = raw[p]!.addingTimeInterval((rules.offsetSeconds[p] ?? 0) + Double(calc.adjustments[p] ?? 0) * 60)
    times[p] = roundToMinute(shifted, up: rules.roundUp)
  }
  return DaySchedule(day: day, times: PrayerTimes(times), source: .calculated)
}

func roundToMinute(_ date: Date, up: Bool) -> Date {
  let minutes = date.timeIntervalSince1970 / 60
  return Date(timeIntervalSince1970: (up ? minutes.rounded(.up) : minutes.rounded()) * 60)
}

/// A published schedule with the user's per-prayer minutes on top.
public func adjusted(_ schedule: DaySchedule, _ calc: Calculation) -> DaySchedule {
  var s = schedule
  for p in Prayer.allCases { s.times[p] = s.times[p].addingTimeInterval(Double(calc.adjustments[p] ?? 0) * 60) }
  return s
}
