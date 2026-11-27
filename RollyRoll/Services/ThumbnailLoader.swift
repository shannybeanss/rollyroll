//
//  ThumbnailLoader.swift
//  RollyRoll
//
//  Loads thumbnail images for a PHAsset on demand, with a small in-memory
//  cache so scrolling back and forth doesn't re-decode the same image.
//

import SwiftUI
import Photos

final class ThumbnailLoader {
    static let shared = ThumbnailLoader()

    private let manager = PHCachingImageManager()
    private let cache = NSCache<NSString, UIImage>()

    private init() {
        cache.countLimit = 400
    }

    /// Load a thumbnail at the given pixel size. Calls completion on the main thread.
    func load(asset: PHAsset, targetSize: CGSize, completion: @escaping (UIImage?) -> Void) {
        let key = "\(asset.localIdentifier)-\(Int(targetSize.width))" as NSString
        if let cached = cache.object(forKey: key) {
            completion(cached)
            return
        }

        let options = PHImageRequestOptions()
        options.deliveryMode = .opportunistic
        options.resizeMode = .fast
        options.isNetworkAccessAllowed = true   // allow iCloud photos to download

        manager.requestImage(
            for: asset,
            targetSize: targetSize,
            contentMode: .aspectFill,
            options: options
        ) { [weak self] image, _ in
            if let image = image {
                self?.cache.setObject(image, forKey: key)
            }
            DispatchQueue.main.async { completion(image) }
        }
    }
}
