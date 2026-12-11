import Foundation

public struct Display: Codable, Equatable, Sendable {
  public enum Name: String, CaseIterable, Codable, Sendable { case full, letter, hidden }
  public enum Value: String, CaseIterable, Codable, Sendable { case countdown, time }
  public var showIcon = true
  public var name: Name = .full
  public var value: Value = .countdown
  public init() {}
}

public enum Language: String, CaseIterable, Codable, Sendable {
  case english = "en", french = "fr", arabic = "ar"

  /// The first of the user's languages that the app speaks, or English.
  public static func preferred(_ preferred: [String], forceArabic: Bool) -> Language {
    if forceArabic { return .arabic }
    for code in preferred {
      if let match = allCases.first(where: { code.hasPrefix($0.rawValue) }) { return match }
    }
    return .english
  }

  public var isRightToLeft: Bool { self == .arabic }
}

public struct Settings: Codable, Equatable, Sendable {
  /// Nil uses Location Services when allowed, and Kota Malang until a place is known.
  public var place: Place?
  public var useLocationServices = false
  public var calculation = Calculation()
  public var display = Display()
  public var alerts = AlertSettings()
  public var forceArabic = false

  public init() {}

  /// Reads settings saved by any version: the saved JSON is laid over the defaults key by key, so
  /// a field an older version never wrote takes its default and every saved field keeps its value.
  public static func decode(_ data: Data) -> Settings {
    guard let saved = try? JSONSerialization.jsonObject(with: data),
      let defaults = try? JSONSerialization.jsonObject(with: JSONEncoder().encode(Settings())),
      let merged = try? JSONSerialization.data(withJSONObject: overlay(saved, on: defaults)),
      let settings = try? JSONDecoder().decode(Settings.self, from: merged)
    else { return Settings() }
    return settings
  }

  private static func overlay(_ saved: Any, on base: Any) -> Any {
    guard let saved = saved as? [String: Any], let base = base as? [String: Any] else { return saved }
    return base.merging(saved) { old, new in overlay(new, on: old) }
  }
}

/// The menubar text for the next prayer, such as "Asr -1:02:03", "A 15.12" or "-1:02:03".
public func title(_ next: Upcoming, now: Date, display: Display, strings: Strings, zone: TimeZone) -> String {
  let value = display.value == .countdown ? countdown(from: now, to: next.at) : clock(next.at, in: zone)
  let name = strings.name(next.prayer, on: LocalDay(next.at, in: zone), weekdayIn: zone)
  switch display.name {
  case .full: return "\(name) \(value)"
  case .letter:
    let word = strings.language == .arabic && name.hasPrefix("ال") ? name.dropFirst(2) : Substring(name)
    return "\(word.first.map(String.init) ?? "") \(value)"
  case .hidden: return value
  }
}

public struct Hijri: Equatable, Sendable {
  public let day: Int, month: Int, year: Int

  /// The Umm al-Qura date of a civil day, moved by `offset` days for local moon sighting.
  public init(_ day: LocalDay, offset: Int) {
    let utc = TimeZone(identifier: "UTC")!
    var cal = Calendar(identifier: .islamicUmmAlQura)
    cal.timeZone = utc
    let noon = day.start(in: utc).addingTimeInterval(Double(offset) * 86400 + 12 * 3600)
    let c = cal.dateComponents([.day, .month, .year], from: noon)
    self.day = c.day!
    month = c.month!
    year = c.year!
  }

  public var isRamadan: Bool { month == 9 }
}
