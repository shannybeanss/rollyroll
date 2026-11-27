//
//  PlaceCache.swift
//  RollyRoll
//
//  Persists the resolved place for every asset we've already processed,
//  keyed by the asset's stable localIdentifier. On the next launch we load
//  this instantly and only process assets we haven't seen before — so the
//  app opens to the full grouped diary immediately instead of re-scanning
//  and re-geocoding the whole library every time.
//

import Foundation

struct PlaceCache {
    private let url: URL

    init() {
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        self.url = dir.appendingPathComponent("rollyroll_places_by_asset.json")
    }

    /// Load the saved [assetID: ResolvedPlace] map. Empty on first run.
    func load() -> [String: ResolvedPlace] {
        guard let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([String: ResolvedPlace].self, from: data)
        else { return [:] }
        return decoded
    }

    /// Persist the full map atomically.
    func save(_ places: [String: ResolvedPlace]) {
        guard let data = try? JSONEncoder().encode(places) else { return }
        try? data.write(to: url, options: .atomic)
    }
}
