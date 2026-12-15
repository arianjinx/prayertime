// swift-tools-version: 6.2
import PackageDescription

let strict: [SwiftSetting] = [.treatAllWarnings(as: .error)]

let package = Package(
  name: "PrayerTime",
  platforms: [.macOS(.v14)],
  targets: [
    .target(name: "PrayerCore", swiftSettings: strict),
    .executableTarget(
      name: "PrayerTime",
      dependencies: ["PrayerCore"],
      swiftSettings: strict + [.defaultIsolation(MainActor.self)]),
    .executableTarget(name: "Meter", dependencies: ["PrayerCore"], swiftSettings: strict),
    .testTarget(name: "PrayerCoreTests", dependencies: ["PrayerCore"], resources: [.copy("fixtures")], swiftSettings: strict),
  ]
)
