import Foundation

/// What can sound or show at a prayer: the adhan, a "time for" notification, or a reminder ahead of
/// Fajr or sunrise.
public enum AlertKind: String, Codable, Hashable, Sendable { case adhan, notice, reminder }

public struct Alert: Hashable, Sendable {
  public struct Key: Hashable, Codable, Sendable {
    public let kind: AlertKind, prayer: Prayer, day: LocalDay
  }
  public let key: Key
  public let fireAt: Date
  public var kind: AlertKind { key.kind }
  public var prayer: Prayer { key.prayer }
}

public struct AlertSettings: Codable, Equatable, Sendable {
  public var adhan: Set<Prayer> = []
  public var notify: Set<Prayer> = [.fajr, .dhuhr, .asr, .maghrib, .isha]
  /// Minutes ahead of Fajr and of sunrise; 0 turns the reminder off.
  public var reminderBeforeFajr = 0
  public var reminderBeforeSunrise = 0
  public var sound: Sound = .makkah
  public var fajrSound: Sound = .fajr
  public var customSoundPath: String?
  public var volume = 0.8
  public var dua = false
  public var silent = false
  public var pauseMusic = true

  public init() {}

  public enum Sound: String, CaseIterable, Codable, Sendable { case makkah, madinah, fajr, custom }
}

/// Every alert the settings ask for on these days, in time order.
public func plan(_ days: [DaySchedule], _ s: AlertSettings) -> [Alert] {
  var out: [Alert] = []
  for day in days {
    for p in Prayer.allCases {
      let at = day.times[p]
      if s.adhan.contains(p) { out.append(Alert(key: .init(kind: .adhan, prayer: p, day: day.day), fireAt: at)) }
      if s.notify.contains(p) { out.append(Alert(key: .init(kind: .notice, prayer: p, day: day.day), fireAt: at)) }
    }
    for (p, minutes) in [(Prayer.fajr, s.reminderBeforeFajr), (.sunrise, s.reminderBeforeSunrise)] where minutes > 0 {
      out.append(Alert(key: .init(kind: .reminder, prayer: p, day: day.day), fireAt: day.times[p].addingTimeInterval(Double(-minutes * 60))))
    }
  }
  return out.sorted { $0.fireAt < $1.fireAt }
}

/// Fires each planned alert at most once, and only within `window` of its time: an adhan heard
/// ten minutes late is noise, so a Mac that slept through a prayer stays quiet when it wakes.
/// An alert sounds only if an earlier tick planned it before its time, so switching it on, or
/// starting the app, just after a prayer never sets it off. Holds what fired for `retention`, so
/// setting the clock back less than that never repeats one. verification/alerts checks all three.
public struct AlertBook: Equatable, Sendable {
  public static let window: TimeInterval = 600
  public static let retention: TimeInterval = 2 * 86400
  public private(set) var fired: [Alert.Key: Date] = [:]
  public private(set) var armed: Set<Alert.Key> = []

  public init() {}

  /// The alerts due at `now`, marked fired.
  public mutating func take(_ planned: [Alert], now: Date) -> [Alert] {
    let due = planned.filter {
      armed.contains($0.key) && fired[$0.key] == nil && $0.fireAt <= now && now.timeIntervalSince($0.fireAt) <= Self.window
    }
    for a in due { fired[a.key] = a.fireAt }
    fired = fired.filter { now.timeIntervalSince($0.value) <= Self.retention }
    armed = Set(planned.filter { armed.contains($0.key) || $0.fireAt > now }.map(\.key))
    return due
  }

  /// The first instant after `now` at which `take` would return something.
  public func nextDue(_ planned: [Alert], after now: Date) -> Date? {
    planned.first { fired[$0.key] == nil && $0.fireAt > now }?.fireAt
  }
}

/// When the menubar next needs a redraw or an alert check. A seconds countdown on a lit screen
/// needs every wall-clock second; anything else needs only the next prayer, alert or midnight.
public func nextWake(now: Date, countdownVisible: Bool, nextPrayer: Date?, nextAlert: Date?, dayEnd: Date) -> Date {
  if countdownVisible { return Date(timeIntervalSince1970: (now.timeIntervalSince1970 - 0.002).rounded(.down) + 1.002) }
  return [nextPrayer, nextAlert, dayEnd].compactMap { $0 }.filter { $0 > now }.min() ?? dayEnd
}
