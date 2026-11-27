//
//  GeocodingService.swift
//  RollyRoll
//
//  Turns a photo's GPS coordinates into a country + venue name using
//  Apple's built-in CLGeocoder (free, no API key).
//
//  Two things keep this from hammering Apple's rate limits:
//    1. A disk-backed cache keyed by rounded coordinates, so the same
//       spot is never looked up twice (even across app launches).
//    2. Serial, throttled requests — CLGeocoder rejects rapid-fire calls.
//

import Foundation
import CoreLocation

actor GeocodingService {
    private let geocoder = CLGeocoder()
    private var cache: [String: ResolvedPlace]
    private let cacheURL: URL

    // Apple throttles CLGeocoder; keep a small gap between network lookups.
    private let minInterval: TimeInterval = 1.2
    private var lastLookup: Date = .distantPast

    init() {
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        self.cacheURL = dir.appendingPathComponent("rollyroll_geocache.json")
        if let data = try? Data(contentsOf: cacheURL),
           let decoded = try? JSONDecoder().decode([String: ResolvedPlace].self, from: data) {
            self.cache = decoded
        } else {
            self.cache = [:]
        }
    }

    /// Round coordinates so nearby photos share a cache entry (~11m at 4 dp).
    private func cacheKey(for location: CLLocation) -> String {
        let lat = (location.coordinate.latitude * 10000).rounded() / 10000
        let lon = (location.coordinate.longitude * 10000).rounded() / 10000
        return "\(lat),\(lon)"
    }

    /// Resolve a location to a place, using the cache when possible.
    func resolve(_ location: CLLocation) async -> ResolvedPlace {
        let key = cacheKey(for: location)
        if let cached = cache[key] { return cached }

        await throttle()

        do {
            let placemarks = try await geocoder.reverseGeocodeLocation(location)
            let place = Self.makePlace(from: placemarks.first)
            cache[key] = place
            persist()
            return place
        } catch {
            // On failure, don't cache — we may succeed next time.
            return .unknown
        }
    }

    /// Enforce the minimum gap between real network lookups.
    private func throttle() async {
        let elapsed = Date().timeIntervalSince(lastLookup)
        if elapsed < minInterval {
            let wait = minInterval - elapsed
            try? await Task.sleep(nanoseconds: UInt64(wait * 1_000_000_000))
        }
        lastLookup = Date()
    }

    /// Map a CLPlacemark into our ResolvedPlace. `name` is often the venue
    /// (e.g. "Blue Bottle Coffee") when the spot is a known point of interest;
    /// we ignore it when it just echoes the street address.
    private static func makePlace(from placemark: CLPlacemark?) -> ResolvedPlace {
        guard let pm = placemark else { return .unknown }

        var venue: String? = nil
        if let name = pm.name {
            let looksLikeStreet = (name == pm.thoroughfare)
                || (pm.subThoroughfare != nil && name.contains(pm.subThoroughfare!))
            if !looksLikeStreet { venue = name }
        }

        return ResolvedPlace(
            country: pm.country,
            countryCode: pm.isoCountryCode,
            city: pm.locality ?? pm.subAdministrativeArea,
            venueName: venue
        )
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(cache) {
            try? data.write(to: cacheURL, options: .atomic)
        }
    }
}
