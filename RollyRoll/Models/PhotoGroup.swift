//
//  PhotoGroup.swift
//  RollyRoll
//
//  The grouped tree we show in the UI: Country → Day → Stop → media.
//  A "stop" is a cluster of photos/videos taken around the same place and
//  time — e.g. "Blue Bottle Coffee, 10:40am" — the building block of the
//  trip diary.
//

import Foundation

/// A single stop within a day: one place/time cluster of media.
struct StopGroup: Identifiable {
    let id = UUID()
    let venueName: String
    var items: [PhotoItem]      // photos + videos, newest first

    /// Earliest capture time in this stop (used for the timeline label).
    var startTime: Date? { items.compactMap { $0.creationDate }.min() }

    var photoCount: Int { items.filter { !$0.isVideo }.count }
    var videoCount: Int { items.filter { $0.isVideo }.count }

    /// Time-of-day label like "10:40 am".
    var timeLabel: String {
        guard let start = startTime else { return "" }
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        return f.string(from: start).lowercased()
    }

    /// Short summary like "8 photos · 3 clips".
    var countSummary: String {
        var parts: [String] = []
        if photoCount > 0 { parts.append("\(photoCount) photo\(photoCount == 1 ? "" : "s")") }
        if videoCount > 0 { parts.append("\(videoCount) clip\(videoCount == 1 ? "" : "s")") }
        return parts.joined(separator: " · ")
    }
}

/// A day bucket within a country, e.g. "Monday, 3 March 2026".
struct DayGroup: Identifiable {
    let id = UUID()
    let dayStart: Date          // midnight of the day, used for sorting
    let title: String           // e.g. "Monday, 3 March 2026" or "March 2026"
    var stops: [StopGroup]

    var itemCount: Int { stops.reduce(0) { $0 + $1.items.count } }
}

/// A country bucket, e.g. "🇯🇵 Japan".
struct CountryGroup: Identifiable {
    let id = UUID()
    let country: String         // "Japan" or "Unknown location"
    let countryCode: String?    // "JP" or nil
    var days: [DayGroup]

    var itemCount: Int { days.reduce(0) { $0 + $1.itemCount } }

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
