import Foundation

/// The sun's place in the sky at one instant, from the low-accuracy solar theory in Meeus,
/// Astronomical Algorithms, chapters 25 and 28. Good to about 0.01°, far inside one minute of time.
struct Sun {
  let declination: Double
  let equationOfTimeMinutes: Double

  init(at date: Date) {
    let t = (date.timeIntervalSince1970 / 86400 + 2_440_587.5 - 2_451_545) / 36525
    let l0 = (280.46646 + 36000.76983 * t + 0.0003032 * t * t).degreesToRadians
    let m = (357.52911 + 35999.05029 * t - 0.0001537 * t * t).degreesToRadians
    let e = 0.016708634 - 0.000042037 * t
    let c = (1.914602 - 0.004817 * t - 0.000014 * t * t) * sin(m) + (0.019993 - 0.000101 * t) * sin(2 * m)
      + 0.000289 * sin(3 * m)
    let omega = (125.04 - 1934.136 * t).degreesToRadians
    let lambda = l0 + (c - 0.00569 - 0.00478 * sin(omega)).degreesToRadians
    let epsilon = (23.0 + 26.0 / 60 + 21.448 / 3600 - (46.815 * t + 0.00059 * t * t - 0.001813 * t * t * t) / 3600
      + 0.00256 * cos(omega)).degreesToRadians
    declination = asin(sin(epsilon) * sin(lambda))
    let y = pow(tan(epsilon / 2), 2)
    let eot = y * sin(2 * l0) - 2 * e * sin(m) + 4 * e * y * sin(m) * cos(2 * l0) - 0.5 * y * y * sin(4 * l0)
      - 1.25 * e * e * sin(2 * m)
    equationOfTimeMinutes = eot.radiansToDegrees * 4
  }
}

/// Solar events for one place on one civil day. Each event refines its own instant three times, so
/// the declination and the equation of time are read at the event, not at noon.
struct SolarDay {
  let latitude: Double
  let longitude: Double
  let midnightUTC: Date

  private func noon(_ sun: Sun) -> Date {
    midnightUTC.addingTimeInterval((12 - longitude / 15) * 3600 - sun.equationOfTimeMinutes * 60)
  }

  func transit() -> Date {
    var at = midnightUTC.addingTimeInterval((12 - longitude / 15) * 3600)
    for _ in 0..<3 { at = noon(Sun(at: at)) }
    return at
  }

  /// When the sun's centre is at `altitude` degrees, before transit (morning) or after it.
  /// Nil when the sun never reaches that altitude on this day.
  func time(altitude: (Double) -> Double, morning: Bool) -> Date? {
    var at = transit()
    let phi = latitude.degreesToRadians
    for _ in 0..<3 {
      let sun = Sun(at: at)
      let h = altitude(sun.declination).degreesToRadians
      let cosH = (sin(h) - sin(phi) * sin(sun.declination)) / (cos(phi) * cos(sun.declination))
      guard cosH >= -1, cosH <= 1 else { return nil }
      let hours = acos(cosH).radiansToDegrees / 15
      at = noon(sun).addingTimeInterval((morning ? -hours : hours) * 3600)
    }
    return at
  }

  func time(altitude: Double, morning: Bool) -> Date? { time(altitude: { _ in altitude }, morning: morning) }

  /// Asr: the shadow of a stick is its noon shadow plus `shadowFactor` stick lengths.
  func asr(shadowFactor: Double) -> Date? {
    time(altitude: { dec in atan(1 / (shadowFactor + tan(abs(latitude.degreesToRadians - dec)))).radiansToDegrees }, morning: false)
  }
}

extension Double {
  var degreesToRadians: Double { self * .pi / 180 }
  var radiansToDegrees: Double { self * 180 / .pi }
}
