// Launches each menubar app fresh, in turn, and measures its whole process tree the same way:
// launch to its first drawn title (the first trace line on stderr), memory, CPU and wakeups while idle. Runs alternate between the
// apps so background load hits each one alike. Usage: bench <runs> <idle seconds> <executable>...
import CoreGraphics
import Darwin
import Foundation

let runs = Int(CommandLine.arguments[1])!
let idle = Double(CommandLine.arguments[2])!
let apps = Array(CommandLine.arguments.dropFirst(3))
let quiet = ["-loginItemConfigured", "YES", "-trace", "YES"]

func now() -> Double { Double(clock_gettime_nsec_np(CLOCK_UPTIME_RAW)) / 1e6 }


func tree(_ pid: pid_t) -> [pid_t] {
  var kids = [pid_t](repeating: 0, count: 64)
  let n = Int(proc_listchildpids(pid, &kids, Int32(kids.count * MemoryLayout<pid_t>.size)))
  return [pid] + kids.prefix(max(0, n)).flatMap(tree)
}

struct Usage { var cpuMs = 0.0, wakeups = 0.0, footprintMB = 0.0, residentMB = 0.0 }

func usage(_ pids: [pid_t]) -> Usage {
  var tb = mach_timebase_info()
  mach_timebase_info(&tb)
  var total = Usage()
  for pid in pids {
    var info = rusage_info_v4()
    let ok = withUnsafeMutablePointer(to: &info) {
      $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(pid, RUSAGE_INFO_V4, $0) }
    }
    guard ok == 0 else { continue }
    total.cpuMs += Double(info.ri_user_time + info.ri_system_time) * Double(tb.numer) / Double(tb.denom) / 1e6
    total.wakeups += Double(info.ri_pkg_idle_wkups + info.ri_interrupt_wkups)
    total.footprintMB += Double(info.ri_phys_footprint) / 1_048_576
    total.residentMB += Double(info.ri_resident_size) / 1_048_576
  }
  return total
}

func bundleKB(_ exe: String) -> Int {
  let url = URL(fileURLWithPath: exe)
  let root = url.pathComponents.contains { $0.hasSuffix(".app") }
    ? url.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent() : url
  let files = FileManager.default.enumerator(at: root, includingPropertiesForKeys: [.fileSizeKey])
  var bytes = (try? root.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
  while let f = files?.nextObject() as? URL { bytes += (try? f.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0 }
  return bytes / 1024
}

struct Samples { var launch: [Double] = [], footprint: [Double] = [], resident: [Double] = [], cpu: [Double] = [], wakeups: [Double] = [], procs: [Double] = [] }
var samples = Array(repeating: Samples(), count: apps.count)

for _ in 0..<runs {
  for (i, exe) in apps.enumerated() {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: exe)
    p.arguments = quiet
    p.environment = ProcessInfo.processInfo.environment.merging(["TRACE": "1"]) { $1 }
    let pipe = Pipe()
    p.standardOutput = FileHandle.nullDevice
    p.standardError = pipe
    let t0 = now()
    try! p.run()
    let first = pipe.fileHandleForReading.availableData
    samples[i].launch.append(first.isEmpty ? .nan : now() - t0)
    let drain = Thread { while !pipe.fileHandleForReading.availableData.isEmpty {} }
    drain.start()
    sleep(3)
    let pids = tree(p.processIdentifier)
    let a = usage(pids)
    usleep(useconds_t(idle * 1e6))
    let b = usage(pids)
    samples[i].footprint.append(b.footprintMB)
    samples[i].resident.append(b.residentMB)
    samples[i].cpu.append((b.cpuMs - a.cpuMs) / idle)
    samples[i].wakeups.append((b.wakeups - a.wakeups) / idle)
    samples[i].procs.append(Double(pids.count))
    for pid in pids.reversed() { kill(pid, SIGTERM) }
    p.waitUntilExit()
    usleep(500_000)
  }
}

func median(_ xs: [Double]) -> Double { let s = xs.sorted(); return s.count % 2 == 1 ? s[s.count / 2] : (s[s.count / 2 - 1] + s[s.count / 2]) / 2 }
func all(_ xs: [Double]) -> String { xs.map { String(format: "%.1f", $0) }.joined(separator: " ") }

for (i, exe) in apps.enumerated() {
  let s = samples[i]
  print(exe)
  print(String(format: "  launch_to_title_ms=%.0f footprint_mb=%.1f resident_mb=%.1f cpu_ms_per_s=%.2f wakeups_per_s=%.2f processes=%.0f bundle_kb=%d runs=%d idle_s=%.0f",
    median(s.launch), median(s.footprint), median(s.resident), median(s.cpu), median(s.wakeups), median(s.procs), bundleKB(exe), runs, idle))
  print("  runs: launch_ms [\(all(s.launch))] footprint_mb [\(all(s.footprint))] cpu_ms_per_s [\(all(s.cpu))] wakeups_per_s [\(all(s.wakeups))]")
}
