//
//  CountryListView.swift
//  RollyRoll
//
//  The browsable trip diary: Country list → Day-by-day timeline of stops.
//

import SwiftUI

struct CountryListView: View {
    let countries: [CountryGroup]

    var body: some View {
        if countries.isEmpty {
            ContentUnavailableView(
                "No media yet",
                systemImage: "photo.on.rectangle.angled",
                description: Text("Your photos and videos will appear here once they load.")
            )
        } else {
            List(countries) { country in
                NavigationLink {
                    CountryDetailView(country: country)
                } label: {
                    HStack {
                        Text(country.displayTitle)
                            .font(.body.weight(.medium))
                        Spacer()
                        Text("\(country.itemCount)")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .listStyle(.insetGrouped)
        }
    }
}

/// Inside a country: a day-by-day timeline. Each day lists its stops in
/// chronological order, each stop showing its time, venue, and media grid.
struct CountryDetailView: View {
    let country: CountryGroup

    private let columns = [GridItem(.adaptive(minimum: 108), spacing: 8)]

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 28) {
                ForEach(country.days) { day in
                    VStack(alignment: .leading, spacing: 16) {
                        Text(day.title)
                            .font(.title3.weight(.bold))
                            .padding(.horizontal)

                        ForEach(day.stops) { stop in
                            StopSectionView(stop: stop, columns: columns)
                        }
                    }
                }
            }
            .padding(.vertical)
        }
        .navigationTitle(country.displayTitle)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// One stop: time + venue header, then a grid of its photos and clips.
private struct StopSectionView: View {
    let stop: StopGroup
    let columns: [GridItem]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: "mappin.circle.fill")
                    .foregroundStyle(.tint)
                VStack(alignment: .leading, spacing: 1) {
                    Text(stop.venueName)
                        .font(.subheadline.weight(.semibold))
                    HStack(spacing: 6) {
                        if !stop.timeLabel.isEmpty {
                            Text(stop.timeLabel)
                        }
                        Text(stop.countSummary)
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal)

            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(stop.items) { item in
                    NavigationLink {
                        MediaDetailView(item: item)
                    } label: {
                        ThumbnailView(item: item)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
        }
    }
}
