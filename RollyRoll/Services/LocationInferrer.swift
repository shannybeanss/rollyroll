//
//  LocationInferrer.swift
//  RollyRoll
//
//  Fills in the country for media that has no GPS of its own — typically
//  photos imported from a camera or SD card, which rarely carry location.
//
//  The trick: time. If a GPS-less photo was shot at 2:15pm, and your phone
//  photos from a few minutes either side were in Tokyo, this photo almost
//  certainly belongs to Tokyo too. We borrow the place from the nearest
//  located item in time, as long as it's within a sensible window.
//

import Foundation

enum LocationInferrer {

    /// Only borrow a place from an anchor shot within this time window.
    /// Wide enough to cover a camera import taken around the same outing,
    /// tight enough not to wrongly merge separate days/locations.
    static let maxGap: TimeInterval = 3 * 60 * 60   // 3 hours

    /// Return a new places map with inferred entries added.
    /// - Parameters:
    ///   - photos: all media.
    ///   - resolved: places we actually geocoded from real GPS.
    /// - Returns: resolved places plus inferred ones for GPS-less items.
    static func infer(
        photos: [PhotoItem],
        resolved: [String: ResolvedPlace]
    ) -> [String: ResolvedPlace] {

        // Anchors = items that have a real, country-bearing place and a date.
        let anchors: [(date: Date, place: ResolvedPlace)] = photos.compactMap { item in
            guard let date = item.creationDate,
                  let place = resolved[item.id],
                  place.country != nil
            else { return nil }
            return (date, place)
        }
        .sorted { $0.date < $1.date }

        guard !anchors.isEmpty else { return resolved }

        let anchorDates = anchors.map { $0.date }
        var out = resolved

        for item in photos {
            // Skip items we already placed.
            if let existing = resolved[item.id], existing.country != nil { continue }
            guard let date = item.creationDate else { continue }

            // Find the nearest anchor in time via binary search.
            let idx = lowerBound(anchorDates, date)
            var best: (gap: TimeInterval, place: ResolvedPlace)? = nil

            for candidate in [idx - 1, idx] where candidate >= 0 && candidate < anchors.count {
                let gap = abs(anchors[candidate].date.timeIntervalSince(date))
                if gap <= maxGap, best == nil || gap < best!.gap {
                    best = (gap, anchors[candidate].place)
                }
            }

            if let best = best {
                // Borrow country/city, but mark the venue as unknown — we only
                // trust the broad location, not the exact spot.
                var inferred = best.place
                inferred.venueName = nil
                out[item.id] = inferred
            }
        }

        return out
    }

    /// First index whose date is >= target (classic lower_bound).
    private static func lowerBound(_ dates: [Date], _ target: Date) -> Int {
        var lo = 0, hi = dates.count
        while lo < hi {
            let mid = (lo + hi) / 2
            if dates[mid] < target { lo = mid + 1 } else { hi = mid }
        }
        return lo
    }
}
