//
//  ThumbnailView.swift
//  RollyRoll
//
//  A single square photo thumbnail backed by PhotoKit.
//

import SwiftUI
import Photos

struct ThumbnailView: View {
    let asset: PHAsset
    var side: CGFloat = 110

    @State private var image: UIImage?

    var body: some View {
        ZStack {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Rectangle()
                    .fill(Color(.secondarySystemBackground))
                    .overlay(ProgressView())
            }
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .onAppear {
            let scale = UIScreen.main.scale
            let target = CGSize(width: side * scale, height: side * scale)
            ThumbnailLoader.shared.load(asset: asset, targetSize: target) { img in
                self.image = img
            }
        }
    }
}
