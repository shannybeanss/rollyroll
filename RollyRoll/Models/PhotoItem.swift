//
//  PhotoItem.swift
//  RollyRoll
//
//  A lightweight wrapper around one photo in the library, plus the
//  location details we resolve for it.
//

import Foundation
import Photos
import CoreLocation

/// One photo or video, with the metadata we care about for grouping.
struct PhotoItem: Identifiable {
    let id: String              // PHAsset.localIdentifier
    let asset: PHAsset          // reference back to the real library asset
    let creationDate: Date?
    let location: CLLocation?
    let isVideo: Bool
    let duration: TimeInterval  // seconds; 0 for photos

    init(asset: PHAsset) {
        self.id = asset.localIdentifier
        self.asset = asset
        self.creationDate = asset.creationDate
        self.location = asset.location
        self.isVideo = asset.mediaType == .video
        self.duration = asset.duration
    }

    /// True when we have GPS and can place this item on the map.
    var hasLocation: Bool { location != nil }

    /// Video length as "1:23", or nil for photos.
    var durationLabel: String? {
        guard isVideo, duration > 0 else { return nil }
        let total = Int(duration.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

/// The resolved, human-readable place for a photo's coordinates.
/// Produced by the geocoder and cached so we never look up the same spot twice.
struct ResolvedPlace: Codable, Equatable {
    var country: String?        // e.g. "Japan"
    var countryCode: String?    // e.g. "JP" — used for the flag emoji
    var city: String?           // e.g. "Tokyo"
    var venueName: String?      // e.g. "Blue Bottle Coffee" when known

    /// Best label to show for the specific spot (venue if known, else city/street).
    var placeLabel: String {
        venueName ?? city ?? "Unknown place"
    }

    static let unknown = ResolvedPlace(
        country: nil, countryCode: nil, city: nil, venueName: nil
    )
}
