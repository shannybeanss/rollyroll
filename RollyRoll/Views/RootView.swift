//
//  RootView.swift
//  RollyRoll
//
//  Top-level screen. Routes between the permission/loading states and the
//  browsable grouped gallery.
//

import SwiftUI

struct RootView: View {
    @EnvironmentObject var library: PhotoLibraryModel

    var body: some View {
        NavigationStack {
            Group {
                switch library.state {
                case .idle, .requestingPermission:
                    WelcomeView()
                case .denied:
                    DeniedView()
                case .loading(let progress):
                    LoadingOverlayView(progress: progress, countries: library.countries)
                case .ready:
                    CountryListView(countries: library.countries)
                }
            }
            .navigationTitle("Rolly Roll")
            .navigationBarTitleDisplayMode(.large)
        }
        .task {
            if library.state == .idle {
                await library.start()
            }
        }
    }
}

/// Shown before permission is granted.
private struct WelcomeView: View {
    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 56))
                .foregroundStyle(.tint)
            Text("Organizing your photos")
                .font(.title2.weight(.semibold))
            Text("Rolly Roll reads your gallery and groups photos by country, date, and venue — without changing your originals.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            ProgressView().padding(.top, 8)
        }
    }
}

/// Shown if the user declined photo access.
private struct DeniedView: View {
    @EnvironmentObject var library: PhotoLibraryModel

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "lock.fill")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text("Photo access needed")
                .font(.title2.weight(.semibold))
            Text("Rolly Roll needs permission to read your photos so it can group them. Your photos are never uploaded or changed.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Button("Open Settings") { library.openSettings() }
                .buttonStyle(.borderedProminent)
                .padding(.top, 4)
        }
    }
}

/// Shown while locations resolve. Already-grouped results appear underneath
/// so the app feels responsive on large libraries.
private struct LoadingOverlayView: View {
    let progress: Double
    let countries: [CountryGroup]

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 6) {
                ProgressView(value: progress)
                Text("Finding places… \(Int(progress * 100))%")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding()

            CountryListView(countries: countries)
        }
    }
}
