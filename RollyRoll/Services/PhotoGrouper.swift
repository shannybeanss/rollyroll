//
//  PhotoGrouper.swift
//  RollyRoll
//
//  Pure grouping logic: takes photos + their resolved places and builds
//  the Country → Month → Venue tree, sorted newest-first.
//

import Foundation

enum PhotoGrouper {
    static let unknownCountryLabel = "Unknown location"
    static let unknownVenueLabel = "Other photos"

    /// Build the grouped tree.
    /// - Parameters:
    ///   - photos: all photos in the library.
    ///   - places: resolved place per photo id (missing = not yet resolved / no GPS).
    static func group(
        photos: [PhotoItem],
        places: [String: ResolvedPlace]
    ) -> [CountryGroup] {

        let calendar = Calendar.current
        let monthFormatter: DateFormatter = {
            let f = DateFormatter()
            f.dateFormat = "LLLL yyyy"   // "March 2026"
            return f
        }()

        // Nested dictionaries: country -> month -> venue -> [photos]
        // We keep a code alongside each country name for the flag.
        struct CountryKey: Hashable { let name: String; let code: String? }

        var tree: [CountryKey: [Date: [String: [PhotoItem]]]] = [:]

        for photo in photos {
            let place = places[photo.id]
            let countryName = place?.country ?? unknownCountryLabel
            let countryKey = CountryKey(name: countryName, code: place?.countryCode)

            let monthStart: Date
            if let date = photo.creationDate {
                let comps = calendar.dateComponents([.year, .month], from: date)
                monthStart = calendar.date(from: comps) ?? date
            } else {
                monthStart = .distantPast
            }

            let venue = place?.placeLabel ?? unknownVenueLabel

            tree[countryKey, default: [:]][monthStart, default: [:]][venue, default: []].append(photo)
        }

        // Flatten into sorted model objects.
        var countries: [CountryGroup] = []

        for (countryKey, months) in tree {
            var dateGroups: [DateGroup] = []

            for (monthStart, venues) in months {
                let venueGroups = venues
                    .map { VenueGroup(venueName: $0.key, photos: sortPhotos($0.value)) }
                    .sorted { $0.venueName < $1.venueName }

                let title = monthStart == .distantPast
                    ? "Unknown date"
                    : monthFormatter.string(from: monthStart)

                dateGroups.append(DateGroup(monthStart: monthStart, title: title, venues: venueGroups))
            }

            // Newest month first.
            dateGroups.sort { $0.monthStart > $1.monthStart }

            countries.append(CountryGroup(
                country: countryKey.name,
                countryCode: countryKey.code,
                dates: dateGroups
            ))
        }

        // Known countries alphabetical, "Unknown location" pinned to the end.
        countries.sort { a, b in
            if a.country == unknownCountryLabel { return false }
            if b.country == unknownCountryLabel { return true }
            return a.country < b.country
        }

        return countries
    }

    private static func sortPhotos(_ photos: [PhotoItem]) -> [PhotoItem] {
        photos.sorted {
            ($0.creationDate ?? .distantPast) > ($1.creationDate ?? .distantPast)
        }
    }
}
