//
//  MediaDetailView.swift
//  RollyRoll
//
//  Full-screen viewer for a single photo or video. Photos show at full
//  resolution; videos play inline. A menu offers Share / Save (the native
//  share sheet, acting on the original) and an "Open Photos app" shortcut.
//

import SwiftUI
import Photos
import AVKit

struct MediaDetailView: View {
    let item: PhotoItem

    @State private var fullImage: UIImage?
    @State private var player: AVPlayer?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if item.isVideo {
                if let player = player {
                    VideoPlayer(player: player)
                        .ignoresSafeArea(edges: .horizontal)
                        .onAppear { player.play() }
                        .onDisappear { player.pause() }
                } else {
                    ProgressView().tint(.white)
                }
            } else {
                if let fullImage = fullImage {
                    Image(uiImage: fullImage)
                        .resizable()
                        .scaledToFit()
                } else {
                    ProgressView().tint(.white)
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        shareOriginal()
                    } label: {
                        Label("Share / Save", systemImage: "square.and.arrow.up")
                    }
                    Button {
                        openPhotosApp()
                    } label: {
                        Label("Open Photos app", systemImage: "photo.on.rectangle")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
    }

    // MARK: - Loading

    private func load() async {
        if item.isVideo {
            await loadVideo()
        } else {
            loadImage()
        }
    }

    private func loadImage() {
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = true
        PHImageManager.default().requestImage(
            for: item.asset,
            targetSize: PHImageManagerMaximumSize,
            contentMode: .aspectFit,
            options: options
        ) { image, _ in
            if let image = image { self.fullImage = image }
        }
    }

    private func loadVideo() async {
        let options = PHVideoRequestOptions()
        options.deliveryMode = .automatic
        options.isNetworkAccessAllowed = true

        await withCheckedContinuation { continuation in
            PHImageManager.default().requestPlayerItem(
                forVideo: item.asset,
                options: options
            ) { playerItem, _ in
                DispatchQueue.main.async {
                    if let playerItem = playerItem {
                        self.player = AVPlayer(playerItem: playerItem)
                    }
                    continuation.resume()
                }
            }
        }
    }

    // MARK: - Share & open

    // Note: iOS has no official, App-Store-safe way to deep-link to a *specific*
    // asset in the Photos app, so we don't pretend to. Instead we offer the
    // native share sheet (save, AirDrop, send to an editor) which reliably acts
    // on the original, plus a plain "open Photos app" shortcut.

    /// Export the original and present the system share sheet.
    private func shareOriginal() {
        let options = PHImageRequestOptions()
        options.isNetworkAccessAllowed = true
        options.deliveryMode = .highQualityFormat

        if item.isVideo {
            PHImageManager.default().requestAVAsset(forVideo: item.asset, options: nil) { avAsset, _, _ in
                guard let urlAsset = avAsset as? AVURLAsset else { return }
                DispatchQueue.main.async { present(items: [urlAsset.url]) }
            }
        } else {
            PHImageManager.default().requestImage(
                for: item.asset,
                targetSize: PHImageManagerMaximumSize,
                contentMode: .aspectFit,
                options: options
            ) { image, _ in
                guard let image = image else { return }
                DispatchQueue.main.async { present(items: [image]) }
            }
        }
    }

    private func present(items: [Any]) {
        let vc = UIActivityViewController(activityItems: items, applicationActivities: nil)
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController
        else { return }
        // Find the top-most presented controller to attach to.
        var top = root
        while let presented = top.presentedViewController { top = presented }
        vc.popoverPresentationController?.sourceView = top.view
        top.present(vc, animated: true)
    }

    /// Open the Photos app (can't target a specific asset — see note above).
    private func openPhotosApp() {
        if let url = URL(string: "photos-redirect://"),
           UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
        }
    }
}
