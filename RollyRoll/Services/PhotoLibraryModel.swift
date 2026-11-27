//
//  PhotoLibraryModel.swift
//  RollyRoll
//
//  The brain of the app. Handles permission, loads photos from the library
//  (in place, read-only), resolves their locations, and publishes the
//  grouped tree for the UI. Nothing here ever edits or deletes originals.
//

import Foundation
import Photos
import SwiftUI

@MainActor
final class PhotoLibraryModel: ObservableObject {

    enum LoadState: Equatable {
        case idle
        case requestingPermission
        case denied
        case loading(progress: Double)   // 0...1 while resolving locations
        case ready
    }

    @Published var state: LoadState = .idle
    @Published var countries: [CountryGroup] = []

    private var photos: [PhotoItem] = []
    private var places: [String: ResolvedPlace] = [:]
    private let geocoder = GeocodingService()

    /// Kick everything off: ask permission, then load and group.
    func start() async {
        state = .requestingPermission
        let status = await requestAuthorization()

        switch status {
        case .authorized, .limited:
            await loadAndGroup()
        default:
            state = .denied
        }
    }

    private func requestAuthorization() async -> PHAuthorizationStatus {
        await withCheckedContinuation { continuation in
            PHPhotoLibrary.requestAuthorization(for: .readWrite) { status in
                continuation.resume(returning: status)
            }
        }
    }

    /// Fetch assets, resolve locations incrementally, and rebuild groups.
    private func loadAndGroup() async {
        state = .loading(progress: 0)

        // 1. Fetch all images AND videos, newest first.
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        options.predicate = NSPredicate(
            format: "mediaType == %d OR mediaType == %d",
            PHAssetMediaType.image.rawValue,
            PHAssetMediaType.video.rawValue
        )
        let result = PHAsset.fetchAssets(with: options)

        var items: [PhotoItem] = []
        items.reserveCapacity(result.count)
        result.enumerateObjects { asset, _, _ in
            items.append(PhotoItem(asset: asset))
        }
        photos = items

        // Show the date/country-less grouping right away, then enrich.
        rebuild()

        // 2. Resolve locations for photos that have GPS.
        let located = items.filter { $0.hasLocation }
        let total = max(located.count, 1)
        var done = 0

        for item in located {
            if let loc = item.location {
                let place = await geocoder.resolve(loc)
                places[item.id] = place
            }
            done += 1

            // Update progress and refresh groups periodically (not every item,
            // to avoid thrashing the UI on large libraries).
            let progress = Double(done) / Double(total)
            state = .loading(progress: progress)
            if done % 15 == 0 { rebuild() }
        }

        rebuild()
        state = .ready
    }

    /// Rebuild the grouped tree from current photos + resolved places.
    private func rebuild() {
        countries = PhotoGrouper.group(photos: photos, places: places)
    }

    /// Open the system Settings app so the user can grant access after denying.
    func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}
