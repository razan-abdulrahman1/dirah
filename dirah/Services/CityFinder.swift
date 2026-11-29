import CoreLocation

/// Uses GPS once and returns the catalog city closest to the phone.
/// Shared by onboarding and the city picker, so the rule lives in one place.
@MainActor
struct CityFinder {
    let catalog: any ChallengeCatalogProviding
    let location: any Locating

    func closestCity() async -> Result<City, LocationError> {
        do {
            let here = try await location.currentLocation()
            guard let city = catalog.nearestCity(to: here) else { return .failure(.unavailable) }
            return .success(city)
        } catch let error as LocationError {
            return .failure(error)
        } catch {
            return .failure(.unavailable)
        }
    }
}
