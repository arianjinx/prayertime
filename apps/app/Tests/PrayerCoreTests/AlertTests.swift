import Foundation
import Testing

@testable import PrayerCore

/// The real AlertBook and nextWake driven by generated clock traces: the app wakes only when
/// nextWake asks, the Mac sleeps for random spans, and the clock is set back by up to a day.
@Suite struct Alerts {
  struct Rng {
    var state: UInt64
    mutating func next(_ n: Int) -> Int {
      state = state &* 6364136223846793005 &+ 1442695040888963407
      return Int((state >> 33) % UInt64(n))
    }
  }

  static let days = (0..<4).map { calculate(LocalDay(year: 2026, month: 12, day: 10).adding(days: $0), at: .malang, Calculation()) }

  static func settings(_ rng: inout Rng) -> AlertSettings {
    var s = AlertSettings()
    s.adhan = Set(Prayer.allCases.filter { _ in rng.next(2) == 0 })
    s.notify = Set(Prayer.allCases.filter { _ in rng.next(2) == 0 })
    s.reminderBeforeFajr = [0, 5, 30][rng.next(3)]
    s.reminderBeforeSunrise = [0, 15][rng.next(2)]
    return s
  }

  struct Run {
    var fired: [Alert.Key: Int] = [:]
    var late: [(Alert, TimeInterval)] = []
  }

  /// Ticks the way the app does: at each wake time, or earlier when the Mac wakes. `jumps` maps a
  /// tick count to a clock change in seconds, positive for sleep and negative for setting it back.
  static func run(_ settings: AlertSettings, from start: Date, until end: Date, jumps: [Int: TimeInterval], countdown: Bool) -> Run {
    let planned = plan(days, settings)
    var book = AlertBook()
    var now = start
    var out = Run()
    var ticks = 0
    while now < end {
      for a in book.take(planned, now: now) {
        out.fired[a.key, default: 0] += 1
        out.late.append((a, now.timeIntervalSince(a.fireAt)))
      }
      let wake = nextWake(
        now: now, countdownVisible: countdown, nextPrayer: nextPrayer(days, after: now)?.at, nextAlert: book.nextDue(planned, after: now),
        dayEnd: LocalDay(now, in: jakarta).adding(days: 1).start(in: jakarta))
      #expect(wake > now)
      ticks += 1
      now = jumps[ticks].map { now.addingTimeInterval($0) } ?? wake.addingTimeInterval(0.004)
    }
    return out
  }

  @Test func withAContinuousClockEveryPlannedAlertFiresOnceAndOnTime() {
    var rng = Rng(state: 7)
    for _ in 0..<40 {
      let s = Self.settings(&rng)
      let start = Self.days[0].day.start(in: jakarta).addingTimeInterval(Double(rng.next(86400)))
      let countdown = rng.next(2) == 0
      let end = start.addingTimeInterval(countdown ? 4 * 3600 : 2 * 86400)
      let r = Self.run(s, from: start, until: end, jumps: [:], countdown: countdown)
      let due = plan(Self.days, s).filter { $0.fireAt > start && $0.fireAt < end.addingTimeInterval(-1) }
      for a in due { #expect(r.fired[a.key] == 1, "\(a.key) fired \(r.fired[a.key] ?? 0) times") }
      #expect(r.fired.values.allSatisfy { $0 == 1 })
      let onTime = r.late.filter { $0.0.fireAt > start }
      #expect(onTime.allSatisfy { $0.1 >= 0 && $0.1 < 0.05 }, "\(onTime.map(\.1).max() ?? 0)")
    }
  }

  @Test func sleepAndClockChangesNeverRepeatAnAlertOrPlayOneLate() {
    var rng = Rng(state: 11)
    for _ in 0..<100 {
      let s = Self.settings(&rng)
      var jumps: [Int: TimeInterval] = [:]
      let countdown = rng.next(4) == 0
      for _ in 0..<6 { jumps[1 + rng.next(countdown ? 2000 : 40)] = [-86000, -3600, -61, 30, 590, 610, 7200, 40000][rng.next(8)] }
      let start = Self.days[1].day.start(in: jakarta).addingTimeInterval(Double(rng.next(86400)))
      let r = Self.run(s, from: start, until: start.addingTimeInterval(countdown ? 3 * 3600 : 86400), jumps: jumps, countdown: countdown)
      #expect(r.fired.values.allSatisfy { $0 == 1 }, "an alert fired twice")
      #expect(r.late.allSatisfy { $0.1 >= 0 && $0.1 <= AlertBook.window }, "an alert fired outside its window")
    }
  }

  @Test func aMacThatSleptThroughAPrayerStaysQuietButOneJustMissedStillSounds() {
    var s = AlertSettings()
    s.adhan = [.asr]
    s.notify = []
    let planned = plan(Self.days, s)
    let asr = Self.days[1].times[.asr]
    var slept = AlertBook()
    _ = slept.take(planned, now: asr.addingTimeInterval(-3600))
    #expect(slept.take(planned, now: asr.addingTimeInterval(AlertBook.window + 1)).isEmpty)
    var woke = AlertBook()
    _ = woke.take(planned, now: asr.addingTimeInterval(-3600))
    #expect(woke.take(planned, now: asr.addingTimeInterval(120)).map(\.prayer) == [.asr])
    #expect(woke.take(planned, now: asr.addingTimeInterval(121)).isEmpty)
  }

  @Test func startingTheAppOrSwitchingAnAdhanOnJustAfterItsTimeStaysQuiet() {
    var s = AlertSettings()
    s.notify = []
    let asr = Self.days[1].times[.asr]
    var launched = AlertBook()
    s.adhan = [.asr]
    #expect(launched.take(plan(Self.days, s), now: asr.addingTimeInterval(60)).isEmpty)
    #expect(launched.take(plan(Self.days, s), now: asr.addingTimeInterval(61)).isEmpty)
    var running = AlertBook()
    s.adhan = []
    _ = running.take(plan(Self.days, s), now: asr.addingTimeInterval(-60))
    s.adhan = [.asr]
    #expect(running.take(plan(Self.days, s), now: asr.addingTimeInterval(30)).isEmpty)
  }

  @Test func remindersComeTheSetMinutesAhead() {
    var s = AlertSettings()
    s.notify = []
    s.reminderBeforeFajr = 30
    s.reminderBeforeSunrise = 15
    let day = Self.days[0]
    let alerts = plan([day], s)
    #expect(alerts.map(\.fireAt) == [day.times[.fajr].addingTimeInterval(-1800), day.times[.sunrise].addingTimeInterval(-900)])
    #expect(alerts.allSatisfy { $0.kind == .reminder })
  }

  @Test func theAppWakesEverySecondOnlyWhileACountdownIsVisible() {
    let now = Date(timeIntervalSince1970: 1_800_000_000.4)
    let prayer = now.addingTimeInterval(3000)
    #expect(nextWake(now: now, countdownVisible: true, nextPrayer: prayer, nextAlert: nil, dayEnd: now.addingTimeInterval(9000)).timeIntervalSince1970 == 1_800_000_001.002)
    #expect(nextWake(now: Date(timeIntervalSince1970: 1_800_000_001.001), countdownVisible: true, nextPrayer: prayer, nextAlert: nil, dayEnd: prayer).timeIntervalSince1970 == 1_800_000_001.002)
    #expect(nextWake(now: now, countdownVisible: false, nextPrayer: prayer, nextAlert: now.addingTimeInterval(60), dayEnd: now.addingTimeInterval(9000)) == now.addingTimeInterval(60))
    #expect(nextWake(now: now, countdownVisible: false, nextPrayer: prayer, nextAlert: nil, dayEnd: now.addingTimeInterval(100)) == now.addingTimeInterval(100))
  }
}
