import Foundation
import PrayerCore

/// The settings live as one JSON value in the app's defaults, so a new field never breaks an old save.
enum Store {
  static let key = "settings"

  static func load(_ defaults: UserDefaults = .standard) -> Settings {
    defaults.data(forKey: key).map(Settings.decode) ?? Settings()
  }

  static func save(_ s: Settings, _ defaults: UserDefaults = .standard) {
    if let data = try? JSONEncoder().encode(s) { defaults.set(data, forKey: key) }
  }
}

/// Kemenag months on disk, one file per city and month, in the user's cache folder.
enum Cache {
  static let folder = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("prayertime")

  static func file(city: String, month: String) -> URL { folder.appendingPathComponent("\(city)-\(month).json") }

  static func read(city: String, month: String) -> Data? { try? Data(contentsOf: file(city: city, month: month)) }

  static func write(_ data: Data, city: String, month: String) {
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try? data.write(to: file(city: city, month: month), options: .atomic)
  }
}
