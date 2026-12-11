// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "PrayerTime",
  platforms: [.macOS(.v14)],
  targets: [
    .target(name: "PrayerCore"),
    .executableTarget(
      name: "PrayerTime",
      dependencies: ["PrayerCore"],
      swiftSettings: [.defaultIsolation(MainActor.self)]),
    .executableTarget(name: "Meter", dependencies: ["PrayerCore"], path: "scripts/meter"),
    .testTarget(name: "PrayerCoreTests", dependencies: ["PrayerCore"], resources: [.copy("fixtures")]),
  ]
)
