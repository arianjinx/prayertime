import CoreLocation
import Foundation
import PrayerCore

/// Turns Location Services or a typed city name into a Place: coordinates, the place's own time
/// zone and country, and for Indonesia the Kemenag city id that serves its published schedule.
final class Locator: NSObject, CLLocationManagerDelegate {
  var onPlace: (Place) -> Void = { _ in }
  var onError: (String) -> Void = { _ in }
  private lazy var manager: CLLocationManager = {
    let m = CLLocationManager()
    m.delegate = self
    m.desiredAccuracy = kCLLocationAccuracyKilometer
    return m
  }()
  private let geocoder = CLGeocoder()

  func locate() {
    switch manager.authorizationStatus {
    case .notDetermined: manager.requestWhenInUseAuthorization()
    case .denied, .restricted: onError("denied")
    default: manager.requestLocation()
    }
  }

  func search(_ name: String, done: @escaping @MainActor (Place?) -> Void) {
    geocoder.cancelGeocode()
    geocoder.geocodeAddressString(name) { marks, _ in
      MainActor.assumeIsolated {
        guard let mark = marks?.first else { return done(nil) }
        self.place(from: mark, done: done)
      }
    }
  }

  nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    MainActor.assumeIsolated {
      switch self.manager.authorizationStatus {
      case .authorized, .authorizedAlways: self.manager.requestLocation()
      case .denied, .restricted: onError("denied")
      default: break
      }
    }
  }

  nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    guard let loc = locations.last else { return }
    MainActor.assumeIsolated {
      geocoder.reverseGeocodeLocation(loc) { marks, _ in
        MainActor.assumeIsolated {
          let fallback = Place(
            name: String(format: "%.2f, %.2f", loc.coordinate.latitude, loc.coordinate.longitude), latitude: loc.coordinate.latitude,
            longitude: loc.coordinate.longitude, elevation: max(0, loc.altitude), timeZoneID: TimeZone.current.identifier, countryCode: "")
          guard let mark = marks?.first else { return self.onPlace(fallback) }
          self.place(from: mark) { self.onPlace($0 ?? fallback) }
        }
      }
    }
  }

  nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
    MainActor.assumeIsolated { onError(error.localizedDescription) }
  }

  private func place(from mark: CLPlacemark, done: @escaping @MainActor (Place?) -> Void) {
    guard let loc = mark.location else { return done(nil) }
    let place = Place(
      name: mark.locality ?? mark.name ?? "", latitude: loc.coordinate.latitude, longitude: loc.coordinate.longitude,
      elevation: max(0, loc.altitude), timeZoneID: (mark.timeZone ?? .current).identifier, countryCode: mark.isoCountryCode ?? "")
    guard place.countryCode == "ID", !place.name.isEmpty else { return done(place) }
    let name = place.name.replacingOccurrences(of: "Kota ", with: "").replacingOccurrences(of: "Kabupaten ", with: "")
    URLSession.shared.dataTask(with: Kemenag.searchURL(name)) { data, _, _ in
      let id = data.flatMap { Kemenag.parseSearch($0, for: name) }
      DispatchQueue.main.async {
        var found = place
        found.kemenagID = id
        done(found)
      }
    }.resume()
  }
}
