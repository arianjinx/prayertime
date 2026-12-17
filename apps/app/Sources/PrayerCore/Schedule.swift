import Foundation

public enum Prayer: Int, CaseIterable, Codable, Sendable {
  case fajr, sunrise, dhuhr, asr, maghrib, isha
}

/// A civil date in some time zone, with no time of day.
public struct LocalDay: Hashable, Comparable, Codable, Sendable, CustomStringConvertible {
  public let year: Int, month: Int, day: Int

  public init(year: Int, month: Int, day: Int) {
    self.year = year
    self.month = month
    self.day = day
  }

  public init(_ date: Date, in zone: TimeZone) {
    let c = Calendar.gregorian(zone).dateComponents([.year, .month, .day], from: date)
    self.init(year: c.year!, month: c.month!, day: c.day!)
  }

  /// Parses "2026-12-11".
  public init?(iso: String) {
    let parts = iso.split(separator: "-").compactMap { Int($0) }
    guard parts.count == 3 else { return nil }
    self.init(year: parts[0], month: parts[1], day: parts[2])
  }

  public var description: String { String(format: "%04d-%02d-%02d", year, month, day) }
  public var monthKey: String { String(format: "%04d-%02d", year, month) }

  public func start(in zone: TimeZone) -> Date {
    Calendar.gregorian(zone).date(from: DateComponents(year: year, month: month, day: day))!
  }

  public func adding(days: Int) -> LocalDay {
    LocalDay(Calendar.gregorian(.gmt).date(byAdding: .day, value: days, to: start(in: .gmt))!, in: .gmt)
  }

  /// A wall-clock time on this day, such as "04:12".
  public func at(_ hhmm: String, in zone: TimeZone) -> Date? {
    let parts = hhmm.split(separator: ":").compactMap { Int($0) }
    guard parts.count == 2 else { return nil }
    return Calendar.gregorian(zone).date(from: DateComponents(year: year, month: month, day: day, hour: parts[0], minute: parts[1]))
  }

  public static func < (a: LocalDay, b: LocalDay) -> Bool { (a.year, a.month, a.day) < (b.year, b.month, b.day) }
}

extension Calendar {
  static func gregorian(_ zone: TimeZone) -> Calendar {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = zone
    return c
  }
}

public struct Place: Codable, Equatable, Sendable {
  public var name: String
  public var latitude: Double
  public var longitude: Double
  public var elevation: Double
  public var timeZoneID: String
  public var countryCode: String
  /// The city's id in Kemenag's published schedule, for places in Indonesia.
  public var kemenagID: String?

  public init(name: String, latitude: Double, longitude: Double, elevation: Double = 0, timeZoneID: String, countryCode: String, kemenagID: String? = nil) {
    self.name = name
    self.latitude = latitude
    self.longitude = longitude
    self.elevation = elevation
    self.timeZoneID = timeZoneID
    self.countryCode = countryCode
    self.kemenagID = kemenagID
  }

  public var timeZone: TimeZone { TimeZone(identifier: timeZoneID) ?? .current }

  /// Kota Malang at the point Kemenag computes its schedule for: 7° 58′ 56.64″ S, 112° 37′ 46.99″ E.
  public static let malang = Place(
    name: "Malang", latitude: -7.9824, longitude: 112.629719, timeZoneID: "Asia/Jakarta", countryCode: "ID", kemenagID: "1634")
}

public struct PrayerTimes: Equatable, Sendable {
  private var times: [Date]

  public init(_ times: [Prayer: Date]) { self.times = Prayer.allCases.map { times[$0]! } }

  public subscript(p: Prayer) -> Date {
    get { times[p.rawValue] }
    set { times[p.rawValue] = newValue }
  }
}

public struct DaySchedule: Equatable, Sendable {
  public enum Source: Sendable { case kemenag, calculated }
  public let day: LocalDay
  public var times: PrayerTimes
  public let source: Source

  public init(day: LocalDay, times: PrayerTimes, source: Source) {
    self.day = day
    self.times = times
    self.source = source
  }
}

public struct Upcoming: Equatable, Sendable {
  public let prayer: Prayer
  public let at: Date
}

public func nextPrayer(_ days: [DaySchedule], after now: Date) -> Upcoming? {
  for day in days {
    for p in Prayer.allCases where day.times[p] > now { return Upcoming(prayer: p, at: day.times[p]) }
  }
  return nil
}

/// Remaining time rounded up to the whole second, so "-0:00:00" lands exactly on the prayer time.
public func countdown(from now: Date, to at: Date) -> String {
  let total = max(0, Int((at.timeIntervalSince(now)).rounded(.up)))
  let m = total / 60 % 60, s = total % 60
  return "-\(total / 3600):\(m < 10 ? "0" : "")\(m):\(s < 10 ? "0" : "")\(s)"
}

/// "15.12": the wall-clock time at the place, in the menu's format.
public func clock(_ at: Date, in zone: TimeZone) -> String {
  let c = Calendar.gregorian(zone).dateComponents([.hour, .minute], from: at)
  return String(format: "%02d.%02d", c.hour!, c.minute!)
}
