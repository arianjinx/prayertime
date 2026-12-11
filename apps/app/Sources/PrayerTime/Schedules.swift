import Foundation
import PrayerCore

/// Days for the menubar: Kemenag's published month from the cache when the settings allow it,
/// else the calculation. A missing month is fetched once in the background, and `onFetched` runs
/// when it lands so the times switch to the published ones.
final class Schedules {
  var onFetched: () -> Void = {}
  private var months: [String: [DaySchedule]] = [:]
  private var fetching: Set<String> = []
  private var failed: Set<String> = []

  func days(around today: LocalDay, place: Place, calc: Calculation) -> [DaySchedule] {
    (-1...1).map { day(today.adding(days: $0), place: place, calc: calc) }
  }

  func day(_ day: LocalDay, place: Place, calc: Calculation) -> DaySchedule {
    if calc.usesPublishedSchedule(at: place), let city = place.kemenagID,
      let published = month(city: city, month: day.monthKey, zone: place.timeZone)?.first(where: { $0.day == day })
    {
      return adjusted(published, calc)
    }
    return calculate(day, at: place, calc, ramadan: Hijri(day, offset: calc.hijriOffset).isRamadan)
  }

  /// Forgets what is in memory and which fetches failed, so the next read goes to disk and the network again.
  func refresh() {
    months = [:]
    failed = []
  }

  private func month(city: String, month: String, zone: TimeZone) -> [DaySchedule]? {
    let key = "\(city)-\(month)"
    if let hit = months[key] { return hit }
    if let data = Cache.read(city: city, month: month), let days = Kemenag.parseMonth(data, in: zone) {
      months[key] = days
      return days
    }
    fetch(city: city, month: month, key: key, zone: zone)
    return nil
  }

  private func fetch(city: String, month: String, key: String, zone: TimeZone) {
    guard !fetching.contains(key), !failed.contains(key) else { return }
    fetching.insert(key)
    var request = URLRequest(url: Kemenag.monthURL(city: city, month: month), timeoutInterval: 15)
    request.setValue("PrayerTime (arianpradana.me)", forHTTPHeaderField: "User-Agent")
    URLSession.shared.dataTask(with: request) { data, response, _ in
      let ok = (response as? HTTPURLResponse)?.statusCode == 200
      let days = ok ? data.flatMap { Kemenag.parseMonth($0, in: zone) } : nil
      DispatchQueue.main.async {
        self.fetching.remove(key)
        guard let data, let days else {
          self.failed.insert(key)
          return
        }
        Cache.write(data, city: city, month: month)
        self.months[key] = days
        self.onFetched()
      }
    }.resume()
  }
}
