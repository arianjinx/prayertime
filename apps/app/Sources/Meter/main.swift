import Darwin
import Foundation
import PrayerCore

guard CommandLine.arguments.count == 3 else {
  FileHandle.standardError.write(Data("usage: Meter <PrayerTime executable> <fixtures folder>\n".utf8))
  exit(2)
}
let app = CommandLine.arguments[1]
let fixtures = URL(fileURLWithPath: CommandLine.arguments[2])
let jakarta = TimeZone(identifier: "Asia/Jakarta")!

/// R1: offline calculation against every Kemenag fixture, exact to the minute.
func r1() -> [String: Any] {
  var pass = 0, total = 0, firstFail = ""
  var calc = Calculation()
  calc.method = .kemenag
  let files = (try? FileManager.default.contentsOfDirectory(at: fixtures, includingPropertiesForKeys: nil)) ?? []
  for file in files.filter({ $0.lastPathComponent.hasPrefix("kota-malang-") }).sorted(by: { $0.path < $1.path }) {
    for day in Kemenag.parseMonth((try? Data(contentsOf: file)) ?? Data(), in: jakarta) ?? [] {
      let ours = calculate(day.day, at: .malang, calc)
      for p in Prayer.allCases {
        total += 1
        let diff = Int(ours.times[p].timeIntervalSince(day.times[p]) / 60)
        if diff == 0 { pass += 1 } else if firstFail.isEmpty { firstFail = "\(day.day) \(p): \(diff > 0 ? "+" : "")\(diff) min" }
      }
    }
  }
  return ["pass": pass, "total": total, "first_fail": firstFail]
}

/// R2 and R4 from one launch of the real app, its countdown on screen: every tick in 6 s lands
/// within 50 ms after the wall-clock second and shows ceil(target - now); then its memory footprint.
func run() async throws -> (r2: [String: Any], r4: [String: Any]) {
  let p = Process()
  p.executableURL = URL(fileURLWithPath: app)
  p.arguments = ["-loginItemConfigured", "YES", "-trace", "YES", "-settings", "<7b7d>"]
  let pipe = Pipe()
  p.standardError = pipe
  p.standardOutput = FileHandle.nullDevice
  try p.run()
  let output = pipe.fileHandleForReading
  let reading = Task { @concurrent in output.readDataToEndOfFile() }
  sleep(6)
  var info = rusage_info_v4()
  _ = withUnsafeMutablePointer(to: &info) {
    $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(p.processIdentifier, RUSAGE_INFO_V4, $0) }
  }
  p.terminate()
  p.waitUntilExit()
  let text = String(decoding: await reading.value, as: UTF8.self)
  let lines = text.split(separator: "\n").dropFirst().filter { !$0.hasPrefix("notify") }
  var pass = 0, worst = 0, firstFail = ""
  for line in lines {
    let parts = line.split(separator: " ")
    guard parts.count >= 3, let now = Double(parts[0]), let at = Double(parts.last!) else { continue }
    let late = Int((now - now.rounded(.down)) * 1000)
    worst = max(worst, late)
    let want = countdown(from: Date(timeIntervalSince1970: now), to: Date(timeIntervalSince1970: at))
    let shows = String(parts[parts.count - 2])
    if late < 50 && shows == want { pass += 1 } else if firstFail.isEmpty { firstFail = "\(now): shows \(shows), want \(want), \(late) ms late" }
  }
  let mb = (Double(info.ri_phys_footprint) / 1_048_576 * 10).rounded() / 10
  return (["pass": pass, "total": lines.count, "worst_late_ms": worst, "first_fail": firstFail], ["footprint_mb": mb])
}

let (r2, r4) = try await run()
let out: [String: Any] = ["commit": ProcessInfo.processInfo.environment["COMMIT"] ?? "", "R0": ProcessInfo.processInfo.environment["R0"] ?? "unknown", "R1": r1(), "R2": r2, "R4": r4]
print(String(decoding: try JSONSerialization.data(withJSONObject: out, options: [.sortedKeys]), as: UTF8.self))
