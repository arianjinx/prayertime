import Foundation

/// The sun's apparent place at one instant, by the higher-accuracy method of Meeus, Astronomical
/// Algorithms, chapter 25: VSOP87 for the Earth, the FK5 correction, nutation and aberration, then
/// the equation of time of chapter 28. Good to about a second of arc, which is a few hundredths of a
/// second of time. The clock's time is read as the ephemeris' own, with no ΔT, as Kemenag's program
/// reads it (docs/DEVIATIONS.md).
struct Sun {
  let declination: Double
  let equationOfTimeMinutes: Double

  init(at date: Date) {
    let t = (date.timeIntervalSince1970 / 86400 + 2_440_587.5 - 2_451_545) / 36525
    let tau = t / 10
    func series(_ terms: [[(Double, Double, Double)]]) -> Double {
      terms.enumerated().reduce(0) { sum, power in
        sum + power.element.reduce(0) { $0 + $1.0 * cos($1.1 + $1.2 * tau) } * pow(tau, Double(power.offset))
      }
    }
    let radius = series(VSOP87.radius)
    var longitude = series(VSOP87.longitude).radiansToDegrees + 180
    var latitude = -series(VSOP87.latitude).radiansToDegrees
    let fk5 = (longitude - 1.397 * t - 0.00031 * t * t).degreesToRadians
    longitude += (-0.09033 + 0.03916 * (cos(fk5) + sin(fk5)) * tan(latitude.degreesToRadians)) / 3600
    latitude += 0.03916 * (cos(fk5) - sin(fk5)) / 3600
    let omega = (125.04452 - 1934.136261 * t).degreesToRadians
    let sunMean = (280.4665 + 36000.7698 * t).degreesToRadians
    let moonMean = (218.3165 + 481267.8813 * t).degreesToRadians
    let nutationLongitude = (-17.20 * sin(omega) - 1.32 * sin(2 * sunMean) - 0.23 * sin(2 * moonMean) + 0.21 * sin(2 * omega)) / 3600
    let nutationObliquity = (9.20 * cos(omega) + 0.57 * cos(2 * sunMean) + 0.10 * cos(2 * moonMean) - 0.09 * cos(2 * omega)) / 3600
    let epsilon = (23.0 + 26.0 / 60 + 21.448 / 3600 - (46.8150 * t + 0.00059 * t * t - 0.001813 * t * t * t) / 3600
      + nutationObliquity).degreesToRadians
    let lambda = (longitude + nutationLongitude - 20.4898 / 3600 / radius).degreesToRadians
    let beta = latitude.degreesToRadians
    let rightAscension = atan2(sin(lambda) * cos(epsilon) - tan(beta) * sin(epsilon), cos(lambda))
    declination = asin(sin(beta) * cos(epsilon) + cos(beta) * sin(epsilon) * sin(lambda))
    let meanLongitude = 280.4664567 + 360007.6982779 * tau + 0.03032028 * tau * tau + pow(tau, 3) / 49931
      - pow(tau, 4) / 15300 - pow(tau, 5) / 2_000_000
    let eot = meanLongitude - 0.0057183 - rightAscension.radiansToDegrees + nutationLongitude * cos(epsilon)
    equationOfTimeMinutes = ((eot + 180).truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360) * 4 - 720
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

  /// Asr: the shadow of a stick is its noon shadow plus `shadowFactor` stick lengths. The noon
  /// shadow comes from `noonDeclination` when given, else from the sun at Asr itself.
  func asr(shadowFactor: Double, noonDeclination: Double? = nil) -> Date? {
    time(
      altitude: { dec in atan(1 / (shadowFactor + tan(abs(latitude.degreesToRadians - (noonDeclination ?? dec))))).radiansToDegrees },
      morning: false)
  }
}

extension Double {
  var degreesToRadians: Double { self * .pi / 180 }
  var radiansToDegrees: Double { self * 180 / .pi }
}
