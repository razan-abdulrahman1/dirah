import CoreLocation

enum LocationError: Error, Equatable {
    case denied
    case unavailable
}

/// Finds where the phone is, once. Used only to pick the closest city;
/// the location is never saved or sent anywhere.
@MainActor
protocol Locating: AnyObject {
    func currentLocation() async throws -> CLLocation
}

@MainActor
final class LocationService: NSObject, Locating {
    private let manager = CLLocationManager()
    private var pending: CheckedContinuation<CLLocation, Error>?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer   // a city is enough
    }

    func currentLocation() async throws -> CLLocation {
        // Only one request at a time.
        if let pending { pending.resume(throwing: LocationError.unavailable) }
        return try await withCheckedThrowingContinuation { continuation in
            pending = continuation
            handle(manager.authorizationStatus)
        }
    }

    private func handle(_ status: CLAuthorizationStatus) {
        guard pending != nil else { return }
        switch status {
        case .notDetermined: manager.requestWhenInUseAuthorization()   // the answer comes back to the delegate
        case .denied, .restricted: finish(.failure(LocationError.denied))
        default: manager.requestLocation()
        }
    }

    private func finish(_ result: Result<CLLocation, Error>) {
        pending?.resume(with: result)
        pending = nil
    }
}

extension LocationService: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in self.handle(status) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let location = locations.last
        Task { @MainActor in
            if let location { self.finish(.success(location)) } else { self.finish(.failure(LocationError.unavailable)) }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in self.finish(.failure(LocationError.unavailable)) }
    }
}

/// Returns a fixed place. Used by previews and tests.
@MainActor
final class FixedLocation: Locating {
    var result: Result<CLLocation, Error>
    init(_ result: Result<CLLocation, Error>) { self.result = result }
    func currentLocation() async throws -> CLLocation { try result.get() }
}

extension ChallengeCatalogProviding {
    /// The catalog city closest to a location.
    func nearestCity(to location: CLLocation) -> City? {
        cities.min { a, b in
            location.distance(from: CLLocation(latitude: a.latitude, longitude: a.longitude))
                < location.distance(from: CLLocation(latitude: b.latitude, longitude: b.longitude))
        }
    }
}
