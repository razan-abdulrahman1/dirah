import Foundation

/// Read-only access to the challenges, regions and cities that ship with the app.
protocol ChallengeCatalogProviding: Sendable {
    var regions: [Region] { get }
    var cities: [City] { get }
    var challenges: [Challenge] { get }
}

extension ChallengeCatalogProviding {
    func challenge(id: String) -> Challenge? { challenges.first { $0.id == id } }
    func region(_ id: RegionID) -> Region? { regions.first { $0.id == id } }
    func city(id: String) -> City? { cities.first { $0.id == id } }
    func challenges(in region: RegionID) -> [Challenge] { challenges.filter { $0.region == region } }
}

/// Loads `catalog.json` from the app bundle. Everything works offline.
struct BundledChallengeCatalog: ChallengeCatalogProviding {
    let regions: [Region]
    let cities: [City]
    let challenges: [Challenge]

    init(bundle: Bundle = .main, fileName: String = "catalog") {
        guard let url = bundle.url(forResource: fileName, withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(CatalogFile.self, from: data) else {
            assertionFailure("catalog.json is missing or malformed")
            self.init(regions: [], cities: [], challenges: [])
            return
        }
        self.init(regions: file.regions, cities: file.cities, challenges: file.challenges)
    }

    init(regions: [Region], cities: [City], challenges: [Challenge]) {
        self.regions = regions
        self.cities = cities
        self.challenges = challenges
    }
}
