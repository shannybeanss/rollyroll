//
//  ThumbnailView.swift
//  RollyRoll
//
//  A single square media thumbnail backed by PhotoKit. Videos get a play
//  badge and their duration so creators can spot clips at a glance.
//

import SwiftUI
import Photos

struct ThumbnailView: View {
    let item: PhotoItem
    var side: CGFloat = 108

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

            // Video overlay: play glyph + duration.
            if item.isVideo {
                VStack {
                    Spacer()
                    HStack(spacing: 3) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 9, weight: .bold))
                        if let label = item.durationLabel {
                            Text(label)
                                .font(.system(size: 10, weight: .semibold))
                        }
                        Spacer()
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .background(
                        LinearGradient(
                            colors: [.black.opacity(0.0), .black.opacity(0.55)],
                            startPoint: .top, endPoint: .bottom
                        )
                    )
                }
            }
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .onAppear {
            let scale = UIScreen.main.scale
            let target = CGSize(width: side * scale, height: side * scale)
            ThumbnailLoader.shared.load(asset: item.asset, targetSize: target) { img in
                self.image = img
            }
        }
    }
}
