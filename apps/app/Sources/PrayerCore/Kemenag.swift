import Foundation

/// Kemenag RI's published schedule as api.myquran.com serves it: one month for one city.
public enum Kemenag {
  struct Month: Decodable {
    struct Data: Decodable { let jadwal: [Day] }
    struct Day: Decodable { let date: String, subuh: String, terbit: String, dzuhur: String, ashar: String, maghrib: String, isya: String }
    let status: Bool
    let data: Data
  }

  struct Search: Decodable {
    struct City: Decodable { let id: String, lokasi: String }
    let status: Bool
    let data: [City]
  }

  /// A city id is a plain number. It becomes a URL path and a cache file name, so nothing else is trusted.
  public static func isCityID(_ id: String) -> Bool {
    (1...6).contains(id.count) && id.allSatisfy { $0.isASCII && $0.isNumber }
  }

  public static func monthURL(city: String, month: String) -> URL {
    URL(string: "https://api.myquran.com/v2/sholat/jadwal/\(city)/\(month.replacingOccurrences(of: "-", with: "/"))")!
  }

  public static func searchURL(_ name: String) -> URL {
    // Dots are encoded too, so a name such as ".." stays one path segment and never climbs out of /cari/.
    let q = name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed.subtracting(CharacterSet(charactersIn: "/."))) ?? name
    return URL(string: "https://api.myquran.com/v2/sholat/kota/cari/\(q)")!
  }

  /// The days of one month, or nil when the body is not a complete, well-formed schedule.
  public static func parseMonth(_ body: Data, in zone: TimeZone) -> [DaySchedule]? {
    guard let month = try? JSONDecoder().decode(Month.self, from: body), month.status, !month.data.jadwal.isEmpty else { return nil }
    var days: [DaySchedule] = []
    for d in month.data.jadwal {
      guard let day = LocalDay(iso: d.date) else { return nil }
      var times: [Prayer: Date] = [:]
      for (p, hhmm) in zip(Prayer.allCases, [d.subuh, d.terbit, d.dzuhur, d.ashar, d.maghrib, d.isya]) {
        guard let at = day.at(hhmm, in: zone) else { return nil }
        times[p] = at
      }
      guard Prayer.allCases.dropFirst().allSatisfy({ times[$0]! > times[Prayer(rawValue: $0.rawValue - 1)!]! }) else { return nil }
      days.append(DaySchedule(day: day, times: PrayerTimes(times), source: .kemenag))
    }
    return days
  }

  /// The city id whose name best matches a place name, preferring a city ("KOTA") over a regency.
  public static func parseSearch(_ body: Data, for name: String) -> String? {
    guard let result = try? JSONDecoder().decode(Search.self, from: body), result.status else { return nil }
    let want = name.uppercased()
    let ranked = result.data.filter { isCityID($0.id) }.sorted { a, b in
      func score(_ c: Search.City) -> Int {
        let bare = c.lokasi.replacingOccurrences(of: "KOTA ", with: "").replacingOccurrences(of: "KAB. ", with: "")
        return (bare == want ? 4 : 0) + (c.lokasi.hasPrefix("KOTA") ? 1 : 0)
      }
      return score(a) > score(b)
    }
    return ranked.first?.id
  }
}
