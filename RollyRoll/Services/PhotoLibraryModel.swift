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
    private var places: [String: ResolvedPlace] = [:]   // only real, GPS-geocoded places
    private let geocoder = GeocodingService()
    private let placeCache = PlaceCache()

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
    /// On repeat launches this is near-instant: saved places load from the
    /// cache and only media we've never seen gets geocoded.
    private func loadAndGroup() async {
        // Load everything we resolved on previous launches.
        places = placeCache.load()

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

        // Show the cached diary right away — this is the instant-open path.
        rebuildWithInference()

        // 2. Only geocode located items we haven't already resolved.
        let toResolve = items.filter { $0.hasLocation && places[$0.id] == nil }

        if toResolve.isEmpty {
            // Nothing new — we're already showing the full cached result.
            state = .ready
            return
        }

        let total = max(toResolve.count, 1)
        var done = 0
        state = .loading(progress: 0)

        for item in toResolve {
            if let loc = item.location {
                let place = await geocoder.resolve(loc)
                places[item.id] = place
            }
            done += 1

            let progress = Double(done) / Double(total)
            state = .loading(progress: progress)

            // Refresh periodically to avoid thrashing the UI on large runs.
            if done % 15 == 0 {
                rebuildWithInference()
                placeCache.save(places)   // checkpoint so progress survives a kill
            }
        }

        rebuildWithInference()
        placeCache.save(places)
        state = .ready
    }

    /// Rebuild the grouped tree, filling GPS-less items from nearby-in-time
    /// located items (covers camera/SD-card imports) before grouping.
    private func rebuildWithInference() {
        let enriched = LocationInferrer.infer(photos: photos, resolved: places)
        countries = PhotoGrouper.group(photos: photos, places: enriched)
    }

    /// Open the system Settings app so the user can grant access after denying.
    func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}
