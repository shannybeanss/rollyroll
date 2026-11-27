//
//  PhotoGroup.swift
//  RollyRoll
//
//  The grouped tree we show in the UI: Country → Month → Venue → photos.
//

import Foundation

/// A single venue bucket within a month, e.g. "Blue Bottle Coffee (4 photos)".
struct VenueGroup: Identifiable {
    let id = UUID()
    let venueName: String
    var photos: [PhotoItem]
}

/// A month bucket within a country, e.g. "March 2026".
struct DateGroup: Identifiable {
    let id = UUID()
    let monthStart: Date        // first day of the month, used for sorting
    let title: String           // e.g. "March 2026"
    var venues: [VenueGroup]

    var photoCount: Int { venues.reduce(0) { $0 + $1.photos.count } }
}

/// A country bucket, e.g. "🇯🇵 Japan".
struct CountryGroup: Identifiable {
    let id = UUID()
    let country: String         // "Japan" or "Unknown location"
    let countryCode: String?    // "JP" or nil
    var dates: [DateGroup]

    var photoCount: Int { dates.reduce(0) { $0 + $1.photoCount } }

    /// Flag emoji from the ISO country code, e.g. "JP" -> 🇯🇵.
    var flag: String {
        guard let code = countryCode, code.count == 2 else { return "📍" }
        let base: UInt32 = 127397 // regional indicator offset
        var result = ""
        for scalar in code.uppercased().unicodeScalars {
            if let s = UnicodeScalar(base + scalar.value) {
                result.unicodeScalars.append(s)
            }
        }
        return result.isEmpty ? "📍" : result
    }

    var displayTitle: String { "\(flag) \(country)" }
}
