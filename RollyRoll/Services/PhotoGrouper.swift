//
//  PhotoGrouper.swift
//  RollyRoll
//
//  Builds the trip-diary tree: Country → Day → Stop.
//
//  A "stop" is a cluster of media taken around the same place and time.
//  We start a new stop when either a lot of time passes (a gap) or the
//  resolved venue changes. This reconstructs the shape of a day:
//  café in the morning, temple at noon, dinner at night.
//
//  Items with no GPS (screenshots, saved images, location-off shots) can't
//  be placed in a country, so they go to "Unknown location" grouped by day
//  so the pile stays browsable instead of being one giant bucket.
//

import Foundation

enum PhotoGrouper {
    static let unknownCountryLabel = "Unknown location"
    static let unknownVenueLabel = "Untitled stop"

    /// A new stop begins after this much time with no shooting.
    static let stopTimeGap: TimeInterval = 90 * 60   // 90 minutes

    static func group(
        photos: [PhotoItem],
        places: [String: ResolvedPlace]
    ) -> [CountryGroup] {

        let calendar = Calendar.current

        // Bucket everything by country first.
        struct CountryKey: Hashable { let name: String; let code: String? }
        var byCountry: [CountryKey: [PhotoItem]] = [:]

        for photo in photos {
            let place = places[photo.id]
            let name = place?.country ?? unknownCountryLabel
            let key = CountryKey(name: name, code: place?.countryCode)
            byCountry[key, default: []].append(photo)
        }

        var countries: [CountryGroup] = []

        for (countryKey, items) in byCountry {
            let days = buildDays(
                items: items,
                places: places,
                calendar: calendar,
                isUnknownCountry: countryKey.name == unknownCountryLabel
            )
            countries.append(CountryGroup(
                country: countryKey.name,
                countryCode: countryKey.code,
                days: days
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

    // MARK: - Days

    private static func buildDays(
        items: [PhotoItem],
        places: [String: ResolvedPlace],
        calendar: Calendar,
        isUnknownCountry: Bool
    ) -> [DayGroup] {

        // Group items into calendar days.
        var byDay: [Date: [PhotoItem]] = [:]
        for item in items {
            let dayStart: Date
            if let date = item.creationDate {
                dayStart = calendar.startOfDay(for: date)
            } else {
                dayStart = .distantPast
            }
            byDay[dayStart, default: []].append(item)
        }

        let dayTitleFormatter: DateFormatter = {
            let f = DateFormatter()
            f.dateFormat = "EEEE, d MMMM yyyy"   // "Monday, 3 March 2026"
            return f
        }()

        var dayGroups: [DayGroup] = []
        for (dayStart, dayItems) in byDay {
            let stops = buildStops(
                dayItems: dayItems,
                places: places,
                // In the unknown-country pile, don't try to form venue stops —
                // just show the day's items as one chronological stop.
                clusterByVenue: !isUnknownCountry
            )
            let title = dayStart == .distantPast
                ? "Unknown date"
                : dayTitleFormatter.string(from: dayStart)
            dayGroups.append(DayGroup(dayStart: dayStart, title: title, stops: stops))
        }

        dayGroups.sort { $0.dayStart > $1.dayStart }   // newest day first
        return dayGroups
    }

    // MARK: - Stops

    private static func buildStops(
        dayItems: [PhotoItem],
        places: [String: ResolvedPlace],
        clusterByVenue: Bool
    ) -> [StopGroup] {

        // Sort chronologically so we can detect time gaps.
        let sorted = dayItems.sorted {
            ($0.creationDate ?? .distantPast) < ($1.creationDate ?? .distantPast)
        }

        if !clusterByVenue {
            // One stop for the whole day (unknown-location pile).
            return [StopGroup(venueName: unknownVenueLabel, items: sorted.reversed())]
        }

        var stops: [StopGroup] = []
        var current: [PhotoItem] = []
        var currentVenue: String? = nil
        var lastTime: Date? = nil

        func flush() {
            guard !current.isEmpty else { return }
            let name = currentVenue ?? unknownVenueLabel
            stops.append(StopGroup(venueName: name, items: current.reversed()))
            current = []
        }

        for item in sorted {
            let venue = places[item.id]?.placeLabel
            let time = item.creationDate

            let venueChanged = (currentVenue != nil) && (venue != nil) && (venue != currentVenue)
            let bigGap: Bool = {
                guard let last = lastTime, let t = time else { return false }
                return t.timeIntervalSince(last) > stopTimeGap
            }()

            if venueChanged || bigGap {
                flush()
                currentVenue = venue
            } else if currentVenue == nil {
                currentVenue = venue
            }

            current.append(item)
            lastTime = time
        }
        flush()

        // Earliest stop first within the day (morning → night).
        stops.sort { ($0.startTime ?? .distantPast) < ($1.startTime ?? .distantPast) }
        return stops
    }
}
